import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'model.dart';
import 'meal_layout.dart';
import 'plan_foods.dart';
import 'plain_foods.dart';
import 'store.dart';

class PlanItem {
  final int id;
  final String meal;
  final double grams;
  final Food food;
  final int? entryId;
  PlanItem.from(Map<String,Object?> r)
    : id = r['id'] as int, meal = r['meal'] as String, grams = number(r['grams'])!,
      entryId = r['entry_id'] as int?, food = Food.from(Map<String,Object?>.from(jsonDecode(r['food'] as String) as Map));
  Macros get macros => food.macros.scale(grams/100);
}

class MealPlan {
  final String? title;
  final List<PlanItem> items;
  final Set<DietFilter> filters;
  final Set<String> compatiblePersonal;
  bool allows(String code) => allowedInPlan(code, filters) || compatiblePersonal.contains(code);
  final Macros? targets;
  final List<String> mealNames;
  final bool active, dateTarget;
  final List<Entry> diary;
  const MealPlan(this.title, this.items, this.filters, this.targets, {this.mealNames = meals, this.active = false, this.dateTarget = false, this.diary = const [], this.compatiblePersonal = const {}});
  Iterable<(Food, Macros)> projectedPortions(String meal, {int? replacing}) sync* {
    final replacedEntry = items.where((item) => item.id == replacing).firstOrNull?.entryId;
    for (final entry in diary.where((entry) => entry.meal == meal && entry.id != replacedEntry)) {
      yield (entry.food, entry.macros);
    }
    for (final item in items.where((item) => item.meal == meal && item.entryId == null && item.id != replacing)) {
      yield (item.food, item.macros);
    }
  }
  Macros get macros => items.fold(const Macros.zero(), (sum,i) => sum+i.macros);
}

class PlanProblem implements Exception {
  final String message;
  const PlanProblem(this.message);
}

Future<void> createPlannerTables(Database db) async {
  await db.execute('CREATE TABLE day_plans(day TEXT PRIMARY KEY, title TEXT NOT NULL)');
  await db.execute('CREATE TABLE plan_items(id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL REFERENCES day_plans(day) ON DELETE CASCADE, meal TEXT NOT NULL, grams REAL NOT NULL CHECK(grams>0), food TEXT NOT NULL, entry_id INTEGER UNIQUE REFERENCES entries(id) ON DELETE SET NULL)');
  await db.execute('CREATE INDEX plan_day ON plan_items(day)');
  await db.execute('CREATE TABLE diet_filters(name TEXT PRIMARY KEY)');
  await db.execute('CREATE TRIGGER sync_logged_portion AFTER UPDATE OF meal,grams ON entries BEGIN UPDATE plan_items SET meal=NEW.meal, grams=NEW.grams WHERE entry_id=NEW.id; END');
}

Future<Set<DietFilter>> _filters(DatabaseExecutor db) async {
  final rows = await db.query('diet_filters');
  return rows.map((r) => DietFilter.values.byName(r['name'] as String)).toSet();
}

Future<bool> _allowed(DatabaseExecutor db, String code, Set<DietFilter> filters) async {
  if (allowedInPlan(code, filters)) return true;
  if (!code.startsWith('custom:')) return false;
  final rows = await db.rawQuery('SELECT 1 FROM personal_foods p WHERE p.code=? AND ${DiaryStore.compatibleWhere(filters)}',
    [code, for(final f in filters) '|${f.name}|']);
  return rows.isNotEmpty;
}

extension Planning on DiaryStore {
  Future<bool> planAllows(String code, Set<DietFilter> filters) => _allowed(db, code, filters);

  Future<MealPlan> mealPlan(String day) => db.transaction((txn) async {
    final rows = await txn.query('day_plans', where: 'day=?', whereArgs: [day]);
    final header = rows.firstOrNull;
    final items = await txn.query('plan_items', where: 'day=?', whereArgs: [day], orderBy: 'id');
    final target = await DiaryStore.readTarget(txn, day);
    final filters = await _filters(txn);
    return MealPlan(header?['title'] as String?, items.map(PlanItem.from).toList(), filters, target.value,
      mealNames: await mealNames(txn, day), active: header?['active'] == 1,
      compatiblePersonal: await DiaryStore.matchingPersonalCodes(txn, filters), dateTarget: target.dateSpecific, diary: await DiaryStore.readEntries(txn, day));
  });

