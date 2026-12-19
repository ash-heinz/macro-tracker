import 'package:flutter/material.dart';
import 'forms.dart';
import 'model.dart';

class TargetEditor extends StatefulWidget {
  final Macros? initial;
  final String detail;
  final List<String>? meals;
  final Entry? entry;
  const TargetEditor(this.initial, this.detail, {super.key}) : meals = null, entry = null;
  TargetEditor.quickAdd(List<String> names, {this.entry, super.key})
    : meals = names, initial = entry?.macros, detail = 'Enter totals for the portion you ate.';

  @override
  State<TargetEditor> createState() => _TargetEditorState();
}

class _TargetEditorState extends State<TargetEditor> {
  bool get quick => widget.meals != null;
  late String meal = widget.entry?.meal ?? widget.meals!.first;
  late String label = widget.entry?.food.name ?? '';
  final form = GlobalKey<FormState>();
  late final fields = macroFields(widget.initial, targets: true);
  late final inputs = fields.map((field) => TextEditingController(text: field.initial)).toList();

  void updateEnergy() {
    final grams = inputs.skip(1).map((input) => quick && input.text.trim().isEmpty ? 0.0 : number(input.text)).toList();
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
    appBar: AppBar(title: Text(quick ? (widget.entry == null ? 'Quick add' : 'Edit quick entry') : 'Daily targets')),
    body: SafeArea(child: Form(key: form, child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment:CrossAxisAlignment.stretch, children: [
      Text(widget.detail),
      const SizedBox(height: 16),
      if (quick) ...[
        DropdownButtonFormField<String>(initialValue:meal, isExpanded:true,
          decoration:const InputDecoration(labelText:'Meal'),
          items:[for(final name in widget.meals!) DropdownMenuItem(value:name,child:Text(name,overflow:TextOverflow.ellipsis))],
          onChanged:(v) { if (v!=null) meal=v; }),
        const SizedBox(height:16),
        TextFormField(initialValue:label, maxLength:100, onChanged:(v)=>label=v,
          decoration:const InputDecoration(labelText:'Label (optional)', counterText:'')),
        const SizedBox(height:16),
      ],
      for (final index in [1, 2, 3, 0]) Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(controller: inputs[index], maxLength: 16,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: fields[index].label, counterText: '',
            helperMaxLines: 3, helperText: index == 0 ? quick ? 'Changing grams updates calories. Blank macros count as zero. Enter calories last to override.' : 'Editing macros updates calories. You can also enter a calorie target directly.' : null),
          validator: (value) => quick && index != 0 && (value ?? '').trim().isEmpty ? null : fields[index].validate(value),
          onChanged: index == 0 ? null : (_) => updateEnergy())),
      FilledButton(onPressed: () {
        if (!form.currentState!.validate()) return;
        final values = readMacros(inputs.map((i) => i.text.trim().isEmpty ? '0' : i.text.trim()).toList());
        if (quick) {
          Navigator.pop(context, (meal:meal, label:label, totals:values));
        } else {
          Navigator.pop(context, values);
        }
      }, child: Text(quick ? (widget.entry == null ? 'Add to diary' : 'Save changes') : 'Save targets')),
    ])))),
  );
}
