import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import '../domain/day_record.dart';
import '../domain/meal_plan.dart';
import '../domain/routine.dart';
import '../domain/rules.dart';
import '../l10n/strings.dart';
import 'celebration.dart';
import 'theme.dart';
import 'widgets.dart';

String formatTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// 某一天的打卡内容：睡眠、饮食、运动三个卡片。今天和补录都用它。
class DaySections extends StatelessWidget {
  final AppStore store;
  final Day day;

  const DaySections({super.key, required this.store, required this.day});

  bool get _isToday => day == store.today;

  /// 基于最新的记录做修改并保存；如果这一下让四项全部完成，放个庆祝动画。
  /// （总是读取最新记录，避免连续快速点击时互相覆盖。）
  Future<void> _change(
    BuildContext context,
    Day target,
    DayRecord Function(DayRecord r) edit,
  ) async {
    final rules = store.rules;
    final current = store.recordFor(target);
    final wasAllDone = rules.allDone(current);
    final updated = edit(current);
    await store.update(updated);
    if (!wasAllDone && rules.allDone(updated) && context.mounted) {
      showCelebration(context);
    }
  }

  Future<DateTime?> _pickTime(
    BuildContext context,
    String title,
    DateTime? current,
    ClockTime fallback,
    DateTime Function(int, int) toMoment,
  ) async {
    final picked = await showTimePicker(
      context: context,
      helpText: title,
      initialTime: current != null
          ? TimeOfDay.fromDateTime(current)
          : TimeOfDay(hour: fallback.hour, minute: fallback.minute),
    );
    return picked == null ? null : toMoment(picked.hour, picked.minute);
  }

