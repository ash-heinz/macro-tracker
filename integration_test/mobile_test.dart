import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:macro_tracker/main.dart' as app;
import 'package:macro_tracker/plan_follow.dart';
import 'package:macro_tracker/dashboard.dart';
import 'package:macro_tracker/model.dart';

Future<void> waitFor(WidgetTester t, Finder finder) async {
  for (var attempt=0; attempt<60; attempt++) {
    if (finder.evaluate().isNotEmpty) return;
    await t.pump(const Duration(milliseconds:100));
  }
  final labels=t.widgetList<Text>(find.byType(Text)).map((w)=>w.data).whereType<String>().take(32).join(' | ');
  fail('Missing $finder. Visible text: $labels');
}

Future<void> tapVisible(WidgetTester t, Finder finder) async {
  await waitFor(t,finder);
  final first=finder.first;
  await t.ensureVisible(first);
  await t.pumpAndSettle();
  await t.tap(first.hitTestable());
  await t.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('find and log an offline food on the mobile runner', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    await tapVisible(tester,find.byTooltip('Add to Breakfast'));
    await tester.enterText(find.byType(TextField), 'lentils');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tapVisible(tester,find.byWidgetPredicate((w)=>w is ListTile && w.onTap!=null && w.title is Text && ((w.title as Text).data ?? '').contains('Lentils')));
    await tapVisible(tester,find.text('Add to diary'));
    await waitFor(tester,find.textContaining('Lentils'));
    expect(find.textContaining('Lentils'),findsWidgets);
    await tapVisible(tester,find.text('Quick add'));
    for (final (label,value) in [('Label (optional)','Canteen thali'),('Protein (g)','22'),('Carbohydrate (g)','90'),('Fat (g)','16')]) {
      final field = find.widgetWithText(TextFormField,label);
      await tester.ensureVisible(field);
      await tester.enterText(field,value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('592'),findsOneWidget);
    await tapVisible(tester,find.text('Add to diary'));
    await waitFor(tester,find.text('Canteen thali'));
    final beforeBatch = tester.widget<DailySummary>(find.byType(DailySummary)).eaten.kcal;
    await tapVisible(tester,find.text('Add several'));
    for (var i=1;i<=2;i++) {
      await tapVisible(tester,find.textContaining('Lentils'));
      await tapVisible(tester,find.text('Queue portion'));
      await waitFor(tester,find.text('Review ($i)'));
    }
    await tapVisible(tester,find.text('Log selected'));
    await waitFor(tester,find.text('Canteen thali'));
    expect(tester.widget<DailySummary>(find.byType(DailySummary)).eaten.kcal,closeTo(beforeBatch+2*(beforeBatch-592),0.01));
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await waitFor(tester,find.textContaining('1 of 7 days logged'));
    expect(find.textContaining('1 of 7 days logged'),findsOneWidget);
    expect(find.text('1-day streak'),findsOneWidget);
    await tapVisible(tester,find.text('90 days'));
    expect(find.text('1 of 90 days logged'),findsOneWidget);
    await tapVisible(tester,find.byTooltip('Earlier chart day'));
    expect(find.text('No log'),findsOneWidget);
    await tapVisible(tester,find.text('Planner'));
    await tapVisible(tester,find.text('Create diet plan'));
    await tester.enterText(find.byType(TextFormField),'Campus meals');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapVisible(tester,find.text('Create plan'));
    await waitFor(tester,find.text('Campus meals'));
    await tapVisible(tester,find.text('Dietary filters'));
    await tapVisible(tester,find.text('Vegan'));
    await tapVisible(tester,find.text('Save filters'));
    await tapVisible(tester,find.text('Smart add'));
    expect(find.textContaining('Vegan'),findsOneWidget);
    await tapVisible(tester,find.byType(ListTile));
    await tapVisible(tester,find.text('Add to plan'));
    await tapVisible(tester,find.text('Use plan in diary'));
    await waitFor(tester,find.text('0 of 1 portions logged'));
    await tapVisible(tester,find.byType(Checkbox));
    await waitFor(tester,find.text('1 of 1 portions logged'));
    final checked = find.byWidgetPredicate((w) => w is DiaryPlanRow && w.item.entryId != null);
    final before = tester.widget<DiaryPlanRow>(checked).item;
    final intake = tester.widget<DailySummary>(find.byType(DailySummary)).eaten.kcal;
    await tapVisible(tester,find.descendant(of:checked, matching:find.byType(IconButton)));
    await tester.enterText(find.byType(TextField),'banana');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds:300));
    await tester.pumpAndSettle();
    await tapVisible(tester,find.text('Banana'));
    await tapVisible(tester,find.text('Use replacement'));
    await waitFor(tester,find.text('1 of 1 portions logged'));
    await tapVisible(tester,find.descendant(of:find.byType(NavigationBar),matching:find.text('Diary')));
    await waitFor(tester,find.text('Banana'));
    final after = tester.widget<DiaryPlanRow>(checked).item;
    expect(after.entryId, before.entryId);
    expect(tester.widget<DailySummary>(find.byType(DailySummary)).eaten.kcal,
      closeTo(intake - before.macros.kcal + after.macros.kcal, 0.001));
    await tapVisible(tester, find.byTooltip('Edit daily targets'));
    await tapVisible(tester, find.text('Daily default'));
    for (final (label, value) in [('Protein (g)','100'), ('Carbohydrate (g)','200'), ('Fat (g)','60')]) {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('1740'), findsOneWidget);
    await tapVisible(tester, find.text('Save targets'));
    await waitFor(tester, find.text('Daily default · 1740 kcal'));
    await tapVisible(tester, find.text('Manage meals'));
    await tapVisible(tester, find.text('Add meal'));
    await tester.enterText(find.byType(TextFormField), 'Late lunch');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save'));
    await tapVisible(tester, find.text('Manage meals'));
    await tapVisible(tester, find.byTooltip('Remove Late lunch'));
    await tapVisible(tester, find.text('Move to Lunch'));
    await tapVisible(tester, find.text('Manage meals'));
    expect(find.byTooltip('Remove Late lunch'), findsNothing);
    await tapVisible(tester, find.text('Done'));
    expect(find.byType(SimpleDialog), findsNothing);

    final today = DateUtils.dateOnly(DateTime.now());
    final tomorrow = dayKey(offsetDay(today, 1));
    await tapVisible(tester, find.byTooltip('Next day'));
    await tapVisible(tester, find.text('Choose saved plan'));
    expect(find.text('Copy a plan to $tomorrow'), findsOneWidget);
    await tapVisible(tester, find.text('Campus meals'));
    await waitFor(tester, find.text('0 of 1 portions logged'));
    await tapVisible(tester, find.byType(Checkbox));
    await waitFor(tester, find.text('1 of 1 portions logged'));
    await tapVisible(tester, find.text('Banana'));
    await tester.enterText(find.byType(TextField), '150');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save changes'));
    await waitFor(tester, find.textContaining('150 g ·'));
    final water = find.byTooltip('Add 250 mL');
    await tester.scrollUntilVisible(water, 230, scrollable:find.byType(Scrollable).first);
    await tapVisible(tester, water);
    await tester.scrollUntilVisible(find.text('250 mL'), 230, scrollable:find.byType(Scrollable).first);
    expect(find.text('250 mL'), findsOneWidget);

    final database = tester.widget<app.DiaryHome>(find.byType(app.DiaryHome)).store;
    await tester.pumpWidget(const SizedBox.shrink());
    await database.db.close();
    await database.catalog.close();
    app.main();
    await tester.pumpAndSettle();
    await waitFor(tester, find.text('1 of 1 portions logged'));
    expect(tester.widget<DiaryPlanRow>(checked).item.grams, after.grams);
    await tapVisible(tester, find.byTooltip('Next day'));
    await waitFor(tester, find.text('1 of 1 portions logged'));
    expect(tester.widget<DiaryPlanRow>(checked).item.grams, 150);
    await tester.scrollUntilVisible(water, 230, scrollable:find.byType(Scrollable).first);
    expect(find.text('250 mL'), findsOneWidget);
    await tapVisible(tester, find.text('Planner'));
    await tapVisible(tester, find.byTooltip('Browse saved plans'));
    expect(find.text('Open a dated plan'), findsOneWidget);
    final source = find.ancestor(of: find.textContaining(dayKey(today)), matching:find.byType(ListTile));
    await tapVisible(tester, source);
    await tapVisible(tester, find.text('Open in diary'));
    await waitFor(tester, find.text('1 of 1 portions logged'));
    expect(tester.widget<DiaryPlanRow>(checked).item.entryId, before.entryId);

    await tapVisible(tester, find.text('Planner'));
    await tapVisible(tester, find.text('Add to my foods'));
    for (final (label, value) in [
      ('Food name','Campus lentil mix'), ('Energy (kcal)','140'), ('Protein (g)','8'),
      ('Carbohydrate (g)','18'), ('Fat (g)','4'), ('Barcode (optional)','00123456'),
    ]) {
      final field = find.widgetWithText(TextFormField,label);
      await tester.ensureVisible(field);
      await tester.enterText(field,value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapVisible(tester,find.text('Dietary compatibility'));
    await tapVisible(tester,find.text('Vegan'));
    await tapVisible(tester,find.text('Dietary compatibility'));
    await tapVisible(tester,find.text('Save to my foods'));

    await tapVisible(tester,find.text('Add several foods'));
    Future<void> queue(String query, String name) async {
      final search = find.byKey(const ValueKey('plan-food-search'));
      await tapVisible(tester,search);
      await tester.enterText(search,query);
      await tester.pump(const Duration(milliseconds:300));
      await waitFor(tester,find.text(name));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tapVisible(tester,find.text(name));
      await tapVisible(tester,find.text('Queue portion'));
    }
    await queue('00123456','Campus lentil mix');
    await waitFor(tester,find.text('Review (1)'));
    await queue('banana','Banana');
    await tapVisible(tester,find.text('Review (2)'));
    expect(find.byTooltip('Remove Campus lentil mix'),findsOneWidget);
    await tapVisible(tester,find.text('Done'));
    await tapVisible(tester,find.text('Add selected to plan'));
    await tapVisible(tester,find.text('Open in diary'));
    await waitFor(tester,find.text('1 of 3 portions logged'));
    await tapVisible(tester,find.byTooltip('Add to Breakfast'));
    await tapVisible(tester,find.text('Type barcode'));
    await tester.enterText(find.byType(TextFormField),'00123456');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapVisible(tester,find.text('Look up'));
    await waitFor(tester,find.text('Campus lentil mix'));
    expect(find.text('My food'),findsOneWidget);

  });
}
