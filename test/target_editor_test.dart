import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/model.dart';
import 'package:macro_tracker/target_editor.dart';

void main() {
  testWidgets('editing macro grams updates the calorie target immediately', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TargetEditor(Macros(2000,100,200,60), 'Daily default')));
    await tester.enterText(find.byType(TextFormField).first, '120');
    await tester.pump();
    expect(find.text('1820'), findsOneWidget);
  });
}
