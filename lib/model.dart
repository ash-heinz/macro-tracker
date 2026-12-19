const meals = ['Breakfast', 'Lunch', 'Dinner', 'Snacks'];

String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

DateTime offsetDay(DateTime day, int offset) =>
    DateTime(day.year, day.month, day.day + offset);

double? number(Object? value) {
  final n = double.tryParse(value?.toString() ?? '');
  return n != null && n.isFinite && n >= 0 ? n : null;
}

String quantity(num n) =>
    n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);

class Macros {
  final double kcal, protein, carbs, fat;
  const Macros(this.kcal, this.protein, this.carbs, this.fat);
  const Macros.zero() : this(0, 0, 0, 0);
  Macros scale(double factor) => Macros(kcal * factor, protein * factor, carbs * factor, fat * factor);
  Macros operator +(Macros b) => Macros(kcal + b.kcal, protein + b.protein, carbs + b.carbs, fat + b.fat);
  Map<String, Object?> get fields => {'kcal': kcal, 'protein': protein, 'carbs': carbs, 'fat': fat};
  factory Macros.from(Map<String, Object?> row) =>
      Macros(number(row['kcal'])!, number(row['protein'])!, number(row['carbs'])!, number(row['fat'])!);
}

class Food {
  final String code, name, source;
  final Macros macros;
  static const quickCode = 'quick:portion';
  bool get isQuick => code == quickCode;
  final double? fiber, sodium, portion;
  final String? unit;
  const Food(this.code, this.name, this.source, this.macros, {this.fiber, this.sodium, this.portion, this.unit});
  Map<String, Object?> get fields => {
    'code': code, 'name': name, 'source': source, ...macros.fields,
    'fiber': fiber, 'sodium': sodium, 'portion': portion, 'unit': unit,
  };
  factory Food.from(Map<String, Object?> r, {bool usda = false}) => Food(
    usda ? 'usda:${r['code']}' : r['code'] as String,
    r['name'] as String, usda ? 'USDA SR28' : r['source'] as String,
    Macros.from(r), fiber: number(r['fiber']), sodium: number(r['sodium']),
    portion: number(r['portion']), unit: r['unit'] as String?,
  );
}

class Entry {
  final int id;
  final String meal;
  final Food food;
  final double grams;
  const Entry(this.id, this.meal, this.food, this.grams);
  Macros get macros => food.macros.scale(grams / 100);
}

Macros total(Iterable<Entry> entries) =>
    entries.fold(const Macros.zero(), (sum, entry) => sum + entry.macros);

bool validBarcode(String value) => RegExp(r'^(?:\d{8}|\d{12,14})$').hasMatch(value);

String editableQuantity(double n) => n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toString();

class Portion {
  final Food food;
  final double grams;
  final String meal;
  const Portion(this.food, this.grams, this.meal);
}
