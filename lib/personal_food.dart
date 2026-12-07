import 'package:flutter/material.dart';
import 'forms.dart';
import 'model.dart';
import 'plan_foods.dart';
import 'store.dart';

/// Saves the food before a caller optionally chooses a portion.
Future<Food?> createPersonalFood(BuildContext context, DiaryStore store) =>
    Navigator.push<Food>(context, MaterialPageRoute(builder: (_) => _PersonalFoodForm(store)));

Future<void> editFoodBarcode(BuildContext context, DiaryStore store, Food food) async {
  try {
    final current = await store.foodBarcode(food.code);
    if (!context.mounted) return;
    final values = await askFields(context, 'Edit linked barcode', [InputSpec('Barcode number', digits:true, optional:true, initial:current ?? '')],
      detail:'Enter the number on the package. Clear the field to unlink it.');
    if (values == null || !context.mounted) return;
    await store.setFoodBarcode(food.code, values.single);
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Barcode updated.')));
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is FormatException ? e.message : 'Could not update barcode. Try again.')));
  }
}

class _PersonalFoodForm extends StatefulWidget {
  final DiaryStore store;
  const _PersonalFoodForm(this.store);
  @override
  State<_PersonalFoodForm> createState() => _PersonalFoodFormState();
}

class _PersonalFoodFormState extends State<_PersonalFoodForm> {
  final form = GlobalKey<FormState>();
  final fields = [const InputSpec('Food name'), ...macroFields(null)];
  late final inputs = [for (final _ in fields) TextEditingController()];
  final barcode = TextEditingController();
  final compatible = <DietFilter>{};
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final input in inputs) { input.dispose(); }
    barcode.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() { saving = true; error = null; });
    try {
      final values = inputs.map((input) => input.text.trim()).toList();
      final food = await widget.store.createPersonalFood(values.first, readMacros(values.sublist(1)), compatible, barcode:barcode.text);
      if (mounted) Navigator.pop(context, food);
    } catch (e) {
      if (mounted) setState(() { saving = false; error = e is FormatException ? e.message : 'Could not save food. Try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add to my foods')),
    body: SafeArea(child: Form(key: form, child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment:CrossAxisAlignment.stretch, children: [
      const Text('Enter the nutrition values per 100 g. This food will be available in Diary and Planner.'),
      for (final (index, field) in fields.indexed) Padding(padding: const EdgeInsets.only(top: 16),
        child: TextFormField(controller:inputs[index], enabled: !saving, maxLength: index == 0 ? 100 : 16,
          decoration: InputDecoration(labelText: field.label, counterText: ''),
          keyboardType: index == 0 ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
          validator: field.validate)),
      Padding(padding:const EdgeInsets.only(top:16),child:TextFormField(controller:barcode,enabled:!saving,maxLength:14,keyboardType:TextInputType.number,
        decoration:const InputDecoration(labelText:'Barcode (optional)',counterText:''),
        validator: const InputSpec('Barcode',digits:true,optional:true).validate)),
      ExpansionTile(title: const Text('Dietary compatibility'), subtitle: Text('${compatible.length} confirmed'),
        children: [
          const Text('Select only the restrictions you have checked against the ingredients and label. Unconfirmed foods are hidden when that filter is on.'),
          for (final filter in DietFilter.values) CheckboxListTile(title: Text(filter.label),
            value: compatible.contains(filter), onChanged: saving ? null : (value) => setState(() {
              if (value == true) { compatible.add(filter); } else { compatible.remove(filter); }
            })),
        ]),
      if (error != null) Semantics(liveRegion: true, child: Text(error!)),
      const SizedBox(height: 12),
      FilledButton(onPressed: saving ? null : save, child: const Text('Save to my foods')),
    ])))),
  );
}
