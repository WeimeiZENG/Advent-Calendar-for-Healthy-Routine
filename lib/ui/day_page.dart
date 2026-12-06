import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import '../domain/day_record.dart';
import '../domain/meal_plan.dart';
import '../domain/rules.dart';
import 'celebration.dart';
import 'theme.dart';
import 'widgets.dart';

String formatTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String formatDay(Day d) =>
    '${d.month}月${d.day}日 ${weekdayNames[d.weekday - 1]}';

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
              title: const Text('修改时间'),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.undo),
              title: const Text('撤销这条记录'),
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
      sleptFor = '昨晚睡了 ${d.inHours} 小时 ${d.inMinutes % 60} 分';
    }

    return SectionCard(
      icon: '🌙',
      title: '睡眠',
      trailing: bedtime == null
          ? HintText('$target 前入睡算达标')
          : rules.sleepDone(record)
          ? const StatusBadge('已达标')
          : const StatusBadge('晚睡了', color: Color(0xFFC9B79C)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TaskTile(
                  emoji: '😴',
                  title: '我去睡了',
                  subtitle: bedtime == null ? '点一下记录' : formatTime(bedtime),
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
                        title: '入睡时间',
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
                        '入睡时间',
                        null,
                        target,
                        bedMoment,
                      );
                      if (t != null) set(t);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TaskTile(
                  emoji: '☀️',
                  title: '我起床了',
                  subtitle: wake == null ? '点一下记录' : formatTime(wake),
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
                        title: '起床时间',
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
                        '起床时间',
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
          if (sleptFor != null) ...[
            const SizedBox(height: 10),
            Center(child: HintText('💤 $sleptFor')),
          ],
        ],
      ),
    );
  }

  // ---------------- 饮食 ----------------

  Widget _dietCard(BuildContext context, Rules rules, DayRecord record) {
    final colors = habitColors[Habit.diet]!;
    final sugar = habitColors[Habit.noSugar]!;
    final owed = record.overeatCount - record.compensationDone;

    return SectionCard(
      icon: '🍱',
      title: '饮食',
      trailing: rules.dietDone(record)
          ? const StatusBadge('已达标')
          : const HintText('点一下 = 吃了这一份'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final meal in Meal.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    child: Column(
                      children: [
                        Text(
                          meal.label,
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
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                flex: 10,
                child: TaskTile(
                  emoji: '🍬',
                  title: '今天没吃糖',
                  subtitle: '戒糖',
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
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '🍪 吃超了',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textSoft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RoundButton(
                            '−',
                            semanticLabel: '吃超份数减一',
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
                            width: 52,
                            child: Text(
                              '${record.overeatCount} 份',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textSoft,
                              ),
                            ),
                          ),
                          RoundButton(
                            '＋',
                            semanticLabel: '吃超份数加一',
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
            const SizedBox(height: 10),
            Center(child: HintText('还差 $owed 个补偿运动，完成后饮食才算达标 💪')),
          ],
        ],
      ),
    );
  }

  Widget _portionTile(BuildContext context, DayRecord record, Portion p) =>
      TaskTile(
        compact: true,
        emoji: p.kind.emoji,
        title: p.kind.label,
        subtitle: p.amount,
        done: record.isEaten(p),
        colors: habitColors[Habit.diet]!,
        onTap: () => _change(context, day, (r) => r.togglePortion(p)),
      );

  // ---------------- 运动 ----------------

  Widget _exerciseCard(BuildContext context, Rules rules, DayRecord record) {
    final colors = habitColors[Habit.exercise]!;
    final type = record.baseExerciseType;
    final tiles = <Widget>[
      TaskTile(
        emoji: type.emoji,
        title: type.label,
        subtitle: type == defaultExerciseFor(day) && type == ExerciseType.muscle
            ? '今日基础 · 周一周三推荐'
            : '今日基础',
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
          title: ExerciseType.aerobic.label,
          subtitle: '吃超第 ${i + 1} 份的补偿',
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
      title: '运动',
      trailing: rules.exerciseDone(record)
          ? const StatusBadge('已达标')
          : HintText('${record.exerciseTileCount} 个任务'),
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
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 14,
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
                    padding: const EdgeInsets.symmetric(vertical: 8),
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
                      '${t.emoji} ${t.label}',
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
