/// 「一天」的定义：一个记录日从当天 03:00 开始，到次日 03:00 结束。
/// 凌晨 03:00 之前的时间都归到前一天。
const int dayCutoffHour = 3;

/// 一个记录日，只包含年月日（没有时分秒）。
class Day implements Comparable<Day> {
  final int year;
  final int month;
  final int day;

  Day(int year, int month, int day)
      : this._fromDate(DateTime(year, month, day));

  Day._fromDate(DateTime d)
      : year = d.year,
        month = d.month,
        day = d.day;

  /// 某个时刻属于哪一个记录日（考虑凌晨 3 点分界）。
  factory Day.of(DateTime moment) =>
      Day._fromDate(moment.subtract(const Duration(hours: dayCutoffHour)));

  /// 当前时刻所在的记录日。
  factory Day.today() => Day.of(DateTime.now());

  /// 解析 `2026-12-06` 格式的字符串。
  factory Day.parse(String key) {
    final parts = key.split('-').map(int.parse).toList();
    return Day(parts[0], parts[1], parts[2]);
  }

  /// 这个记录日开始的时刻（当天 03:00）。
  DateTime get start => DateTime(year, month, day, dayCutoffHour);

  /// 当天某个钟点对应的时刻。凌晨 3 点之前的钟点算作次日凌晨。
  /// 例：Day(2026,12,5).at(22,0) = 12 月 5 日 22:00；
  ///     Day(2026,12,5).at(0,30) = 12 月 6 日 00:30。
  DateTime at(int hour, int minute) {
    final nextDay = hour < dayCutoffHour ? 1 : 0;
    return DateTime(year, month, day + nextDay, hour, minute);
  }

  Day addDays(int n) => Day(year, month, day + n);

  /// 两个记录日相差几天（other 到 this）。
  int differenceInDays(Day other) =>
      DateTime.utc(year, month, day)
          .difference(DateTime.utc(other.year, other.month, other.day))
          .inDays;

  /// 星期几，1 = 周一 … 7 = 周日。
  int get weekday => DateTime(year, month, day).weekday;

  /// 存储用的键，例如 `2026-12-06`。
  String get key =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(Day other) => key.compareTo(other.key);

  @override
  bool operator ==(Object other) => other is Day && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => key;
}
