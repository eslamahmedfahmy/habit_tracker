import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/demo_seed.dart';
import 'data/providers.dart';
import 'notifications.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final reminders = createReminders();
  await reminders.init();
  final container = ProviderContainer(
    overrides: [remindersProvider.overrideWithValue(reminders)],
  );
  if (const bool.fromEnvironment('SEED_DEMO')) {
    await seedDemoData(container.read(databaseProvider), DateTime.now());
  }
  // Put every reminder back on the schedule. Covers the cases the app cannot
  // see happen: a permission granted after the habit was saved, an app update,
  // or a reminder the phone dropped.
  await rescheduleReminders(reminders, container.read(databaseProvider));
  runApp(
    UncontrolledProviderScope(container: container, child: const HabitApp()),
  );
}

class HabitApp extends StatelessWidget {
  const HabitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Habitly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      ),
      home: const HomeShell(),
    );
  }
}
