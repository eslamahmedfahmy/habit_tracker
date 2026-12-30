import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/stats.dart';
import 'habit_form.dart';
import 'today_screen.dart' show formatMinutes;

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider).value ?? const [];
    final done = ref.watch(doneByHabitProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-habit'),
        onPressed: () => showHabitForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New habit'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Habits',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: habits.isEmpty
                ? const Center(child: Text('Nothing here yet. Tap New habit.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: habits.length,
                    itemBuilder: (_, i) {
                      final h = habits[i];
                      final days = done[h.id] ?? const <String>{};
                      return Dismissible(
                        key: ValueKey('dismiss-${h.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.delete,
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                        ),
                        confirmDismiss: (_) async =>
                            await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: Text('Delete "${h.name}"?'),
                                content: const Text(
                                  'Its history will be deleted too.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            ) ??
                            false,
                        onDismissed: (_) {
                          ref.read(databaseProvider).deleteHabit(h.id);
                          ref.read(remindersProvider).cancel(h.id);
                        },
                        child: Card(
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            onTap: () => showHabitForm(context, ref, habit: h),
                            leading: CircleAvatar(
                              backgroundColor: Color(h.colorValue)
                                  .withValues(alpha: 0.15),
                              child: Text(h.emoji),
                            ),
                            title: Text(
                              h.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Best streak ${bestStreak(days)} · ${days.length} total'
                              '${h.reminderMinutes != null ? ' · ${formatMinutes(h.reminderMinutes!)}' : ''}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
