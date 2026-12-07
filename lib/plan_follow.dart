import 'package:flutter/material.dart';
import 'forms.dart';
import 'model.dart';
import 'plan_foods.dart';
import 'plan_picker.dart';
import 'planner_store.dart';
import 'store.dart';

Future<Portion?> choosePlanFood(BuildContext context, DiaryStore store, MealPlan data, String meal,
    {bool smart = false, PlanItem? replacing}) =>
  Navigator.push<Portion>(context, MaterialPageRoute(builder: (_) =>
    PlanPicker(store, data, meal, smart: smart, replacing: replacing?.id)));

Future<String?> chooseSavedPlan(BuildContext context, DiaryStore store, {String? copyTo}) {
  final options = store.savedPlans();
  return Navigator.push<String>(context, MaterialPageRoute(builder: (ctx) => Scaffold(
    appBar: AppBar(title: Text(copyTo == null ? 'Open a dated plan' : 'Copy a plan to $copyTo')), body: SafeArea(child: FutureBuilder(
      future: options, builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Could not load saved plans.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final rows = snapshot.requireData;
        if (rows.isEmpty) return const Center(child: Text('Create a plan in Planner to use it here.'));
        return ListView.builder(itemCount: rows.length, itemBuilder: (context, index) {
          final row = rows[index];
          return ListTile(title: Text(row['title'] as String), subtitle: Text("${row['day']} · ${row['count']} portions"),
            trailing: Icon(copyTo == null ? Icons.chevron_right : Icons.copy_outlined), onTap: () => Navigator.pop(ctx, row['day'] as String));
        });
      })))));
}

class DiaryPlanRow extends StatelessWidget {
  final PlanItem item;
  final bool allowed;
  final ValueChanged<bool> check;
  final VoidCallback replace;
  final VoidCallback? edit;
  const DiaryPlanRow(this.item, {required this.allowed, required this.check, required this.replace, this.edit, super.key});

  @override
  Widget build(BuildContext context) {
    final name = planFoodByCode[item.food.code]?.label ?? item.food.name;
    final logged = item.entryId != null;
    return ListTile(onTap: edit,
      leading: Checkbox(semanticLabel: logged ? 'Uncheck $name and remove its diary entry' : 'Log $name', value: logged,
        onChanged: allowed || logged ? (value) => check(value!) : null),
      title: Text(name), subtitle: Text('${quantity(item.grams)} g · ${quantity(item.macros.kcal)} kcal · ${logged ? 'Logged · Tap to edit portion' : 'Planned'}${allowed ? '' : ' · Outside current filters'}'),
      trailing: IconButton(tooltip: 'Replace $name', icon: const Icon(Icons.swap_horiz), onPressed: replace));
  }
}
