import 'package:sqflite/sqflite.dart';
import 'model.dart';
import 'store.dart';

String mealKey(String name) => name.trim().toLowerCase();

Future<List<String>> mealNames(DatabaseExecutor db, String day) async {
  final rows = await db.query('day_meals', columns: ['name'], where: 'day=?', whereArgs: [day], orderBy: 'position');
  final used = await db.rawQuery('SELECT meal FROM entries WHERE day=? UNION SELECT meal FROM plan_items WHERE day=? ORDER BY meal', [day, day]);
  return {
    ...(rows.isEmpty ? meals : rows.map((row) => row['name'] as String)),
    ...used.map((row) => row['meal'] as String),
  }.toList();
}

Future<void> writeMealNames(DatabaseExecutor db, String day, List<String> names) async {
  await db.delete('day_meals', where: 'day=?', whereArgs: [day]);
  for (final (index, name) in names.indexed) {
    await db.insert('day_meals', {'day': day, 'name': name, 'position': index});
  }
}

extension MealLayout on DiaryStore {
  Future<void> addMeal(String day, String input) => db.transaction((txn) async {
    final names = await mealNames(txn, day);
    final name = input.trim();
    if (name.isEmpty || name.length > 48) throw const FormatException('Enter a meal name of 1 to 48 characters.');
    if (names.any((n) => mealKey(n) == mealKey(name))) throw const FormatException('A meal with this name already exists.');
    await writeMealNames(txn, day, [...names, name]);
  });

  Future<void> removeMeal(String day, String name, String moveTo) => db.transaction((txn) async {
    final names = await mealNames(txn, day);
    if (!names.contains(name) || !names.contains(moveTo) || name == moveTo) {
      throw const FormatException('Choose another meal to keep these portions.');
    }
    await txn.update('entries', {'meal': moveTo}, where: 'day=? AND meal=?', whereArgs: [day, name]);
    await txn.update('plan_items', {'meal': moveTo}, where: 'day=? AND meal=?', whereArgs: [day, name]);
    await writeMealNames(txn, day, names.where((n) => n != name).toList());
  });
}
