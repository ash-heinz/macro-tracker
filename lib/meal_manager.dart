import 'package:flutter/material.dart';
import 'forms.dart';
import 'meal_layout.dart';
import 'store.dart';

Future<void> manageMeals(BuildContext context, DiaryStore store, String day, List<String> names) async {
  final selection = await showDialog<(bool, String)>(context: context, builder: (ctx) =>
    SimpleDialog(title: const Text('Manage meals'), children: [
      for (final name in names) ListTile(title: Text(name), trailing: names.length == 1 ? null :
        IconButton(tooltip: 'Remove $name', icon: const Icon(Icons.remove_circle_outline),
          onPressed: () => Navigator.pop(ctx, (false, name)))),
      SimpleDialogOption(onPressed: () => Navigator.pop(ctx, (true, '')), child: const Text('Add meal')),
      SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
    ]));
  if (selection == null || !context.mounted) return;
  if (selection.$1) {
    final result = await askFields(context, 'Add meal', [const InputSpec('Meal name')]);
    if (result != null) await store.addMeal(day, result.single);
  } else {
    final removed = selection.$2;
    final destination = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(
      title: Text('Remove $removed?'), children: [
        const Padding(padding: EdgeInsets.symmetric(horizontal: 24), child: Text('Choose where to move any logged and planned portions.')),
        for (final name in names.where((n) => n != removed))
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, name), child: Text('Move to $name')),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
      ]));
    if (destination != null) await store.removeMeal(day, removed, destination);
  }
}
