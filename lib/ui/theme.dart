import 'package:material_ui/material_ui.dart';

import '../domain/rules.dart';

/// 小日子的配色：奶油黄背景、暖橙主色，四个习惯各有一种颜色。
abstract final class AppColors {
  static const background = Color(0xFFFFF4DE);
  static const backgroundBottom = Color(0xFFFFEDCB);
  static const card = Color(0xF2FFFFFF);
  static const cardShadow = Color(0xFFFFE0A6);
  static const primary = Color(0xFFFF9F1C);
  static const primaryDark = Color(0xFFF28C00);
  static const textBrown = Color(0xFF7A4E14);
  static const textSoft = Color(0xFFB07A2A);
  static const chip = Color(0xFFFFF3DC);
}

/// 一个习惯的配色：浅色（方块底色）和深色（立体阴影、文字）。
class HabitColors {
  final Color light;
  final Color dark;
  const HabitColors(this.light, this.dark);
}

const Map<Habit, HabitColors> habitColors = {
  Habit.sleep: HabitColors(Color(0xFF7EC8F2), Color(0xFF3E9BD1)),
  Habit.diet: HabitColors(Color(0xFF8ED46B), Color(0xFF5AAE37)),
  Habit.exercise: HabitColors(Color(0xFFFFA94D), Color(0xFFE8801A)),
  Habit.noSugar: HabitColors(Color(0xFFFF9EBB), Color(0xFFE8648D)),
};

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: AppColors.background,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textBrown,
      centerTitle: true,
      elevation: 0,
    ),
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: AppColors.textBrown,
      displayColor: AppColors.textBrown,
    ),
  );
}

const weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
