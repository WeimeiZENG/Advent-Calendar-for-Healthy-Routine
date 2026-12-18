import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_store.dart';
import '../domain/reminder_plan.dart';
import '../l10n/strings.dart';

/// 提醒功能的当前状态，用于设置页的「提醒诊断」。
class ReminderStatus {
  final bool ready;
  final bool? notificationsEnabled;
  final bool? exactAllowed;
  final int pendingCount;
  final DateTime? next;
  final String timezone;
  final String? lastError;

  const ReminderStatus({
    required this.ready,
    required this.notificationsEnabled,
    required this.exactAllowed,
    required this.pendingCount,
    required this.next,
    required this.timezone,
    required this.lastError,
  });
}

/// 每晚提醒：用系统通知在设定时间提醒睡觉，并列出还没打卡的项目。
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _lastError;
  List<PlannedReminder> _lastPlan = const [];

  static const _testId = 900;

  void _fail(String where, Object e) {
    _lastError = '$where: $e';
    debugPrint('Reminder $where failed: $e');
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  NotificationDetails _details(AppStrings s) => NotificationDetails(
    android: AndroidNotificationDetails(
      'nightly',
      s.notificationChannel,
      importance: Importance.high,
      priority: Priority.high,
      color: const Color(0xFFFF9F1C),
    ),
    iOS: const DarwinNotificationDetails(),
  );

  Future<AndroidScheduleMode> _mode() async {
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void>? _pending;
  bool _again = false;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (e) {
        // 拿不到时区时使用默认（UTC）。安排时用的是绝对时间，不影响准时。
        _fail('timezone', e);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_notify'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      _fail('init', e);
    }
  }

  /// 请求通知权限（Android 13+ / iOS）。返回是否允许。
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  /// 重新安排提醒。连续多次调用会合并成一次。
  Future<void> reschedule(AppStore store) {
    if (_pending != null) {
      _again = true;
      return _pending!;
    }
    _pending = _run(store).whenComplete(() {
      _pending = null;
      if (_again) {
        _again = false;
        reschedule(store);
      }
    });
    return _pending!;
  }

  Future<void> _run(AppStore store) async {
    if (!_ready) return;
    try {
      final plan = planReminders(
        now: store.clock(),
        settings: store.settings,
        recordFor: store.recordFor,
      );
      for (final old in await _plugin.pendingNotificationRequests()) {
        if (old.id != _testId) await _plugin.cancel(id: old.id);
      }
      _lastPlan = plan;
      if (plan.isEmpty) return;

      final s = AppStrings(store.settings.language);
      final details = _details(s);
      final mode = await _mode();
      for (final r in plan) {
        await _plugin.zonedSchedule(
          id: r.id,
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          notificationDetails: details,
          androidScheduleMode: mode,
          title: s.notificationTitle,
          body: s.notificationBody(r.missing, r.routineLeft),
        );
      }
      _lastError = null;
    } catch (e) {
      _fail('schedule', e);
    }
  }

  // ---------------- 诊断 ----------------

  Future<ReminderStatus> status() async {
    bool? enabled;
    bool? exact;
    var pending = 0;
    try {
      if (_ready) {
        enabled = await _android?.areNotificationsEnabled();
        exact = await _android?.canScheduleExactNotifications();
        pending = (await _plugin.pendingNotificationRequests()).length;
      }
    } catch (e) {
      _fail('status', e);
    }
    final now = DateTime.now();
    final upcoming = _lastPlan.where((r) => r.at.isAfter(now));
    return ReminderStatus(
      ready: _ready,
      notificationsEnabled: enabled,
      exactAllowed: exact,
      pendingCount: pending,
      next: upcoming.isEmpty ? null : upcoming.first.at,
      timezone: tz.local.name,
      lastError: _lastError,
    );
  }

  /// 立即发一条测试通知。返回错误信息（成功时为 null）。
  Future<String?> showTestNow(AppStrings s) async {
    if (!_ready) return _lastError ?? 'not initialized';
    try {
      await _plugin.show(
        id: _testId,
        title: s.notificationTitle,
        body: s.testNotificationBody,
        notificationDetails: _details(s),
      );
      return null;
    } catch (e) {
      _fail('test', e);
      return '$e';
    }
  }

  /// 1 分钟后发一条测试通知。返回错误信息（成功时为 null）。
  Future<String?> scheduleTestInOneMinute(AppStrings s) async {
    if (!_ready) return _lastError ?? 'not initialized';
    try {
      await _plugin.zonedSchedule(
        id: _testId,
        scheduledDate: tz.TZDateTime.now(tz.local)
            .add(const Duration(minutes: 1)),
        notificationDetails: _details(s),
        androidScheduleMode: await _mode(),
        title: s.notificationTitle,
        body: s.testNotificationBody,
      );
      return null;
    } catch (e) {
      _fail('test-schedule', e);
      return '$e';
    }
  }

  /// 打开系统的「闹钟和提醒」权限页面。
  Future<void> openExactAlarmSettings() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      _fail('exact-permission', e);
    }
  }
}
