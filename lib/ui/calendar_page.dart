import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import '../domain/rules.dart';
import '../domain/summary.dart';
import '../l10n/strings.dart';
import 'day_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// 24 天日历：每天 4 个色块，完成的项亮起，四项全完成显示 ⭐。
/// 点击某一天可以补录。
class CalendarPage extends StatelessWidget {
  final AppStore store;
  const CalendarPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cycle = store.cycle;
    final today = store.today;
    final summary = CycleSummary.of(cycle, store.recordFor, store.rules);

    // 从周期第一天所在的周一，排到最后一天所在的周日。
    final gridStart = cycle.start.addDays(-(cycle.start.weekday - 1));
    final gridEnd = cycle.end.addDays(7 - cycle.end.weekday);
    final cellCount = gridEnd.differenceInDays(gridStart) + 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              s.calendarTitle,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const Spacer(),
            Text(
              s.range(cycle.start, cycle.end),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const _Legend(),
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  for (final w in s.weekdaysShort)
                    Expanded(
                      child: Text(
                        w,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6,
                crossAxisSpacing: 5,
                childAspectRatio: 0.78,
                children: [
                  for (var i = 0; i < cellCount; i++)
                    _DayCell(store: store, day: gridStart.addDays(i)),
                ],
              ),
            ],
          ),
        ),
        if (cycle.isFinished(today))
          SectionCard(
            icon: '🏅',
            title: s.cycleSummary,
            child: SummaryView(summary: summary),
          ),
        const SizedBox(height: 12),
        Center(child: HintText(s.tapDayHint)),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        for (final h in Habit.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: habitColors[h]!.light,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                s.habit(h),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSoft,
                ),
              ),
            ],
          ),
        for (final label in [s.allDoneLegend, s.routineDoneLegend])
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSoft,
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final AppStore store;
  final Day day;
  const _DayCell({required this.store, required this.day});

  @override
  Widget build(BuildContext context) {
    final cycle = store.cycle;
    final number = cycle.dayNumber(day);
    if (number == null) return const SizedBox.shrink();

    final today = store.today;
    final isToday = day == today;
    final isFuture = day.compareTo(today) > 0;
    final rules = store.rules;
    final record = store.recordFor(day);
    final done = rules.doneHabits(record);
    final star = done.length == Habit.values.length;

    Widget dot(Habit h) => Container(
      width: 11,
      height: 11,
      margin: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: done.contains(h)
            ? habitColors[h]!.light
            : const Color(0xFFF1E6D2),
        borderRadius: BorderRadius.circular(3.5),
      ),
    );

    final cell = Container(
      decoration: BoxDecoration(
        color: star ? const Color(0xFFFFF1C2) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isToday ? AppColors.primaryDark : const Color(0xFFF3E3C4),
          width: isToday ? 2.2 : 1,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: isToday
                        ? AppColors.primaryDark
                        : AppColors.textBrown,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [dot(Habit.sleep), dot(Habit.diet)],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [dot(Habit.exercise), dot(Habit.noSugar)],
                ),
              ],
            ),
          ),
          if (record.eveningRoutineDone)
            const Positioned(
              top: -7,
              left: -5,
              child: Text('🌙', style: TextStyle(fontSize: 13)),
            ),
          if (star)
            const Positioned(
              top: -7,
              right: -5,
              child: Text('⭐', style: TextStyle(fontSize: 14)),
            ),
        ],
      ),
    );

    return Semantics(
      button: !isFuture,
      label: AppStrings.of(context)
          .dayCellLabel(day, number, done.length, star),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: isFuture
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DayDetailPage(store: store, day: day),
                ),
              ),
        child: Opacity(opacity: isFuture ? 0.45 : 1, child: cell),
      ),
    );
  }
}

/// 补录 / 查看某一天。
class DayDetailPage extends StatelessWidget {
  final AppStore store;
  final Day day;
  const DayDetailPage({super.key, required this.store, required this.day});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final number = store.cycle.dayNumber(day);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${s.formatDay(day)}${number == null ? '' : ' · ${s.dayNumber(number)}'}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
          children: [
            if (day != store.today)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Center(child: HintText(s.backfillHint)),
              ),
            DaySections(store: store, day: day),
          ],
        ),
      ),
    );
  }
}

/// 周期统计：⭐ 天数、最长连续、各项点亮天数。
class SummaryView extends StatelessWidget {
  final CycleSummary summary;
  const SummaryView({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.primaryDark,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSoft),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            stat('⭐ ${summary.starDays}', s.starDays),
            stat('🔥 ${summary.longestStarStreak}', s.longestStreak),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final h in Habit.values)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: habitColors[h]!.light,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: habitColors[h]!.dark,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        s.daysCount(summary.habitDays[h]!),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        s.habit(h),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            s.cheer(summary.starDays),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSoft,
            ),
          ),
        ),
      ],
    );
  }
}
