import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/calculator.dart';

void main() {
  test('maintenance and goal adjustments use the selected body details', () {
    for (final goal in WeightGoal.values) {
      final r = estimateTargets(age: 30, kg: 80, cm: 180, equation: Equation.male,
        activity: Activity.sedentary, goal: goal);
      expect(r.maintenance, closeTo(2492, .001));
      expect(r.target.kcal, (2492 * goal.factor).round());
      final m = r.target;
      expect((4*m.protein + 4*m.carbs + 9*m.fat - m.kcal).abs(), lessThanOrEqualTo(9));
    }
    expect(() => estimateTargets(age: 16, kg: 80, cm: 180, equation: Equation.male,
      activity: Activity.active, goal: WeightGoal.lose), throwsFormatException);
  });
}
