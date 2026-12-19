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
  final bool smart, diary;
  final String? batchDay;
  const PlanPicker(this.store,this.plan,this.meal,{required this.smart,this.replacing,this.batchDay,this.diary=false,super.key});
  @override
  State<PlanPicker> createState() => _PlanPickerState();
}

class _PlanPickerState extends State<PlanPicker> {
  late Future<List<Suggestion>> results = load('');
  Timer? debounce;
  final searchController = TextEditingController();
  String query = '';
  bool waiting = false, saving = false;
  final queued = <Portion>[];
  bool get multiple => widget.batchDay != null;

  Future<List<Suggestion>> load(String text) async {
    if (widget.diary) {
      final foods = await widget.store.search(text);
      return [for (final food in foods) Suggestion(food,100,0)];
    }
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
  void dispose() { debounce?.cancel(); searchController.dispose(); super.dispose(); }

  Future<void> createForMeal() async {
    final food = await createPersonalFood(context, widget.store);
    if (!mounted || food == null) return;
    try {
      final allowed = widget.diary || await widget.store.planAllows(food.code, widget.plan.filters);
      if (!mounted) return;
      refreshResults(query);
      if (allowed) {
        await pick(Suggestion(food,100,0));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Food saved. Its confirmed restrictions do not match this plan.')));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Food saved. Could not load it for this meal. Search again.')));
    }
  }

  Future<void> pick(Suggestion item) async {
    final portion = await Navigator.push<Portion>(context,MaterialPageRoute(builder: (_) =>
      PortionPage(item.food,widget.meal,grams:item.grams,mealNames:widget.plan.mealNames,
        editBarcode:item.food.code.startsWith('custom:') ? (ctx)=>editFoodBarcode(ctx,widget.store,item.food) : null,actionLabel:multiple?'Queue portion':widget.replacing==null?'Add to plan':'Use replacement')));
    if (!mounted || portion == null) return;
    if (multiple) {
      FocusManager.instance.primaryFocus?.unfocus();
      debounce?.cancel();
      searchController.clear();
      setState(() { queued.add(portion); query = ''; waiting = false; results = load(''); });
    } else {
      Navigator.pop(context,portion);
    }
  }

  Future<void> review() async {
    final result = await showModalBottomSheet<List<Portion>>(context:context,isScrollControlled:true,
      builder:(ctx) => _QueuedPortions(queued));
    if (mounted && result != null) setState(() { queued.clear(); queued.addAll(result); });
  }

  Future<void> commitPortions() async {
    if (saving || queued.isEmpty) return;
    setState(() => saving = true);
    try {
      if (widget.diary) {
        await widget.store.logPortions(widget.batchDay!, List.of(queued));
      } else {
        await widget.store.addPlannedPortions(widget.batchDay!, List.of(queued));
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is PlanProblem ? e.message : 'Could not add portions. Your selection is still here.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(canPop: !saving && queued.isEmpty, onPopInvokedWithResult:(didPop, _) async {
    if (didPop || saving || queued.isEmpty) return;
    final discard = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Discard selected portions?'),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Keep editing')),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Discard'))]));
    if (mounted && discard == true) Navigator.pop(context);
  }, child:Scaffold(appBar: AppBar(title:Text(multiple?'Add several foods':widget.smart?'Smart add':'Choose plan food')),
    bottomNavigationBar: multiple ? SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:16, vertical:8),
      child:Wrap(spacing:8,children:[
        TextButton(onPressed:queued.isEmpty || saving ? null : review,child:Text('Review (${queued.length})')),
        FilledButton(onPressed:queued.isEmpty || saving ? null : commitPortions,child:Text(widget.diary ? 'Log selected' : 'Add selected to plan')),
      ]))) : null,
    body:SafeArea(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if (widget.smart) Text(widget.plan.targets == null
          ? 'Choose a starter portion for ${widget.meal}. Set targets to rank foods by calories and macros.'
          : 'Portions ranked against the calories and macros still available for ${widget.meal}.')
        else TextField(key:const ValueKey('plan-food-search'),controller:searchController,decoration:InputDecoration(labelText:widget.diary ? 'Search diary foods' : 'Search plan foods',prefixIcon:const Icon(Icons.search)),
          maxLength:100,onChanged:(v) {
            setState(() { query = v; waiting = true; });
            debounce?.cancel();
            debounce = Timer(const Duration(milliseconds:180),() { if (mounted) refreshResults(v); });
          }),
        if (!widget.smart) TextButton.icon(icon:const Icon(Icons.library_add_outlined), label:const Text('Add to my foods'),
          onPressed:saving ? null : createForMeal),
        if (!widget.diary && widget.plan.filters.isNotEmpty) Text('Filters · ${widget.plan.filters.map((f)=>f.label).join(', ')}'),
      ])),
      Expanded(child: FutureBuilder<List<Suggestion>>(future:results,builder:(context,snapshot){
        if (waiting || snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
        if (snapshot.hasError) return Center(child:TextButton(onPressed:()=>refreshResults(query),child:const Text('Could not read foods. Retry')));
        final rows=snapshot.requireData;
        if(rows.isEmpty) return Padding(padding:const EdgeInsets.all(20),child:Text(widget.diary ? (query.isEmpty ? 'Search for a food to start your selection.' : 'No matching foods. Try another name.') : widget.smart
          ? 'No more suggestions fit this meal budget and your filters. You can still choose a food manually.'
          : 'No matching foods. Try another name. With filters on, only foods with classified ingredients appear.'));
        return ListView.builder(itemCount:rows.length,itemBuilder:(context,index){
          final item=rows[index];
          return ListTile(title:Text(widget.diary ? item.food.name : planFoodByCode[item.food.code]?.label ?? item.food.name),
            subtitle:Text('${quantity(item.grams)} g · ${quantity(item.food.macros.kcal*item.grams/100)} kcal · ${item.food.source}'),
            trailing:const Icon(Icons.chevron_right),onTap:saving ? null : ()=>pick(item));
        });
      })),
    ]))));
}

class _QueuedPortions extends StatefulWidget {
  final List<Portion> initial;
  const _QueuedPortions(this.initial);
  @override
  State<_QueuedPortions> createState() => _QueuedPortionsState();
}

class _QueuedPortionsState extends State<_QueuedPortions> {
  late final portions = List.of(widget.initial);
  @override
  Widget build(BuildContext context) => SafeArea(child: ConstrainedBox(
    constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(context).height * .75),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(title:const Text('Selected portions'),trailing:TextButton(
        onPressed:()=>Navigator.pop(context,portions),child:const Text('Done'))),
      Flexible(child:ListView.builder(shrinkWrap:true,itemCount:portions.length,itemBuilder:(context,index) {
        final p = portions[index];
        return ListTile(title:Text(p.food.name),subtitle:Text('${p.meal} · ${quantity(p.grams)} g'),
          trailing:IconButton(tooltip:'Remove ${p.food.name}',icon:const Icon(Icons.close),onPressed:()=>setState(()=>portions.removeAt(index))));
      })),
    ])));
}
