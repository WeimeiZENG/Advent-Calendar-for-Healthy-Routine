import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import 'day_page.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// 主界面：今天 / 日历 / 设置 三个页面，底部是圆角导航条。
class HomeShell extends StatefulWidget {
  final AppStore store;
  const HomeShell({super.key, required this.store});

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
    if (state == AppLifecycleState.resumed) setState(() {});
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
                const CalendarPlaceholder(),
                SettingsPage(store: widget.store),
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
    final today = store.today;
    final cycle = store.cycle;
    final dayNumber = cycle.dayNumber(today);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Row(
          children: [
            Image.asset('assets/images/mascot.png', width: 64, height: 64),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '小日子',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      letterSpacing: 2,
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
                    '${formatDay(today)} · 加油鸭',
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
                  '第 $dayNumber/24 天',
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
  Widget build(BuildContext context) => SectionCard(
    icon: '🎉',
    title: '24 天周期完成啦！',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${formatDay(store.cycle.start)} ～ ${formatDay(store.cycle.end)}，记录都会保留。',
          style: const TextStyle(color: AppColors.textSoft),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () => store.startCycle(today),
          child: const Text('从今天开始新的 24 天'),
        ),
      ],
    ),
  );
}

/// 日历页（下一阶段完成）。
class CalendarPlaceholder extends StatelessWidget {
  const CalendarPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/mascot.png', height: 160),
        const SizedBox(height: 12),
        const Text(
          '24 天日历正在装修中…',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: AppColors.textSoft,
          ),
        ),
      ],
    ),
  );
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.onTap});

  static const _items = [('🏠', '今天'), ('📅', '日历'), ('⚙️', '设置')];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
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
                            _items[i].$1,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                        Text(
                          _items[i].$2,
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
