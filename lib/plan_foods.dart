import 'dart:math' as math;
import 'model.dart';
import 'plain_foods.dart';

enum DietFilter {
  vegetarian('Vegetarian'), vegan('Vegan'), dairy('Avoid milk'), egg('Avoid eggs'),
  gluten('Avoid gluten'), soy('Avoid soy'), peanut('Avoid peanuts'), nuts('Avoid tree nuts'),
  fish('Avoid fish'), shellfish('Avoid shellfish'), sesame('Avoid sesame');
  const DietFilter(this.label);
  final String label;
}

class PlanFood {
  final String id, label;
  final double grams;
  final Set<String> mealTypes;
  final Set<DietFilter> excludedBy;
  const PlanFood(this.id, this.label, this.grams, this.mealTypes, [this.excludedBy = const {}]);
}

const morning = {'Breakfast','Snacks'};
const mainMeals = {'Lunch','Dinner'};
const anyMeal = {'Breakfast','Lunch','Dinner','Snacks'};
const dairy = {DietFilter.vegan,DietFilter.dairy};
const egg = {DietFilter.vegan,DietFilter.egg};
const meat = {DietFilter.vegan,DietFilter.vegetarian};

// Each key identifies one reviewed USDA preparation. Unknown IDs are never
// admitted under an active ingredient filter, including recipes and OFF foods.
const reviewedFoods = [
  PlanFood('16070','Cooked lentils (dal)',160,mainMeals),
  PlanFood('16057','Chickpeas (chana), boiled',150,mainMeals),
  PlanFood('16081','Mung beans (moong), boiled',150,mainMeals),
  PlanFood('16033','Kidney beans (rajma), boiled',150,mainMeals),
  PlanFood('16015','Black beans, boiled',150,mainMeals),
  PlanFood('16426','Firm tofu',120,anyMeal,{DietFilter.soy}),
  PlanFood('16427','Regular tofu',120,mainMeals,{DietFilter.soy}),
  PlanFood('01256','Plain Greek yogurt, nonfat',170,anyMeal,dairy),
  PlanFood('01287','Plain Greek yogurt, low fat',170,anyMeal,dairy),
  PlanFood('01129','Hard-boiled egg',50,anyMeal,egg),
  PlanFood('05064','Roasted chicken breast',100,mainMeals,meat),
  PlanFood('05220','Roasted turkey breast',100,mainMeals,meat),
  PlanFood('15209','Cooked Atlantic salmon',100,mainMeals,{...meat,DietFilter.fish}),
  PlanFood('15271','Cooked shrimp',100,mainMeals,{...meat,DietFilter.shellfish}),
  PlanFood('20137','Cooked quinoa',150,mainMeals),
  PlanFood('20045','Cooked white rice',150,mainMeals),
  PlanFood('20037','Cooked brown rice',150,mainMeals),
  PlanFood('20032','Cooked millet',150,mainMeals),
  PlanFood('20010','Cooked buckwheat groats',150,anyMeal),
  PlanFood('20029','Cooked wheat couscous',150,mainMeals,{DietFilter.gluten}),
  PlanFood('20038','Oats, dry',40,morning,{DietFilter.gluten}),
  PlanFood('11510','Boiled sweet potato',130,mainMeals),
  PlanFood('11365','Boiled potato',150,mainMeals),
  PlanFood('11090','Raw broccoli',85,mainMeals),
  PlanFood('11457','Raw spinach',50,mainMeals),
  PlanFood('11529','Raw tomato',120,mainMeals),
  PlanFood('11124','Raw carrot',70,anyMeal),
  PlanFood('11205','Cucumber with peel',100,mainMeals),
  PlanFood('09037','Avocado',70,anyMeal),
  PlanFood('09040','Banana',118,morning),
  PlanFood('09003','Apple with skin',150,morning),
  PlanFood('09200','Orange',130,morning),
  PlanFood('09050','Blueberries',100,morning),
  PlanFood('09252','Pear',150,morning),
  PlanFood('09316','Strawberries',120,morning),
  PlanFood('09176','Mango',150,morning),
  PlanFood('12061','Almonds',25,anyMeal,{DietFilter.nuts}),
  PlanFood('12155','Walnuts',25,anyMeal,{DietFilter.nuts}),
  PlanFood('16087','Peanuts',25,anyMeal,{DietFilter.peanut}),
  PlanFood('12023','Sesame seeds',10,mainMeals,{DietFilter.sesame}),
  PlanFood('12006','Chia seeds',15,morning),
];
final planFoodByCode = {for (final item in reviewedFoods) 'usda:${item.id}':item};

bool allowedInPlan(String code, Set<DietFilter> filters) {
  if (filters.isEmpty) return true;
  final profile = planFoodByCode[code];
  if (profile != null) return !profile.excludedBy.any(filters.contains);
  return code.startsWith('usda:') && plainFoodIds.contains(code.substring(5));
}

class Suggestion {
  final Food food;
  final double grams, score;
  const Suggestion(this.food, this.grams, this.score);
}

List<Suggestion> suggestFoods(Iterable<Food> candidates, String meal, Set<DietFilter> filters,
    Set<String> used, Macros plannedMeal, Macros? target, {List<String> layout = meals}) {
  double weight(String name) => switch (name) {'Breakfast' => .25, 'Snacks' => .15, _ => .30};
  final share = weight(meal) / layout.fold<double>(0, (sum, name) => sum + weight(name));
  final goal = target?.scale(share);
  if (goal != null && plannedMeal.kcal >= goal.kcal) return [];
  final results = <Suggestion>[];
  for (final food in candidates) {
    final profile = planFoodByCode[food.code];
    if (profile == null || (meals.contains(meal) && !profile.mealTypes.contains(meal)) || used.contains(food.code) ||
        !allowedInPlan(food.code, filters)) continue;
    final base = profile.grams;
    if (goal == null) {
      results.add(Suggestion(food,base,0));
      continue;
    }
    Suggestion? best;
    for (final multiplier in [.75,1.0,1.25]) {
      final grams = (base * multiplier).roundToDouble();
      final sum = plannedMeal + food.macros.scale(grams/100);
      if (sum.kcal > goal.kcal) continue;
      double distance(double amount, double budget) =>
        ((amount - budget) / math.max(1, budget)).abs();
      final score = distance(sum.kcal,goal.kcal) + .6 * distance(sum.protein,goal.protein) +
          .25 * distance(sum.carbs,goal.carbs) + .25 * distance(sum.fat,goal.fat);
      if (best == null || score < best.score) best = Suggestion(food,grams,score);
    }
    if (best != null) results.add(best);
  }
  results.sort((a,b) {
    final score = a.score.compareTo(b.score);
    return score == 0 ? a.food.name.compareTo(b.food.name) : score;
  });
  return results.take(8).toList();
}
