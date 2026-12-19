import 'package:flutter/material.dart';
import 'forms.dart';
import 'personal_food.dart';
import 'model.dart';
import 'meal_manager.dart';
import 'plan_foods.dart';
import 'plan_follow.dart';
import 'plan_picker.dart';
import 'planner_store.dart';
import 'store.dart';
import 'tracker_ui.dart';

class PlannerPage extends StatefulWidget {
  final DiaryStore store;
  final DateTime date;
  final ValueChanged<DateTime> selectDate;
  final ValueChanged<DateTime> showDiary;
  const PlannerPage(this.store,this.date,this.selectDate,{required this.showDiary, super.key});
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
    final portion=await choosePlanFood(context,widget.store,data,meal,smart:smart,replacing:replacing);
    if(mounted && portion!=null) await mutate(()=>widget.store.savePlanItem(day,portion.meal,portion.food,portion.grams,replacing:replacing?.id),
      success:replacing?.entryId != null ? 'Food replaced in the plan and diary.' : null);
  }

  Future<void> addSeveral(MealPlan data, String meal) async {
    final added = await Navigator.push<bool>(context,MaterialPageRoute(builder:(_) =>
      PlanPicker(widget.store,data,meal,smart:false,batchDay:day)));
    if (mounted && added == true) refreshPlan();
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
    final selected=await chooseSavedPlan(context, widget.store);
    if(mounted && selected!=null) widget.selectDate(DateTime.parse(selected));
  }

  Future<void> copy() async {
    final picked = await showDatePicker(context:context,initialDate:widget.date,firstDate:DateTime(1900),
      lastDate:DateTime(2200),helpText:'Copy checklist to date');
    if(!mounted || picked==null) return;
    await mutate(() async {
      await widget.store.copyPlan(from:day,to:dayKey(picked));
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
    final filterButton = TextButton(onPressed:()=>filters(data.filters),
      child:Text(data.filters.isEmpty?'Dietary filters':'Dietary filters (${data.filters.length})'));
    return AbsorbPointer(absorbing:saving,child:ListView(padding:const EdgeInsets.fromLTRB(16,8,16,24),children:[
      Row(children:[Expanded(child:Text(data.title ?? 'Meal planner',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold))),
        IconButton(onPressed:browse,icon:const Icon(Icons.folder_open_outlined),tooltip:'Browse saved plans'),
        if(data.title!=null) PopupMenuButton<String>(tooltip:'Plan settings',onSelected:(v)=>manage(data,v),itemBuilder:(_)=>const [
          PopupMenuItem(value:'rename',child:Text('Rename plan')), PopupMenuItem(value:'delete',child:Text('Delete plan'))]),
      ]),
      if(data.title==null) ...[
        Align(alignment:Alignment.centerLeft,child:filterButton),
        const SizedBox(height:12),const Text('Choose what to eat on this date. Use your finished plan in Diary to track portions.'),
        const SizedBox(height:20),FilledButton(onPressed:create,child:const Text('Create diet plan')),
      ] else ...[
        const SizedBox(height:8),
        SummaryPanel(children:[
          Text('${quantity(m.kcal)} kcal planned',style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.bold)),
          const SizedBox(height:4),
          Text(data.targets==null ? '${data.items.length} planned portions' :
            '${data.dateTarget ? 'Target for this date' : 'Daily default'} · ${quantity(data.targets!.kcal)} kcal'),
          const SizedBox(height:16),
          MacroBars(m,data.targets),
        ]),
        const SizedBox(height:12),
        FilledButton(onPressed:()=>mutate(() async {
          await widget.store.usePlan(day);
          if (mounted) widget.showDiary(widget.date);
        }),child:Text(data.active ? 'Open in diary' : 'Use plan in diary')),
        Wrap(alignment:WrapAlignment.spaceBetween,children:[
          filterButton,
          TextButton(child:const Text('Add to my foods'),onPressed:() async {
            final food = await createPersonalFood(context,widget.store);
            if (food==null || !mounted) return;
            refreshPlan();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Saved ${food.name} to my foods.')));
          }),
        ]),
        Wrap(alignment:WrapAlignment.spaceBetween,children:[
          TextButton(onPressed:copy,child:const Text('Copy plan to date')),
          TextButton(onPressed:()=>mutate(()=>manageMeals(context,widget.store,day,data.mealNames)),child:const Text('Manage meals')),
        ]),
        for(final meal in data.mealNames) Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[
            Expanded(child:Text(meal,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold))),
            Text('${quantity(data.items.where((i)=>i.meal==meal).fold(0.0,(sum,i)=>sum+i.macros.kcal))} kcal'),
          ]),
          const Divider(height:20),
          for(final item in data.items.where((i)=>i.meal==meal)) Builder(builder:(_){
            final allowed=data.allows(item.food.code);
            final name=planFoodByCode[item.food.code]?.label ?? item.food.name;
            return ListTile(contentPadding:EdgeInsets.zero,title:Text(name),
              subtitle:Text('${quantity(item.grams)} g · ${quantity(item.macros.kcal)} kcal${allowed?'':' · Outside current filters'}'),
              trailing:PopupMenuButton<String>(tooltip:'Actions for $name',onSelected:(op) async {
                if(op=='remove') { await removeItem(item); }
                if(op=='replace') { await select(data,meal,replacing:item); }
                if(op=='portion') {
                  final p=await Navigator.push<Portion>(context,MaterialPageRoute(builder:(_)=>PortionPage(item.food,meal,
                    grams:item.grams,mealNames:data.mealNames,actionLabel:'Save portion')));
                  if(mounted && p!=null) await mutate(()=>widget.store.savePlanItem(day,p.meal,p.food,p.grams,replacing:item.id));
                }
              },itemBuilder:(_)=>[
                if(item.entryId==null) const PopupMenuItem(value:'portion',child:Text('Edit portion')),
                if(item.entryId==null) const PopupMenuItem(value:'replace',child:Text('Replace food')),
                const PopupMenuItem(value:'remove',child:Text('Remove from plan'))]));

          }),
          Row(children:[
            Expanded(child:FilledButton.tonal(onPressed:()=>select(data,meal),child:const Text('Add food'))),
            const SizedBox(width:10),
            Expanded(child:FilledButton.tonal(onPressed:()=>select(data,meal,smart:true),child:const Text('Smart add'))),
          ]),
          TextButton(onPressed:()=>addSeveral(data,meal),child:const Text('Add several foods')),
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
