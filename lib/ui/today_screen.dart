import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/providers.dart';
import '../data/stats.dart';
import '../theme.dart';
import 'habit_form.dart';
import 'reminders_sheet.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final done = ref.watch(doneByHabitProvider);
    final selected = ref.watch(selectedDayProvider);
    final today = dateOnly(ref.watch(nowProvider));
    final key = dayKey(selected);
    final visible = habits
        .where((h) => !dateOnly(h.createdAt).isAfter(selected))
        .toList();
    final doneCount = visible
        .where((h) => done[h.id]?.contains(key) ?? false)
        .length;
    final isToday = selected == today;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isToday ? 'Today' : DateFormat('EEEE').format(selected),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      DateFormat('MMMM d, y').format(selected),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              _ProgressRing(done: doneCount, total: visible.length),
            ],
          ),
        ),
        const ReminderWarning(),
        _WeekStrip(
          selected: selected,
          today: today,
          habits: habits,
          done: done,
          onSelect: ref.read(selectedDayProvider.notifier).select,
        ),
        Expanded(
          child: visible.isEmpty
              ? _Empty(hasHabits: habits.isNotEmpty)
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: visible.length,
                  itemBuilder: (_, i) {
                    final h = visible[i];
                    final days = done[h.id] ?? const <String>{};
                    return _HabitTile(
                      habit: h,
                      checked: days.contains(key),
                      streak: currentStreak(days, today),
                      onChanged: (v) =>
                          ref.read(databaseProvider).setDone(h.id, key, v),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.done, required this.total});
  final int done, total;
  @override
  Widget build(BuildContext context) {
    final v = total == 0 ? 0.0 : done / total;
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: 7,
              backgroundColor: Theme.of(context).colorScheme.ringTrack,
            ),
          ),
          Text(
            '$done/$total',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selected,
    required this.today,
    required this.habits,
    required this.done,
    required this.onSelect,
  });
  final DateTime selected, today;
  final List<Habit> habits;
  final Map<int, Set<String>> done;
  final void Function(DateTime) onSelect;

  @override
  Widget build(BuildContext context) {
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day - 6 + i),
    );
    return SizedBox(
      height: 76,
      child: Row(
        children: [
          for (final d in days)
            Expanded(
              child: GestureDetector(
                key: Key('day-${dayKey(d)}'),
                onTap: () => onSelect(d),
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: d == selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).cardSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('E').format(d).substring(0, 3),
                        style: TextStyle(
                          fontSize: 12,
                          color: d == selected
                              ? Theme.of(context).colorScheme.onPrimary
                                    .withValues(alpha: 0.75)
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: d == selected
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      _Dot(
                        day: d,
                        habits: habits,
                        done: done,
                        selected: d == selected,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.day,
    required this.habits,
    required this.done,
    required this.selected,
  });
  final DateTime day;
  final List<Habit> habits;
  final Map<int, Set<String>> done;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final k = dayKey(day);
    final vis = habits
        .where((h) => !dateOnly(h.createdAt).isAfter(day))
        .toList();
    final all =
        vis.isNotEmpty && vis.every((h) => done[h.id]?.contains(k) ?? false);
    return Icon(
      all ? Icons.check_circle : Icons.circle_outlined,
      size: 12,
      color: all
          ? Colors.greenAccent.shade400
          : selected
          ? Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.6)
          : Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _HabitTile extends StatelessWidget {
  const _HabitTile({
    required this.habit,
    required this.checked,
    required this.streak,
    required this.onChanged,
  });
  final Habit habit;
  final bool checked;
  final int streak;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final color = Color(habit.colorValue);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        key: Key('habit-${habit.id}'),
        onTap: () => onChanged(!checked),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(habit.emoji, style: const TextStyle(fontSize: 20)),
        ),
        title: Text(
          habit.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: checked ? TextDecoration.lineThrough : null,
            color: checked
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : null,
          ),
        ),
        subtitle: Row(
          children: [
            Icon(
              Icons.local_fire_department,
              size: 16,
              color: streak > 0
                  ? Colors.orange
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
            const SizedBox(width: 4),
            Text(streak == 1 ? '1 day streak' : '$streak day streak'),
            if (habit.reminderMinutes != null) ...[
              const SizedBox(width: 12),
              const Icon(Icons.notifications_active_outlined, size: 14),
              const SizedBox(width: 2),
              Text(formatMinutes(habit.reminderMinutes!)),
            ],
          ],
        ),
        trailing: Checkbox(
          value: checked,
          activeColor: color,
          shape: const CircleBorder(),
          onChanged: (v) => onChanged(v ?? false),
        ),
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.hasHabits});
  final bool hasHabits;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.spa_outlined,
            size: 56,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          const SizedBox(height: 12),
          Text(
            hasHabits ? 'No habits existed on this day' : 'No habits yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          if (!hasHabits)
            FilledButton.icon(
              onPressed: () => showHabitForm(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Add your first habit'),
            ),
        ],
      ),
    );
  }
}

String formatMinutes(int m) {
  final t = TimeOfDay(hour: m ~/ 60, minute: m % 60);
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}
