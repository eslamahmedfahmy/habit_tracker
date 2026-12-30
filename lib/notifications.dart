import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The id of the channel every reminder is posted on. Android remembers a
/// channel's settings once it exists, so the id must stay stable.
const habitChannelId = 'habit_reminders';
const habitChannelName = 'Habit reminders';
const habitChannelDescription =
    'Daily reminders for the habits you set a time for.';

/// One habit's reminder, so the whole set can be re-scheduled at once.
@immutable
class HabitReminder {
  const HabitReminder({
    required this.habitId,
    required this.title,
    required this.minutes,
  });

  final int habitId;
  final String title;

  /// Minutes after local midnight, e.g. 540 for 09:00.
  final int minutes;
}

/// What the phone currently allows. Each flag is a reason a reminder can be
/// scheduled and still never appear, so the UI can name the actual problem
/// instead of saying "notifications do not work".
@immutable
class ReminderStatus {
  const ReminderStatus({
    required this.notificationsAllowed,
    required this.exactAlarmsAllowed,
    required this.batteryOptimizationsIgnored,
  });

  /// Everything a phone needs is in place.
  const ReminderStatus.allowed()
    : notificationsAllowed = true,
      exactAlarmsAllowed = true,
      batteryOptimizationsIgnored = true;

  /// POST_NOTIFICATIONS granted, or notifications not turned off for the app.
  final bool notificationsAllowed;

  /// Android 12+: the app may set exact alarms. Without it reminders still
  /// fire, but the system may delay them.
  final bool exactAlarmsAllowed;

  /// The app is exempt from battery optimisation. Not required for a reminder
  /// to fire, but some phones delay or drop alarms without it.
  final bool batteryOptimizationsIgnored;

  bool get canRemind => notificationsAllowed;

  bool get hasIssue =>
      !notificationsAllowed ||
      !exactAlarmsAllowed ||
      !batteryOptimizationsIgnored;

  @override
  bool operator ==(Object other) =>
      other is ReminderStatus &&
      other.notificationsAllowed == notificationsAllowed &&
      other.exactAlarmsAllowed == exactAlarmsAllowed &&
      other.batteryOptimizationsIgnored == batteryOptimizationsIgnored;

  @override
  int get hashCode => Object.hash(
    notificationsAllowed,
    exactAlarmsAllowed,
    batteryOptimizationsIgnored,
  );

  @override
  String toString() =>
      'ReminderStatus(notifications: $notificationsAllowed, '
      'exactAlarms: $exactAlarmsAllowed, '
      'batteryOptimizationsIgnored: $batteryOptimizationsIgnored)';
}

/// A system screen the user may need to change something on.
enum ReminderSetting { notifications, exactAlarms, batteryOptimizations }

/// The next time [minutes] past midnight comes round, in the device's own
/// wall clock. Today if that time has not passed yet, otherwise tomorrow.
DateTime nextReminderTime(DateTime now, int minutes) {
  final today = DateTime(
    now.year,
    now.month,
    now.day,
    minutes ~/ 60,
    minutes % 60,
  );
  if (today.isAfter(now)) return today;
  // Add a day on the calendar rather than 24 hours, so a reminder set for a
  // time that has already passed still lands on the next day across a DST
  // change.
  return DateTime(
    now.year,
    now.month,
    now.day + 1,
    minutes ~/ 60,
    minutes % 60,
  );
}

/// Daily habit reminders. No-ops on web, where local notifications are not
/// supported by the plugin.
abstract class Reminders {
  Future<void> init();

  /// The current state of every permission a reminder depends on.
  Future<ReminderStatus> status();

  /// Asks for the notification permission and reports the state afterwards.
  /// The prompt only appears while the OS still allows asking; once the user
  /// has said no, only the system settings can change it.
  Future<ReminderStatus> requestPermission();

  /// Schedules (or replaces) the daily reminder for one habit.
  Future<void> schedule(int habitId, String title, int minutes);

  Future<void> cancel(int habitId);

  /// Re-schedules every reminder that should exist. Called on launch, so a
  /// reminder that was dropped (permission granted later, app updated, exact
  /// alarm permission revoked) starts working again without the user having
  /// to touch the habit.
  Future<void> syncAll(List<HabitReminder> reminders);

  /// Opens the system screen where [setting] can be changed.
  Future<void> openSettings(ReminderSetting setting);
}

class NoopReminders implements Reminders {
  @override
  Future<void> init() async {}
  @override
  Future<ReminderStatus> status() async => const ReminderStatus.allowed();
  @override
  Future<ReminderStatus> requestPermission() async =>
      const ReminderStatus.allowed();
  @override
  Future<void> schedule(int habitId, String title, int minutes) async {}
  @override
  Future<void> cancel(int habitId) async {}
  @override
  Future<void> syncAll(List<HabitReminder> reminders) async {}
  @override
  Future<void> openSettings(ReminderSetting setting) async {}
}