  Future<void> usePlan(String day) async {
    final count = await db.update('day_plans', {'active': 1}, where: 'day=?', whereArgs: [day]);
    if (count == 0) throw const PlanProblem('Create a plan for this date first.');
  }

  Future<void> saveFilters(Set<DietFilter> filters) => db.transaction((txn) async {
    await txn.delete('diet_filters');
    for (final filter in filters) { await txn.insert('diet_filters',{'name':filter.name}); }
  });

  Future<List<Map<String,Object?>>> savedPlans() =>
    db.rawQuery('SELECT p.day,p.title,count(i.id) AS count FROM day_plans p LEFT JOIN plan_items i ON i.day=p.day GROUP BY p.day ORDER BY p.day DESC');

  Future<void> deletePlan(String day) async {
    await db.delete('day_plans',where:'day=?',whereArgs:[day]);
  }

  Future<void> renamePlan(String day,String name) async {
    if (name.trim().isEmpty) throw const PlanProblem('Enter a plan name.');
    await db.update('day_plans',{'title':name.trim()},where:'day=?',whereArgs:[day]);
  }

  Future<void> createPlan(String day, String title) => db.transaction((txn) async {
    if ((await txn.query('day_plans',where:'day=?',whereArgs:[day])).isNotEmpty) {
      throw const PlanProblem('This date already has a plan.');
    }
    if (title.trim().isEmpty) throw const PlanProblem('Enter a plan name.');
    await txn.insert('day_plans',{'day':day,'title':title.trim()});
  });

  Future<List<Food>> reviewedCatalog(Set<DietFilter> filters) async {
    final ids = reviewedFoods.where((p) => allowedInPlan('usda:${p.id}',filters)).map((p) => p.id).toList();
    if (ids.isEmpty) return [];
    final rows = await catalog.query('foods',where:'code IN (${List.filled(ids.length,'?').join(',')})',whereArgs:ids);
    return rows.map((r) => Food.from(r,usda:true)).toList();
  }

  Future<List<Food>> planSearch(String query, Set<DietFilter> filters) async {
    final words = query.trim().toLowerCase().split(RegExp(r'\s+'));
    final known = (await reviewedCatalog(filters)).where((f) {
      final labels = '${f.name} ${planFoodByCode[f.code]!.label}'.toLowerCase();
      return words.every(labels.contains);
    });
    final personal = await personalSearch(query, filters);
    final other = <Food>[];
    if (filters.isEmpty) {
      other.addAll(await search(query));
    } else {
      final terms = words.where((w)=>w.isNotEmpty).take(6).toList();
      final predicates = [
        'code IN (${List.filled(plainFoodIds.length,'?').join(',')})',
        for (final _ in terms) 'instr(lower(name), ?) > 0',
      ];
      final rows = await catalog.query('foods', where:predicates.join(' AND '),
        whereArgs:[...plainFoodIds,...terms], orderBy:'length(name), name', limit:60);
      other.addAll(rows.map((r)=>Food.from(r,usda:true)));
    }
    return {for (final f in [...personal,...known,...other]) f.code:f}.values.toList();
  }

  Future<Map<String,Object?>> _portionFields(Transaction txn, String day, Portion portion, Set<DietFilter> filters, List<String> names) async {
    if (!await _allowed(txn, portion.food.code, filters)) throw PlanProblem('${portion.food.name} does not match the current filters.');
    if (!names.contains(portion.meal) || !portion.grams.isFinite || portion.grams < .01 || portion.grams > 10000) {
      throw const PlanProblem('Choose a valid meal and portion.');
    }
    return {'day':day, 'meal':portion.meal, 'food':jsonEncode(portion.food.fields), 'grams':portion.grams};
  }

  Future<void> addPlannedPortions(String day, List<Portion> portions) => db.transaction((txn) async {
    final filters = await _filters(txn);
    final names = await mealNames(txn, day);
    final batch = txn.batch();
    for (final portion in portions) {
      batch.insert('plan_items', await _portionFields(txn, day, portion, filters, names));
    }
    await batch.commit(noResult:true);
  });

