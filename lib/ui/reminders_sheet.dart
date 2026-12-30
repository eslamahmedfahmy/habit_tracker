import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../notifications.dart';

/// Explains what is stopping reminders and opens the system screen that fixes
/// it. Without this the app can only fail silently, which is how a reminder
/// ends up looking like it was never set.
Future<void> showReminderSettings(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const ReminderSettingsSheet(),
  );
}

class ReminderSettingsSheet extends ConsumerStatefulWidget {
  const ReminderSettingsSheet({super.key});

  @override
  ConsumerState<ReminderSettingsSheet> createState() =>
      _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends ConsumerState<ReminderSettingsSheet>
    with WidgetsBindingObserver {
  ReminderStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may have changed the permission in system settings.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final status = await ref.read(remindersProvider).status();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _fix(ReminderSetting setting) async {
    setState(() => _busy = true);
    final reminders = ref.read(remindersProvider);
    await reminders.openSettings(setting);
    // Whatever the user chose, put every reminder back on the schedule: a
    // permission granted after a habit was saved leaves nothing scheduled.
    await rescheduleReminders(reminders, ref.read(databaseProvider));
    ref.invalidate(reminderStatusProvider);
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reminders', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (status == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (!status.notificationsAllowed)
              _Issue(
                key: const Key('issue-notifications'),
                icon: Icons.notifications_off_outlined,
                title: 'Notifications are off',
                detail:
                    'Android will not show a reminder until Habitly is allowed '
                    'to post notifications.',
                action: 'Turn on',
                onPressed: _busy
                    ? null
                    : () => _fix(ReminderSetting.notifications),
              ),
            if (!status.exactAlarmsAllowed)
              _Issue(
                key: const Key('issue-exact-alarms'),
                icon: Icons.schedule_outlined,
                title: 'Alarms are not exact',
                detail:
                    'Reminders still arrive, but Android may hold them back by '
                    'up to an hour. Allowing exact alarms makes them land on '
                    'time.',
                action: 'Allow',
                onPressed: _busy
                    ? null
                    : () => _fix(ReminderSetting.exactAlarms),
              ),
            if (!status.batteryOptimizationsIgnored)
              _Issue(
                key: const Key('issue-battery'),
                icon: Icons.battery_alert_outlined,
                title: 'Battery optimisation is on',
                detail:
                    'Some phones delay or drop reminders to save power. '
                    'Exempting Habitly keeps them on time.',
                action: 'Settings',
                onPressed: _busy
                    ? null
                    : () => _fix(ReminderSetting.batteryOptimizations),
              ),
            if (!status.hasIssue)
              ListTile(
                key: const Key('issue-none'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check_circle_outline),
                title: const Text('Reminders are on'),
                subtitle: const Text(
                  'Habitly can post reminders, and the phone will not delay '
                  'them.',
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Reminders repeat every day at the time set on the habit.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Issue extends StatelessWidget {
  const _Issue({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(detail),
          trailing: FilledButton.tonal(
            onPressed: onPressed,
            child: Text(action),
          ),
        ),
      ),
    );
  }
}

/// Shown on the Today screen only when a habit has a reminder and something on
/// the phone would stop it from arriving.
class ReminderWarning extends ConsumerWidget {
  const ReminderWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(habitRemindersProvider);
    final status = ref.watch(reminderStatusProvider).value;
    if (reminders.isEmpty || status == null || !status.hasIssue) {
      return const SizedBox.shrink();
    }
    final problem = !status.notificationsAllowed
        ? 'Notifications are off'
        : !status.exactAlarmsAllowed
        ? 'Reminders can arrive late'
        : 'Battery optimisation may stop reminders';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        key: const Key('reminder-warning'),
        elevation: 0,
        color: Theme.of(context).colorScheme.errorContainer,
        child: ListTile(
          leading: const Icon(Icons.notifications_off_outlined),
          title: Text(problem),
          subtitle: const Text(
            'Your reminders will not show until this is on.',
          ),
          trailing: TextButton(
            key: const Key('reminder-warning-fix'),
            onPressed: () => showReminderSettings(context),
            child: const Text('Fix'),
          ),
        ),
      ),
    );
  }
}