class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Platform channel for the two settings Android has no plugin for:
  /// battery optimisation and the app's own notification screen.
  static const _system = MethodChannel('dev.eslam.habit_tracker/system');

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> init() async {
    tzdata.initializeTimeZones();
    await _useDeviceTimeZone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        habitChannelId,
        habitChannelName,
        description: habitChannelDescription,
        importance: Importance.high,
      ),
    );
  }

  /// `timezone` starts on UTC and stays there until it is told otherwise, so
  /// without this a "9:00" reminder is scheduled for 9:00 UTC, which is a
  /// different hour everywhere else.
  Future<void> _useDeviceTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      // Unknown zone name: leave tz.local on UTC. Reminders still land on the
      // right instant (the wall clock comes from the device), only the daily
      // repeat stops following daylight saving.
      debugPrint('Could not read the device time zone: $e');
    }
  }

  @override
  Future<ReminderStatus> status() async {
    final android = _android;
    if (android == null) {
      // iOS reports nothing here; its permission is handled by the plugin's
      // own prompt and there is no exact-alarm or battery-optimisation gate.
      return const ReminderStatus.allowed();
    }
    final allowed = await android.areNotificationsEnabled();
    final exact = await android.canScheduleExactNotifications();
    return ReminderStatus(
      notificationsAllowed: allowed ?? true,
      exactAlarmsAllowed: exact ?? true,
      batteryOptimizationsIgnored: await _batteryOptimizationsIgnored(),
    );
  }

  @override
  Future<ReminderStatus> requestPermission() async {
    final android = _android;
    final ios = _ios;
    if (android != null) {
      await android.requestNotificationsPermission();
    } else if (ios != null) {
      await ios.requestPermissions(alert: true, sound: true);
    }
    return status();
  }

  @override
  Future<void> schedule(int habitId, String title, int minutes) async {
    final when = tz.TZDateTime.from(
      nextReminderTime(DateTime.now(), minutes),
      tz.local,
    );
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        habitChannelId,
        habitChannelName,
        channelDescription: habitChannelDescription,
        icon: 'ic_notification',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    final exact = (await _android?.canScheduleExactNotifications()) ?? false;
    await _schedule(habitId, title, when, details, exact: exact);
  }

  Future<void> _schedule(
    int habitId,
    String title,
    tz.TZDateTime when,
    NotificationDetails details, {
    required bool exact,
  }) async {
    Future<void> call(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: habitId,
      title: 'Time for your habit',
      body: title,
      scheduledDate: when,
      notificationDetails: details,
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    if (exact) {
      try {
        await call(AndroidScheduleMode.exactAllowWhileIdle);
        return;
      } on PlatformException catch (e) {
        // Permission was revoked between the check and the call. Fall back
        // instead of leaving the habit with no alarm at all.
        if (e.code != 'exact_alarms_not_permitted') rethrow;
        debugPrint('Exact alarms not permitted, falling back to inexact');
      }
    }
    await call(AndroidScheduleMode.inexactAllowWhileIdle);
  }

  @override
  Future<void> cancel(int habitId) => _plugin.cancel(id: habitId);

  @override
  Future<void> syncAll(List<HabitReminder> reminders) async {
    for (final r in reminders) {
      await schedule(r.habitId, r.title, r.minutes);
    }
  }

  @override
  Future<void> openSettings(ReminderSetting setting) async {
    switch (setting) {
      case ReminderSetting.notifications:
        final android = _android;
        final opened = await android?.requestNotificationsPermission();
        // Already denied once: the OS will not show the prompt again, so send
        // the user to the app's notification screen instead.
        if (opened != true) {
          await _openSystemSetting('openNotificationSettings');
        }
      case ReminderSetting.exactAlarms:
        await _android?.requestExactAlarmsPermission();
      case ReminderSetting.batteryOptimizations:
        await _openSystemSetting('openBatteryOptimizationSettings');
    }
  }

  Future<bool> _batteryOptimizationsIgnored() async {
    try {
      return await _system.invokeMethod<bool>('batteryOptimizationsIgnored') ??
          true;
    } on PlatformException catch (e) {
      debugPrint('Could not read battery optimisation state: $e');
      return true;
    } on MissingPluginException {
      return true;
    }
  }

  Future<void> _openSystemSetting(String method) async {
    try {
      await _system.invokeMethod<void>(method);
    } on PlatformException catch (e) {
      debugPrint('Could not open $method: $e');
    } on MissingPluginException {
      // Not an Android build; nothing to open.
    }
  }
}

Reminders createReminders() => kIsWeb ? NoopReminders() : LocalReminders();