  Future<void> savePlanItem(String day, String meal, Food food, double grams, {int? replacing}) =>
    db.transaction((txn) async {
      final fields = await _portionFields(txn, day, Portion(food, grams, meal), await _filters(txn), await mealNames(txn,day));
      if (replacing == null) {
        await txn.insert('plan_items',fields);
        return;
      }
      final rows = await txn.query('plan_items',where:'day=? AND id=?',whereArgs:[day,replacing]);
      if (rows.isEmpty) throw const PlanProblem('This item has been removed.');
      final entry = rows.single['entry_id'];
      if (entry != null) {
        await DiaryStore.remember(txn,food);
        await txn.update('entries',{'meal':meal,'grams':grams,...food.fields},where:'id=?',whereArgs:[entry]);
        await DiaryStore.pruneUnused(txn);
      }
      await txn.update('plan_items',fields,where:'id=?',whereArgs:[replacing]);
    });

  Future<void> checkItem(int id, bool eaten) => db.transaction((txn) async {
    final rows = await txn.query('plan_items',where:'id=?',whereArgs:[id]);
    if (rows.isEmpty) throw const PlanProblem('This item has been removed.');
    final row = rows.single;
    final item = PlanItem.from(row);
    if (eaten == (item.entryId != null)) return;
    if (eaten) {
      if (!await _allowed(txn, item.food.code, await _filters(txn))) throw const PlanProblem('Replace this item to match your dietary filters.');
      final entry = await DiaryStore.insertLog(txn,item.food,row['day'] as String,item.meal,item.grams);
      await txn.update('plan_items',{'entry_id':entry},where:'id=?',whereArgs:[id]);
    } else {
      await txn.delete('entries',where:'id=?',whereArgs:[item.entryId]);
      await DiaryStore.pruneUnused(txn);
    }
  });

  Future<void> removePlannedItem(int id) async {
    await db.delete('plan_items',where:'id=?',whereArgs:[id]);
  }

  Future<void> copyPlan({required String from, required String to, bool activate = false}) => db.transaction((txn) async {
    final source = await txn.query('day_plans',where:'day=?',whereArgs:[from]);
    if (source.isEmpty) throw const PlanProblem('No plan to copy.');
    if ((await txn.query('day_plans',where:'day=?',whereArgs:[to])).isNotEmpty) {
      throw const PlanProblem('Choose a date without an existing plan.');
    }
    final rows = await txn.query('plan_items',where:'day=?',whereArgs:[from],orderBy:'id');
    final filters = await _filters(txn);
    final compatible = await DiaryStore.matchingPersonalCodes(txn, filters);
    if (rows.map(PlanItem.from).any((i) => !allowedInPlan(i.food.code,filters) && !compatible.contains(i.food.code))) {
      throw const PlanProblem('Replace incompatible items before copying this plan.');
    }
    await txn.insert('day_plans',{'day':to,'title':source.single['title'],'active': activate ? 1 : 0});
    final configured = await txn.query('day_meals', columns:['name'], where:'day=?', whereArgs:[to], orderBy:'position');
    final destinationEntries = await txn.rawQuery('SELECT DISTINCT meal FROM entries WHERE day=? ORDER BY meal', [to]);
    final names = <String,String>{};
    for (final name in [
      for (final row in configured) row['name'] as String,
      if (configured.isNotEmpty) for (final row in destinationEntries) row['meal'] as String,
      ...await mealNames(txn, from),
      for (final row in destinationEntries) row['meal'] as String,
    ]) {
      names.putIfAbsent(mealKey(name), () => name);
    }
    for (final row in destinationEntries) {
      final name = row['meal'] as String;
      final canonical = names[mealKey(name)]!;
      if (name != canonical) await txn.update('entries', {'meal': canonical}, where:'day=? AND meal=?', whereArgs:[to,name]);
    }
    await writeMealNames(txn, to, names.values.toList());
    for (final row in rows) {
      await txn.insert('plan_items',{'day':to,'meal':names[mealKey(row['meal'] as String)]!,'food':row['food'],'grams':row['grams']});
    }
  });
}
