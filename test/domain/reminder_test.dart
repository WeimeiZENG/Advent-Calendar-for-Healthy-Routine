import 'package:flutter_test/flutter_test.dart';
import 'package:xiaorizi/domain/day.dart';
import 'package:xiaorizi/domain/day_record.dart';
import 'package:xiaorizi/domain/meal_plan.dart';
import 'package:xiaorizi/domain/reminder_plan.dart';
import 'package:xiaorizi/domain/routine.dart';
import 'package:xiaorizi/domain/rules.dart';
import 'package:xiaorizi/domain/settings.dart';
import 'package:xiaorizi/l10n/strings.dart';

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

  group('睡眠习惯', () {
    final today = Day(2026, 12, 7);

    test('睡前流程 4 步，从入睡时间前 60 分钟开始', () {
      expect(RoutineStep.evening, [
        RoutineStep.shower,
        RoutineStep.skincare,
        RoutineStep.journal,
        RoutineStep.reading,
      ]);
      expect(RoutineStep.daytime, [RoutineStep.sunlight]);
      const bed = ClockTime(22, 0);
      expect(
        RoutineStep.shower.suggestedTime(today, bed),
        DateTime(2026, 12, 7, 21, 0),
      );
      expect(
        RoutineStep.reading.suggestedTime(today, bed),
        DateTime(2026, 12, 7, 21, 45),
      );
      expect(RoutineStep.sunlight.suggestedTime(today, bed), isNull);
      // 入睡时间过了午夜：建议时间也落在凌晨（仍属于这一天）
      expect(
        RoutineStep.reading.suggestedTime(today, const ClockTime(0, 30)),
        DateTime(2026, 12, 8, 0, 15),
      );
    });

    test('点一下完成、再点撤销；4 步全做完才算睡前流程完成', () {
      var r = DayRecord.empty(today);
      expect(r.eveningStepsDone, 0);
      r = r.toggleStep(RoutineStep.sunlight);
      expect(r.eveningStepsDone, 0);
      for (final s in RoutineStep.evening) {
        expect(r.eveningRoutineDone, isFalse);
        r = r.toggleStep(s);
      }
      expect(r.eveningRoutineDone, isTrue);
      r = r.toggleStep(RoutineStep.journal);
      expect(r.didStep(RoutineStep.journal), isFalse);
      expect(r.eveningStepsDone, 3);
    });

    test('不影响睡眠和四项达标', () {
      var r = DayRecord.empty(today);
      for (final s in RoutineStep.values) {
        r = r.toggleStep(s);
      }
      const rules = Rules(RuleSettings());
      expect(rules.doneHabits(r), isEmpty);
      expect(r.isEmpty, isFalse);
    });

    test('JSON 往返；旧记录没有 routine 字段；不认识的步骤忽略', () {
      final r = DayRecord.empty(today)
          .toggleStep(RoutineStep.reading)
          .toggleStep(RoutineStep.shower);
      final back = DayRecord.fromJson(r.toJson());
      expect(back.routine, {RoutineStep.shower, RoutineStep.reading});
      final json = r.toJson()..remove('routine');
      expect(DayRecord.fromJson(json).routine, isEmpty);
      final odd = r.toJson()..['routine'] = ['shower', 'meditate'];
      expect(DayRecord.fromJson(odd).routine, {RoutineStep.shower});
    });

    test('提醒里带上睡前流程还差几步', () {
      final r = DayRecord.empty(today).toggleStep(RoutineStep.shower);
      final plan = planReminders(
        now: DateTime(2026, 12, 7, 20, 0),
        settings: const AppSettings(),
        recordFor: (d) => d == today ? r : DayRecord.empty(d),
      );
      expect(plan.first.routineLeft, 3);
      expect(plan[1].routineLeft, 4);
      const zh = AppStrings(AppLanguage.zh);
      expect(zh.notificationBody(const [Habit.diet], 3), '还没打卡：饮食\n睡前流程还差 3 步');
      expect(zh.notificationBody(const [Habit.diet], 0), '还没打卡：饮食');
    });
  });
}
