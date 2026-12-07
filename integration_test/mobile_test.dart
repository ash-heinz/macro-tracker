import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:macro_tracker/main.dart' as app;

Future<void> tapVisible(WidgetTester t, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await t.scrollUntilVisible(finder,220,scrollable:find.byType(Scrollable).first);
  }
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder.hitTestable());
  await t.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('find and log an offline food on the mobile runner', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to Breakfast'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lentils');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Lentils').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to diary'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lentils'),findsWidgets);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 of 7 days logged'),findsOneWidget);
    await tapVisible(tester,find.text('Planner'));
    await tapVisible(tester,find.text('Create diet plan'));
    await tester.enterText(find.byType(TextFormField),'Campus meals');
    await tapVisible(tester,find.text('Create plan'));
    await tapVisible(tester,find.text('Dietary filters'));
    await tapVisible(tester,find.text('Vegan'));
    await tapVisible(tester,find.text('Save filters'));
    await tapVisible(tester,find.text('Smart add').first);
    expect(find.textContaining('Vegan'),findsOneWidget);
    await tapVisible(tester,find.byType(ListTile).first);
    await tapVisible(tester,find.text('Add to plan'));
    await tapVisible(tester,find.byType(Checkbox).first);
    expect(find.text('1 of 1 portions logged'),findsOneWidget);
    await tapVisible(tester,find.byWidgetPredicate((w)=>w is PopupMenuButton<String> && (w.tooltip ?? '').startsWith('Actions for ')).first);
    await tapVisible(tester,find.text('Replace food'));
    await tester.enterText(find.byType(TextField),'banana');
    await tester.pump(const Duration(milliseconds:300));
    await tester.pumpAndSettle();
    await tapVisible(tester,find.text('Banana'));
    await tapVisible(tester,find.text('Use replacement'));
    expect(find.text('1 of 1 portions logged'),findsOneWidget);
    await tapVisible(tester,find.text('Diary'));
    expect(find.textContaining('Bananas, raw'),findsWidgets);
  });
}
