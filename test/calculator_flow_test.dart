import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/calculator.dart';
import 'package:macro_tracker/model.dart';
import 'package:macro_tracker/store.dart';

class TargetRecorder extends Fake implements DiaryStore {
  Macros? saved;
  String? savedDay;
  @override
  Future<void> setTargets(Macros m, {String? day}) async {
    saved=m;
    savedDay=day;
  }
}

void main() {
  testWidgets('a calculated preview becomes a date target only after applying it', (t) async {
    final store=TargetRecorder();
    await t.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(
      onPressed:()=>Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>CalorieCalculator(store,'2026-12-07'))),
      child:const Text('Open calculator'))))));
    await t.tap(find.text('Open calculator'));
    await t.pumpAndSettle();
    for(final input in [('Age (years)','30'),('Height (cm)','180'),('Weight (kg)','80')]) {
      final field=find.widgetWithText(TextFormField,input.$1);
      await t.ensureVisible(field);
      await t.enterText(field,input.$2);
    }
    final sex=find.byType(DropdownButtonFormField<Equation>);
    await t.ensureVisible(sex);
    await t.tap(sex);
    await t.pumpAndSettle();
    await t.tap(find.text('Male').last);
    await t.pumpAndSettle();
    final calculate=find.text('Calculate');
    await t.ensureVisible(calculate);
    await t.tap(calculate);
    await t.pumpAndSettle();
    expect(store.saved,isNull);
    final onlyDay=find.byType(SwitchListTile);
    await t.drag(find.byType(ListView),const Offset(0,-650));
    await t.pumpAndSettle();
    await t.tap(onlyDay.hitTestable());
    await t.pumpAndSettle();
    final apply=find.text('Use as targets');
    await t.ensureVisible(apply);
    await t.tap(apply);
    await t.pumpAndSettle();
    expect(store.savedDay,'2026-12-07');
    expect(store.saved!.kcal,2492);
    expect(store.saved!.protein,125);
    expect(find.text('Open calculator'),findsOneWidget);
  });
}
