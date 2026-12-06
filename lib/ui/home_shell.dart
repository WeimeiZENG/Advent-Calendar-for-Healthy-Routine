import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import '../domain/summary.dart';
import '../l10n/strings.dart';
import 'calendar_page.dart';
import 'day_page.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// 主界面：今天 / 日历 / 设置 三个页面，底部是圆角导航条。
class HomeShell extends StatefulWidget {
  final AppStore store;

  /// App 回到前台时调用（例如重新安排提醒）。
  final VoidCallback? onResume;
  final Future<bool> Function()? requestNotificationPermission;

  const HomeShell({
    super.key,
    required this.store,
    this.onResume,
    this.requestNotificationPermission,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 从后台回来时刷新，跨过凌晨 3 点就会切到新的一天。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      widget.onResume?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.background, AppColors.backgroundBottom],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: widget.store,
            builder: (context, _) => IndexedStack(
              index: _tab,
              children: [
                TodayPage(store: widget.store),
                CalendarPage(store: widget.store),
                SettingsPage(
                  store: widget.store,
                  requestNotificationPermission:
                      widget.requestNotificationPermission,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _BottomBar(
        index: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

class TodayPage extends StatelessWidget {
  final AppStore store;
  const TodayPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final today = store.today;
    final cycle = store.cycle;
    final dayNumber = cycle.dayNumber(today);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      children: [
        Row(
          children: [
            Image.asset('assets/images/mascot.png', width: 46, height: 50),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.appName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      letterSpacing: 1,
                      shadows: [
                        Shadow(
                          color: Color(0x59F28C00),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${s.formatDay(today)} · ${s.cheerUp}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSoft,
                    ),
                  ),
                ],
              ),
            ),
            if (dayNumber != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFFFD58A), offset: Offset(0, 3)),
                  ],
                ),
                child: Text(
                  s.dayOfCycle(dayNumber),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
          ],
        ),
        if (cycle.isFinished(today))
          _CycleFinishedCard(store: store, today: today),
        DaySections(store: store, day: today),
      ],
    );
  }
}

class _CycleFinishedCard extends StatelessWidget {
  final AppStore store;
  final Day today;
  const _CycleFinishedCard({required this.store, required this.today});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SectionCard(
      icon: '🎉',
      title: s.cycleFinished,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.cycleKept(store.cycle.start, store.cycle.end),
            style: const TextStyle(color: AppColors.textSoft),
          ),
          const SizedBox(height: 10),
          SummaryView(
            summary: CycleSummary.of(store.cycle, store.recordFor, store.rules),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => store.startCycle(today),
            child: Text(s.startNewCycle),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final items = [('🏠', s.today), ('📅', s.calendar), ('⚙️', s.settings)];
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedScale(
                          scale: i == index ? 1.15 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: Text(
                            items[i].$1,
                            style: const TextStyle(fontSize: 19),
                          ),
                        ),
                        Text(
                          items[i].$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: i == index
                                ? AppColors.primaryDark
                                : const Color(0xFFC9A36A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
