import 'package:flutter/material.dart';
import 'barcode.dart';
import 'calculator.dart';
import 'dashboard.dart';
import 'meal_manager.dart';
import 'plan_follow.dart';
import 'plan_picker.dart';
import 'planner_store.dart';
import 'food_picker.dart';
import 'forms.dart';
import 'model.dart';
import 'progress.dart';
import 'planner_page.dart';
import 'store.dart';
import 'target_editor.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MacroApp());
}
class MacroApp extends StatelessWidget {
  const MacroApp({super.key});
  ThemeData theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xff28634f), brightness: brightness);
    return ThemeData(useMaterial3: true, colorScheme: scheme,
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      appBarTheme: const AppBarTheme(centerTitle: false));
  }
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'Macro Tracker', debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light), darkTheme: theme(Brightness.dark), home: const AppStart());
}

class AppStart extends StatefulWidget {
  const AppStart({super.key});
  @override
  State<AppStart> createState() => _AppStartState();
}
class _AppStartState extends State<AppStart> {
  late Future<DiaryStore> store = DiaryStore.open();
  @override
  Widget build(BuildContext context) => FutureBuilder(future: store, builder: (context, snapshot) {
    if (snapshot.hasData) return DiaryHome(snapshot.requireData);
    return Scaffold(appBar: AppBar(title: const Text('Macro Tracker')), body: Center(child: snapshot.hasError ?
      TextButton(onPressed: () { final retry=DiaryStore.open(); setState(() { store=retry; }); }, child: const Text('Could not open diary. Retry')) : const CircularProgressIndicator()));
  });
}

class DayData {
  final List<Entry> entries;
  final Macros? targets;
  final List<Map<String,Object?>> week, weights;
  final MealPlan? plan;
  List<String> get mealNames => plan?.mealNames ?? meals;
  final int waterMl;
  DayData(this.entries, this.targets, this.week, this.weights, [this.plan, this.waterMl = 0]);
  static Future<DayData> load(DiaryStore store, DateTime day, int tab) async {
    final key = dayKey(day);
    if (tab == 1) {
      final (week, weights) = await (store.week(dayKey(offsetDay(day,-6)),key), store.weights(key)).wait;
      return DayData([], null, week, weights);
    }
    final (plan, water) = await (store.mealPlan(key), store.water(key)).wait;
    return DayData(plan.diary, plan.targets, [], [], plan, water);
  }
}
class DiaryHome extends StatefulWidget {
  final DiaryStore store;
  const DiaryHome(this.store, {super.key});
  @override
  State<DiaryHome> createState() => _DiaryHomeState();
}
class _DiaryHomeState extends State<DiaryHome> {
  final lookup = ProductLookup();
  DateTime day = DateUtils.dateOnly(DateTime.now());
  late Future<DayData> data = DayData.load(widget.store, day, tab);
  int tab = 0;
  bool writing = false;
  int revision = 0;
  DiaryStore get store => widget.store;
  void refresh([DateTime? date]) => setState(() { day = date ?? day; revision++; if(tab<2) data = DayData.load(store,day,tab); });
  void message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> write(Future<void> Function() action, {String? success}) async {
    if (writing) return;
    setState(() => writing = true);
    try { await action(); if (mounted) { refresh(); if (success != null) message(success); } }
    catch (e) { if (mounted) message(e is FormatException ? e.message : e is PlanProblem ? e.message : 'Could not save the change. Please try again.'); }
    finally { if (mounted) setState(() => writing = false); }
  }
  Future<DateTime?> pickDate([String? title]) => showDatePicker(context: context, initialDate: day,
    firstDate: DateTime(1900), lastDate: DateTime(2200), helpText: title);
  Future<void> add(String meal, List<String> names) async {
    final key = dayKey(day);
    final item = await Navigator.of(context).push<Portion>(MaterialPageRoute(builder: (_) => FoodPicker(store, meal, lookup, mealNames: names)));
    if (item != null && mounted) await write(() => store.log(item.food,key,item.meal,item.grams));
  }
  Future<void> quickAdd(List<String> names, [Entry? entry]) async {
    final key = dayKey(day);
    final result = await Navigator.push<({String meal, String label, Macros totals})>(context,
      MaterialPageRoute(builder: (_) => TargetEditor.quickAdd(names,entry:entry)));
    if (result != null && mounted) {
      await write(() => store.quickAdd(key,result.meal,result.label,result.totals,editing:entry?.id));
    }
  }

