import 'package:flutter_test/flutter_test.dart';
import 'package:xiaorizi/domain/day.dart';
import 'package:xiaorizi/domain/day_record.dart';
import 'package:xiaorizi/domain/meal_plan.dart';
import 'package:xiaorizi/domain/reminder_plan.dart';
import 'package:xiaorizi/domain/rules.dart';
import 'package:xiaorizi/domain/settings.dart';

void main() {
  group('设置', () {
    test('默认提醒时间 = 标准入睡时间前 30 分钟', () {
      expect(const AppSettings().reminderTime, const ClockTime(21, 30));
      const late = AppSettings(
        rules: RuleSettings(bedtimeTarget: ClockTime(0, 15)),
      );
      expect(late.reminderTime, const ClockTime(23, 45));
    });
    test('自定义提醒时间优先', () {
      const s = AppSettings(customReminderTime: ClockTime(21, 0));
      expect(s.reminderTime, const ClockTime(21, 0));
    });
    test('旧版本的设置（只有入睡时间）能读出来', () {
      final s = AppSettings.fromJson({'bedtimeHour': 22, 'bedtimeMinute': 30});
      expect(s.bedtimeTarget, const ClockTime(22, 30));
      expect(s.reminderEnabled, isTrue);
      expect(s.language, AppLanguage.zh);
      expect(s.reminderTime, const ClockTime(22, 0));
    });
    test('JSON 往返', () {
      const s = AppSettings(
        reminderEnabled: false,
        customReminderTime: ClockTime(20, 45),
        language: AppLanguage.en,
      );
      final back = AppSettings.fromJson(s.toJson());
      expect(back.toJson(), s.toJson());
    });
  });

  group('晚间提醒计划', () {
    final today = Day(2026, 12, 7);

    test('今天 21:30 之前：安排今天起 7 天', () {
      final plan = planReminders(
        now: DateTime(2026, 12, 7, 20, 0),
        settings: const AppSettings(),
        recordFor: DayRecord.empty,
      );
      expect(plan.length, 7);
      expect(plan.first.at, DateTime(2026, 12, 7, 21, 30));
      expect(plan.last.at, DateTime(2026, 12, 13, 21, 30));
    });
    test('今天已过提醒时间：从明天开始', () {
      final plan = planReminders(
        now: DateTime(2026, 12, 7, 22, 0),
        settings: const AppSettings(),
        recordFor: DayRecord.empty,
      );
      expect(plan.first.at, DateTime(2026, 12, 8, 21, 30));
    });
    test('只列出还没完成的项目，不含睡眠', () {
      final done = DayRecord(day: today, eaten: allPortionIds, noSugar: true);
      final plan = planReminders(
        now: DateTime(2026, 12, 7, 20, 0),
        settings: const AppSettings(),
        recordFor: (d) => d == today ? done : DayRecord.empty(d),
      );
      expect(plan.first.missing, [Habit.exercise]);
      expect(plan[1].missing, [Habit.diet, Habit.exercise, Habit.noSugar]);
    });
    test('关闭提醒时不安排', () {
      expect(
        planReminders(
          now: DateTime(2026, 12, 7, 20, 0),
          settings: const AppSettings(reminderEnabled: false),
          recordFor: DayRecord.empty,
        ),
        isEmpty,
      );
    });
  });
}
