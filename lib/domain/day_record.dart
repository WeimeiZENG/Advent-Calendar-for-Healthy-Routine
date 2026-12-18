import 'day.dart';
import 'meal_plan.dart';
import 'routine.dart';

/// 基础运动方块的类型。
enum ExerciseType {
  muscle('💪'),
  aerobic('🏃');

  final String emoji;
  const ExerciseType(this.emoji);
}

/// 周一、周三默认增肌训练，其他日子默认有氧。
ExerciseType defaultExerciseFor(Day day) =>
    (day.weekday == DateTime.monday || day.weekday == DateTime.wednesday)
    ? ExerciseType.muscle
    : ExerciseType.aerobic;

/// 一个记录日的全部打卡数据。不可变，修改时用 copyWith 生成新对象。
class DayRecord {
  final Day day;

  // 睡眠：这一晚的入睡时间，以及第二天早上的起床时间。
  final DateTime? bedtime;
  final DateTime? wakeTime;

  // 饮食
  /// 已经吃了的份（[Portion.id]）。
  final Set<String> eaten;
  final bool noSugar;

  /// 吃超的份数，每份对应一个「有氧 30 分钟」补偿方块。
  final int overeatCount;

  // 运动
  /// 用户为基础方块选择的类型；null 表示使用当天默认类型。
  final ExerciseType? baseExerciseChoice;
  final bool baseExerciseDone;

  /// 已完成的补偿方块数量（不会超过 overeatCount）。
  final int compensationDone;

  // 睡眠习惯（加分项，不影响达标）
  final Set<RoutineStep> routine;

  DayRecord({
    required this.day,
    this.bedtime,
    this.wakeTime,
    Set<String> eaten = const {},
    this.noSugar = false,
    int overeatCount = 0,
    this.baseExerciseChoice,
    this.baseExerciseDone = false,
    int compensationDone = 0,
    Set<RoutineStep> routine = const {},
  }) : routine = Set.unmodifiable(routine),
       eaten = Set.unmodifiable(eaten.intersection(allPortionIds)),
       overeatCount = overeatCount < 0 ? 0 : overeatCount,
       compensationDone = compensationDone.clamp(
         0,
         overeatCount < 0 ? 0 : overeatCount,
       );

  factory DayRecord.empty(Day day) => DayRecord(day: day);

  ExerciseType get baseExerciseType =>
      baseExerciseChoice ?? defaultExerciseFor(day);

  /// 运动栏一共几个方块：1 个基础 + 每吃超 1 份 1 个补偿。
  int get exerciseTileCount => 1 + overeatCount;

  bool isEaten(Portion p) => eaten.contains(p.id);

  /// 这一餐的方块是否全部完成。
  bool mealDone(Meal meal) => mealPlan[meal]!.every(isEaten);

  bool get allMealsDone => Meal.values.every(mealDone);

  /// 切换某一份的完成状态。
  DayRecord togglePortion(Portion p) => copyWith(
    eaten: isEaten(p) ? (eaten.toSet()..remove(p.id)) : {...eaten, p.id},
  );

  bool didStep(RoutineStep s) => routine.contains(s);

  DayRecord toggleStep(RoutineStep s) => copyWith(
    routine: didStep(s) ? (routine.toSet()..remove(s)) : {...routine, s},
  );

  /// 睡前流程完成了几步。
  int get eveningStepsDone => RoutineStep.evening.where(didStep).length;

  /// 睡前流程全部完成（日历显示 🌙）。
  bool get eveningRoutineDone => eveningStepsDone == RoutineStep.evening.length;

  /// 内容是否为空（没有任何打卡）。
  bool get isEmpty =>
      bedtime == null &&
      wakeTime == null &&
      eaten.isEmpty &&
      !noSugar &&
      overeatCount == 0 &&
      baseExerciseChoice == null &&
      !baseExerciseDone &&
      routine.isEmpty;

  DayRecord copyWith({
    DateTime? Function()? bedtime,
    DateTime? Function()? wakeTime,
    Set<String>? eaten,
    bool? noSugar,
    int? overeatCount,
    ExerciseType? Function()? baseExerciseChoice,
    bool? baseExerciseDone,
    int? compensationDone,
    Set<RoutineStep>? routine,
  }) => DayRecord(
    day: day,
    bedtime: bedtime != null ? bedtime() : this.bedtime,
    wakeTime: wakeTime != null ? wakeTime() : this.wakeTime,
    eaten: eaten ?? this.eaten,
    noSugar: noSugar ?? this.noSugar,
    overeatCount: overeatCount ?? this.overeatCount,
    baseExerciseChoice: baseExerciseChoice != null
        ? baseExerciseChoice()
        : this.baseExerciseChoice,
    baseExerciseDone: baseExerciseDone ?? this.baseExerciseDone,
    compensationDone: compensationDone ?? this.compensationDone,
    routine: routine ?? this.routine,
  );

  Map<String, Object?> toJson() => {
    'day': day.key,
    'bedtime': bedtime?.toIso8601String(),
    'wakeTime': wakeTime?.toIso8601String(),
    'eaten': (eaten.toList()..sort()),
    'noSugar': noSugar,
    'overeatCount': overeatCount,
    'baseExerciseChoice': baseExerciseChoice?.name,
    'baseExerciseDone': baseExerciseDone,
    'compensationDone': compensationDone,
    'routine': [
      for (final s in RoutineStep.values)
        if (routine.contains(s)) s.name,
    ],
  };

  factory DayRecord.fromJson(Map<String, Object?> json) {
    DateTime? time(String k) =>
        json[k] == null ? null : DateTime.parse(json[k] as String);
    final choice = json['baseExerciseChoice'] as String?;
    return DayRecord(
      day: Day.parse(json['day'] as String),
      bedtime: time('bedtime'),
      wakeTime: time('wakeTime'),
      eaten: {...?(json['eaten'] as List?)?.cast<String>()},
      noSugar: json['noSugar'] as bool? ?? false,
      overeatCount: json['overeatCount'] as int? ?? 0,
      baseExerciseChoice: choice == null
          ? null
          : ExerciseType.values.byName(choice),
      baseExerciseDone: json['baseExerciseDone'] as bool? ?? false,
      compensationDone: json['compensationDone'] as int? ?? 0,
      routine: {
        for (final name
            in (json['routine'] as List?)?.cast<String>() ?? const <String>[])
          ?RoutineStep.values.asNameMap()[name],
      },
    );
  }
}
