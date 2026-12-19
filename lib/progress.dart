import 'package:flutter/material.dart';
import 'model.dart';
import 'tracker_ui.dart';

class ProgressView extends StatefulWidget {
  final DateTime day;
  final List<Map<String,Object?>> days, weights;
  final VoidCallback weigh;
  final ValueChanged<String> remove;
  final int streak;
  const ProgressView(this.day, this.days, this.weights, this.weigh, this.remove, {this.streak=0,super.key});

  @override
  State<ProgressView> createState() => _ProgressViewState();
}

String _macros(Macros m) => '${quantity(m.protein)} g protein · ${quantity(m.carbs)} g carbs · ${quantity(m.fat)} g fat';

class _ProgressViewState extends State<ProgressView> {
  int range = 7;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = widget.day;
    final start = dayKey(offsetDay(day,1-range));
    final byDay = {for (final row in widget.days)
      if ((row['day'] as String).compareTo(start)>=0) row['day'] as String: Macros.from(row)};
    final sum = byDay.values.fold(const Macros.zero(), (a,b) => a+b);
    final mean = sum.scale(byDay.isEmpty ? 0 : 1/byDay.length);
    final weekStart = dayKey(offsetDay(day,-6));
    final recent = widget.weights.where((r) => (r['day'] as String).compareTo(weekStart)>=0).toList();
    final average = recent.isEmpty ? null : recent.fold(0.0, (s,r) => s + number(r['kg'])!) / recent.length;
    return ListView(padding:const EdgeInsets.fromLTRB(16,4,16,24),children:[
      SummaryPanel(children:[
        Text(range==7 ? 'Weekly intake' : '$range-day intake',style:const TextStyle(fontWeight:FontWeight.w600,fontSize:16)),
        const SizedBox(height:6),
        if (byDay.isEmpty) const Text('No intake logged',style:TextStyle(color:Colors.white,fontSize:22))
        else ...[
          Wrap(crossAxisAlignment:WrapCrossAlignment.end,spacing:10,children:[
            Text('${quantity(mean.kcal)}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:34,color:Colors.white)),
            const Padding(padding:EdgeInsets.only(bottom:6),child:Text('kcal / logged day')),
          ]),
          Text(_macros(mean)),
        ],
        const SizedBox(height:14),
        Wrap(alignment:WrapAlignment.spaceBetween,spacing:8,children:[
          Text('${byDay.length} of $range days logged',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),
          Text('${widget.streak}-day streak',style:const TextStyle(color:lime,fontWeight:FontWeight.w600)),
        ]),
      ]),
      const SizedBox(height:14),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('Calorie history',style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
        const SizedBox(height:12),
        LayoutBuilder(builder:(context,box) {
          final options = <Widget>[
            for (final n in [7,30,90]) Semantics(selected:n==range,child:FilledButton(
              style:n==range ? null : FilledButton.styleFrom(
                backgroundColor:theme.scaffoldBackgroundColor,foregroundColor:theme.colorScheme.onSurfaceVariant),
              onPressed:()=>setState(()=>range=n),child:Text('$n days'))),
          ];
          return box.maxWidth<MediaQuery.textScalerOf(context).scale(258)
            ? Wrap(spacing:6,runSpacing:6,children:options)
            : Row(spacing:6,children:[for(final option in options) Expanded(child:option)]);
        }),
        const SizedBox(height:18),
        _IntakeChart(day,range,byDay,key:ValueKey((day,range))),
      ]))),
      SectionHeading('Weight history',TextButton(onPressed:widget.weigh,child:const Text('Log weight'))),
      Card(child:Column(children:[
        if (average!=null) ListTile(title:const Text('7-day mean'),subtitle:Text('${recent.length} weigh-ins'),
          trailing:Text('${quantity(average)} kg',style:theme.textTheme.titleLarge)),
        if (widget.weights.isEmpty) const Padding(padding:EdgeInsets.all(16),child:Text('Add a weigh-in to see your trend.')),
        for (final r in widget.weights) ListTile(title:Text('${quantity(number(r['kg'])!)} kg'),
          subtitle:Text(r['day'] as String),trailing:IconButton(tooltip:'Remove weigh-in on ${r['day']}',
            icon:const Icon(Icons.close),onPressed:()=>widget.remove(r['day'] as String))),
      ])),
    ]);
  }
}

class _IntakeChart extends StatefulWidget {
  final DateTime end;
  final int range;
  final Map<String,Macros> data;
  const _IntakeChart(this.end,this.range,this.data,{super.key});
  @override
  State<_IntakeChart> createState() => _IntakeChartState();
}

class _IntakeChartState extends State<_IntakeChart> {
  late int selected = widget.range-1;
  late final dates = List.generate(widget.range,(i)=>offsetDay(widget.end,i+1-widget.range));

