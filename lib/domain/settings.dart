import 'rules.dart';

enum AppLanguage { zh, en }

/// App 的全部设置。保存为一个扁平的 JSON，与旧版本（只有入睡时间）兼容。
class AppSettings {
  final RuleSettings rules;
  final bool reminderEnabled;

  /// 自定义的提醒时间；null 表示跟随「标准入睡时间 − 30 分钟」。
  final ClockTime? customReminderTime;
  final AppLanguage language;

  const AppSettings({
    this.rules = const RuleSettings(),
    this.reminderEnabled = true,
    this.customReminderTime,
    this.language = AppLanguage.zh,
  });

  ClockTime get bedtimeTarget => rules.bedtimeTarget;

  /// 实际的提醒时间。
  ClockTime get reminderTime {
    final custom = customReminderTime;
    if (custom != null) return custom;
    final minutes =
        (bedtimeTarget.hour * 60 + bedtimeTarget.minute - 30) % (24 * 60);
    return ClockTime(minutes ~/ 60, minutes % 60);
  }

  AppSettings copyWith({
    RuleSettings? rules,
    bool? reminderEnabled,
    ClockTime? Function()? customReminderTime,
    AppLanguage? language,
  }) => AppSettings(
    rules: rules ?? this.rules,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    customReminderTime: customReminderTime != null
        ? customReminderTime()
        : this.customReminderTime,
    language: language ?? this.language,
  );

  Map<String, Object?> toJson() => {
    ...rules.toJson(),
    'reminderEnabled': reminderEnabled,
    'reminderHour': customReminderTime?.hour,
    'reminderMinute': customReminderTime?.minute,
    'language': language.name,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final h = json['reminderHour'] as int?;
    final m = json['reminderMinute'] as int?;
    final lang = json['language'] as String?;
    return AppSettings(
      rules: RuleSettings.fromJson(json),
      reminderEnabled: json['reminderEnabled'] as bool? ?? true,
      customReminderTime: h == null || m == null ? null : ClockTime(h, m),
      language: AppLanguage.values.asNameMap()[lang] ?? AppLanguage.zh,
    );
  }
}
