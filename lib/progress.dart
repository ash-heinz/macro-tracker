import 'package:flutter/material.dart';
import 'model.dart';

class ProgressView extends StatelessWidget {
  final DateTime day;
  final List<Map<String,Object?>> days, weights;
  final VoidCallback weigh;
  final ValueChanged<String> remove;
  const ProgressView(this.day, this.days, this.weights, this.weigh, this.remove, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final byDay = {for (final row in days) row['day'] as String: Macros.from(row)};
    final sum = byDay.values.fold(const Macros.zero(), (a,b) => a+b);
    final mean = sum.scale(days.isEmpty ? 0 : 1/days.length);
    final start = dayKey(offsetDay(day,-6));
    final recent = weights.where((r) => (r['day'] as String).compareTo(start) >= 0).toList();
    final average = recent.isEmpty ? null : recent.fold(0.0, (s,r) => s + number(r['kg'])!) / recent.length;
    final max = byDay.values.fold(1.0, (a,b) => a > b.kcal ? a : b.kcal);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Weekly intake',style: theme.textTheme.headlineMedium),
      Text('${days.length} of 7 days logged · ending ${MaterialLocalizations.of(context).formatMediumDate(day)}'),
      const SizedBox(height: 12),
      Card.outlined(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(days.isEmpty ? 'No intake logged' : '${quantity(mean.kcal)} kcal / logged day',style: theme.textTheme.titleLarge),
        if (days.isNotEmpty) Text('Average protein ${quantity(mean.protein)} g · carbs ${quantity(mean.carbs)} g · fat ${quantity(mean.fat)} g'),
        const SizedBox(height: 16),
        for (var i=-6;i<=0;i++) Builder(builder: (context) {
          final date = offsetDay(day,i);
          final m = byDay[dayKey(date)];
          return Semantics(label: '${MaterialLocalizations.of(context).formatFullDate(date)}, ${m == null ? 'no log' : '${quantity(m.kcal)} kilocalories'}', excludeSemantics: true,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
            Text(MaterialLocalizations.of(context).formatShortMonthDay(date)), const SizedBox(width: 8),
            Expanded(child: LinearProgressIndicator(value: (m?.kcal ?? 0) / max, minHeight: 6,borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 8), Text(m == null ? 'No log' : '${quantity(m.kcal)} kcal'),
          ])));
        }),
      ]))),
      const SizedBox(height: 20),
      Text('Weight history', style: theme.textTheme.headlineMedium),
      if (average != null) Text('7-day mean · ${quantity(average)} kg from ${recent.length} weigh-ins'),
      Align(alignment: Alignment.centerLeft, child: FilledButton.tonalIcon(onPressed: weigh, icon: const Icon(Icons.add), label: const Text('Log weight'))),
      if (weights.isEmpty) const Text('Add a weigh-in to see your trend.'),
      for (final r in weights) ListTile(contentPadding: EdgeInsets.zero, title: Text('${quantity(number(r['kg'])!)} kg'),
        subtitle: Text(r['day'] as String), trailing: IconButton(tooltip: 'Remove weigh-in on ${r['day']}', icon: const Icon(Icons.close), onPressed: () => remove(r['day'] as String))),
    ]);
  }
}

class PlansPage extends StatelessWidget {
  const PlansPage({super.key});
  static const groups = {
    'Adaptive coaching': 'Estimate expenditure from complete intake and weight history. Validate loss, maintenance and gain programs, weekly check-ins, collaborative plans, and day-specific macro targets.',
    'Faster food logging': 'Add nutrition-label recognition, voice and photo logging, barcode association, multi-add, plate editing, quick-add macros and hourly meal timelines.',
    'Foods and recipes': 'Add verified regional and restaurant catalogs, branded name search, volume conversions with measured densities, ingredient editing, recipe sharing and recipe import from links.',
    'Nutrients and habits': 'Expand vitamin and mineral coverage, nutrient targets, hydration, fasting, cycle tracking, habit streaks and reminders.',
    'Body and insights': 'Add body measurements, progress photos, longer-range interactive charts, goal projections and configurable dashboard widgets.',
    'Connected devices': 'Integrate Apple Health and Health Connect for weights, steps and supported measurements. Add watch logging and home-screen widgets.',
    'Backup and portability': 'Add user-controlled encrypted backup, cross-device sync, and import and export with explicit consent.',
  };
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Future plans', style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 4), const Text('Planned additions to Macro Tracker.'),
    const SizedBox(height: 16),
    for (final item in groups.entries) Card.outlined(child: ExpansionTile(title: Text(item.key), childrenPadding: const EdgeInsets.fromLTRB(16,0,16,16),
      expandedAlignment: Alignment.centerLeft, children: [Text(item.value)])),
    const SizedBox(height: 16), const Text('Food sources',style: TextStyle(fontWeight: FontWeight.w600)),
    const Text('USDA Standard Reference 28 · 8,790 offline foods. Packaged product lookups use Open Food Facts (ODbL), world.openfoodfacts.org.'),
  ]);
}
