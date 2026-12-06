import 'package:material_ui/material_ui.dart';

import 'domain/day.dart';

void main() {
  runApp(const XiaoriziApp());
}

class XiaoriziApp extends StatelessWidget {
  const XiaoriziApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '小日子',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF8A65)),
      ),
      home: const PlaceholderHome(),
    );
  }
}

/// 阶段 1 的占位首页：确认 App 能安装、能打开。
class PlaceholderHome extends StatelessWidget {
  const PlaceholderHome({super.key});

  @override
  Widget build(BuildContext context) {
    final today = Day.today();
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('小日子', style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 12),
            Text('今天是 ${today.month} 月 ${today.day} 日'),
            const SizedBox(height: 4),
            const Text('打卡功能马上就来 ✨'),
          ],
        ),
      ),
    );
  }
}