  /// 已记录的时间：点一下可以修改或撤销。
  Future<void> _editTime(
    BuildContext context, {
    required String title,
    required DateTime current,
    required ClockTime fallback,
    required DateTime Function(int, int) toMoment,
    required void Function(DateTime?) onChanged,
  }) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(
              '$title：${formatTime(current)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(AppStrings.of(ctx).editTime),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.undo),
              title: Text(AppStrings.of(ctx).undoRecord),
              onTap: () => Navigator.pop(ctx, 'clear'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'clear') onChanged(null);
    if (action == 'edit') {
      final t = await _pickTime(context, title, current, fallback, toMoment);
      if (t != null) onChanged(t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = store.rules;
    final record = store.recordFor(day);
    final lastNight = store.recordFor(day.addDays(-1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sleepCard(context, rules, record, lastNight),
        _dietCard(context, rules, record),
        _exerciseCard(context, rules, record),
      ],
    );
  }

  // ---------------- 睡眠 ----------------

  Widget _sleepCard(
    BuildContext context,
    Rules rules,
    DayRecord record,
    DayRecord lastNight,
  ) {
    final s = AppStrings.of(context);
    final colors = habitColors[Habit.sleep]!;
    final target = rules.settings.bedtimeTarget;
    final bedtime = record.bedtime;
    final wake = lastNight.wakeTime;

    // 入睡时间：属于这一天（凌晨 3 点前算前一天）。
    DateTime bedMoment(int h, int m) => day.at(h, m);
    // 起床时间：这一天早上，记在前一晚的记录上。
    DateTime wakeMoment(int h, int m) =>
        DateTime(day.year, day.month, day.day, h, m);

    String? sleptFor;
    final lastBed = lastNight.bedtime;
    if (lastBed != null && wake != null && wake.isAfter(lastBed)) {
      final d = wake.difference(lastBed);
      sleptFor = s.slept(d);
    }

    return SectionCard(
      icon: '🌙',
      title: s.habit(Habit.sleep),
      trailing: bedtime == null
          ? HintText(s.bedBy(target))
          : rules.sleepDone(record)
          ? StatusBadge(s.done)
          : StatusBadge(s.lateNight, color: const Color(0xFFC9B79C)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TaskTile(
                  emoji: '😴',
                  title: s.wentToBed,
                  subtitle: bedtime == null
                      ? s.tapToRecord
                      : formatTime(bedtime),
                  done: bedtime != null,
                  colors: colors,
                  onTap: () async {
                    void set(DateTime? t) => _change(
                      context,
                      day,
                      (r) => r.copyWith(bedtime: () => t),
                    );
                    if (bedtime != null) {
                      await _editTime(
                        context,
                        title: s.bedtimeTitle,
                        current: bedtime,
                        fallback: target,
                        toMoment: bedMoment,
                        onChanged: set,
                      );
                    } else if (_isToday) {
                      set(store.clock());
                    } else {
                      final t = await _pickTime(
                        context,
                        s.bedtimeTitle,
                        null,
                        target,
                        bedMoment,
                      );
                      if (t != null) set(t);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TaskTile(
                  emoji: '☀️',
                  title: s.gotUp,
                  subtitle: wake == null
                      ? s.tapToRecord
                      : sleptFor == null
                      ? formatTime(wake)
                      : '${formatTime(wake)} · $sleptFor',
                  done: wake != null,
                  colors: colors,
                  onTap: () async {
                    void set(DateTime? t) => _change(
                      context,
                      day.addDays(-1),
                      (r) => r.copyWith(wakeTime: () => t),
                    );
                    const morning = ClockTime(6, 0);
                    if (wake != null) {
                      await _editTime(
                        context,
                        title: s.wakeTitle,
                        current: wake,
                        fallback: morning,
                        toMoment: wakeMoment,
                        onChanged: set,
                      );
                    } else if (_isToday) {
                      set(store.clock());
                    } else {
                      final t = await _pickTime(
                        context,
                        s.wakeTitle,
                        null,
                        morning,
                        wakeMoment,
                      );
                      if (t != null) set(t);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _RoutineChip(record: record, onTap: () => _openRoutine(context)),
        ],
      ),
    );
  }

  /// 睡眠习惯：白天晒太阳 + 睡前流程（加分项，不影响睡眠达标）。
  Future<void> _openRoutine(BuildContext context) {
    final colors = habitColors[Habit.sleep]!;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final s = AppStrings.of(ctx);
          final record = store.recordFor(day);
          final bedtime = store.rules.settings.bedtimeTarget;

          Widget tile(RoutineStep st) {
            final at = st.suggestedTime(day, bedtime);
            final hint = s.routineStepHint(st);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TaskTile(
                key: ValueKey('routine-${st.name}'),
                emoji: st.emoji,
                title: s.routineStep(st),
                subtitle: at == null ? hint : '${formatTime(at)} · $hint',
                done: record.didStep(st),
                colors: colors,
                onTap: () => _change(context, day, (r) => r.toggleStep(st)),
              ),
            );
          }

          Widget heading(String text) => Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppColors.textBrown,
              ),
            ),
          );

          final start = RoutineStep.evening.first.suggestedTime(day, bedtime)!;
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8D3AE),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '🌙 ${s.sleepHabits}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textBrown,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.routineNotCounted,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    heading(s.daytimeSection),
                    for (final st in RoutineStep.daytime) tile(st),
                    heading(s.eveningSection(formatTime(start))),
                    for (final st in RoutineStep.evening) tile(st),
                    heading(s.sleepTipsTitle),
                    Text(
                      s.sleepTips,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.6,
                        color: AppColors.textBrown,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------- 饮食 ----------------

  Widget _dietCard(BuildContext context, Rules rules, DayRecord record) {
    final s = AppStrings.of(context);
    final colors = habitColors[Habit.diet]!;
    final sugar = habitColors[Habit.noSugar]!;
    final owed = record.overeatCount - record.compensationDone;

    return SectionCard(
      icon: '🍱',
      title: s.habit(Habit.diet),
      trailing: rules.dietDone(record)
          ? StatusBadge(s.done)
          : HintText(s.tapPortionHint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final meal in Meal.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    child: Column(
                      children: [
                        Text(
                          s.meal(meal),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: colors.dark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedScale(
                          scale: record.mealDone(meal) ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.elasticOut,
                          child: CircleAvatar(
                            radius: 9,
                            backgroundColor: colors.dark,
                            child: const Icon(
                              Icons.check,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(width: 7),
                    Expanded(
                      child: i < mealPlan[meal]!.length
                          ? _portionTile(context, record, mealPlan[meal]![i])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                flex: 10,
                child: TaskTile(
                  emoji: '🍬',
                  title: s.noSugarToday,
                  subtitle: s.habit(Habit.noSugar),
                  done: record.noSugar,
                  colors: sugar,
                  onTap: () => _change(
                    context,
                    day,
                    (r) => r.copyWith(noSugar: !r.noSugar),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 13,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              s.overate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textSoft,
                              ),
                            ),
                          ),
                          RoundButton(
                            '−',
                            semanticLabel: s.overeatMinus,
                            onTap: record.overeatCount == 0
                                ? null
                                : () => _change(
                                    context,
                                    day,
                                    (r) => r.copyWith(
                                      overeatCount: r.overeatCount - 1,
                                    ),
                                  ),
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              s.portions(record.overeatCount),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textSoft,
                              ),
                            ),
                          ),
                          RoundButton(
                            '＋',
                            semanticLabel: s.overeatPlus,
                            onTap: () => _change(
                              context,
                              day,
                              (r) =>
                                  r.copyWith(overeatCount: r.overeatCount + 1),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (owed > 0) ...[
            const SizedBox(height: 6),
            Center(child: HintText(s.compensationOwed(owed))),
          ],
        ],
      ),
    );
  }

  Widget _portionTile(BuildContext context, DayRecord record, Portion p) =>
      TaskTile(
        compact: true,
        emoji: p.kind.emoji,
        title: AppStrings.of(context).food(p.kind),
        subtitle: p.amount,
        done: record.isEaten(p),
        colors: habitColors[Habit.diet]!,
        onTap: () => _change(context, day, (r) => r.togglePortion(p)),
      );

  // ---------------- 运动 ----------------

  Widget _exerciseCard(BuildContext context, Rules rules, DayRecord record) {
    final s = AppStrings.of(context);
    final colors = habitColors[Habit.exercise]!;
    final type = record.baseExerciseType;
    final tiles = <Widget>[
      TaskTile(
        emoji: type.emoji,
        title: s.exercise(type),
        subtitle: type == defaultExerciseFor(day) && type == ExerciseType.muscle
            ? s.baseExerciseMonWed
            : s.baseExercise,
        done: record.baseExerciseDone,
        colors: colors,
        onTap: () => _change(
          context,
          day,
          (r) => r.copyWith(baseExerciseDone: !r.baseExerciseDone),
        ),
      ),
      for (var i = 0; i < record.overeatCount; i++)
        TaskTile(
          emoji: ExerciseType.aerobic.emoji,
          title: s.exercise(ExerciseType.aerobic),
          subtitle: s.compensationFor(i + 1),
          done: i < record.compensationDone,
          colors: colors,
          onTap: () => _change(
            context,
            day,
            (r) => r.copyWith(
              compensationDone: i < r.compensationDone
                  ? r.compensationDone - 1
                  : r.compensationDone + 1,
            ),
          ),
        ),
    ];

    return SectionCard(
      icon: '💪',
      title: s.habit(Habit.exercise),
      trailing: rules.exerciseDone(record)
          ? StatusBadge(s.done)
          : HintText(s.tasks(record.exerciseTileCount)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ExerciseSwitch(
            selected: type,
            onChanged: (t) => _change(
              context,
              day,
              (r) => r.copyWith(baseExerciseChoice: () => t),
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final t in tiles) SizedBox(width: w, child: t)],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 「💪 增肌训练 / 🏃 有氧 30 分钟」切换条。
class _ExerciseSwitch extends StatelessWidget {
  final ExerciseType selected;
  final ValueChanged<ExerciseType> onChanged;
  const _ExerciseSwitch({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = habitColors[Habit.exercise]!;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final t in ExerciseType.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: t == selected,
                child: GestureDetector(
                  onTap: () => onChanged(t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: t == selected ? colors.light : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: t == selected
                          ? [
                              BoxShadow(
                                color: colors.dark,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      '${t.emoji} ${AppStrings.of(context).exercise(t)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: t == selected
                            ? Colors.white
                            : AppColors.textSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 睡眠卡片底部的细长按钮：显示睡前流程进度，点开是完整的睡眠习惯。
class _RoutineChip extends StatelessWidget {
  final DayRecord record;
  final VoidCallback onTap;
  const _RoutineChip({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = habitColors[Habit.sleep]!;
    final total = RoutineStep.evening.length;
    final done = record.eveningStepsDone;
    final all = record.eveningRoutineDone;
    return Semantics(
      button: true,
      label: s.routineChip(done, total),
      excludeSemantics: true,
      child: Material(
        color: all ? colors.light.withValues(alpha: 0.35) : AppColors.chip,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.routineChip(done, total),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: colors.dark,
                    ),
                  ),
                ),
                for (final st in RoutineStep.values)
                  Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Opacity(
                      opacity: record.didStep(st) ? 1 : 0.25,
                      child: Text(
                        st.emoji,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                Icon(Icons.chevron_right, size: 18, color: colors.dark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
