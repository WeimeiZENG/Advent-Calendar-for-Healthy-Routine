import 'package:flutter_test/flutter_test.dart';
import 'package:xiaorizi/domain/cycle.dart';
import 'package:xiaorizi/domain/day.dart';
import 'package:xiaorizi/domain/day_record.dart';
import 'package:xiaorizi/domain/meal_plan.dart';
import 'package:xiaorizi/domain/rules.dart';

void main() {
  group('Day（凌晨 3 点分界）', () {
    test('22:00 属于当天', () {
      expect(Day.of(DateTime(2026, 12, 5, 22, 0)), Day(2026, 12, 5));
    });
    test('00:05 属于前一天', () {
      expect(Day.of(DateTime(2026, 12, 6, 0, 5)), Day(2026, 12, 5));
    });
    test('02:59 属于前一天，03:00 属于当天', () {
      expect(Day.of(DateTime(2026, 12, 6, 2, 59)), Day(2026, 12, 5));
      expect(Day.of(DateTime(2026, 12, 6, 3, 0)), Day(2026, 12, 6));
    });
    test('跨月、跨年', () {
      expect(Day.of(DateTime(2027, 1, 1, 1, 0)), Day(2026, 12, 31));
      expect(Day(2026, 12, 31).addDays(1), Day(2027, 1, 1));
    });
    test('at：凌晨钟点算作次日', () {
      expect(Day(2026, 12, 5).at(0, 30), DateTime(2026, 12, 6, 0, 30));
      expect(Day(2026, 12, 5).at(22, 0), DateTime(2026, 12, 5, 22, 0));
    });
    test('key 往返', () {
      expect(Day.parse(Day(2026, 3, 7).key), Day(2026, 3, 7));
      expect(Day(2026, 3, 7).key, '2026-03-07');
    });
  });

  group('睡眠（只看入睡时间 ≤ 22:00）', () {
    const rules = Rules();
    final day = Day(2026, 12, 5);
    DayRecord bed(DateTime t) => DayRecord(day: day, bedtime: t);

    test('没记录不达标', () {
      expect(rules.sleepDone(DayRecord.empty(day)), isFalse);
    });
    test('22:00 达标', () {
      expect(rules.sleepDone(bed(DateTime(2026, 12, 5, 22, 0))), isTrue);
    });
    test('21:30 达标', () {
      expect(rules.sleepDone(bed(DateTime(2026, 12, 5, 21, 30))), isTrue);
    });
    test('22:05 不达标', () {
      expect(rules.sleepDone(bed(DateTime(2026, 12, 5, 22, 5))), isFalse);
    });
    test('次日 00:05 不达标', () {
      expect(rules.sleepDone(bed(DateTime(2026, 12, 6, 0, 5))), isFalse);
    });
    test('起床时间不影响判定', () {
      final r = DayRecord(
        day: day,
        bedtime: DateTime(2026, 12, 5, 21, 50),
        wakeTime: DateTime(2026, 12, 6, 9, 0),
      );
      expect(rules.sleepDone(r), isTrue);
    });
    test('标准入睡时间可以设置为 23:30', () {
      const late = Rules(RuleSettings(bedtimeTarget: ClockTime(23, 30)));
      expect(late.sleepDone(bed(DateTime(2026, 12, 5, 23, 10))), isTrue);
      expect(late.sleepDone(bed(DateTime(2026, 12, 5, 23, 40))), isFalse);
    });
    test('标准入睡时间设置为 00:30 时，00:10 达标', () {
      const veryLate = Rules(RuleSettings(bedtimeTarget: ClockTime(0, 30)));
      expect(veryLate.sleepDone(bed(DateTime(2026, 12, 6, 0, 10))), isTrue);
      expect(veryLate.sleepDone(bed(DateTime(2026, 12, 6, 0, 40))), isFalse);
    });
  });

  group('饮食', () {
    const rules = Rules();
    final day = Day(2026, 12, 5);
    final meals = DayRecord(day: day, eaten: allPortionIds);

    test('三餐份数：早餐 2 块，午餐、晚餐各 4 块', () {
      expect(mealPlan[Meal.breakfast]!.length, 2);
      expect(mealPlan[Meal.lunch]!.length, 4);
      expect(mealPlan[Meal.dinner]!.length, 4);
      expect(allPortionIds.length, 10);
    });
    test('所有方块都完成才达标', () {
      expect(rules.dietDone(meals), isTrue);
      final missingVeg = meals.togglePortion(mealPlan[Meal.lunch]![2]);
      expect(rules.dietDone(missingVeg), isFalse);
      expect(missingVeg.mealDone(Meal.lunch), isFalse);
      expect(missingVeg.mealDone(Meal.breakfast), isTrue);
    });
    test('点两下同一个方块等于撤销', () {
      final p = mealPlan[Meal.breakfast]![0];
      final r = DayRecord.empty(day).togglePortion(p);
      expect(r.isEaten(p), isTrue);
      expect(r.togglePortion(p).isEaten(p), isFalse);
    });
    test('未知的份数标识会被忽略', () {
      expect(DayRecord(day: day, eaten: {'snack.9'}).eaten, isEmpty);
    });
    test('吃超未补偿不达标，补偿后达标', () {
      final over = meals.copyWith(overeatCount: 2);
      expect(rules.dietDone(over), isFalse);
      expect(rules.dietDone(over.copyWith(compensationDone: 1)), isFalse);
      expect(rules.dietDone(over.copyWith(compensationDone: 2)), isTrue);
    });
    test('戒糖单独判定，不影响饮食', () {
      expect(rules.noSugarDone(meals), isFalse);
      expect(rules.dietDone(meals), isTrue);
      expect(rules.noSugarDone(meals.copyWith(noSugar: true)), isTrue);
    });
  });

  group('运动方块', () {
    const rules = Rules();
    final day = Day(2026, 12, 5);

    test('没吃超：1 个基础方块', () {
      final r = DayRecord.empty(day);
      expect(r.exerciseTileCount, 1);
      expect(rules.exerciseDone(r), isFalse);
      expect(rules.exerciseDone(r.copyWith(baseExerciseDone: true)), isTrue);
    });
    test('吃超 1 份：2 个方块，都完成才达标', () {
      final r = DayRecord(day: day, overeatCount: 1, baseExerciseDone: true);
      expect(r.exerciseTileCount, 2);
      expect(rules.exerciseDone(r), isFalse);
      expect(rules.exerciseDone(r.copyWith(compensationDone: 1)), isTrue);
    });
    test('只完成补偿、没做基础方块不达标', () {
      final r = DayRecord(day: day, overeatCount: 1, compensationDone: 1);
      expect(rules.exerciseDone(r), isFalse);
    });
    test('减少吃超份数时，已完成的补偿数随之收回', () {
      final r = DayRecord(
        day: day,
        overeatCount: 2,
        compensationDone: 2,
      ).copyWith(overeatCount: 1);
      expect(r.compensationDone, 1);
    });
    test('吃超份数不会小于 0', () {
      expect(DayRecord(day: day, overeatCount: -1).overeatCount, 0);
    });
    test('周一、周三默认肌肉训练，其余默认有氧', () {
      // 2026-12-07 是周一
      expect(
        DayRecord.empty(Day(2026, 12, 7)).baseExerciseType,
        ExerciseType.muscle,
      );
      expect(
        DayRecord.empty(Day(2026, 12, 8)).baseExerciseType,
        ExerciseType.aerobic,
      );
      expect(
        DayRecord.empty(Day(2026, 12, 9)).baseExerciseType,
        ExerciseType.muscle,
      );
      expect(
        DayRecord.empty(Day(2026, 12, 6)).baseExerciseType,
        ExerciseType.aerobic,
      );
    });
    test('用户可以切换基础方块类型', () {
      final r = DayRecord.empty(Day(2026, 12, 7))
          .copyWith(baseExerciseChoice: () => ExerciseType.aerobic);
      expect(r.baseExerciseType, ExerciseType.aerobic);
    });
  });

  group('四项汇总', () {
    const rules = Rules();
    final day = Day(2026, 12, 5);

    test('全部完成显示星星', () {
      final r = DayRecord(
        day: day,
        bedtime: DateTime(2026, 12, 5, 21, 45),
        eaten: allPortionIds,
        noSugar: true,
        baseExerciseDone: true,
      );
      expect(rules.allDone(r), isTrue);
      expect(rules.missingHabits(r), isEmpty);
    });
    test('列出未完成项', () {
      final r = DayRecord(day: day, noSugar: true);
      expect(rules.doneHabits(r), {Habit.noSugar});
      expect(rules.missingHabits(r), [Habit.sleep, Habit.diet, Habit.exercise]);
    });
  });

  group('JSON 存取', () {
    test('往返不丢数据', () {
      final r = DayRecord(
        day: Day(2026, 12, 5),
        bedtime: DateTime(2026, 12, 5, 21, 45),
        wakeTime: DateTime(2026, 12, 6, 6, 10),
        eaten: {'breakfast.0', 'lunch.2'},
        noSugar: true,
        overeatCount: 2,
        baseExerciseChoice: ExerciseType.muscle,
        baseExerciseDone: true,
        compensationDone: 1,
      );
      final back = DayRecord.fromJson(r.toJson());
      expect(back.toJson(), r.toJson());
    });
  });

  group('24 天周期', () {
    final cycle = Cycle(Day(2026, 12, 6));
    test('第 1 天和第 24 天', () {
      expect(cycle.dayNumber(Day(2026, 12, 6)), 1);
      expect(cycle.end, Day(2026, 12, 29));
      expect(cycle.dayNumber(Day(2026, 12, 29)), 24);
      expect(cycle.days.length, 24);
    });
    test('周期外返回 null', () {
      expect(cycle.dayNumber(Day(2026, 12, 5)), isNull);
      expect(cycle.dayNumber(Day(2026, 12, 30)), isNull);
    });
    test('周期结束判定', () {
      expect(cycle.isFinished(Day(2026, 12, 29)), isFalse);
      expect(cycle.isFinished(Day(2026, 12, 30)), isTrue);
    });
  });

  group('旧数据兼容', () {
    test('第 9 版保存的记录能读出来', () {
      final r = DayRecord.fromJson({
        'day': '2026-12-06',
        'bedtime': '2026-12-06T21:48:00.000',
        'wakeTime': null,
        'eaten': ['breakfast.0', 'breakfast.1', 'lunch.3'],
        'noSugar': true,
        'overeatCount': 1,
        'baseExerciseChoice': 'muscle',
        'baseExerciseDone': true,
        'compensationDone': 0,
      });
      expect(r.mealDone(Meal.breakfast), isTrue);
      expect(r.eaten.length, 3);
      expect(r.baseExerciseType, ExerciseType.muscle);
      expect(r.overeatCount, 1);
    });
    test('缺少字段时使用默认值', () {
      final r = DayRecord.fromJson({'day': '2026-12-06'});
      expect(r.isEmpty, isTrue);
    });
  });
}
