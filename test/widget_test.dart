import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:xiaorizi/data/app_store.dart';
import 'package:xiaorizi/domain/day.dart';
import 'package:xiaorizi/domain/meal_plan.dart';
import 'package:xiaorizi/domain/routine.dart';
import 'package:xiaorizi/domain/settings.dart';
import 'package:xiaorizi/main.dart';
import 'package:xiaorizi/ui/calendar_page.dart';

void main() {
  // 2026-12-07 周一 20:00
  DateTime now = DateTime(2026, 12, 7, 20, 0);

  Future<AppStore> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 6600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = await AppStore.load(clock: () => now);
    await tester.pumpWidget(XiaoriziApp(store: store));
    await tester.pumpAndSettle();
    return store;
  }

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    now = DateTime(2026, 12, 7, 20, 0);
  });

  testWidgets('首页显示名称、第几天和三个栏目', (tester) async {
    await pumpApp(tester);
    expect(find.text('小日子'), findsOneWidget);
    expect(find.text('第 1/24 天'), findsOneWidget);
    expect(find.text('睡眠'), findsOneWidget);
    expect(find.text('饮食'), findsOneWidget);
    expect(find.text('运动'), findsOneWidget);
    // 周一默认增肌
    expect(find.text('今日基础 · 周一周三推荐'), findsOneWidget);
  });

  testWidgets('点「我去睡了」记录当前时间并判定达标', (tester) async {
    now = DateTime(2026, 12, 7, 21, 48);
    final store = await pumpApp(tester);
    await tester.tap(find.text('我去睡了'));
    await tester.pumpAndSettle();
    expect(find.text('21:48'), findsOneWidget);
    expect(store.recordFor(Day(2026, 12, 7)).bedtime, now);
    expect(find.text('已达标'), findsOneWidget);
  });

  testWidgets('点饮食方块完成每一份，点两下撤销', (tester) async {
    final store = await pumpApp(tester);
    final proteins = find.text('蛋白质');
    expect(proteins, findsNWidgets(3));
    await tester.tap(proteins.first);
    await tester.pumpAndSettle();
    final p = mealPlan[Meal.breakfast]![0];
    expect(store.recordFor(Day(2026, 12, 7)).isEaten(p), isTrue);
    await tester.tap(proteins.first);
    await tester.pumpAndSettle();
    expect(store.recordFor(Day(2026, 12, 7)).isEaten(p), isFalse);
  });

  testWidgets('吃超 1 份后运动栏多出一个补偿方块', (tester) async {
    final store = await pumpApp(tester);
    expect(find.text('1 个任务'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('吃超份数加一'));
    await tester.pumpAndSettle();
    expect(find.text('吃超第 1 份的补偿'), findsOneWidget);
    expect(find.text('2 个任务'), findsOneWidget);
    await tester.tap(find.text('吃超第 1 份的补偿'));
    await tester.pumpAndSettle();
    expect(store.recordFor(Day(2026, 12, 7)).compensationDone, 1);
  });

  testWidgets('四项全部完成时弹出庆祝', (tester) async {
    now = DateTime(2026, 12, 7, 21, 30);
    await pumpApp(tester);
    await tester.tap(find.text('我去睡了'));
    await tester.tap(find.text('今天没吃糖'));
    await tester.tap(find.text('增肌训练').last);
    await tester.pumpAndSettle();
    for (final label in ['蛋白质', '蔬菜', '碳水']) {
      final n = find.text(label).evaluate().length;
      for (var i = 0; i < n; i++) {
        await tester.tap(find.text(label).at(i));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('⭐ 今天全部完成！'), findsOneWidget);
  });

  testWidgets('切换到有氧', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('🏃 有氧 30 分钟'));
    await tester.pumpAndSettle();
    expect(
      store.recordFor(Day(2026, 12, 7)).baseExerciseChoice?.name,
      'aerobic',
    );
  });

  testWidgets('日历显示 24 天，点过去的一天可以补录', (tester) async {
    final store = await pumpApp(tester);
    // 第一天 12-07，补录这一天的戒糖后再看第二天
    now = DateTime(2026, 12, 9, 20, 0);
    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    expect(find.text('24 天日历'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^12月7日，第 1 天')));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 1 天'), findsOneWidget);
    await tester.tap(find.text('今天没吃糖'));
    await tester.pumpAndSettle();
    expect(store.recordFor(Day(2026, 12, 7)).noSugar, isTrue);
    Navigator.of(tester.element(find.byType(DayDetailPage))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(DayDetailPage), findsNothing);
    expect(find.text('24 天日历'), findsOneWidget);
  });

  testWidgets('未来的日子不能点', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^12月10日')));
    await tester.pumpAndSettle();
    expect(find.text('24 天日历'), findsOneWidget);
  });

  testWidgets('切换成英文', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(store.settings.language.name, 'en');
    expect(find.text('Settings'), findsWidgets);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Little Days'), findsOneWidget);
    expect(find.text('Day 1/24'), findsOneWidget);
    expect(find.text('Going to bed'), findsOneWidget);
    expect(find.text('Protein'), findsNWidgets(3));
  });

  testWidgets('设置页可以关闭提醒', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('21:30'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(store.settings.reminderEnabled, isFalse);
    expect(find.text('提醒时间'), findsNothing);
  });

  testWidgets('睡前流程：打开、点方块、日历出现月亮', (tester) async {
    final store = await pumpApp(tester);
    expect(find.text('🌙 睡前流程 0/4'), findsOneWidget);
    await tester.tap(find.text('🌙 睡前流程 0/4'));
    await tester.pumpAndSettle();
    expect(find.text('睡前流程 · 21:00 开始'), findsOneWidget);
    expect(find.text('睡不着的时候'), findsOneWidget);
    expect(find.text('21:00 · 热水澡或泡脚，帮助身体放松'), findsOneWidget);
    for (final s in RoutineStep.values) {
      await tester.tap(find.byKey(ValueKey('routine-${s.name}')));
      await tester.pumpAndSettle();
    }
    final r = store.recordFor(Day(2026, 12, 7));
    expect(r.eveningRoutineDone, isTrue);
    expect(r.didStep(RoutineStep.sunlight), isTrue);
    // 不算睡眠达标，也不会弹庆祝
    expect(store.rules.sleepDone(r), isFalse);
    expect(find.text('⭐ 今天全部完成！'), findsNothing);
    Navigator.of(tester.element(find.text('睡不着的时候'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('🌙 睡前流程 4/4'), findsOneWidget);
    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    expect(find.text('🌙'), findsOneWidget);
  });

  testWidgets('英文下睡前流程不溢出', (tester) async {
    final store = await pumpApp(tester);
    await store.updateSettings(
      store.settings.copyWith(language: AppLanguage.en),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('🌙 Wind-down 0/4'));
    await tester.pumpAndSettle();
    expect(find.text('Wind-down · from 21:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
