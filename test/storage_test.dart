import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/model.dart';
import 'package:macro_tracker/store.dart';
import 'package:macro_tracker/meal_layout.dart';
import 'package:macro_tracker/plan_foods.dart';
import 'package:macro_tracker/plain_foods.dart';
import 'package:macro_tracker/planner_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Directory directory;
  late DiaryStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('macro-store-test');
    store = await DiaryStore.open(directoryPath: directory.path);
  });
  Future<void> close() async {
    await store.db.close();
    await store.catalog.close();
  }
  tearDown(() async {
    await close();
    await directory.delete(recursive: true);
  });
  test('quick totals stay independent of copies and searchable foods', () async {
    await store.quickAdd('2026-01-01','Lunch','Canteen thali',const Macros(592,22,90,16));
    final entry = (await store.entries('2026-01-01')).single;
    expect(entry.food.isQuick,isTrue);
    expect(await store.search(''),isEmpty);
    expect((await store.search('quick add')).where((f)=>f.isQuick),isEmpty);
    await store.copyMeal('2026-01-01','2026-01-02','Lunch');
    await store.quickAdd('2026-01-01','Dinner','',const Macros(300,0,0,0),editing:entry.id);
    expect((await store.entries('2026-01-01')).single.meal,'Dinner');
    expect((await store.entries('2026-01-02')).single.macros.kcal,592);
    await expectLater(store.quickAdd('2026-01-01','Lunch','',const Macros.zero()),throwsFormatException);
  });

  test('diary queue validates the entire selection before committing', () async {
    const food = Food('a','Rice','Test',Macros(100,1,20,1));
    const a = Portion(food,50,'Lunch');
    const b = Portion(food,100,'Dinner');
    const day = '2026-01-01';
    await expectLater(store.logPortions(day,[a,const Portion(food,20,'Unknown')]),throwsFormatException);
    expect(await store.entries(day),isEmpty);
    await store.logPortions(day,[a,b]);
    expect(total(await store.entries(day)).kcal,150);
    expect((await store.mealPlan(day)).items,isEmpty);
  });

  test('streak handles gaps, duplicate logs, leap day and more than 100 days', () async {
    final end = DateTime(2024,3,1);
    await store.logWater(dayKey(end),250);
    expect(await store.loggingStreak(end),0);
    const rice = Food('rice','Rice','Test',Macros(100,1,20,1));
    for (var i=0;i<102;i++) {
      await store.log(rice,dayKey(offsetDay(end,-i)),'Lunch',50);
    }
    await store.log(rice,dayKey(end),'Lunch',100);
    expect(await store.loggingStreak(end),102);
    expect(await store.loggingStreak(offsetDay(end,1)),0);
    await store.remove((await store.entries('2024-02-29')).single.id);
    expect(await store.loggingStreak(end),1);
  });

  test('changed labels, editing, copying and reopening preserve accepted portions', () async {
    const old = Food('off:12345678','Original','Open Food Facts',Macros(100,10,10,2));
    const fresh = Food('off:12345678','Revised','Open Food Facts',Macros(150,15,15,3));
    await store.log(old, '2026-01-01', 'Lunch', 100);
    await store.log(fresh, '2026-01-02', 'Breakfast', 100);
    await store.copyMeal('2026-01-01', '2026-01-04', 'Lunch');
    await close();
    store = await DiaryStore.open(directoryPath: directory.path);
    final first = (await store.entries('2026-01-01')).single;
    final second = (await store.entries('2026-01-02')).single;
    expect(first.macros.kcal,100);
    expect(second.macros.kcal,150);
    expect((await store.entries('2026-01-04')).single.macros.kcal,100);
    final days = await store.week('2026-01-01','2026-01-07');
    expect(days.map((r) => r['kcal']),[100,150,100]);
    await store.edit(second.id,'Dinner',28.35);
    expect((await store.entries('2026-01-02')).single.grams,28.35);
    await store.clearDiary();
    expect(await store.search(''),isEmpty);
    expect(await store.search('lentils'),isNotEmpty);
  });
  test('removing final entry only keeps explicitly favorited foods', () async {
    const f = Food('custom:test','Private food','Custom food',Macros(80,1,10,4));
    await store.log(f,'2026-01-01','Lunch',100);
    await store.favorite(f,true);
    await store.remove((await store.entries('2026-01-01')).single.id);
    expect((await store.search('')).single.code,f.code);
    await store.favorite(f,false);
    expect(await store.search(''),isEmpty);
    expect(await store.search('Private food'),isEmpty);
  });
  test('v1 diary migrates in place with its original label', () async {
    await close();
    final path = '${directory.path}/diary.db';
    await databaseFactory.deleteDatabase(path);
    final legacy = await databaseFactory.openDatabase(path, options: OpenDatabaseOptions(version:1,onCreate:(db,_) async {
      await db.execute('CREATE TABLE foods(code TEXT PRIMARY KEY,name TEXT,source TEXT,kcal REAL,protein REAL,carbs REAL,fat REAL,fiber REAL,sodium REAL,portion REAL,unit TEXT)');
      await db.execute('CREATE TABLE entries(id INTEGER PRIMARY KEY,day TEXT,meal TEXT,code TEXT,grams REAL)');
      await db.execute('CREATE TABLE favorites(code TEXT PRIMARY KEY REFERENCES foods(code))');
      await db.execute('CREATE TABLE weights(day TEXT PRIMARY KEY,kg REAL)');
      await db.execute('CREATE TABLE targets(id INTEGER PRIMARY KEY,kcal REAL,protein REAL,carbs REAL,fat REAL)');
      for (final key in ['discarded','starred']) {
        await db.insert('foods',Food(key,key,'Custom food',const Macros(10,1,1,0)).fields);
      }
      await db.insert('favorites',{'code':'starred'});
      await db.insert('foods',const Food('x','Old food','Custom food',Macros(150,10,20,3)).fields);
      await db.insert('entries',{'day':'2026-01-01','meal':'Dinner','code':'x','grams':50});
    }));
    await legacy.close();
    store = await DiaryStore.open(directoryPath:directory.path);
    expect((await store.entries('2026-01-01')).single.macros.kcal,75);
    expect(await store.search('discarded'),isEmpty);
    expect((await store.search('starred')).first.code,'starred');
  });

  test('default targets, overrides, and return to default are date-specific', () async {
    await store.setTargets(const Macros(2000,100,250,67));
    await store.setTargets(const Macros(2200,110,275,73),day:'2026-12-07');
    expect((await store.targets('2026-12-07'))!.kcal,2200);
    expect((await store.targets('2026-12-08'))!.kcal,2000);
    await store.useDefaultTargets('2026-12-07');
    expect((await store.targets('2026-12-07'))!.kcal,2000);
  });

  test('check-off, logged substitution, undo and copy stay consistent across restart', () async {
    const day='2026-12-07', next='2026-12-08';
    final foods=await store.reviewedCatalog({});
    final lentils=foods.singleWhere((f)=>f.code=='usda:16070');
    final rice=foods.singleWhere((f)=>f.code=='usda:20037');
    await store.createPlan(day,'Training day');
    await store.savePlanItem(day,'Lunch',lentils,125);
    final item=(await store.mealPlan(day)).items.single;
    expect(await store.entries(day),isEmpty);
    await Future.wait([store.checkItem(item.id,true),store.checkItem(item.id,true)]);
    final original=(await store.entries(day)).single;
    await store.savePlanItem(day,'Dinner',rice,180,replacing:item.id);
    final replaced=(await store.entries(day)).single;
    expect(replaced.id,original.id);
    expect(replaced.macros.kcal,closeTo(rice.macros.kcal*1.8,.001));
    await store.edit(replaced.id,'Lunch',90);
    await store.copyPlan(from:day, to:next);
    await expectLater(store.copyPlan(from:day, to:next),throwsA(isA<PlanProblem>()));
    await close();
    store=await DiaryStore.open(directoryPath:directory.path);
    final copy=(await store.mealPlan(next)).items.single;
    expect((copy.meal,copy.grams,copy.entryId),('Lunch',90,null));
    expect((await store.mealPlan(day)).items.single.entryId,replaced.id);
    await store.checkItem(item.id,false);
    expect(await store.entries(day),isEmpty);
    await store.checkItem(item.id,true);
    await store.remove((await store.entries(day)).single.id);
    expect((await store.mealPlan(day)).items.single.entryId,isNull);
    await store.clearDiary();
    expect((await store.mealPlan(next)).title,isNull);
  });

  test('manual, smart and replacement paths enforce the same current filters', () async {
    const day='2026-12-07';
    final all=await store.reviewedCatalog({});
    expect(all.length,reviewedFoods.length);
    final rows=await store.catalog.rawQuery('SELECT count(*) AS n FROM foods WHERE code IN (${List.filled(plainFoodIds.length,'?').join(',')})',plainFoodIds.toList());
    expect(rows.single['n'],plainFoodIds.length);
    final filters={DietFilter.vegan,DietFilter.soy,DietFilter.nuts};
    final tofu=all.singleWhere((f)=>f.code=='usda:16426');
    final rice=all.singleWhere((f)=>f.code=='usda:20037');
    await store.createPlan(day,'Plant foods');
    await store.savePlanItem(day,'Lunch',tofu,100);
    final item=(await store.mealPlan(day)).items.single;
    await store.saveFilters(filters);
    expect(await store.planSearch('tofu',filters),isEmpty);
    expect(await store.planSearch('chicken',filters),isEmpty);
    expect(await store.planSearch('raspberries',filters),isNotEmpty);
    expect(await store.planSearch('rajma',filters),isNotEmpty);
    expect(allowedInPlan('custom:unknown',filters),isFalse);
    final suggestions=suggestFoods(all,'Lunch',filters,{rice.code},const Macros.zero(),const Macros(2000,100,250,67));
    expect(suggestions,isNotEmpty);
    expect(suggestions.every((s)=>s.grams>0 && s.food.code!=rice.code && allowedInPlan(s.food.code,filters)),isTrue);
    await expectLater(store.checkItem(item.id,true),throwsA(isA<PlanProblem>()));
    await expectLater(store.copyPlan(from:day, to:'2026-12-08'),throwsA(isA<PlanProblem>()));
    await store.savePlanItem(day,'Lunch',rice,140,replacing:item.id);
    await store.checkItem(item.id,true);
    await expectLater(store.savePlanItem(day,'Lunch',tofu,100,replacing:item.id),throwsA(isA<PlanProblem>()));
    expect((await store.entries(day)).single.food.code,rice.code);
    await store.clearDiary();
    expect((await store.mealPlan(day)).filters,isEmpty);
  });

  test('browsing and deleting a copied checklist preserves consumed food', () async {
    const day='2026-12-07';
    await store.createPlan(day,'Original name');
    await store.renamePlan(day,'Lunch at home');
    final food=(await store.reviewedCatalog({})).first;
    await store.savePlanItem(day,'Lunch',food,100);
    await store.checkItem((await store.mealPlan(day)).items.single.id,true);
    expect((await store.savedPlans()).single['title'],'Lunch at home');
    await store.deletePlan(day);
    expect(await store.savedPlans(),isEmpty);
    expect((await store.mealPlan(day)).items,isEmpty);
    expect((await store.entries(day)).single.food.code,food.code);
  });
  test('moving a custom meal keeps checked entries, pending portions and calories intact', () async {
    const day = '2026-12-07';
    final foods = await store.reviewedCatalog({});
    await store.createPlan(day, 'Training');
    await store.addMeal(day, 'Post workout');
    await store.log(foods[0], day, 'Post workout', 100);
    await store.savePlanItem(day, 'Post workout', foods[1], 100);
    var plan = await store.mealPlan(day);
    expect(plan.active, isFalse);
    double projected(MealPlan p, String meal) => p.projectedPortions(meal).fold(0.0, (v, i) => v+i.$2.kcal);
    final expected = projected(plan, 'Post workout');
    await store.usePlan(day);
    await store.checkItem(plan.items.single.id, true);
    expect(projected(await store.mealPlan(day), 'Post workout'), expected);
    await store.removeMeal(day, 'Post workout', 'Dinner');
    plan = await store.mealPlan(day);
    expect(plan.active, isTrue);
    expect(plan.mealNames, isNot(contains('Post workout')));
    expect(projected(plan, 'Dinner'), expected);
    expect(plan.diary, hasLength(2));
    await store.addMeal(day, 'Brunch');
    await store.copyPlan(from:day, to:'2026-12-08', activate:true);
    final copy = await store.mealPlan('2026-12-08');
    expect(copy.active, isTrue);
    expect(copy.mealNames.last, 'Brunch');
    expect(copy.items.single.entryId, isNull);
    expect(copy.diary, isEmpty);
  });

  test('water increments survive restart, respect dates and clear with the diary', () async {
    const day = '2026-12-07';
    await Future.wait([store.logWater(day, 250), store.logWater(day, 250)]);
    await close();
    store = await DiaryStore.open(directoryPath: directory.path);
    expect(await store.water(day), 500);
    expect(await store.water('2026-12-08'), 0);
    await store.logWater(day, 175, replace:true);
    expect(await store.water(day), 175);
    await store.clearDiary();
    expect(await store.water(day), 0);
    expect(await store.search('rice'), isNotEmpty);
  });
  test('v5 upgrade keeps the active checklist, links and historical meal labels', () async {
    const day = '2026-12-01';
    await store.createPlan(day, 'Legacy menu');
    final food = (await store.reviewedCatalog({})).first;
    await store.savePlanItem(day, 'Lunch', food, 125);
    await store.checkItem((await store.mealPlan(day)).items.single.id, true);
    final original = (await store.entries(day)).single;
    await store.edit(original.id, 'Late lunch', 125);
    await store.db.transaction((txn) async {
      await txn.execute('DROP TABLE personal_foods');
      await txn.execute('DROP TABLE water');
      await txn.execute('DROP TABLE day_meals');
      await txn.execute('ALTER TABLE day_plans DROP COLUMN active');
      await txn.execute('PRAGMA user_version = 5');
    });
    await close();
    store = await DiaryStore.open(directoryPath: directory.path);
    final migrated = await store.mealPlan(day);
    expect(migrated.active, isTrue);
    expect(migrated.mealNames, contains('Late lunch'));
    expect(migrated.items.single.entryId, original.id);
    expect(migrated.diary.single.grams, 125);
    expect(await store.water(day), 0);
  });
  test('applying a plan retains empty and populated destination meals in order', () async {
    const from = '2026-12-01', to = '2026-12-02';
    final food = (await store.reviewedCatalog({})).first;
    await store.createPlan(from, 'Menu');
    await store.addMeal(from, 'Supper');
    await store.addMeal(from, 'brunch');
    await store.savePlanItem(from, 'brunch', food, 50);
    await store.checkItem((await store.mealPlan(from)).items.single.id, true);
    await store.savePlanItem(from, 'Supper', food, 100);
    await store.addMeal(to, 'Tea');
    await store.addMeal(to, 'Brunch');
    await store.log(food, to, 'Brunch', 80);
    await store.copyPlan(from:from, to:to, activate: true);
    await close();
    store = await DiaryStore.open(directoryPath: directory.path);
    final plan = await store.mealPlan(to);
    expect(plan.mealNames, [...meals, 'Tea', 'Brunch', 'Supper']);
    expect(plan.diary.single.grams, 80);
    expect(plan.items.map((i)=>i.meal), ['Brunch','Supper']);
    expect(plan.items.every((i)=>i.entryId==null), isTrue);
    expect((await store.mealPlan(from)).items.first.entryId, isNotNull);
    await store.checkItem(plan.items.last.id, true);
    final entry = (await store.mealPlan(to)).items.last.entryId!;
    await store.edit(entry, 'Supper', 150);
    final edited = await store.mealPlan(to);
    expect(edited.items.last.entryId, entry);
    expect(edited.items.last.grams, 150);
    expect(edited.diary.where((e) => e.id == entry).single.grams, 150);
  });
  test('copying a logged meal uses the destination spelling and keeps both snapshots', () async {
    const first = '2026-12-01', next = '2026-12-02';
    const food = Food('custom:oats', 'Oats', 'Custom food', Macros(380,16,67,7));
    await store.addMeal(first, 'brunch');
    await store.addMeal(next, 'Brunch');
    await store.log(food, first, 'brunch', 125);
    await store.log(food, next, 'Brunch', 80);
    await store.copyMeal(first, next, 'brunch');
    await close();
    store = await DiaryStore.open(directoryPath: directory.path);
    final plan = await store.mealPlan(next);
    expect(plan.mealNames.where((name) => mealKey(name) == 'brunch'), ['Brunch']);
    expect(plan.diary.map((entry) => (entry.meal, entry.grams, entry.macros.kcal)),
      [('Brunch',80.0,304.0), ('Brunch',125.0,475.0)]);
  });
  test('personal foods survive without logs and enforce each confirmed restriction', () async {
    final food = await store.createPersonalFood('Campus dal', const Macros(140,8,18,4), {DietFilter.vegan});
    const day = '2026-12-07';
    await store.createPlan(day, 'Lunch');
    await store.saveFilters({DietFilter.vegan});
    await store.savePlanItem(day, 'Lunch', food, 120);
    await store.checkItem((await store.mealPlan(day)).items.single.id, true);
    await store.deletePlan(day);
    await store.remove((await store.entries(day)).single.id);
    await close();
    store = await DiaryStore.open(directoryPath:directory.path);
    expect((await store.search('Campus dal')).single.code,food.code);
    expect((await store.planSearch('Campus dal',{DietFilter.vegan})).single.code,food.code);
    expect(await store.planSearch('Campus dal',{DietFilter.vegan,DietFilter.soy}),isEmpty);
    await store.createPlan(day,'Second');
    await store.saveFilters({DietFilter.soy});
    await expectLater(store.savePlanItem(day,'Lunch',food,100), throwsA(isA<PlanProblem>()));
    await store.clearDiary();
    expect(await store.search('Campus dal'),isEmpty);
  });
  test('barcode links preserve leading zeros, resolve offline, and roll back conflicts', () async {
    const macros = Macros(120,5,20,2);
    final food = await store.createPersonalFood('Labeled mix',macros,{DietFilter.vegan},barcode:'00123456');
    await expectLater(store.createPersonalFood('Duplicate',macros,{},barcode:'00123456'),throwsFormatException);
    expect(await store.search('Duplicate'),isEmpty);
    await close();
    store = await DiaryStore.open(directoryPath:directory.path);
    expect((await store.localBarcode('00123456'))!.code,food.code);
    expect((await store.planSearch('00123456',{DietFilter.vegan})).single.code,food.code);
    expect(await store.planSearch('00123456',{DietFilter.egg}),isEmpty);
    await store.setFoodBarcode(food.code,'');
    expect(await store.localBarcode('00123456'),isNull);
    expect((await store.search('Labeled mix')).single.code,food.code);
  });
  test('multi-add validates the full selection before recording any portions', () async {
    const day = '2026-12-07';
    await store.createPlan(day,'Campus');
    final dal = await store.createPersonalFood('Dal',const Macros(120,6,18,2),{DietFilter.vegan});
    final other = await store.createPersonalFood('Unclassified',const Macros(80,2,10,3),{});
    await store.saveFilters({DietFilter.vegan});
    await expectLater(store.addPlannedPortions(day,[Portion(dal,100,'Lunch'),Portion(other,50,'Lunch')]), throwsA(isA<PlanProblem>()));
    expect((await store.mealPlan(day)).items,isEmpty);
    await store.addPlannedPortions(day,[Portion(dal,125,'Lunch'),Portion(dal,80,'Dinner')]);
    final plan = await store.mealPlan(day);
    expect(plan.items.map((i)=>(i.meal,i.grams)), [('Lunch',125.0),('Dinner',80.0)]);
    expect(plan.diary,isEmpty);
  });
}
