import 'day.dart';

/// 一个周期的天数。
const int cycleLength = 24;

/// 一个 24 天周期。
class Cycle {
  final Day start;
  const Cycle(this.start);

  Day get end => start.addDays(cycleLength - 1);

  /// 周期内的全部 24 天。
  List<Day> get days => [
    for (var i = 0; i < cycleLength; i++) start.addDays(i),
  ];

  bool contains(Day d) => d.compareTo(start) >= 0 && d.compareTo(end) <= 0;

  /// 某天是第几天（1～24）；不在周期内返回 null。
  int? dayNumber(Day d) => contains(d) ? d.differenceInDays(start) + 1 : null;

  /// 周期是否已经结束（今天已经过了第 24 天）。
  bool isFinished(Day today) => today.compareTo(end) > 0;
}
