import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/reminders.dart';
import 'day_page.dart' show formatTime;
import 'theme.dart';
import 'widgets.dart';

/// 设置页的「提醒诊断」：显示提醒功能的状态，并可以发测试通知。
class ReminderDiagnostics extends StatefulWidget {
  final ReminderService reminders;
  const ReminderDiagnostics({super.key, required this.reminders});

  @override
  State<ReminderDiagnostics> createState() => _ReminderDiagnosticsState();
}

class _ReminderDiagnosticsState extends State<ReminderDiagnostics> {
  late Future<ReminderStatus> _status = widget.reminders.status();

  void _refresh() => setState(() => _status = widget.reminders.status());

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SectionCard(
      icon: '🔔',
      title: s.diagnostics,
      trailing: TextButton(onPressed: _refresh, child: Text(s.diagRefresh)),
      child: FutureBuilder<ReminderStatus>(
        future: _status,
        builder: (context, snap) {
          final st = snap.data;
          if (st == null) {
            return const Center(child: CircularProgressIndicator());
          }
          String flag(bool? v) =>
              v == null ? s.unknown : (v ? '✅ ${s.yes}' : '❌ ${s.no}');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _line(s.diagInit, flag(st.ready)),
              _line(s.diagPermission, flag(st.notificationsEnabled)),
              Row(
                children: [
                  Expanded(child: _line(s.diagExact, flag(st.exactAllowed))),
                  if (st.exactAllowed == false)
                    TextButton(
                      onPressed: () async {
                        await widget.reminders.openExactAlarmSettings();
                        _refresh();
                      },
                      child: Text(s.diagExactFix),
                    ),
                ],
              ),
              _line(s.diagPending, s.pendingCount(st.pendingCount)),
              _line(
                s.diagNext,
                st.next == null
                    ? '—'
                    : '${s.monthDayOf(st.next!)} ${formatTime(st.next!)}',
              ),
              _line(s.diagTimezone, st.timezone),
              if (st.lastError != null)
                _line(s.diagError, st.lastError!, error: true),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final err = await widget.reminders.showTestNow(s);
                        _toast(err ?? s.diagTestSent);
                        _refresh();
                      },
                      child: Text(s.diagTestNow, textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final err = await widget.reminders
                            .scheduleTestInOneMinute(s);
                        _toast(err ?? s.diagTestLaterHint);
                        _refresh();
                      },
                      child: Text(s.diagTestLater, textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _line(String label, String value, {bool error = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textSoft),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: SelectableText(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: error ? const Color(0xFFD9534F) : AppColors.textBrown,
            ),
          ),
        ),
      ],
    ),
  );
}
