import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import '../domain/rules.dart';
import '../domain/settings.dart';
import '../l10n/strings.dart';
import '../services/reminders.dart';
import 'reminder_diagnostics.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  final AppStore store;

  /// 提醒服务（测试时为 null）。
  final ReminderService? reminders;

  const SettingsPage({super.key, required this.store, this.reminders});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final settings = store.settings;
    final target = settings.bedtimeTarget;
    final cycle = store.cycle;

    Future<ClockTime?> pickTime(String title, ClockTime initial) async {
      final t = await showTimePicker(
        context: context,
        helpText: title,
        initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
      );
      return t == null ? null : ClockTime(t.hour, t.minute);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      children: [
        Text(
          s.settings,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
          ),
        ),
        SectionCard(
          icon: '🌙',
          title: s.habit(Habit.sleep),
          child: _Row(
            title: s.bedtimeTarget,
            subtitle: s.bedtimeTargetHint,
            value: target.toString(),
            onTap: () async {
              final t = await pickTime(s.bedtimeTarget, target);
              if (t != null) {
                await store.updateSettings(
                  settings.copyWith(rules: RuleSettings(bedtimeTarget: t)),
                );
              }
            },
          ),
        ),
        SectionCard(
          icon: '⏰',
          title: s.reminder,
          child: Column(
            children: [
              _Row(
                title: s.dailyReminder,
                subtitle: s.dailyReminderHint,
                trailing: Switch(
                  value: settings.reminderEnabled,
                  onChanged: (on) async {
                    await store.updateSettings(
                      settings.copyWith(reminderEnabled: on),
                    );
                    if (on && reminders != null) {
                      final ok = await reminders!.requestPermission();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.notificationDenied)),
                        );
                      }
                    }
                  },
                ),
              ),
              if (settings.reminderEnabled) ...[
                const SizedBox(height: 8),
                _Row(
                  title: s.reminderTime,
                  subtitle: settings.customReminderTime == null
                      ? s.reminderFollowsBedtime
                      : s.reminderCustom,
                  value: settings.reminderTime.toString(),
                  onTap: () async {
                    final t = await pickTime(
                      s.reminderTime,
                      settings.reminderTime,
                    );
                    if (t != null) {
                      await store.updateSettings(
                        settings.copyWith(customReminderTime: () => t),
                      );
                    }
                  },
                ),
                if (settings.customReminderTime != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => store.updateSettings(
                        settings.copyWith(customReminderTime: () => null),
                      ),
                      child: Text(s.resetReminderTime),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (reminders != null && settings.reminderEnabled)
          ReminderDiagnostics(reminders: reminders!),
        SectionCard(
          icon: '📅',
          title: s.cycleSection,
          child: _Row(
            title: s.startDate,
            subtitle: s.range(cycle.start, cycle.end),
            value: s.change,
            onTap: () async {
              final start = cycle.start;
              final picked = await showDatePicker(
                context: context,
                helpText: s.startDateTitle,
                initialDate: DateTime(start.year, start.month, start.day),
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                await store.startCycle(
                  Day(picked.year, picked.month, picked.day),
                );
              }
            },
          ),
        ),
        SectionCard(
          icon: '🌐',
          title: s.languageTitle,
          child: _LanguageSwitch(
            selected: settings.language,
            onChanged: (l) =>
                store.updateSettings(settings.copyWith(language: l)),
          ),
        ),
        SectionCard(
          icon: '💡',
          title: s.tips,
          child: Text(
            s.tipsBody,
            style: const TextStyle(height: 1.7, color: AppColors.textSoft),
          ),
        ),
      ],
    );
  }
}

class _LanguageSwitch extends StatelessWidget {
  final AppLanguage selected;
  final ValueChanged<AppLanguage> onChanged;
  const _LanguageSwitch({required this.selected, required this.onChanged});

  static const _names = {AppLanguage.zh: '中文', AppLanguage.en: 'English'};

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final l in AppLanguage.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: l == selected,
                child: GestureDetector(
                  onTap: () => onChanged(l),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: l == selected
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: l == selected
                          ? const [
                              BoxShadow(
                                color: AppColors.primaryDark,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      _names[l]!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: l == selected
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

class _Row extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _Row({
    required this.title,
    required this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSoft,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
          if (value != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                value!,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
