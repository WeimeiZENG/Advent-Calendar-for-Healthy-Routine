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
}
