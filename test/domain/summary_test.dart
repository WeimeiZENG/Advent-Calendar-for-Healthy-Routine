import 'package:flutter_test/flutter_test.dart';
import 'package:xiaorizi/domain/cycle.dart';
import 'package:xiaorizi/domain/day.dart';
import 'package:xiaorizi/domain/day_record.dart';
import 'package:xiaorizi/domain/meal_plan.dart';
import 'package:xiaorizi/domain/rules.dart';
import 'package:xiaorizi/domain/summary.dart';

DayRecord star(Day d) => DayRecord(
  day: d,
  bedtime: d.at(21, 30),
  eaten: allPortionIds,
  noSugar: true,
  baseExerciseDone: true,
);

void main() {
  final cycle = Cycle(Day(2026, 12, 6));

  test('统计星星天数、最长连续和各项天数', () {
    final records = {
      for (final i in [0, 1, 2, 4, 5])
        cycle.start.addDays(i): star(cycle.start.addDays(i)),
      cycle.start.addDays(3): DayRecord(
        day: cycle.start.addDays(3),
        noSugar: true,
      ),
    };
    final s = CycleSummary.of(
      cycle,
      (d) => records[d] ?? DayRecord.empty(d),
      const Rules(),
    );
    expect(s.starDays, 5);
    expect(s.longestStarStreak, 3);
    expect(s.habitDays[Habit.noSugar], 6);
    expect(s.habitDays[Habit.sleep], 5);
  });

  test('until 之后的天数不统计', () {
    final s = CycleSummary.of(
      cycle,
      star,
      const Rules(),
      until: cycle.start.addDays(9),
    );
    expect(s.starDays, 10);
    expect(CycleSummary.of(cycle, star, const Rules()).starDays, 24);
  });
}