  void select(int index) {
    if (index!=selected && index>=0 && index<dates.length) setState(()=>selected=index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = MaterialLocalizations.of(context);
    final current = widget.data[dayKey(dates[selected])];
    final peak = widget.data.values.fold(1.0,(a,b)=>a>b.kcal ? a : b.kcal);
    final short = dates.length==7;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      LayoutBuilder(builder:(context,box) {
        void point(double x) => select((x/box.maxWidth*dates.length).floor().clamp(0,dates.length-1).toInt());
        return GestureDetector(behavior:HitTestBehavior.opaque,excludeFromSemantics:true,
          onTapDown:(d)=>point(d.localPosition.dx),onHorizontalDragUpdate:(d)=>point(d.localPosition.dx),
          child:RepaintBoundary(child:Row(textDirection:TextDirection.ltr,children:[
            for(final (i,date) in dates.indexed) Expanded(child:Padding(
              padding:EdgeInsets.symmetric(horizontal:short ? 4 : dates.length==30 ? 1.3 : .35),
              child:Builder(builder:(context) {
                final value = widget.data[dayKey(date)];
                final active = selected==i;
                return Container(height:108,alignment:Alignment.bottomCenter,
                  decoration:BoxDecoration(color:active && value==null ? theme.colorScheme.secondaryContainer : theme.scaffoldBackgroundColor,
                    borderRadius:BorderRadius.circular(short ? 8 : 2)),
                  child:FractionallySizedBox(widthFactor:1,heightFactor:value==null ? (active ? .04 : 0) : (value.kcal/peak).clamp(.04,1.0),
                    child:DecoratedBox(decoration:BoxDecoration(
                      color:active ? theme.colorScheme.primary : theme.brightness==Brightness.light ? const Color(0xff9fc9bd) : const Color(0xff608f85),
                      borderRadius:BorderRadius.circular(short ? 8 : 2)))));
              }))),
          ])));
      }),
      const SizedBox(height:6),
      ExcludeSemantics(child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        if (short) for(final date in dates) Expanded(child:Center(child:Text(labels.narrowWeekdays[date.weekday%7])))
        else ...[Text(labels.formatShortMonthDay(dates.first)),Text(labels.formatShortMonthDay(dates.last))],
      ])),
      const SizedBox(height:8),
      Row(children:[
        IconButton(tooltip:'Earlier chart day',onPressed:selected==0 ? null : ()=>select(selected-1),icon:const Icon(Icons.chevron_left)),
        Expanded(child:Semantics(liveRegion:true,child:Column(children:[
          Text(labels.formatMediumDate(dates[selected]),textAlign:TextAlign.center),
          Text(current==null ? 'No log' : '${quantity(current.kcal)} kcal',style:theme.textTheme.titleMedium),
        ]))),
        IconButton(tooltip:'Later chart day',onPressed:selected==dates.length-1 ? null : ()=>select(selected+1),icon:const Icon(Icons.chevron_right)),
      ]),
      if (current!=null) Text(_macros(current),textAlign:TextAlign.center),
    ]);
  }
}

class PlansPage extends StatelessWidget {
  const PlansPage({super.key});
  static const groups = {
    'Adaptive coaching': 'Estimate expenditure from complete intake and weight history. Add adaptive weekly check-ins and collaborative programs using observed intake and weight trends.',
    'Faster food logging': 'Add nutrition-label recognition, voice and photo logging, plate editing and hourly meal timelines.',
    'Foods and recipes': 'Add verified regional and restaurant catalogs, branded name search, volume conversions with measured densities, ingredient editing, recipe sharing and recipe import from links.',
    'Nutrients and habits': 'Expand vitamin and mineral coverage, nutrient targets, fasting, cycle tracking, water and activity streaks and reminders.',
    'Body and insights': 'Add body measurements, progress photos, goal projections and configurable dashboard widgets.',
    'Connected devices': 'Integrate Apple Health and Health Connect for weights, steps and supported measurements. Add watch logging and home-screen widgets.',
    'Backup and portability': 'Add user-controlled encrypted backup, cross-device sync, and import and export with explicit consent.',
  };
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const SizedBox(height: 4), const Text('Planned additions to Macro Tracker.'),
    const SizedBox(height: 16),
    for (final item in groups.entries) Card(child: ExpansionTile(title: Text(item.key), childrenPadding: const EdgeInsets.fromLTRB(16,0,16,16),
      expandedAlignment: Alignment.centerLeft, children: [Text(item.value)])),
    const SizedBox(height: 16), const Text('Food sources',style: TextStyle(fontWeight: FontWeight.w600)),
    const Text('USDA Standard Reference 28 · 8,790 offline foods. Packaged product lookups use Open Food Facts (ODbL), world.openfoodfacts.org.'),
  ]);
}