  Future<void> addSeveral(MealPlan plan) async {
    final key = dayKey(day);
    final added = await Navigator.push<bool>(context,MaterialPageRoute(builder:(_) =>
      PlanPicker(store,plan,plan.mealNames.first,smart:false,batchDay:key,diary:true)));
    if (mounted && added == true) refresh();
  }

  Future<void> edit(Entry e, List<String> names) async {
    if (e.food.isQuick) { await quickAdd(names,e); return; }
    final item = await Navigator.push<Portion>(context, MaterialPageRoute(builder: (_) => PortionPage(e.food,e.meal,grams:e.grams,editing:true,mealNames:names)));
    if (item != null && mounted) await write(() => store.edit(e.id,item.meal,item.grams));
  }
  Future<void> confirmRemove(String title, Future<void> Function() action) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: Text(title),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx,false),child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true),child: const Text('Remove'))]));
    if (yes == true && mounted) await write(action);
  }
  Future<void> targets(Macros? target, bool hasOverride) async {
    final selectedDay = dayKey(day);
    final scope = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: const Text('Edit targets'), children: [
      SimpleDialogOption(onPressed: () => Navigator.pop(ctx,'default'), child: const Text('Daily default')),
      SimpleDialogOption(onPressed: () => Navigator.pop(ctx,'date'), child: Text('Only for ${selectedDay}')),
      if(hasOverride) SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'reset'),child:const Text('Use daily default for this date')),
    ]));
    if (scope == null || !mounted) return;
    if(scope=='reset') { await write(()=>store.useDefaultTargets(selectedDay)); return; }
    final dayOnly = scope=='date';
    Macros? initial;
    try { initial = dayOnly ? target : await store.targets(); }
    catch (_) { if (mounted) message('Could not load targets. Try again.'); return; }
    if (!mounted) return;
    final detail = dayOnly ? 'Targets for ${selectedDay}.' : hasOverride
      ? 'Editing the daily default. This date has its own target.'
      : 'Defaults for dates without an individual target.';
    final result = await Navigator.push<Macros>(context, MaterialPageRoute(builder: (_) => TargetEditor(initial, detail)));
    if (result != null && mounted) await write(() => store.setTargets(result, day: dayOnly ? selectedDay : null), success: dayOnly ? 'Targets saved for ${selectedDay}.' : hasOverride ? 'Daily default saved. This date keeps its own target.' : 'Daily default targets saved.');
  }
  void showDiary(DateTime date) => setState(() {
    day = date;
    tab = 0;
    data = DayData.load(store, day, tab);
  });

  Future<void> selectSaved(MealPlan plan) async {
    final key = dayKey(day);
    if (plan.title != null) { await write(() => store.usePlan(key)); return; }
    final from = await chooseSavedPlan(context, store, copyTo:key);
    if (from != null && mounted) await write(() => store.copyPlan(from:from, to:key, activate: true));
  }

  Future<void> replacePlanFood(MealPlan data, PlanItem item) async {
    final key = dayKey(day);
    final portion = await choosePlanFood(context, store, data, item.meal, replacing: item);
    if (portion != null && mounted) await write(() => store.savePlanItem(key, portion.meal, portion.food, portion.grams, replacing: item.id));
  }

  Future<void> calculator(bool dateTarget) async {
    final saved = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => CalorieCalculator(store,dayKey(day),hasOverride:dateTarget)));
    if (mounted && saved != null) { refresh(); message(saved); }
  }

  Future<void> editWater(int current) async {
    final key = dayKey(day);
    final result = await askFields(context, 'Edit water total', [InputSpec('Water (mL)', min:0, max:99000, initial:'$current', whole:true)],
      detail:'Total for $key. Enter zero to clear it.');
    if (result != null && mounted) await write(() => store.logWater(key,int.parse(result.single),replace:true));
  }

  Future<void> weigh() async {
    final key = dayKey(day);
    final result = await askFields(context,'Log weight',[const InputSpec('Weight (kg)',min:0.1,max:1000)],
      detail: 'Save a weigh-in for $key. A new value replaces the entry on this date.');
    if (result != null && mounted) await write(() => store.weigh(key,double.parse(result.first)));
  }
  Future<void> copy(String meal) async {
    final from = dayKey(day);
    final date = await pickDate('Copy $meal to');
    if (date == null || !mounted) return;
    final to = dayKey(date);
    if (to == from) { message('Select a different day.'); return; }
    await write(() => store.copyMeal(from,to,meal),success:'Copied $meal to $to.');
  }
  Future<void> recipe(List<Entry> items) async {
    final weight = items.fold(0.0,(s,e) => s+e.grams);
    final result = await askFields(context,'Save meal as recipe',[const InputSpec('Recipe name'),
      InputSpec('Finished recipe weight (g)',min:0.1,max:100000,initial:items.any((e)=>e.food.isQuick) ? '' : editableQuantity(weight))],
      detail: 'All foods in this meal become one reusable food. Enter the weight after cooking.');
    if (result == null || !mounted) return;
    final factor = 100 / double.parse(result[1]);
    double? nutrient(double? Function(Food) get) {
      if (items.any((e) => get(e.food) == null)) return null;
      return factor * items.fold(0.0,(s,e) => s+get(e.food)!*e.grams/100);
    }
    final f = Food('recipe:${DateTime.now().microsecondsSinceEpoch}',result.first,'Recipe',total(items).scale(factor),
      fiber: nutrient((f) => f.fiber), sodium: nutrient((f) => f.sodium));
    await write(() => store.favorite(f,true),success:'Recipe saved to favorites.');
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Macro Tracker'), actions: [
      if (tab != 3) IconButton(tooltip:'Choose date',onPressed: () async { final d=await pickDate(); if (d!=null && mounted) refresh(d); },icon:const Icon(Icons.calendar_month_outlined)),
      PopupMenuButton<String>(tooltip:'Diary settings', itemBuilder: (_) => const [PopupMenuItem(value:'clear',child:Text('Clear all personal data'))],
        onSelected: (_) => confirmRemove('Clear all diary entries, water, weights, favorites, targets, diet plans and dietary filters on this device?',store.clearDiary)),]),
    bottomNavigationBar: NavigationBar(selectedIndex: tab,onDestinationSelected:(v) => setState(() { tab=v; if (v<2) data=DayData.load(store,day,v); }),destinations:const [
      NavigationDestination(icon:Icon(Icons.menu_book_outlined),label:'Diary'),
      NavigationDestination(icon:Icon(Icons.show_chart),label:'Progress'),
      NavigationDestination(icon:Icon(Icons.event_note_outlined),label:'Planner'),
      NavigationDestination(icon:Icon(Icons.route_outlined),label:'Future plans'),
    ]),
    body: SafeArea(child: tab==3 ? const PlansPage() : Column(children:[
      Row(children:[IconButton(tooltip:'Previous day',onPressed: day.isAfter(DateTime(1900)) ? () => refresh(offsetDay(day,-1)) : null,icon:const Icon(Icons.chevron_left)),
        Expanded(child: TextButton(onPressed: () async { final d=await pickDate(); if(d!=null && mounted) refresh(d); },
          child:Text('${DateUtils.isSameDay(day,DateTime.now()) ? 'Today · ' : ''}${MaterialLocalizations.of(context).formatMediumDate(day)}'))),
        IconButton(tooltip:'Next day',onPressed: day.isBefore(DateTime(2200)) ? () => refresh(offsetDay(day,1)) : null,icon:const Icon(Icons.chevron_right))]),
      Expanded(child: tab==2 ? PlannerPage(store,day,refresh,showDiary:showDiary,key:ValueKey('${dayKey(day)}-$revision')) : FutureBuilder(future:data,builder:(context,snapshot){
        if (snapshot.connectionState != ConnectionState.done) return const Center(child:CircularProgressIndicator());
        if (snapshot.hasError) return Center(child:TextButton(onPressed:refresh,child:const Text('Could not load this day. Retry')));
        final d=snapshot.requireData;
        return AbsorbPointer(absorbing:writing,child:tab==1 ? ProgressView(day,d.week,d.weights,weigh,(key) => confirmRemove('Remove this weigh-in?',() => store.removeWeight(key))) :
          ListView(padding:const EdgeInsets.all(16),children:[
            DailySummary(total(d.entries),d.targets,() => targets(d.targets,d.plan!.dateTarget),dateTarget:d.plan!.dateTarget),
            const SizedBox(height:12),
            Row(children:[
              Expanded(child:FilledButton(onPressed:()=>quickAdd(d.mealNames),child:const Text('Quick add'))),
              const SizedBox(width:12),
              Expanded(child:FilledButton.tonal(onPressed:()=>addSeveral(d.plan!),child:const Text('Add several'))),
            ]),
            Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: ()=>calculator(d.plan!.dateTarget), icon: const Icon(Icons.calculate_outlined), label: const Text('Calorie calculator'))),
            Padding(padding:const EdgeInsets.symmetric(vertical:16),child: Text('Meal diary',style:Theme.of(context).textTheme.headlineSmall)),
            Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => write(() => manageMeals(context,store,dayKey(day),d.mealNames)), child: const Text('Manage meals'))),
            if (d.plan!.active) ListTile(contentPadding: EdgeInsets.zero, title: Text(d.plan!.title!),
              subtitle: Text('${d.plan!.items.where((i) => i.entryId != null).length} of ${d.plan!.items.length} portions logged'))
            else Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()=>selectSaved(d.plan!),icon:const Icon(Icons.event_note_outlined),
              label:Text(d.plan!.title == null ? 'Choose saved plan' : 'Use ${d.plan!.title}'))),
            for(final meal in d.mealNames) Builder(builder:(_){
              final items=d.entries.where((e)=>e.meal==meal).toList();
              return MealSection(meal,items,
                linked:{if(d.plan!.active) for(final item in d.plan!.items) if(item.entryId!=null) item.entryId!},
                planned:[if(d.plan!.active) for(final item in d.plan!.items.where((i)=>i.meal==meal))
                  DiaryPlanRow(item,edit: item.entryId == null ? null : ()=>edit(d.entries.firstWhere((e)=>e.id==item.entryId), d.mealNames),
                    allowed:d.plan!.allows(item.food.code),check:(v)=>write(()=>store.checkItem(item.id,v)),replace:()=>replacePlanFood(d.plan!,item))],
                add:()=>add(meal,d.mealNames),edit:(e)=>edit(e,d.mealNames),copy:()=>copy(meal),recipe:()=>recipe(items),
                remove:(e)=>confirmRemove('Remove ${e.food.name}?',()=>store.remove(e.id)));
            }),
            Card.outlined(child: ListTile(title:const Text('Water'),subtitle:Text('${d.waterMl} mL'),
              trailing:Wrap(children:[IconButton(tooltip:'Add 250 mL',icon:const Icon(Icons.add),onPressed:()=>write(()=>store.logWater(dayKey(day),250))),
                IconButton(tooltip:'Edit water total',icon:const Icon(Icons.edit_outlined),onPressed:()=>editWater(d.waterMl))]))),
          ]));
      })),
    ])));
}
