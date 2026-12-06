/// 三餐标准：每一份食物是一个可以点的方块。
enum Meal {
  breakfast('早餐'),
  lunch('午餐'),
  dinner('晚餐');

  final String label;
  const Meal(this.label);
}

enum FoodKind {
  protein('蛋白质', '🥩'),
  veg('蔬菜', '🥬'),
  carb('碳水', '🍚');

  final String label;
  final String emoji;
  const FoodKind(this.label, this.emoji);
}

/// 一份食物（一个方块）。
class Portion {
  final Meal meal;
  final int index;
  final FoodKind kind;
  final String amount;

  const Portion(this.meal, this.index, this.kind, this.amount);

  /// 存储用的唯一标识，例如 `lunch.2`。
  String get id => '${meal.name}.$index';
}

/// 早餐：蛋白质 100g + 碳水 50g；
/// 午餐、晚餐：蛋白质 100g + 蔬菜 125g × 2 + 碳水 50g。
const Map<Meal, List<Portion>> mealPlan = {
  Meal.breakfast: [
    Portion(Meal.breakfast, 0, FoodKind.protein, '100g'),
    Portion(Meal.breakfast, 1, FoodKind.carb, '50g'),
  ],
  Meal.lunch: [
    Portion(Meal.lunch, 0, FoodKind.protein, '100g'),
    Portion(Meal.lunch, 1, FoodKind.veg, '125g'),
    Portion(Meal.lunch, 2, FoodKind.veg, '125g'),
    Portion(Meal.lunch, 3, FoodKind.carb, '50g'),
  ],
  Meal.dinner: [
    Portion(Meal.dinner, 0, FoodKind.protein, '100g'),
    Portion(Meal.dinner, 1, FoodKind.veg, '125g'),
    Portion(Meal.dinner, 2, FoodKind.veg, '125g'),
    Portion(Meal.dinner, 3, FoodKind.carb, '50g'),
  ],
};

/// 全部份数的标识。
final Set<String> allPortionIds = {
  for (final portions in mealPlan.values)
    for (final p in portions) p.id,
};
