import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:macro_tracker/main.dart' as app;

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
  });
}
