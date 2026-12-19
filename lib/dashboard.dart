import 'package:flutter/material.dart';
import 'model.dart';

class DailySummary extends StatelessWidget {
  final Macros eaten;
  final Macros? goal;
  final VoidCallback edit;
  final bool dateTarget;
  const DailySummary(this.eaten, this.goal, this.edit, {this.dateTarget = false, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final g = goal;
    final remaining = (g?.kcal ?? 0) - eaten.kcal;
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
      color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
      child: DefaultTextStyle.merge(style: TextStyle(color: theme.colorScheme.onPrimaryContainer), child:
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Expanded(child: Text('Daily intake')), IconButton(tooltip: 'Edit daily targets', onPressed: edit, icon: const Icon(Icons.tune))]),
          Text('${quantity(eaten.kcal)} kcal', style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700, color: theme.colorScheme.onPrimaryContainer)),
          if (g != null) Text('${dateTarget ? 'Target for this date' : 'Daily default'} · ${quantity(g.kcal)} kcal'),
          if (g != null) Text(remaining >= 0 ? '${quantity(remaining)} kcal remaining' : '${quantity(-remaining)} kcal above target')
          else TextButton(onPressed: edit, child: const Text('Set daily targets')),
          const SizedBox(height: 16),
          for (final (label, value, target) in [('Protein',eaten.protein,g?.protein), ('Carbs',eaten.carbs,g?.carbs), ('Fat',eaten.fat,g?.fat)]) ...[
            Wrap(spacing: 12, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(target == null ? '${quantity(value)} g' : '${quantity(value)} / ${quantity(target)} g')]),
            if (target != null && target > 0) Padding(padding: const EdgeInsets.only(top: 4), child:
              LinearProgressIndicator(value: (value / target).clamp(0.0, 1.0), minHeight: 4, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 7),
          ],
        ])));
  }
}

class MealSection extends StatelessWidget {
  final String meal;
  final List<Entry> entries;
  final VoidCallback add, copy, recipe;
  final Set<int> linked;
  final List<Widget> planned;
  final ValueChanged<Entry> edit, remove;
  const MealSection(this.meal, this.entries, {required this.add, required this.copy, required this.recipe,
    required this.edit, required this.remove, this.linked = const {}, this.planned = const [], super.key});
  @override
  Widget build(BuildContext context) => Card.outlined(margin: const EdgeInsets.only(bottom: 12), child: Column(children: [
    ListTile(title: Text(meal, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(entries.isEmpty ? 'No entries' : '${quantity(total(entries).kcal)} kcal'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Add to $meal', onPressed: add, icon: const Icon(Icons.add)),
        if (entries.isNotEmpty) PopupMenuButton<String>(tooltip: 'Meal actions', onSelected: (a) => a == 'copy' ? copy() : recipe(), itemBuilder: (_) =>
          const [PopupMenuItem(value: 'copy', child: Text('Copy meal to date')), PopupMenuItem(value: 'recipe', child: Text('Save as recipe'))]),
      ])),
    ...planned,
    for (final entry in entries.where((e) => !linked.contains(e.id))) ListTile(onTap: () => edit(entry), title: Text(entry.food.name),
      subtitle: Text(entry.food.isQuick
        ? '${quantity(entry.macros.kcal)} kcal · P ${quantity(entry.macros.protein)} g · C ${quantity(entry.macros.carbs)} g · F ${quantity(entry.macros.fat)} g'
        : '${quantity(entry.grams)} g · ${quantity(entry.macros.kcal)} kcal'), trailing: IconButton(
        tooltip: 'Remove ${entry.food.name}', onPressed: () => remove(entry), icon: const Icon(Icons.close, size: 18))),
  ]));
}
