import 'package:flutter/material.dart';
import 'forms.dart';
import 'model.dart';
import 'meal_manager.dart';
import 'plan_foods.dart';
import 'plan_picker.dart';
import 'planner_store.dart';
import 'store.dart';

class PlannerPage extends StatefulWidget {
  final DiaryStore store;
  final DateTime date;
  final ValueChanged<DateTime> selectDate;
  const PlannerPage(this.store,this.date,this.selectDate,{super.key});
  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  String get day => dayKey(widget.date);
  late Future<MealPlan> plan = widget.store.mealPlan(day);
  bool saving = false;

  void refreshPlan() {
    final next = widget.store.mealPlan(day);
    setState(() { plan = next; });
  }

  Future<void> mutate(Future<void> Function() op,{String? success}) async {
    if (saving) return;
    setState(()=>saving=true);
    try {
      await op();
      if (!mounted) return;
      refreshPlan();
      if (success!=null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(success)));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is PlanProblem ? e.message : e is FormatException ? e.message : 'Could not save this change. Try again.')));
    } finally { if(mounted) setState(()=>saving=false); }
  }

  Future<void> filters(Set<DietFilter> current) async {
    final result = await Navigator.push<Set<DietFilter>>(context,MaterialPageRoute(builder:(_)=>_DietFilters(current)));
    if(mounted && result!=null) await mutate(()=>widget.store.saveFilters(result));
  }

  Future<void> create() async {
    final result = await askFields(context,'Create diet plan',[const InputSpec('Plan name')],
      detail:'Meals in this plan are for $day. You can copy the checklist to another date.',action:'Create plan');
    if(mounted && result!=null) await mutate(()=>widget.store.createPlan(day,result.single));
  }

  Future<void> select(MealPlan data,String meal,{bool smart=false, PlanItem? replacing}) async {
    final portion=await Navigator.push<Portion>(context,MaterialPageRoute(builder:(_)=>
      PlanPicker(widget.store,data,meal,smart:smart,replacing:replacing?.id)));
    if(mounted && portion!=null) await mutate(()=>widget.store.savePlanItem(day,portion.meal,portion.food,portion.grams,replacing:replacing?.id),
      success:replacing?.entryId != null ? 'Food replaced in the plan and diary.' : null);
  }

  Future<void> manage(MealPlan data,String action) async {
    if (action=='rename') {
      final result=await askFields(context,'Rename plan',[InputSpec('Plan name',initial:data.title!)]);
      if (mounted && result!=null) await mutate(()=>widget.store.renamePlan(day,result.single));
    } else {
      final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text('Delete ${data.title}?'),
        content:const Text('This removes the checklist for this date. Foods already logged stay in your diary.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete plan'))]));
      if (mounted && yes==true) await mutate(()=>widget.store.deletePlan(day));
    }
  }

  Future<void> browse() async {
    final options=widget.store.savedPlans();
    final selected=await Navigator.push<String>(context,MaterialPageRoute(builder:(ctx)=>Scaffold(
      appBar:AppBar(title:const Text('Saved plans')),body:SafeArea(child:FutureBuilder(
        future:options,builder:(context,snapshot){
          if(snapshot.hasError) return const Center(child:Text('Could not load saved plans.'));
          if(!snapshot.hasData) return const Center(child:CircularProgressIndicator());
          final rows=snapshot.requireData;
          if(rows.isEmpty) return const Center(child:Text('Your dated plans will appear here.'));
          return ListView.builder(itemCount:rows.length,itemBuilder:(context,index){
            final row=rows[index];
            return ListTile(title:Text(row['title'] as String),subtitle:Text("${row['day']} · ${row['count']} portions"),
              trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.pop(ctx,row['day'] as String));
          });
        })))));
    if(mounted && selected!=null) widget.selectDate(DateTime.parse(selected));
  }

  Future<void> copy() async {
    final picked = await showDatePicker(context:context,initialDate:widget.date,firstDate:DateTime(1900),
      lastDate:DateTime(2200),helpText:'Copy checklist to date');
    if(!mounted || picked==null) return;
    await mutate(() async {
      await widget.store.copyPlan(day,dayKey(picked));
      if(mounted) widget.selectDate(picked);
    },success:'Plan copied.');
  }

  Future<void> removeItem(PlanItem item) async {
    final yes = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Remove planned food?'),
      content:Text(item.entryId==null ? item.food.name : 'The logged portion of ${item.food.name} will stay in your diary.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Remove'))]));
    if(mounted && yes==true) await mutate(()=>widget.store.removePlannedItem(item.id));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<MealPlan>(future:plan,builder:(context,snapshot){
    if(snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
    if(snapshot.hasError) return Center(child:TextButton(onPressed:refreshPlan,child:const Text('Could not load plan. Retry')));
    final data=snapshot.requireData;
    final m=data.macros;
    return AbsorbPointer(absorbing:saving,child:ListView(padding:const EdgeInsets.fromLTRB(16,8,16,24),children:[
      Row(children:[Expanded(child:Text(data.title ?? 'Meal planner',style:Theme.of(context).textTheme.headlineMedium)),
        IconButton(onPressed:browse,icon:const Icon(Icons.folder_open_outlined),tooltip:'Browse saved plans'),
        if(data.title!=null) PopupMenuButton<String>(tooltip:'Plan settings',onSelected:(v)=>manage(data,v),itemBuilder:(_)=>const [
          PopupMenuItem(value:'rename',child:Text('Rename plan')), PopupMenuItem(value:'delete',child:Text('Delete plan'))]),
      ]),
      Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()=>filters(data.filters),icon:const Icon(Icons.tune),
        label:Text(data.filters.isEmpty?'Dietary filters':'Dietary filters (${data.filters.length})'))),
      if(data.title==null) ...[
        const SizedBox(height:12),const Text('Choose what to eat on this date. Check off a portion when you eat it to add it to your diary.'),
        const SizedBox(height:20),FilledButton(onPressed:create,child:const Text('Create diet plan')),
      ] else ...[
        Card.filled(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${quantity(m.kcal)} kcal planned',style:Theme.of(context).textTheme.titleLarge),
          Text('Protein ${quantity(m.protein)} g · Carbs ${quantity(m.carbs)} g · Fat ${quantity(m.fat)} g'),
          if(data.targets!=null) Text('Daily target · ${quantity(data.targets!.kcal)} kcal'),
          const SizedBox(height:8),Text('${data.items.where((i)=>i.entryId!=null).length} of ${data.items.length} portions logged'),
        ]))),
        Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:copy,icon:const Icon(Icons.copy_outlined),label:const Text('Copy plan to date'))),
        Align(alignment:Alignment.centerLeft,child:TextButton(onPressed:()=>mutate(()=>manageMeals(context,widget.store,day,data.mealNames)),child:const Text('Manage meals'))),
        for(final meal in data.mealNames) Card.outlined(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(meal,style:Theme.of(context).textTheme.titleMedium),
          for(final item in data.items.where((i)=>i.meal==meal)) Builder(builder:(_){
            final allowed=allowedInPlan(item.food.code,data.filters);
            final name=planFoodByCode[item.food.code]?.label ?? item.food.name;
            return CheckboxListTile(contentPadding:EdgeInsets.zero,controlAffinity:ListTileControlAffinity.leading,
              value:item.entryId!=null,title:Text(name),
              subtitle:Text('${quantity(item.grams)} g · ${quantity(item.macros.kcal)} kcal${allowed?'':' · Outside current filters'}'),
              onChanged:item.entryId!=null || allowed ? (v)=>mutate(()=>widget.store.checkItem(item.id,v!)) : null,
              secondary:PopupMenuButton<String>(tooltip:'Actions for $name',onSelected:(op){
                if(op=='remove') { removeItem(item); } else { select(data,meal,replacing:item); }
              },itemBuilder:(_)=>const [PopupMenuItem(value:'replace',child:Text('Replace food')),PopupMenuItem(value:'remove',child:Text('Remove from plan'))]));
          }),
          Wrap(spacing:8,children:[
            TextButton.icon(onPressed:()=>select(data,meal),icon:const Icon(Icons.add),label:const Text('Add food')),
            TextButton.icon(onPressed:()=>select(data,meal,smart:true),icon:const Icon(Icons.restaurant_menu),label:const Text('Smart add')),
          ]),
        ]))),
      ],
    ]));
  });
}

class _DietFilters extends StatefulWidget {
  final Set<DietFilter> initial;
  const _DietFilters(this.initial);
  @override
  State<_DietFilters> createState()=>_DietFiltersState();
}
class _DietFiltersState extends State<_DietFilters> {
  late final selected={...widget.initial};
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Dietary filters')),
    bottomNavigationBar:SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(16,8,16,12),
      child:FilledButton(onPressed:()=>Navigator.pop(context,selected),child:const Text('Save filters')))),
    body:SafeArea(bottom:false,child:ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Filters apply to plan searches, smart suggestions and replacements. With a filter active, foods with unknown ingredients are hidden. Check package labels for allergens and cross-contact.'),
    for(final f in DietFilter.values) CheckboxListTile(title:Text(f.label),value:selected.contains(f),onChanged:(v)=>setState((){
      if(v==true) { selected.add(f); } else { selected.remove(f); }
    })),
  ])));
}
