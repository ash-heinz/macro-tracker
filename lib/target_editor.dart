import 'package:flutter/material.dart';
import 'forms.dart';
import 'model.dart';

class TargetEditor extends StatefulWidget {
  final Macros? initial;
  final String detail;
  const TargetEditor(this.initial, this.detail, {super.key});

  @override
  State<TargetEditor> createState() => _TargetEditorState();
}

class _TargetEditorState extends State<TargetEditor> {
  final form = GlobalKey<FormState>();
  late final fields = macroFields(widget.initial, targets: true);
  late final inputs = fields.map((field) => TextEditingController(text: field.initial)).toList();

  void updateEnergy() {
    final grams = inputs.skip(1).map((input) => number(input.text)).toList();
    if (grams.any((value) => value == null)) {
      inputs.first.clear();
      return;
    }
    final kcal = 4 * grams[0]! + 4 * grams[1]! + 9 * grams[2]!;
    inputs.first.text = editableQuantity(kcal);
  }

  @override
  void dispose() {
    for (final input in inputs) { input.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daily targets')),
    body: SafeArea(child: Form(key: form, child: ListView(padding: const EdgeInsets.all(20), children: [
      Text(widget.detail),
      const SizedBox(height: 16),
      for (final index in [1, 2, 3, 0]) Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(controller: inputs[index], maxLength: 16,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: fields[index].label, counterText: '',
            helperMaxLines: 3, helperText: index == 0 ? 'Editing macros updates calories. You can also enter a calorie target directly.' : null),
          validator: fields[index].validate,
          onChanged: index == 0 ? null : (_) => updateEnergy())),
      FilledButton(onPressed: () {
        if (form.currentState!.validate()) Navigator.pop(context, readMacros(inputs.map((i) => i.text.trim()).toList()));
      }, child: const Text('Save targets')),
    ]))),
  );
}
