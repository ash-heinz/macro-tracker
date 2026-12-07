import 'package:flutter/material.dart';
import 'model.dart';

class InputSpec {
  final String label, initial;
  final double? min, max;
  final bool digits, whole, optional;
  const InputSpec(this.label, {this.initial = '', this.min, this.max, this.digits = false, this.whole = false, this.optional = false});
  String? validate(String? input) {
    final raw = input?.trim() ?? '';
    if (raw.isEmpty) return optional ? null : 'Enter a value.';
    if (whole && int.tryParse(raw) == null) return 'Enter a whole number.';
    if (digits && !validBarcode(raw)) return 'Use 8, 12, 13 or 14 digits.';
    if (min != null) {
      final value = number(raw);
      if (value == null || value < min! || value > max!) return 'Enter a number from ${quantity(min!)} to ${quantity(max!)}.';
    }
    return null;
  }
}

Future<List<String>?> askFields(BuildContext context, String title, List<InputSpec> specs,
    {String? detail, String action = 'Save'}) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => _Fields(title, specs, detail, action)));

class _Fields extends StatefulWidget {
  final String title, action;
  final List<InputSpec> specs;
  final String? detail;
  const _Fields(this.title, this.specs, this.detail, this.action);
  @override
  State<_Fields> createState() => _FieldsState();
}
class _FieldsState extends State<_Fields> {
  final key = GlobalKey<FormState>();
  late final values = widget.specs.map((f) => f.initial).toList();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(child: Form(key: key, child: ListView(padding: const EdgeInsets.all(20), children: [
      if (widget.detail != null) Padding(padding: const EdgeInsets.only(bottom: 20), child: Text(widget.detail!)),
      for (final (i,s) in widget.specs.indexed) Padding(padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(initialValue: s.initial, maxLength: s.min == null && !s.digits ? 100 : 16,
          decoration: InputDecoration(labelText: s.label, counterText: ''),
          keyboardType: s.digits ? TextInputType.number : s.min == null ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
          validator: s.validate, onChanged: (v) => values[i] = v.trim())),
      FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(context, values); }, child: Text(widget.action)),
    ]))),
  );
}

List<InputSpec> macroFields(Macros? m, {bool targets = false}) => [
  for (final (label,value,limit) in [
    ('Energy (kcal)', m?.kcal, targets ? 20000.0 : 1000.0),
    ('Protein (g)', m?.protein, targets ? 2000.0 : 100.0),
    ('Carbohydrate (g)', m?.carbs, targets ? 2000.0 : 100.0),
    ('Fat (g)', m?.fat, targets ? 2000.0 : 100.0),
  ]) InputSpec(label, min: targets && label.startsWith('Energy') ? 1 : 0, max: limit, initial: value == null ? '' : editableQuantity(value)),
];
Macros readMacros(List<String> values) => Macros(double.parse(values[0]), double.parse(values[1]), double.parse(values[2]), double.parse(values[3]));

class Portion {
  final Food food;
  final double grams;
  final String meal;
  const Portion(this.food, this.grams, this.meal);
}
class PortionPage extends StatefulWidget {
  final Food food;
  final String meal;
  final double grams;
  final bool editing;
  final List<String> mealNames;
  final String? actionLabel;
  final Future<void> Function(BuildContext)? editBarcode;
  const PortionPage(this.food, this.meal, {this.grams = 100, this.editing = false, this.mealNames = meals, this.actionLabel, this.editBarcode, super.key});
  @override
  State<PortionPage> createState() => _PortionState();
}
class _PortionState extends State<PortionPage> {
  late String meal = widget.meal;
  late final amount = TextEditingController(text: editableQuantity(widget.grams));
  @override
  void dispose() { amount.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final g = number(amount.text);
    final valid = g != null && g >= 0.01 && g <= 10000;
    final m = f.macros.scale(valid ? g / 100 : 0);
    return Scaffold(appBar: AppBar(title: Text(widget.actionLabel != null ? 'Plan a portion' : widget.editing ? 'Edit entry' : 'Log a portion')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
        Text(f.source, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6), Text(f.name, style: Theme.of(context).textTheme.headlineMedium),
        if (widget.editBarcode != null) Align(alignment:Alignment.centerLeft,
          child:TextButton.icon(onPressed:()=>widget.editBarcode!(context),icon:const Icon(Icons.qr_code),label:const Text('Edit linked barcode'))),
        const SizedBox(height: 24),
        TextField(controller: amount, maxLength: 12, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Weight', suffixText: 'g', counterText: '', errorText: valid ? null : 'Enter 0.01 to 10,000 g.'),
          onChanged: (_) => setState(() {})),
        if ((f.portion ?? 0) > 0 && (f.unit ?? '').isNotEmpty)
          Align(alignment: Alignment.centerLeft, child: ActionChip(label: Text('${f.unit} · ${quantity(f.portion!)} g'), onPressed: () => setState(() => amount.text = f.portion.toString()))),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(isExpanded: true, initialValue: meal, decoration: const InputDecoration(labelText: 'Meal'),
          items: [for (final name in widget.mealNames) DropdownMenuItem(value: name, child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, semanticsLabel: name))],
          onChanged: (v) => setState(() => meal = v!)),
        const SizedBox(height: 24),
        Text('${quantity(m.kcal)} kcal', style: Theme.of(context).textTheme.headlineMedium),
        Text('Protein ${quantity(m.protein)} g   ·   Carbs ${quantity(m.carbs)} g   ·   Fat ${quantity(m.fat)} g'),
        if (valid && f.fiber != null) Text('Fiber ${quantity(f.fiber! * g / 100)} g'),
        if (valid && f.sodium != null) Text('Sodium ${quantity(f.sodium! * g / 100)} mg'),
        const SizedBox(height: 24), FilledButton(onPressed: valid ? () => Navigator.pop(context, Portion(f, g, meal)) : null,
          child: Text(widget.actionLabel ?? (widget.editing ? 'Save changes' : 'Add to diary'))),
      ])));
  }
}
