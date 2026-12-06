import 'cycle.dart';
import 'day.dart';
import 'day_record.dart';
import 'rules.dart';

/// 一个周期的总结：⭐ 天数、各项点亮天数、最长连续 ⭐ 天数。
class CycleSummary {
  final int starDays;
  final Map<Habit, int> habitDays;
  final int longestStarStreak;

  const CycleSummary({
    required this.starDays,
    required this.habitDays,
    required this.longestStarStreak,
  });

  /// 统计周期内到 [until]（含）为止的天数。
  factory CycleSummary.of(
    Cycle cycle,
    DayRecord Function(Day) recordFor,
    Rules rules, {
    Day? until,
  }) {
    var stars = 0;
    var streak = 0;
    var longest = 0;
    final counts = {for (final h in Habit.values) h: 0};
    for (final day in cycle.days) {
      if (until != null && day.compareTo(until) > 0) break;
      final r = recordFor(day);
      final done = rules.doneHabits(r);
      for (final h in done) {
        counts[h] = counts[h]! + 1;
      }
      if (done.length == Habit.values.length) {
        stars++;
        streak++;
        if (streak > longest) longest = streak;
      } else {
        streak = 0;
      }
    }
    return CycleSummary(
      starDays: stars,
      habitDays: counts,
      longestStarStreak: longest,
    );
  }

  /// 根据 ⭐ 天数给一句鼓励。
  String get cheer {
    if (starDays >= 20) return '太厉害了！这 24 天的你闪闪发光 ✨';
    if (starDays >= 12) return '超过一半的日子都拿到了星星，继续保持！';
    if (starDays >= 1) return '每一颗星星都是进步，下一轮会更好 💪';
    return '新的 24 天，从一个小方块开始吧 🌱';
  }
}
