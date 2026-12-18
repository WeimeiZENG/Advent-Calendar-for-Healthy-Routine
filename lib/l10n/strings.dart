import 'package:material_ui/material_ui.dart';

import '../domain/day.dart';
import '../domain/day_record.dart';
import '../domain/meal_plan.dart';
import '../domain/routine.dart';
import '../domain/rules.dart';
import '../domain/settings.dart';

/// 界面文字（中文 / English）。
class AppStrings {
  final AppLanguage language;
  const AppStrings(this.language);

  bool get _en => language == AppLanguage.en;
  String _t(String zh, String en) => _en ? en : zh;

  static AppStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StringsScope>()!.strings;

  Locale get locale =>
      _en ? const Locale('en', 'US') : const Locale('zh', 'CN');

  // ---------- 通用 ----------
  String get appName => _t('小日子', 'Little Days');
  String get cheerUp => _t('加油鸭', "You've got this");
  String get today => _t('今天', 'Today');
  String get calendar => _t('日历', 'Calendar');
  String get settings => _t('设置', 'Settings');
  String get done => _t('已达标', 'Done');
  String dayOfCycle(int n) => _t('第 $n/24 天', 'Day $n/24');
  String dayNumber(int n) => _t('第 $n 天', 'Day $n');

  List<String> get weekdays => _en
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : const ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  List<String> get weekdaysShort => _en
      ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
      : const ['一', '二', '三', '四', '五', '六', '日'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String monthDay(Day d) =>
      _en ? '${_months[d.month - 1]} ${d.day}' : '${d.month}月${d.day}日';
  String formatDay(Day d) => _en
      ? '${weekdays[d.weekday - 1]}, ${monthDay(d)}'
      : '${monthDay(d)} ${weekdays[d.weekday - 1]}';
  String monthDayOf(DateTime t) =>
      _en ? '${_months[t.month - 1]} ${t.day}' : '${t.month}月${t.day}日';
  String range(Day a, Day b) => '${monthDay(a)} ～ ${monthDay(b)}';

  String habit(Habit h) => switch (h) {
    Habit.sleep => _t('睡眠', 'Sleep'),
    Habit.diet => _t('饮食', 'Meals'),
    Habit.exercise => _t('运动', 'Exercise'),
    Habit.noSugar => _t('戒糖', 'No sugar'),
  };

  // ---------- 睡眠 ----------
  String bedBy(ClockTime t) => _t('$t 前入睡算达标', 'Asleep by $t');
  String get lateNight => _t('晚睡了', 'Too late');
  String get wentToBed => _t('我去睡了', 'Going to bed');
  String get gotUp => _t('我起床了', "I'm up");
  String get tapToRecord => _t('点一下记录', 'Tap to record');
  String slept(Duration d) => _t(
    '睡了 ${d.inHours}h${d.inMinutes % 60}m',
    'slept ${d.inHours}h${d.inMinutes % 60}m',
  );
  String get bedtimeTitle => _t('入睡时间', 'Bedtime');
  String get wakeTitle => _t('起床时间', 'Wake-up time');
  String get editTime => _t('修改时间', 'Change time');
  String get undoRecord => _t('撤销这条记录', 'Remove this record');

  // ---------- 饮食 ----------
  String get tapPortionHint => _t('点一下 = 吃了这一份', 'Tap = ate it');
  String meal(Meal m) => switch (m) {
    Meal.breakfast => _t('早餐', 'Bfast'),
    Meal.lunch => _t('午餐', 'Lunch'),
    Meal.dinner => _t('晚餐', 'Dinner'),
  };
  String food(FoodKind k) => switch (k) {
    FoodKind.protein => _t('蛋白质', 'Protein'),
    FoodKind.veg => _t('蔬菜', 'Veggies'),
    FoodKind.carb => _t('碳水', 'Carbs'),
  };
  String get noSugarToday => _t('今天没吃糖', 'Sugar-free');
  String get overate => _t('🍪 吃超 ', '🍪 Extra');
  String portions(int n) => _t('$n 份', '$n');
  String get overeatMinus => _t('吃超份数减一', 'One less extra portion');
  String get overeatPlus => _t('吃超份数加一', 'One more extra portion');
  String compensationOwed(int n) => _t(
    '还差 $n 个补偿运动，完成后饮食才算达标 💪',
    '$n make-up workout${n > 1 ? 's' : ''} to go before meals count 💪',
  );

  // ---------- 运动 ----------
  String exercise(ExerciseType t) => switch (t) {
    ExerciseType.muscle => _t('增肌训练', 'Strength'),
    ExerciseType.aerobic => _t('有氧 30 分钟', 'Cardio 30 min'),
  };
  String get baseExercise => _t('今日基础', "Today's workout");
  String get baseExerciseMonWed =>
      _t('今日基础 · 周一周三推荐', "Today's workout · Mon/Wed pick");
  String compensationFor(int n) => _t('吃超第 $n 份的补偿', 'Make-up #$n');
  String tasks(int n) => _t('$n 个任务', '$n task${n > 1 ? 's' : ''}');

  // ---------- 庆祝 ----------
  String get allDoneTitle => _t('⭐ 今天全部完成！', '⭐ All done today!');
  String get allDoneBody =>
      _t('睡眠、饮食、运动、戒糖都点亮啦', 'Sleep, meals, exercise and no sugar — all lit up');
  String get close => _t('关闭', 'Close');

  // ---------- 周期 ----------
  String get cycleFinished => _t('24 天周期完成啦！', '24-day cycle complete!');
  String cycleKept(Day a, Day b) =>
      _t('${range(a, b)}，记录都会保留。', '${range(a, b)}. All records are kept.');
  String get startNewCycle => _t('从今天开始新的 24 天', 'Start a new 24 days today');

  // ---------- 日历 ----------
  String get calendarTitle => _t('24 天日历', '24-Day Calendar');
  String get allDoneLegend => _t('⭐ 全部完成', '⭐ All done');
  String get cycleSummary => _t('周期总结', 'Cycle summary');
  String get tapDayHint =>
      _t('点日历上的某一天，可以补录或修改', 'Tap a day to fill in or edit it');
  String get backfillHint =>
      _t('补录模式：睡眠时间点一下可以选择', 'Editing a past day: tap sleep to pick a time');
  String dayCellLabel(Day d, int number, int doneCount, bool star) => _t(
    '${d.month}月${d.day}日，第 $number 天，${star ? '全部完成' : '完成 $doneCount 项'}',
    '${monthDay(d)}, day $number, ${star ? 'all done' : '$doneCount done'}',
  );
  String get starDays => _t('全部完成的天数', 'All-done days');
  String get longestStreak => _t('最长连续', 'Longest streak');
  String daysCount(int n) => _t('$n 天', '$n d');
  String cheer(int stars) {
    if (stars >= 20) {
      return _t('太厉害了！这 24 天的你闪闪发光 ✨', 'Amazing! You shone all 24 days ✨');
    }
    if (stars >= 12) {
      return _t(
        '超过一半的日子都拿到了星星，继续保持！',
        'Stars on more than half the days. Keep going!',
      );
    }
    if (stars >= 1) {
      return _t(
        '每一颗星星都是进步，下一轮会更好 💪',
        'Every star counts. Next round will be even better 💪',
      );
    }
    return _t(
      '新的 24 天，从一个小方块开始吧 🌱',
      'A new 24 days starts with one little tile 🌱',
    );
  }

  // ---------- 设置 ----------
  String get bedtimeTarget => _t('标准入睡时间', 'Target bedtime');
  String get bedtimeTargetHint =>
      _t('在这个时间之前入睡算达标', 'Asleep by this time counts as done');
  String get cycleSection => _t('24 天周期', '24-day cycle');
  String get startDate => _t('开始日期', 'Start date');
  String get change => _t('修改', 'Change');
  String get startDateTitle => _t('周期开始日期', 'Cycle start date');
  String get reminder => _t('提醒', 'Reminder');
  String get dailyReminder => _t('每晚提醒', 'Nightly reminder');
  String get dailyReminderHint =>
      _t('提醒睡觉，并列出还没打卡的项目', 'Bedtime nudge plus anything not checked in');
  String get reminderTime => _t('提醒时间', 'Reminder time');
  String get reminderFollowsBedtime =>
      _t('默认是标准入睡时间前 30 分钟', 'Defaults to 30 min before target bedtime');
  String get reminderCustom => _t('已自定义', 'Custom time');
  String get resetReminderTime => _t('恢复默认', 'Reset');
  String get notificationDenied => _t(
    '没有通知权限，请在手机设置里允许「小日子」发送通知',
    'Notifications are off. Allow them for Little Days in your phone settings.',
  );
  String get languageTitle => _t('语言', 'Language');
  String get tips => _t('小贴士', 'Tips');
  String get tipsBody => _t(
    '· 凌晨 3 点之前都算前一天。\n'
        '· 点错了再点一下就能撤销。\n'
        '· 已记录的睡眠时间，点一下可以修改。\n'
        '· 每吃超 1 份，运动栏会多一个有氧 30 分钟的补偿任务。',
    '· Anything before 3 a.m. counts as the previous day.\n'
        '· Tapped by mistake? Tap again to undo.\n'
        '· Tap a recorded sleep time to change it.\n'
        '· Each extra portion adds a 30-min cardio make-up task.',
  );

  // ---------- 提醒诊断 ----------
  String get diagnostics => _t('提醒诊断', 'Reminder check');
  String get diagInit => _t('提醒功能启动', 'Reminder service');
  String get diagPermission => _t('通知权限', 'Notification permission');
  String get diagExact => _t('准时提醒（闹钟和提醒权限）', 'Exact alarms permission');
  String get diagExactFix => _t('去允许', 'Allow');
  String get diagPending => _t('已安排的提醒', 'Scheduled reminders');
  String get diagNext => _t('下一次提醒', 'Next reminder');
  String get diagTimezone => _t('时区', 'Time zone');
  String get diagError => _t('最近的错误', 'Last error');
  String get diagRefresh => _t('刷新', 'Refresh');
  String get diagTestNow => _t('立即发送测试通知', 'Send a test now');
  String get diagTestLater => _t('1 分钟后测试', 'Test in 1 minute');
  String get diagTestLaterHint =>
      _t('已安排：请锁屏等 1 分钟', 'Scheduled: lock your phone and wait 1 minute');
  String get diagTestSent => _t('已发送，看看通知栏', 'Sent. Check your notifications');
  String pendingCount(int n) => _t('$n 条', '$n');
  String get yes => _t('正常', 'OK');
  String get no => _t('未开启', 'Off');
  String get unknown => _t('未知', 'Unknown');
  String get testNotificationBody =>
      _t('这是一条测试通知：提醒功能正常 ✅', 'Test notification: reminders are working ✅');

  // ---------- 通知 ----------
  String get notificationChannel => _t('每晚提醒', 'Nightly reminder');
  String get notificationTitle => _t('该准备睡觉啦 😴', 'Time to wind down 😴');
  String notificationBody(List<Habit> missing, [int routineLeft = 0]) {
    final main = missing.isEmpty
        ? _t('今天的打卡都完成啦，早点睡哦 🌙', 'All checked in today. Sleep well 🌙')
        : _t(
            '还没打卡：${missing.map(habit).join('、')}',
            'Still to check in: ${missing.map(habit).join(', ')}',
          );
    if (routineLeft <= 0) return main;
    return '$main\n${_t('睡前流程还差 $routineLeft 步', '$routineLeft wind-down step${routineLeft > 1 ? 's' : ''} left')}';
  }

  // ---------- 睡眠习惯 ----------
  String routineStep(RoutineStep st) => switch (st) {
    RoutineStep.sunlight => _t('晒太阳 15 分钟', 'Sunlight 15 min'),
    RoutineStep.shower => _t('洗漱洗澡', 'Shower & wash up'),
    RoutineStep.skincare => _t('护肤', 'Skincare'),
    RoutineStep.journal => _t('写日记 · 计划明天', 'Journal & plan'),
    RoutineStep.reading => _t('看书', 'Read a book'),
  };
  String routineStepHint(RoutineStep st) => switch (st) {
    RoutineStep.sunlight => _t(
      '白天任意时间，阴天也可以出去走走',
      'Any time in the day, even on cloudy days',
    ),
    RoutineStep.shower => _t(
      '热水澡或泡脚，帮助身体放松',
      'A warm shower or foot soak helps you relax',
    ),
    RoutineStep.skincare => _t(
      '慢慢来，当作睡前的小仪式',
      'Take it slow, like a little ritual',
    ),
    RoutineStep.journal => _t(
      '写写今天，想想明天要做什么、要带什么',
      'Write about today, plan tomorrow and what to pack',
    ),
    RoutineStep.reading => _t('纸质书或墨水屏，不刷手机', 'Paper or e-ink, not your phone'),
  };
  String get sleepHabits => _t('睡眠习惯', 'Sleep habits');
  String routineChip(int done, int total) =>
      _t('🌙 睡前流程 $done/$total', '🌙 Wind-down $done/$total');
  String get daytimeSection => _t('白天', 'Daytime');
  String eveningSection(String from) =>
      _t('睡前流程 · $from 开始', 'Wind-down · from $from');
  String get routineNotCounted => _t(
    '加分项：不影响睡眠达标，全部完成时日历上会有 🌙',
    "Bonus: doesn't affect Sleep. Finish it all to get a 🌙 on the calendar",
  );
  String get routineDoneLegend => _t('🌙 睡前流程', '🌙 Wind-down');
  String get sleepTipsTitle => _t('睡不着的时候', "Can't sleep?");
  String get sleepTips => _t(
    '· 床只用来睡觉：不在床上刷手机、追剧、吃零食。\n'
        '· 躺下 20 分钟还睡不着，就起来做点平静的事，有困意再回床。\n'
        '· 睡不着时别看时间，越看越紧张。\n'
        '· 卧室保持暗和安静，温度 20～23°C，需要时用眼罩或耳塞。',
    '· Bed is for sleep: no scrolling, shows or snacks in bed.\n'
        "· Still awake after 20 minutes? Get up, do something calm, and come back when sleepy.\n"
        "· Don't check the clock — it only adds stress.\n"
        '· Keep the room dark, quiet and 20–23°C; use an eye mask or earplugs if needed.',
  );
}

/// 把当前语言的文字提供给下面的所有界面。
class StringsScope extends InheritedWidget {
  final AppStrings strings;
  const StringsScope({super.key, required this.strings, required super.child});

  @override
  bool updateShouldNotify(StringsScope old) =>
      old.strings.language != strings.language;
}
