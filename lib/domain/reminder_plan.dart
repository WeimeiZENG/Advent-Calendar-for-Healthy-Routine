import 'day.dart';
import 'day_record.dart';
import 'routine.dart';
import 'rules.dart';
import 'settings.dart';

/// 一条计划中的提醒。
class PlannedReminder {
  final int id;
  final DateTime at;

  /// 到提醒时还没完成的项目（不含睡眠：提醒本身就是叫你去睡觉）。
  final List<Habit> missing;

  /// 睡前流程还差几步。
  final int routineLeft;

  const PlannedReminder(this.id, this.at, this.missing, [this.routineLeft = 0]);
}

/// 计划接下来 [days] 天的晚间提醒。
///
/// 通知内容在安排时就固定了，所以每次打卡后都要重新计划：
/// 今天的提醒列出当前还没完成的项目；以后几天的提醒用于
/// 用户好几天没打开 App 的情况。
List<PlannedReminder> planReminders({
  required DateTime now,
  required AppSettings settings,
  required DayRecord Function(Day) recordFor,
  int days = 7,
}) {
  if (!settings.reminderEnabled) return const [];
  final rules = Rules(settings.rules);
  final time = settings.reminderTime;
  final today = Day.of(now);
  return [
    for (var i = 0; i < days; i++)
      if (today.addDays(i).at(time.hour, time.minute).isAfter(now))
        PlannedReminder(
          100 + i,
          today.addDays(i).at(time.hour, time.minute),
          rules
              .missingHabits(recordFor(today.addDays(i)))
              .where((h) => h != Habit.sleep)
              .toList(),
          RoutineStep.evening.length -
              recordFor(today.addDays(i)).eveningStepsDone,
        ),
  ];
}
