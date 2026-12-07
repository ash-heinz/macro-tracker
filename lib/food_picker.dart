import 'dart:async';
import 'package:flutter/material.dart';
import 'barcode.dart';
import 'forms.dart';
import 'model.dart';
import 'store.dart';
import 'scanner.dart';

class FoodPicker extends StatefulWidget {
  final DiaryStore store;
  final String meal;
  final ProductLookup lookup;
  final List<String> mealNames;
  const FoodPicker(this.store, this.meal, this.lookup, {this.mealNames = meals, super.key});
  @override
  State<FoodPicker> createState() => _FoodPickerState();
}
class _FoodPickerState extends State<FoodPicker> {
  List<Food> foods = [];
  Set<String> stars = {};
  String query = '';
  String? error;
  bool busy = false, searching = true;
  Timer? timer;
  int revision = 0;
  @override
  void initState() { super.initState(); search(); }
  @override
  void dispose() { timer?.cancel(); super.dispose(); }
  Future<void> search() async {
    final tag = ++revision;
    try {
      final result = await widget.store.search(query);
      final favorites = await widget.store.favorites();
      if (mounted && revision == tag) setState(() { foods = result; stars = favorites; searching = false; error = null; });
    } catch (_) { if (mounted && revision == tag) setState(() { error = 'Could not read the food catalog.'; searching = false; }); }
  }
  Future<void> choose(Food f) async {
    final portion = await Navigator.push<Portion>(context, MaterialPageRoute(builder: (_) => PortionPage(f, widget.meal, mealNames: widget.mealNames)));
    if (mounted && portion != null) Navigator.pop(context, portion);
  }
  Future<void> custom() async {
    final values = await askFields(context, 'Custom food', [const InputSpec('Food name'), ...macroFields(null)],
      detail: 'Enter the nutrition values for 100 g. You can choose the amount eaten next.', action: 'Choose portion');
    if (values == null || !mounted) return;
    await choose(Food('custom:${DateTime.now().microsecondsSinceEpoch}', values.first, 'Custom food', readMacros(values.sublist(1))));
  }
  Future<void> lookup({bool camera = false}) async {
    String initial = '';
    if (camera) {
      final code = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const BarcodeCamera()));
      if (!mounted || code == null) return;
      initial = code;
    }
    final result = await askFields(context, 'Barcode lookup', [InputSpec('Barcode number', initial: initial, digits: true)],
      detail: 'Lookup sends this barcode to Open Food Facts. Check the result against the package.', action: 'Look up');
    if (result == null || !mounted) return;
    setState(() { busy = true; error = null; });
    try {
      final f = await widget.lookup.find(result.first);
      if (mounted) await choose(f);
    } on LookupException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not reach Open Food Facts. Offline search is available.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> favorite(Food f) async {
    try { await widget.store.favorite(f, !stars.contains(f.code)); if (mounted) await search(); }
    catch (_) { if (mounted) setState(() => error = 'Could not update this favorite.'); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Find food')),
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: TextField(maxLength: 120,
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search 8,790 foods', hintText: 'Try rice cooked or lentils', counterText: ''),
        onChanged: (s) { query = s; revision++; timer?.cancel(); setState(() { searching = true; error = null; }); timer = Timer(const Duration(milliseconds: 180), search); })),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Wrap(spacing: 6, children: [
        TextButton.icon(onPressed: busy ? null : () => lookup(camera: true), icon: const Icon(Icons.qr_code_scanner), label: const Text('Scan')),
        TextButton(onPressed: busy ? null : () => lookup(), child: const Text('Type barcode')),
        TextButton.icon(onPressed: busy ? null : custom, icon: const Icon(Icons.add), label: const Text('Custom food')),
      ])),
      if (error != null) Padding(padding: const EdgeInsets.all(12), child: Semantics(liveRegion: true, child: Text(error!))),
      if (busy || searching) const LinearProgressIndicator(),
      Expanded(child: ListView.builder(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: foods.length + 1, itemBuilder: (context, i) {
          if (i == 0) return Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 12), child: Text(
            query.isEmpty ? (foods.isEmpty ? 'Search by food name to start your diary.' : 'Favorites and recent foods') :
            (foods.isEmpty && !searching ? 'No matching foods. Try a shorter name or add a custom food.' : 'Search results'),
            style: Theme.of(context).textTheme.titleSmall));
          final f = foods[i-1];
          return ListTile(title: Text(f.name), subtitle: Text('${quantity(f.macros.kcal)} kcal / 100 g · ${f.source}'),
            onTap: busy || searching ? null : () => choose(f), trailing: IconButton(tooltip: stars.contains(f.code) ? 'Remove ${f.name} from favorites' : 'Favorite ${f.name}',
              icon: Icon(stars.contains(f.code) ? Icons.star : Icons.star_border), onPressed: () => favorite(f)));
        })),
    ])));
}
