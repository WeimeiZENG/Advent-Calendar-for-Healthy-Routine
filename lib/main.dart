import 'package:material_ui/material_ui.dart';

import 'data/app_store.dart';
import 'l10n/strings.dart';
import 'services/reminders.dart';
import 'ui/home_shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await AppStore.load();
  final reminders = ReminderService();
  await reminders.init();
  // 每次打卡或改设置后，重新安排今晚的提醒（内容会列出还没完成的项目）。
  store.addListener(() => reminders.reschedule(store));
  runApp(XiaoriziApp(store: store, reminders: reminders));
  if (store.settings.reminderEnabled) await reminders.requestPermission();
  await reminders.reschedule(store);
}

class XiaoriziApp extends StatelessWidget {
  final AppStore store;
  final ReminderService? reminders;
  const XiaoriziApp({super.key, required this.store, this.reminders});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final strings = AppStrings(store.settings.language);
        return MaterialApp(
          title: strings.appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: strings.locale,
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) =>
              StringsScope(strings: strings, child: child!),
          home: HomeShell(
            store: store,
            onResume: reminders == null
                ? null
                : () => reminders!.reschedule(store),
            requestNotificationPermission: reminders?.requestPermission,
          ),
        );
      },
    );
  }
}
