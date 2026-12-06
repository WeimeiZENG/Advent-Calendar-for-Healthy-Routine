import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/cycle.dart';
import '../domain/day.dart';
import '../domain/day_record.dart';
import '../domain/rules.dart';
import '../domain/settings.dart';

/// App 的全部数据：设置、当前周期、每天的打卡记录。保存在手机本地。
class AppStore extends ChangeNotifier {
  static const _recordPrefix = 'record:';
  static const _settingsKey = 'settings';
  static const _cycleStartKey = 'cycleStart';

  final SharedPreferencesAsync _prefs;
  final Map<Day, DayRecord> _records;
  AppSettings _settings;
  Cycle _cycle;

  /// 可替换的「现在」，方便测试。
  final DateTime Function() clock;

  AppStore._(
    this._prefs,
    this._records,
    this._settings,
    this._cycle,
    this.clock,
  );

  static Future<AppStore> load({
    SharedPreferencesAsync? prefs,
    DateTime Function()? clock,
  }) async {
    final p = prefs ?? SharedPreferencesAsync();
    final now = clock ?? DateTime.now;
    final all = await p.getAll();

    final records = <Day, DayRecord>{};
    for (final e in all.entries) {
      if (e.key.startsWith(_recordPrefix) && e.value is String) {
        try {
          final r = DayRecord.fromJson(
            jsonDecode(e.value as String) as Map<String, Object?>,
          );
          records[r.day] = r;
        } catch (_) {
          // 忽略损坏的记录，不让整个 App 打不开。
        }
      }
    }

    final settingsJson = all[_settingsKey];
    final settings = settingsJson is String
        ? AppSettings.fromJson(jsonDecode(settingsJson) as Map<String, Object?>)
        : const AppSettings();

    // 第一次打开时，周期从今天开始。
    final startKey = all[_cycleStartKey];
    final Day start;
    if (startKey is String) {
      start = Day.parse(startKey);
    } else {
      start = Day.of(now());
      await p.setString(_cycleStartKey, start.key);
    }

    return AppStore._(p, records, settings, Cycle(start), now);
  }

  Day get today => Day.of(clock());
  AppSettings get settings => _settings;
  Rules get rules => Rules(_settings.rules);
  Cycle get cycle => _cycle;

  DayRecord recordFor(Day day) => _records[day] ?? DayRecord.empty(day);

  Future<void> update(DayRecord record) async {
    _records[record.day] = record;
    notifyListeners();
    final key = '$_recordPrefix${record.day.key}';
    if (record.isEmpty) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, jsonEncode(record.toJson()));
    }
  }

  Future<void> updateSettings(AppSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> startCycle(Day start) async {
    _cycle = Cycle(start);
    notifyListeners();
    await _prefs.setString(_cycleStartKey, start.key);
  }
}
