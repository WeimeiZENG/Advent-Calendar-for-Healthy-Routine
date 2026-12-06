import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/day.dart';
import '../domain/rules.dart';
import 'day_page.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  final AppStore store;
  const SettingsPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final target = store.settings.bedtimeTarget;
    final cycle = store.cycle;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, top: 8),
          child: Text(
            '设置',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
        ),
        SectionCard(
          icon: '🌙',
          title: '睡眠',
          child: _Row(
            title: '标准入睡时间',
            subtitle: '在这个时间之前入睡算达标',
            value: target.toString(),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                helpText: '标准入睡时间',
                initialTime: TimeOfDay(
                  hour: target.hour,
                  minute: target.minute,
                ),
              );
              if (t != null) {
                await store.updateSettings(
                  RuleSettings(bedtimeTarget: ClockTime(t.hour, t.minute)),
                );
              }
            },
          ),
        ),
        SectionCard(
          icon: '📅',
          title: '24 天周期',
          child: _Row(
            title: '开始日期',
            subtitle: '${formatDay(cycle.start)} ～ ${formatDay(cycle.end)}',
            value: '修改',
            onTap: () async {
              final start = cycle.start;
              final picked = await showDatePicker(
                context: context,
                helpText: '周期开始日期',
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
        const SectionCard(
          icon: '💡',
          title: '小贴士',
          child: Text(
            '· 凌晨 3 点之前都算前一天。\n'
            '· 点错了再点一下就能撤销。\n'
            '· 已记录的睡眠时间，点一下可以修改。\n'
            '· 每吃超 1 份，运动栏会多一个有氧 30 分钟的补偿任务。',
            style: TextStyle(height: 1.7, color: AppColors.textSoft),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;
  const _Row({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              value,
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
