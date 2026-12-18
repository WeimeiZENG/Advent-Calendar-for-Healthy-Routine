import 'day.dart';
import 'rules.dart';

/// 睡眠习惯的小方块：白天 1 个，睡前流程 4 个。
/// 只是加分项，不影响睡眠是否达标；睡前流程全做完时，日历上显示 🌙。
enum RoutineStep {
  sunlight('☀️', null),
  shower('🛁', 60),
  skincare('🧴', 45),
  journal('📔', 30),
  reading('📖', 15);

  final String emoji;

  /// 建议在标准入睡时间前多少分钟做；null 表示白天任意时间。
  final int? minutesBeforeBed;

  const RoutineStep(this.emoji, this.minutesBeforeBed);

  bool get isEvening => minutesBeforeBed != null;

  /// 这一步在某一天的建议时间（跟随标准入睡时间）。
  DateTime? suggestedTime(Day day, ClockTime bedtime) {
    final m = minutesBeforeBed;
    if (m == null) return null;
    return day.at(bedtime.hour, bedtime.minute).subtract(Duration(minutes: m));
  }

  static List<RoutineStep> get evening =>
      values.where((s) => s.isEvening).toList();
  static List<RoutineStep> get daytime =>
      values.where((s) => !s.isEvening).toList();
}
