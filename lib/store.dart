import 'dart:io';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'model.dart';
import 'plan_foods.dart';
import 'meal_layout.dart';
import 'planner_store.dart' show createPlannerTables;

class DiaryStore {
  final Database db, catalog;
  DiaryStore(this.db, this.catalog);

  static Future<DiaryStore> open({String? directoryPath}) async {
    final directory = directoryPath ?? await getDatabasesPath();
    await Directory(directory).create(recursive: true);
    final file = File('$directory/usda28-v1.db');
    if (!await file.exists()) {
      final data = await rootBundle.load('assets/usda28.db');
      final pending = File('${file.path}.tmp');
      await pending.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      await pending.rename(file.path);
    }
    final catalog = await openReadOnlyDatabase(file.path);
    final db = await openDatabase('$directory/diary.db', version: 10,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await addSnapshots(db);
        if (oldVersion < 9) await createPersonalCatalog(db);
        if (oldVersion < 3) await pruneUnused(db);
        if (oldVersion < 4) await createDateTargets(db);
        if (oldVersion < 5) await createPlannerTables(db);
        if (oldVersion < 6) await createMealLayouts(db);
        if (oldVersion < 7) await addPlanSelection(db, migrate: true);
        if (oldVersion < 8) await createWater(db);
        if (oldVersion < 10) await addFoodBarcodes(db);
      },
      onCreate: (db, _) async {
        await db.execute('CREATE TABLE foods(code TEXT PRIMARY KEY, name TEXT NOT NULL, source TEXT NOT NULL, kcal REAL, protein REAL, carbs REAL, fat REAL, fiber REAL, sodium REAL, portion REAL, unit TEXT)');
        await db.execute('CREATE TABLE entries(id INTEGER PRIMARY KEY, day TEXT NOT NULL, meal TEXT NOT NULL, code TEXT REFERENCES foods(code), grams REAL NOT NULL CHECK(grams>0))');
        await db.execute('CREATE INDEX diary_day ON entries(day, meal)');
        await db.execute('CREATE TABLE favorites(code TEXT PRIMARY KEY REFERENCES foods(code))');
        await db.execute('CREATE TABLE targets(id INTEGER PRIMARY KEY CHECK(id=1), kcal REAL, protein REAL, carbs REAL, fat REAL)');
        await db.execute('CREATE TABLE weights(day TEXT PRIMARY KEY, kg REAL NOT NULL CHECK(kg>0))');
        await addSnapshots(db);
        await createDateTargets(db);
        await createPlannerTables(db);
        await createMealLayouts(db);
        await addPlanSelection(db);
        await createWater(db);
        await createPersonalCatalog(db);
        await addFoodBarcodes(db);
      });
    return DiaryStore(db, catalog);
  }

  static Future<void> createPersonalCatalog(Database db) async {
    await db.execute('CREATE TABLE personal_foods(code TEXT PRIMARY KEY REFERENCES foods(code), compatible TEXT NOT NULL)');
    await db.execute("INSERT INTO personal_foods SELECT code, '' FROM foods WHERE code LIKE 'custom:%'");
  }

  Future<Food> createPersonalFood(String name, Macros macros, Set<DietFilter> compatible, {String barcode = ''}) => db.transaction((txn) async {
    if (name.trim().isEmpty || name.trim().length > 100) throw const FormatException('Enter a food name of up to 100 characters.');
    for (final (value, max) in [(macros.kcal,1000), (macros.protein,100), (macros.carbs,100), (macros.fat,100)]) {
      if (!value.isFinite || value < 0 || value > max) throw const FormatException('Check the nutrition values per 100 g.');
    }
    final id = (await txn.rawQuery("SELECT 'custom:' || lower(hex(randomblob(16))) AS code")).single['code'] as String;
    final food = Food(id, name.trim(), 'My food', macros);
    await txn.insert('foods', food.fields);
    await txn.insert('personal_foods', {'code':id, 'compatible': compatible.map((f) => '|${f.name}|').join()});
    if (barcode.trim().isNotEmpty) await _setBarcode(txn, food.code, barcode.trim());
    return food;
  });

  static Future<void> addFoodBarcodes(Database db) async {
    await db.execute('ALTER TABLE personal_foods ADD COLUMN barcode TEXT');
    await db.execute('CREATE UNIQUE INDEX personal_barcode ON personal_foods(barcode)');
  }

  static Future<void> _setBarcode(Transaction txn, String code, String barcode) async {
    if (barcode.isNotEmpty && !validBarcode(barcode)) throw const FormatException('Use 8, 12, 13 or 14 digits.');
    if (barcode.isNotEmpty) {
      final taken = await txn.query('personal_foods', columns:['code'], where:'barcode=? AND code<>?', whereArgs:[barcode, code]);
      if (taken.isNotEmpty) throw const FormatException('This barcode is linked to another food.');
    }
    final changed = await txn.update('personal_foods', {'barcode':barcode.isEmpty ? null : barcode}, where:'code=?',whereArgs:[code]);
    if (changed == 0) throw const FormatException('This food is no longer in your database.');
  }

  Future<void> setFoodBarcode(String code, String barcode) =>
      db.transaction((txn) => _setBarcode(txn, code, barcode.trim()));

  Future<String?> foodBarcode(String code) async {
    final rows = await db.query('personal_foods',columns:['barcode'],where:'code=?',whereArgs:[code]);
    return rows.firstOrNull?['barcode'] as String?;
  }

  Future<Food?> localBarcode(String barcode) async {
    final rows = await db.rawQuery('SELECT f.* FROM personal_foods p JOIN foods f USING(code) WHERE p.barcode=?', [barcode]);
    return rows.isEmpty ? null : Food.from(rows.single);
  }

  static String compatibleWhere(Set<DietFilter> filters) =>
    filters.map((_) => 'instr(p.compatible, ?) > 0').join(' AND ');

  static Future<Set<String>> matchingPersonalCodes(DatabaseExecutor db, Set<DietFilter> filters) async {
    if (filters.isEmpty) return {};
    final rows = await db.rawQuery('SELECT p.code FROM personal_foods p WHERE ${compatibleWhere(filters)}',
      [for(final f in filters) '|${f.name}|']);
    return rows.map((r) => r['code'] as String).toSet();
  }

  Future<List<Food>> personalSearch(String query, Set<DietFilter> filters) async {
    final words = query.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(6);
    final clauses = [if (filters.isNotEmpty) compatibleWhere(filters), for (final _ in words) '(instr(lower(f.name), ?) > 0 OR p.barcode=?)'];
    final where = clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
    final rows = await db.rawQuery('SELECT f.* FROM personal_foods p JOIN foods f USING(code) $where ORDER BY f.name LIMIT 60',
      [for(final f in filters) '|${f.name}|', for(final word in words) ...[word,word]]);
    return rows.map((r) => Food.from(r)).toList();
  }

  static Future<void> createWater(Database db) => db.execute(
    'CREATE TABLE water(day TEXT PRIMARY KEY, ml INTEGER NOT NULL CHECK(ml >= 0))');

  Future<int> water(String day) async {
    final rows = await db.query('water', where: 'day=?', whereArgs: [day]);
    return rows.firstOrNull?['ml'] as int? ?? 0;
  }

  Future<void> logWater(String day, int ml, {bool replace = false}) => db.transaction((txn) async {
    if (ml < 0 || ml > 99000) throw const FormatException('Enter a whole number from 0 to 99000 mL.');
    final rows = await txn.query('water', where: 'day=?', whereArgs: [day]);
    final previous = rows.firstOrNull?['ml'] as int? ?? 0;
    final total = replace ? ml : previous + ml;
    if (total > 99000) throw const FormatException('The daily total exceeds 99000 mL.');
    if (total == 0) {
      await txn.delete('water', where: 'day=?', whereArgs: [day]);
    } else {
      await txn.insert('water', {'day': day, 'ml': total}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  });

  static Future<void> addPlanSelection(Database db, {bool migrate = false}) async {
    await db.execute('ALTER TABLE day_plans ADD COLUMN active INTEGER NOT NULL DEFAULT 0');
    if (migrate) await db.execute('UPDATE day_plans SET active=1');
  }

  static Future<void> createMealLayouts(Database db) => db.execute(
    'CREATE TABLE day_meals(day TEXT NOT NULL, name TEXT NOT NULL, position INTEGER NOT NULL, PRIMARY KEY(day,name))');

  static Future<void> createDateTargets(Database db) => db.execute(
    'CREATE TABLE day_targets(day TEXT PRIMARY KEY, kcal REAL NOT NULL, protein REAL NOT NULL, carbs REAL NOT NULL, fat REAL NOT NULL)');

  static const snapshotTypes = {
    'name': 'TEXT', 'source': 'TEXT', 'kcal': 'REAL', 'protein': 'REAL', 'carbs': 'REAL',
    'fat': 'REAL', 'fiber': 'REAL', 'sodium': 'REAL', 'portion': 'REAL', 'unit': 'TEXT',
  };

  // Migrations run inside sqflite's database-open transaction.
  static Future<void> addSnapshots(Database db) async {
    for (final column in snapshotTypes.entries) {
      await db.execute('ALTER TABLE entries ADD COLUMN ${column.key} ${column.value}');
    }
    final assignments = snapshotTypes.keys.map((k) => '$k=(SELECT $k FROM foods WHERE foods.code=entries.code)').join(',');
    await db.execute('UPDATE entries SET $assignments');
    await db.execute('CREATE INDEX IF NOT EXISTS entry_food ON entries(code)');
  }

  static Future<void> remember(Transaction txn, Food food) async {
    final changed = await txn.update('foods', food.fields, where: 'code=?', whereArgs: [food.code]);
    if (changed == 0) await txn.insert('foods', food.fields);
  }

  static Future<void> pruneUnused(DatabaseExecutor txn) async {
    await txn.execute('DELETE FROM foods WHERE NOT EXISTS (SELECT 1 FROM entries WHERE entries.code=foods.code) AND NOT EXISTS (SELECT 1 FROM favorites WHERE favorites.code=foods.code) AND NOT EXISTS (SELECT 1 FROM personal_foods WHERE personal_foods.code=foods.code)');
  }

  Future<void> clearDiary() => db.transaction((txn) async {
    for (final table in ['personal_foods','water','day_meals','plan_items','day_plans','diet_filters','entries','favorites','foods','weights','day_targets','targets']) {
      await txn.delete(table);
    }
  });

  Future<List<Food>> search(String query) async {
    final words = query.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).take(6).toList();
    if (words.isEmpty) {
      final rows = await db.rawQuery('SELECT f.* FROM foods f LEFT JOIN favorites v USING(code) LEFT JOIN personal_foods p USING(code) LEFT JOIN entries e USING(code) WHERE f.code<>? GROUP BY f.code HAVING p.code IS NOT NULL OR v.code IS NOT NULL OR MAX(e.id) IS NOT NULL ORDER BY v.code IS NULL, MAX(e.id) DESC, f.name LIMIT 40', [Food.quickCode]);
      return rows.map((r) => Food.from(r)).toList();
    }
    final filter = words.map((_) => 'instr(lower(name), ?) > 0').join(' AND ');
    final args = words.map((s) => s.toLowerCase()).toList();
    final local = await db.query('foods', where: 'code<>? AND $filter', whereArgs: [Food.quickCode,...args], limit: 20, orderBy: 'length(name), name');
    final rows = await catalog.query('foods', where: filter, whereArgs: args, limit: 50, orderBy: 'length(name), name');
    return {for (final f in [...local.map((r) => Food.from(r)), ...rows.map((r) => Food.from(r, usda: true))]) f.code: f}.values.toList();
  }

  Future<List<Entry>> entries(String day) => readEntries(db, day);

  static Future<List<Entry>> readEntries(DatabaseExecutor db, String day) async {
    final rows = await db.rawQuery('SELECT * FROM entries WHERE day=? ORDER BY id', [day]);
    return rows.map((r) => Entry(r['id'] as int, r['meal'] as String, Food.from(r), number(r['grams'])!)).toList();
  }

  Future<void> log(Food f, String day, String meal, double grams) => db.transaction((txn) async {
    await insertLog(txn,f,day,meal,grams);
  });

  Future<void> logPortions(String day, List<Portion> portions) => db.transaction((txn) async {
    final names = await mealNames(txn, day);
    for (final p in portions) {
      if (!names.contains(p.meal) || !p.grams.isFinite || p.grams < .01 || p.grams > 10000 || p.food.isQuick) {
        throw const FormatException('Check the selected meals and portions.');
      }
      await insertLog(txn, p.food, day, p.meal, p.grams);
    }
  });

  // One private catalog key satisfies the foreign key. Each diary row owns
  // its totals, with a scale factor of one even when the meal is copied.
  Future<void> quickAdd(String day, String meal, String label, Macros totals, {int? editing}) => db.transaction((txn) async {
    if (!(await mealNames(txn, day)).contains(meal) || label.trim().length > 100 ||
        !totals.kcal.isFinite || totals.kcal < 1 || totals.kcal > 20000 ||
        [totals.protein, totals.carbs, totals.fat].any((v) => !v.isFinite || v < 0 || v > 2000)) {
      throw const FormatException('Check the meal and nutrition values.');
    }
    const marker = Food(Food.quickCode, 'Quick add', 'Quick add', Macros.zero());
    final row = {...marker.fields, 'name':label.trim().isEmpty ? marker.name : label.trim(),
      ...totals.fields, 'day':day, 'meal':meal, 'grams':100};
    if (editing == null) {
      await txn.insert('foods', marker.fields, conflictAlgorithm: ConflictAlgorithm.ignore);
      await txn.insert('entries', row);
    } else {
      final changed = await txn.update('entries', row, where:'id=? AND day=? AND code=?', whereArgs:[editing,day,Food.quickCode]);
      if (changed == 0) throw const FormatException('This entry is no longer available.');
    }
  });

  static Future<int> insertLog(Transaction txn, Food f, String day, String meal, double grams) async {
    await remember(txn, f);
    return txn.insert('entries', {'day': day, 'meal': meal, ...f.fields, 'grams': grams});
  }

  Future<void> edit(int id, String meal, double grams) async {
    await db.update('entries', {'meal': meal, 'grams': grams}, where: 'id=?', whereArgs: [id]);
  }
  Future<void> remove(int id) => db.transaction((txn) async {
    await txn.delete('entries', where: 'id=?', whereArgs: [id]);
    await pruneUnused(txn);
  });
  Future<void> copyMeal(String from, String to, String meal) => db.transaction((txn) async {
    final destination = (await mealNames(txn, to)).where((name) => mealKey(name) == mealKey(meal)).firstOrNull ?? meal;
    final fields = ['code','grams',...snapshotTypes.keys].join(',');
    await txn.rawInsert('INSERT INTO entries(day,meal,$fields) SELECT ?,?,$fields FROM entries WHERE day=? AND meal=?',
      [to, destination, from, meal]);
  });
  Future<Set<String>> favorites() async => (await db.query('favorites')).map((r) => r['code'] as String).toSet();
  Future<void> favorite(Food f, bool enabled) => db.transaction((txn) async {
    if (enabled) {
      await remember(txn, f);
      await txn.insert('favorites', {'code': f.code}, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await txn.delete('favorites', where: 'code=?', whereArgs: [f.code]);
      await pruneUnused(txn);
    }
  });

  static Future<({Macros? value, bool dateSpecific})> readTarget(DatabaseExecutor db, String? day) async {
    final rows = await db.rawQuery(
      'SELECT kcal, protein, carbs, fat, 1 AS specific FROM day_targets WHERE day=? '
      'UNION ALL SELECT kcal, protein, carbs, fat, 0 AS specific FROM targets ORDER BY specific DESC LIMIT 1', [day]);
    final row = rows.firstOrNull;
    return (value: row == null ? null : Macros.from(row), dateSpecific: row?['specific'] == 1);
  }

  Future<Macros?> targets([String? day]) async => (await readTarget(db, day)).value;
  Future<bool> hasDayTargets(String day) async => (await readTarget(db, day)).dateSpecific;

  Future<void> useDefaultTargets(String day) async {
    await db.delete('day_targets',where:'day=?',whereArgs:[day]);
  }

  Future<void> setTargets(Macros m, {String? day}) async {
    if (day != null) {
      await db.insert('day_targets', {'day':day, ...m.fields}, conflictAlgorithm: ConflictAlgorithm.replace);
      return;
    }
    await db.insert('targets', {'id': 1, ...m.fields}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<void> weigh(String day, double kg) async {
    await db.insert('weights', {'day': day, 'kg': kg}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<void> removeWeight(String day) async {
    await db.delete('weights', where: 'day=?', whereArgs: [day]);
  }
  Future<List<Map<String, Object?>>> weights(String to) => db.query('weights', where: 'day<=?', whereArgs: [to], orderBy: 'day DESC', limit: 30);
  Future<int> loggingStreak(DateTime end) async {
    // Page backwards by date to bound memory, even for years of logs.
    var count = 0;
    while (true) {
      final rows = await db.rawQuery('SELECT DISTINCT day FROM entries WHERE day<=? ORDER BY day DESC LIMIT 100',
        [dayKey(offsetDay(end,-count))]);
      for (final row in rows) {
        if (row['day'] != dayKey(offsetDay(end,-count))) return count;
        count++;
      }
      if (rows.length<100) return count;
    }
  }

  Future<List<Map<String, Object?>>> week(String from, String to) => db.rawQuery(
    'SELECT day, SUM(kcal*grams/100) AS kcal, SUM(protein*grams/100) AS protein, SUM(carbs*grams/100) AS carbs, SUM(fat*grams/100) AS fat FROM entries WHERE day BETWEEN ? AND ? GROUP BY day ORDER BY day', [from,to]);
}
