# Habitly

[![Flutter CI](https://github.com/eslamahmedfahmy/habit_tracker/actions/workflows/ci.yml/badge.svg)](https://github.com/eslamahmedfahmy/habit_tracker/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A small habit tracker built with Flutter. Add daily habits, check them off, keep your streaks, and see how the week went. Everything is stored on the device, so it works offline.

| Today | Checked off | Past day |
|---|---|---|
| ![Today](docs/screenshots/today.png) | ![Checked](docs/screenshots/today_checked.png) | ![Past day](docs/screenshots/past_day.png) |

| Habits | Stats | New habit form |
|---|---|---|
| ![Habits](docs/screenshots/habits.png) | ![Stats](docs/screenshots/stats.png) | ![Form](docs/screenshots/new_habit_validation.png) |

Screenshots were taken from the web build running in Chrome, with sample data (`SEED_DEMO`, see below). The last one shows the form rejecting an empty name.

## Features

- **Today**: progress ring, a 7-day strip, tap a habit to check it off. Tap a previous day to review or fix it.
- **Streaks**: current streak per habit (still alive if today is not done yet) and best streak.
- **Habits**: create, edit, swipe to delete (with confirmation). Pick an emoji and a color.
- **Stats**: 7-day completion rate, top streak, total check-ins, and a bar chart of check-ins per day.
- **Daily reminders**: optional per-habit reminder time, scheduled as a repeating local notification (Android and iOS).
- **Local storage**: SQLite through Drift. Data survives restarts (checked in the web build by reloading the page).

## Tech

- State: Riverpod (`StreamProvider` on top of Drift streams, `Notifier` for the selected day)
- Database: Drift (SQLite; wasm on web)
- Notifications: `flutter_local_notifications` + `timezone`
- No backend, no accounts, no network calls.

## Run it

```bash
flutter pub get
dart run build_runner build   # generates lib/data/database.g.dart
flutter run -d chrome         # or any Android / iOS device
```

To start with sample habits and two weeks of history (used for the screenshots):

```bash
flutter run -d chrome --dart-define=SEED_DEMO=true
```

The seed only runs when the database is empty.

## Tests

```bash
flutter test
```

17 tests:

- `test/stats_test.dart`: current streak, best streak, completion rate (including month boundaries and habits created mid-week).
- `test/database_test.dart`: in-memory Drift database: toggling completions, cascade delete, reminder round trip.
- `test/widget_test.dart`: empty state, adding a habit and checking it off, empty-name validation, that the selected day follows the app clock, that setting a reminder schedules it, and that a denied notification permission shows a snackbar (both with a fake reminder service).

## Structure

```
lib/
  main.dart               app entry, theme
  notifications.dart      reminder service (no-op on web)
  data/
    database.dart         Drift tables and queries
    stats.dart            streak and rate logic (pure Dart)
    providers.dart        Riverpod providers
    demo_seed.dart        optional sample data
  ui/                     Today, Habits, Stats screens and the habit form
test/
docs/screenshots/
.github/workflows/ci.yml   analyze, test, web build, debug APK
LICENSE                    MIT
```

## What was and was not tested

- Tested: unit, database and widget tests (above); `flutter analyze` is clean; the web build was run in Chrome and used by hand-scripted clicks (check off, switch day, tabs, form validation, reload keeps data).
- Not tested: running on a real Android or iOS device or emulator. That includes **reminder notifications**: the scheduling code is written and unit-tested against a fake, but no notification was actually delivered.
- Android setup was added following the `flutter_local_notifications` docs: core library desugaring, the notification and boot receivers, and the `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` permissions (so reminders should come back after a reboot). CI builds a debug APK (`flutter build apk --debug`) on every push, and it compiles against Android SDK 37, which the notifications plugin requires. A successful build does not mean reminders were tested on a device.
- If the user denies the notification permission, the habit is still saved and a snackbar says reminders will not show.
- Reminders use inexact scheduling, so they can fire a few minutes late. Exact-alarm behavior was not verified.
- Reminders do nothing on web.
- Habits are daily only (no weekly schedules), and there is no cloud sync or export.

## License

MIT, see [LICENSE](LICENSE).
