import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_store.dart';
import '../domain/reminder_plan.dart';
import '../l10n/strings.dart';

/// 每晚提醒：用系统通知在设定时间提醒睡觉，并列出还没打卡的项目。
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void>? _pending;
  bool _again = false;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // 拿不到时区时使用默认（UTC），提醒时间可能有偏差。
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
      debugPrint('Reminder init failed: $e');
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
      await _plugin.cancelAll();
      final plan = planReminders(
        now: store.clock(),
        settings: store.settings,
        recordFor: store.recordFor,
      );
      if (plan.isEmpty) return;

      final s = AppStrings(store.settings.language);
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final exact = await android?.canScheduleExactNotifications() ?? true;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'nightly',
          s.notificationChannel,
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFFFF9F1C),
        ),
        iOS: const DarwinNotificationDetails(),
      );
      for (final r in plan) {
        await _plugin.zonedSchedule(
          id: r.id,
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          notificationDetails: details,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          title: s.notificationTitle,
          body: s.notificationBody(r.missing),
        );
      }
    } catch (e) {
      debugPrint('Reminder schedule failed: $e');
    }
  }
}
