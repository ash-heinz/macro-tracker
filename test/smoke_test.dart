import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/dashboard.dart';
import 'package:macro_tracker/forms.dart';
import 'package:macro_tracker/model.dart';
import 'package:macro_tracker/progress.dart';
import 'package:macro_tracker/barcode.dart';

void main() {
  const food = Food('1','Lentils','USDA SR28',Macros(116,9,20,0.4));
  test('portions and mixed meal totals scale linearly', () {
    final sum = total([const Entry(1,'Lunch',food,50), const Entry(2,'Lunch',food,150)]);
    expect(sum.kcal,232); expect(sum.protein,18);
  });
  test('rejects incomplete labels and preserves missing optional nutrients', () {
    expect(() => parseProduct('1', {'product_name':'X','nutriments':{}}), throwsA(isA<LookupException>()));
    final f = parseProduct('1',{'product_name':'Test','nutrition_data_per':'100g','product_quantity_unit':'g','nutriments':{'energy-kj_100g':418.4,'proteins_100g':5,'carbohydrates_100g':10,'fat_100g':3}});
    expect(f.macros.kcal,closeTo(100,0.001)); expect(f.sodium,isNull);
    final servingProduct = {'product_name':'Food','nutrition_data_per':'serving','product_quantity_unit':'g',
      'nutriments':{'energy-kcal_100g':100,'proteins_100g':3,'carbohydrates_100g':16,'fat_100g':2}};
    for (final unit in ['ml',null]) {
      expect(() => parseProduct('1',{...servingProduct,'serving_quantity_unit':unit}),throwsA(isA<LookupException>()));
    }
    expect(parseProduct('1',{...servingProduct,'serving_quantity_unit':'g'}).macros.kcal,100);
    expect(number('Infinity'),isNull);
    for (final unit in [null,'ml']) {
      expect(() => parseProduct('1', {'product_name':'Drink', 'nutrition_data_per':'100g', 'product_quantity_unit':unit,
        'nutriments':{'energy-kcal_100g':100,'proteins_100g':0,'carbohydrates_100g':25,'fat_100g':0}}),throwsA(isA<LookupException>()));
    }
    expect(editableQuantity(0.01),'0.01');
    expect(editableQuantity(28.35),'28.35');
  });
  testWidgets('editing a portion updates nutrition immediately', (t) async {
    await t.pumpWidget(const MaterialApp(home:PortionPage(food,'Lunch')));
    await t.enterText(find.byType(TextField),'50');
    await t.pump(); expect(find.text('58 kcal'),findsOneWidget);
    await t.enterText(find.byType(TextField),'-1');
    await t.pump(); expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
  });
  testWidgets('shows energy remaining and the staged feature list', (t) async {
    await t.pumpWidget(MaterialApp(home:Scaffold(body:DailySummary(food.macros,const Macros(2000,100,250,70),() {}))));
    expect(find.text('1884 kcal remaining'),findsOneWidget);
    await t.pumpWidget(const MaterialApp(home:Scaffold(body:PlansPage())));
    await t.tap(find.text('Adaptive coaching')); await t.pumpAndSettle();
    expect(find.textContaining('Estimate expenditure'),findsOneWidget);
  });
  testWidgets('range changes count logged days and the chart shows gaps', (t) async {
    final end = DateTime(2026,12,20);
    final history = [for(final i in [0,15,80])
      {'day':dayKey(offsetDay(end,-i)), ...Macros(100+i.toDouble(),2,3,4).fields}];
    await t.pumpWidget(MaterialApp(home:Scaffold(body:ProgressView(end,history,[],(){},(_){},streak:1))));
    expect(find.text('1 of 7 days logged'),findsOneWidget);
    expect(find.text('1-day streak'),findsOneWidget);
    await t.tap(find.text('30 days'));
    await t.pumpAndSettle();
    expect(find.text('2 of 30 days logged'),findsOneWidget);
    expect(find.text('107.5'),findsOneWidget);
    await t.tap(find.text('90 days'));
    await t.pumpAndSettle();
    expect(find.text('3 of 90 days logged'),findsOneWidget);
    await t.ensureVisible(find.byTooltip('Earlier chart day'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Earlier chart day'));
    await t.pumpAndSettle();
    expect(find.text('No log'),findsOneWidget);
  });

  testWidgets('long custom meal on a narrow screen at large text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const name = 'Late afternoon meal after a long training session';
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
      home: const PortionPage(food, name, mealNames: [name])));
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text(name), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
