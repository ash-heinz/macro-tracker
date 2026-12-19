import 'package:flutter/material.dart';
import 'model.dart';
import 'tracker_ui.dart';

class DailySummary extends StatelessWidget {
  final Macros eaten;
  final Macros? goal;
  final VoidCallback edit;
  final bool dateTarget;
  const DailySummary(this.eaten, this.goal, this.edit, {this.dateTarget = false, super.key});

  @override
  Widget build(BuildContext context) {
    final g = goal;
    final remaining = (g?.kcal ?? 0) - eaten.kcal;
    final ratio = g != null && g.kcal>0 ? eaten.kcal/g.kcal : null;
    final energy = Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${quantity(eaten.kcal)} kcal',
        style:const TextStyle(fontSize:32,fontWeight:FontWeight.w700,color:Colors.white)),
      if (g!=null) ...[
        Text('${dateTarget ? 'Target for this date' : 'Daily default'} · ${quantity(g.kcal)} kcal'),
        Text(remaining>=0 ? '${quantity(remaining)} kcal remaining' : '${quantity(-remaining)} kcal above target',
          style:const TextStyle(color:lime,fontWeight:FontWeight.w600)),
      ] else const Text('Set targets to see your remaining calories.'),
    ]);
    return SummaryPanel(children:[
      Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,children:[
        const Text('Daily intake',style:TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
        Tooltip(message:'Edit daily targets',child:TextButton(onPressed:edit,style:TextButton.styleFrom(foregroundColor:lime),
          child:Text(g==null?'Set daily targets':'Edit targets'))),
      ]),
      LayoutBuilder(builder:(context,box) {
        if (ratio==null || box.maxWidth<MediaQuery.textScalerOf(context).scale(284)) return energy;
        return Row(children:[Expanded(child:energy),const SizedBox(width:8),
          SizedBox.square(dimension:76,child:Stack(alignment:Alignment.center,children:[
            Positioned.fill(child:ExcludeSemantics(child:CircularProgressIndicator(
              value:ratio.clamp(0.0,1.0),color:lime,strokeWidth:6,backgroundColor:track))),
            Text('${(ratio*100).round()}%',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:17)),
          ]))]);
      }),
      const SizedBox(height:18),
      MacroBars(eaten,g),
    ]);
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
  Widget build(BuildContext context) => Card(margin: const EdgeInsets.only(bottom: 12), child: Column(children: [
    ListTile(title: Text(meal, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(entries.isEmpty ? 'No entries' : '${quantity(total(entries).kcal)} kcal'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton.filledTonal(style:IconButton.styleFrom(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),tooltip: 'Add to $meal', onPressed: add, icon: const Icon(Icons.add)),
        if (entries.isNotEmpty) PopupMenuButton<String>(tooltip: 'Meal actions', onSelected: (a) => a == 'copy' ? copy() : recipe(), itemBuilder: (_) =>
          const [PopupMenuItem(value: 'copy', child: Text('Copy meal to date')), PopupMenuItem(value: 'recipe', child: Text('Save as recipe'))]),
      ])),
    if (entries.isNotEmpty || planned.isNotEmpty) const Divider(indent:16,endIndent:16,height:1),
    ...planned,
    for (final entry in entries.where((e) => !linked.contains(e.id))) ListTile(onTap: () => edit(entry), title: Text(entry.food.name),
      subtitle: Text(entry.food.isQuick
        ? '${quantity(entry.macros.kcal)} kcal · P ${quantity(entry.macros.protein)} g · C ${quantity(entry.macros.carbs)} g · F ${quantity(entry.macros.fat)} g'
        : '${quantity(entry.grams)} g · ${quantity(entry.macros.kcal)} kcal'), trailing: IconButton(
        tooltip: 'Remove ${entry.food.name}', onPressed: () => remove(entry), icon: const Icon(Icons.close, size: 18))),
  ]));
}
