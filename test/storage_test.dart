import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/model.dart';
import 'package:macro_tracker/store.dart';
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
}
