import 'package:flutter/material.dart';
import 'forms.dart';
import 'model.dart';
import 'plan_foods.dart';
import 'store.dart';

/// Saves the food before a caller optionally chooses a portion.
Future<Food?> createPersonalFood(BuildContext context, DiaryStore store) =>
    Navigator.push<Food>(context, MaterialPageRoute(builder: (_) => _PersonalFoodForm(store)));

class _PersonalFoodForm extends StatefulWidget {
  final DiaryStore store;
  const _PersonalFoodForm(this.store);
  @override
  State<_PersonalFoodForm> createState() => _PersonalFoodFormState();
}

class _PersonalFoodFormState extends State<_PersonalFoodForm> {
  final form = GlobalKey<FormState>();
  final fields = [const InputSpec('Food name'), ...macroFields(null)];
  late final values = List.filled(fields.length, '');
  final compatible = <DietFilter>{};
  bool saving = false;
  String? error;

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() { saving = true; error = null; });
    try {
      final food = await widget.store.createPersonalFood(values.first.trim(), readMacros(values.sublist(1)), compatible);
      if (mounted) Navigator.pop(context, food);
    } catch (e) {
      if (mounted) setState(() { saving = false; error = e is FormatException ? e.message : 'Could not save food. Try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add to my foods')),
    body: SafeArea(child: Form(key: form, child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Enter the nutrition values per 100 g. This food will be available in Diary and Planner.'),
      for (final (index, field) in fields.indexed) Padding(padding: const EdgeInsets.only(top: 16),
        child: TextFormField(enabled: !saving, maxLength: index == 0 ? 100 : 16,
          decoration: InputDecoration(labelText: field.label, counterText: ''),
          keyboardType: index == 0 ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
          validator: field.validate, onChanged: (v) => values[index] = v.trim())),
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
    ]))),
  );
}
