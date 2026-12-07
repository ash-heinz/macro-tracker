import 'package:flutter/material.dart';
import 'model.dart';
import 'store.dart';

enum WeightGoal { lose('Lose weight', .9), maintain('Maintain weight', 1), gain('Gain weight', 1.1);
  const WeightGoal(this.label, this.factor);
  final String label;
  final double factor;
}

enum Activity {
  sedentary('Mostly seated', 1.4), light('Lightly active', 1.55),
  active('Active', 1.75), veryActive('Very active', 2);
  const Activity(this.label, this.factor);
  final String label;
  final double factor;
}

enum Equation { female, male }

({double maintenance, Macros target}) estimateTargets({
  required int age, required double kg, required double cm,
  required Equation equation, required Activity activity, required WeightGoal goal,
}) {
  if (age < 18 || age > 100 || !cm.isFinite || cm < 100 || cm > 250 ||
      !kg.isFinite || kg < 30 || kg > 350) {
    throw const FormatException('Check age, height and weight.');
  }
  final bmi = kg / ((cm / 100) * (cm / 100));
  if (goal == WeightGoal.lose && bmi < 18.5) {
    throw const FormatException('A weight-loss target is unavailable at this height and weight.');
  }
  final resting = 10 * kg + 6.25 * cm - 5 * age + (equation == Equation.male ? 5 : -161);
  final maintenance = resting * activity.factor;
  final kcal = (maintenance * goal.factor).roundToDouble();
  if (kcal < 1200 || kcal > 6000) {
    throw const FormatException('This estimate is outside the calculator range. Use an individually advised target.');
  }
  return (maintenance: maintenance, target: Macros(kcal,
    (kcal * .20 / 4).roundToDouble(), (kcal * .50 / 4).roundToDouble(), (kcal * .30 / 9).roundToDouble()));
}

class CalorieCalculator extends StatefulWidget {
  final DiaryStore store;
  final String day;
  final bool hasOverride;
  const CalorieCalculator(this.store, this.day, {this.hasOverride = false, super.key});
  @override
  State<CalorieCalculator> createState() => _CalculatorState();
}

class _CalculatorState extends State<CalorieCalculator> {
  final form = GlobalKey<FormState>();
  final age = TextEditingController(), kg = TextEditingController(), cm = TextEditingController();
  Equation? equation;
  Activity activity = Activity.sedentary;
  WeightGoal goal = WeightGoal.maintain;
  ({double maintenance, Macros target})? result;
  late bool onlyDay = widget.hasOverride;
  bool saving = false;
  String? error;

  @override
  void dispose() { age.dispose(); kg.dispose(); cm.dispose(); super.dispose(); }

  void changed() => setState(() { result = null; error = null; });

  void calculate() {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    try {
      final value = estimateTargets(age: int.parse(age.text.trim()), kg: double.parse(kg.text.trim()),
        cm: double.parse(cm.text.trim()), equation: equation!, activity: activity, goal: goal);
      setState(() { result = value; error = null; });
    } on FormatException catch (e) {
      setState(() { result = null; error = e.message; });
    }
  }

  Future<void> apply() async {
    final target = result?.target;
    if (saving || target == null) return;
    setState(() => saving = true);
    try {
      await widget.store.setTargets(target, day: onlyDay ? widget.day : null);
      if (mounted) Navigator.pop(context, onlyDay ? 'Targets saved for ${widget.day}.' : widget.hasOverride ? 'Daily default saved. ${widget.day} keeps its own target.' : 'Daily default targets saved.');
    } catch (_) {
      if (mounted) setState(() { saving = false; error = 'Could not save targets. Try again.'; });
    }
  }

  Widget numeric(String label, TextEditingController controller, double min, double max, {bool whole = false}) =>
    Padding(padding: const EdgeInsets.only(bottom: 14), child: TextFormField(
      controller: controller, keyboardType: TextInputType.numberWithOptions(decimal: !whole),
      decoration: InputDecoration(labelText: label), onChanged: (_) => changed(),
      validator: (s) {
        final value = number(s?.trim());
        if (value == null || value < min || value > max || (whole && int.tryParse(s!.trim()) == null)) {
          return 'Enter ${whole ? 'a whole number' : 'a value'} from ${min.round()} to ${max.round()}.';
        }
        return null;
      }));

  @override
  Widget build(BuildContext context) {
    final m = result?.target;
    return Scaffold(appBar: AppBar(title: const Text('Calorie calculator')), body: SafeArea(child: Form(key: form,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Estimate a starting intake for adults. Pregnancy, breastfeeding and medical nutrition plans need individualized targets.'),
        const SizedBox(height: 20), numeric('Age (years)', age, 18, 100, whole: true),
        numeric('Height (cm)', cm, 100, 250), numeric('Weight (kg)', kg, 30, 350),
        DropdownButtonFormField<Equation>(decoration: const InputDecoration(labelText: 'Sex used in equation'),
          items: const [DropdownMenuItem(value: Equation.female, child: Text('Female')), DropdownMenuItem(value: Equation.male, child: Text('Male'))],
          validator: (v) => v == null ? 'Choose an equation.' : null,
          onChanged: (v) { equation = v; changed(); }),
        const SizedBox(height: 14),
        DropdownButtonFormField<Activity>(initialValue: activity, decoration: const InputDecoration(labelText: 'Typical activity'),
          items: [for (final a in Activity.values) DropdownMenuItem(value: a, child: Text(a.label))],
          onChanged: (v) { activity = v!; changed(); }),
        const SizedBox(height: 14),
        DropdownButtonFormField<WeightGoal>(initialValue: goal, decoration: const InputDecoration(labelText: 'Goal'),
          items: [for (final g in WeightGoal.values) DropdownMenuItem(value: g, child: Text(g.label))],
          onChanged: (v) { goal = v!; changed(); }),
        const SizedBox(height: 16), FilledButton.tonal(onPressed: saving ? null : calculate, child: const Text('Calculate')),
        if (error != null) Semantics(liveRegion: true, child: Text(error!)),
        if (m != null) ...[
          const SizedBox(height: 16),
          Text('${quantity(m.kcal)} kcal per day', style: Theme.of(context).textTheme.headlineSmall),
          Text('Estimated maintenance · ${result!.maintenance.round()} kcal'),
          Text('Protein ${quantity(m.protein)} g · Carbs ${quantity(m.carbs)} g · Fat ${quantity(m.fat)} g'),
          const SizedBox(height: 8),
          const Text('Mifflin–St Jeor resting energy × activity. Loss uses 10% below maintenance and gain uses 10% above. Starting split by energy: 20% protein, 50% carbs, 30% fat.'),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Only for ${widget.day}'), subtitle: const Text('Off updates the default for dates without an override.'), value: onlyDay,
            onChanged: saving ? null : (v) => setState(() => onlyDay = v)),
          FilledButton(onPressed: saving ? null : apply, child: const Text('Use as targets')),
        ],
      ]))));
  }
}
