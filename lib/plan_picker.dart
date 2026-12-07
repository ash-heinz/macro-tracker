import 'dart:async';
import 'package:flutter/material.dart';
import 'forms.dart';
import 'personal_food.dart';
import 'model.dart';
import 'plan_foods.dart';
import 'planner_store.dart';
import 'store.dart';

class PlanPicker extends StatefulWidget {
  final DiaryStore store;
  final MealPlan plan;
  final String meal;
  final int? replacing;
  final bool smart;
  const PlanPicker(this.store,this.plan,this.meal,{required this.smart,this.replacing,super.key});
  @override
  State<PlanPicker> createState() => _PlanPickerState();
}

class _PlanPickerState extends State<PlanPicker> {
  late Future<List<Suggestion>> results = load('');
  Timer? debounce;
  String query = '';
  bool waiting = false;

  Future<List<Suggestion>> load(String text) async {
    final filters = widget.plan.filters;
    if (widget.smart) {
      final others = widget.plan.projectedPortions(widget.meal, replacing: widget.replacing);
      final current = others.fold(const Macros.zero(), (sum,i) => sum+i.$2);
      return suggestFoods(await widget.store.reviewedCatalog(filters), widget.meal, filters,
        others.map((i) => i.$1.code).toSet(),current,widget.plan.targets,layout:widget.plan.mealNames);
    }
    final foods = await widget.store.planSearch(text,filters);
    return [for (final f in foods) Suggestion(f,planFoodByCode[f.code]?.grams ?? 100,0)];
  }

  void refreshResults(String text) {
    final next = load(text);
    setState(() { results = next; waiting = false; });
  }

  @override
  void dispose() { debounce?.cancel(); super.dispose(); }

  Future<void> pick(Suggestion item) async {
    final portion = await Navigator.push<Portion>(context,MaterialPageRoute(builder: (_) =>
      PortionPage(item.food,widget.meal,grams:item.grams,mealNames:widget.plan.mealNames,
        editBarcode:item.food.code.startsWith('custom:') ? (ctx)=>editFoodBarcode(ctx,widget.store,item.food) : null,actionLabel:widget.replacing==null?'Add to plan':'Use replacement')));
    if (mounted && portion != null) Navigator.pop(context,portion);
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title:Text(widget.smart?'Smart add':'Choose plan food')),
    body:SafeArea(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if (widget.smart) Text(widget.plan.targets == null
          ? 'Choose a starter portion for ${widget.meal}. Set targets to rank foods by calories and macros.'
          : 'Portions ranked against the calories and macros still available for ${widget.meal}.')
        else TextField(decoration:const InputDecoration(labelText:'Search plan foods',prefixIcon:Icon(Icons.search)),
          maxLength:100,onChanged:(v) {
            setState(() { query = v; waiting = true; });
            debounce?.cancel();
            debounce = Timer(const Duration(milliseconds:180),() { if (mounted) refreshResults(v); });
          }),
        if (!widget.smart) TextButton.icon(icon:const Icon(Icons.library_add_outlined), label:const Text('Add to my foods'),
          onPressed:() async {
            final food = await createPersonalFood(context, widget.store);
            if (!mounted || food == null) return;
            final allowed = await widget.store.planAllows(food.code, widget.plan.filters);
            if (!mounted) return;
            refreshResults(query);
            if (allowed) {
              await pick(Suggestion(food,100,0));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Food saved. Its confirmed restrictions do not match this plan.')));
            }
          }),
        if (widget.plan.filters.isNotEmpty) Text('Filters · ${widget.plan.filters.map((f)=>f.label).join(', ')}'),
      ])),
      Expanded(child: FutureBuilder<List<Suggestion>>(future:results,builder:(context,snapshot){
        if (waiting || snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
        if (snapshot.hasError) return Center(child:TextButton(onPressed:()=>refreshResults(query),child:const Text('Could not read foods. Retry')));
        final rows=snapshot.requireData;
        if(rows.isEmpty) return Padding(padding:const EdgeInsets.all(20),child:Text(widget.smart
          ? 'No more suggestions fit this meal budget and your filters. You can still choose a food manually.'
          : 'No matching foods. Try another name. With filters on, only foods with classified ingredients appear.'));
        return ListView.builder(itemCount:rows.length,itemBuilder:(context,index){
          final item=rows[index];
          return ListTile(title:Text(planFoodByCode[item.food.code]?.label ?? item.food.name),
            subtitle:Text('${quantity(item.grams)} g · ${quantity(item.food.macros.kcal*item.grams/100)} kcal · ${item.food.source}'),
            trailing:const Icon(Icons.chevron_right),onTap:()=>pick(item));
        });
      })),
    ])));
}
