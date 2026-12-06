import 'day_record.dart';

/// 一天中的一个钟点，例如 22:00。
class ClockTime {
  final int hour;
  final int minute;
  const ClockTime(this.hour, this.minute);

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is ClockTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => hour * 60 + minute;
}

/// 日历上的四个颜色项。
enum Habit {
  sleep('睡眠'),
  diet('饮食'),
  exercise('运动'),
  noSugar('戒糖');

  final String label;
  const Habit(this.label);
}

/// 用户可调整的规则设置。
class RuleSettings {
  /// 标准入睡时间，入睡时间不晚于它就算达标。
  final ClockTime bedtimeTarget;

  const RuleSettings({this.bedtimeTarget = const ClockTime(22, 0)});

  Map<String, Object?> toJson() => {
    'bedtimeHour': bedtimeTarget.hour,
    'bedtimeMinute': bedtimeTarget.minute,
  };

  factory RuleSettings.fromJson(Map<String, Object?> json) => RuleSettings(
    bedtimeTarget: ClockTime(
      json['bedtimeHour'] as int? ?? 22,
      json['bedtimeMinute'] as int? ?? 0,
    ),
  );
}

/// 打卡达标判定。
class Rules {
  final RuleSettings settings;
  const Rules([this.settings = const RuleSettings()]);

  /// 睡眠达标：入睡时间不晚于标准入睡时间（只看入睡，不看起床）。
  bool sleepDone(DayRecord r) {
    final bedtime = r.bedtime;
    if (bedtime == null) return false;
    final target = r.day.at(
      settings.bedtimeTarget.hour,
      settings.bedtimeTarget.minute,
    );
    return !bedtime.isAfter(target);
  }

  /// 补偿方块全部完成（没吃超时自然为真）。
  bool compensationDone(DayRecord r) => r.compensationDone >= r.overeatCount;

  /// 饮食达标：三餐所有方块都完成，并且吃超的部分都已补偿。
  bool dietDone(DayRecord r) => r.allMealsDone && compensationDone(r);

  /// 运动达标：运动栏所有方块（基础 + 补偿）都已完成。
  bool exerciseDone(DayRecord r) => r.baseExerciseDone && compensationDone(r);

  bool noSugarDone(DayRecord r) => r.noSugar;

  bool isDone(Habit h, DayRecord r) => switch (h) {
    Habit.sleep => sleepDone(r),
    Habit.diet => dietDone(r),
    Habit.exercise => exerciseDone(r),
    Habit.noSugar => noSugarDone(r),
  };

  Set<Habit> doneHabits(DayRecord r) => {
    for (final h in Habit.values)
      if (isDone(h, r)) h,
  };

  /// 四项全部完成（日历上显示星星）。
  bool allDone(DayRecord r) => doneHabits(r).length == Habit.values.length;

  /// 还没完成的项目（用于晚间提醒）。
  List<Habit> missingHabits(DayRecord r) => [
    for (final h in Habit.values)
      if (!isDone(h, r)) h,
  ];
}
