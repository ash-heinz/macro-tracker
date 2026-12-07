import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/plan_foods.dart';

void main() {
  test('every available ingredient filter excludes a representative food', () {
    for (final pair in {
      DietFilter.vegetarian:'05064', DietFilter.vegan:'01256', DietFilter.dairy:'01287',
      DietFilter.egg:'01129', DietFilter.gluten:'20029', DietFilter.soy:'16426',
      DietFilter.peanut:'16087', DietFilter.nuts:'12061', DietFilter.fish:'15209',
      DietFilter.shellfish:'15271', DietFilter.sesame:'12023',
    }.entries) {
      expect(allowedInPlan('usda:${pair.value}',{pair.key}),isFalse,reason:pair.key.label);
      expect(allowedInPlan('recipe:unknown',{pair.key}),isFalse);
      expect(allowedInPlan('usda:16070',{pair.key}),isTrue);
    }
  });
}
