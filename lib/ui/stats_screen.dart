import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/providers.dart';
import '../data/stats.dart';
import '../theme.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider).value ?? const [];
    final done = ref.watch(doneByHabitProvider);
    final today = dateOnly(ref.watch(nowProvider));
    final created = {for (final h in habits) h.id: h.createdAt};
    final rate = completionRate(createdAt: created, done: done, today: today);
    final streaks = {
      for (final h in habits) h.id: currentStreak(done[h.id] ?? {}, today),
    };
    final topStreak = streaks.values.isEmpty
        ? 0
        : streaks.values.reduce((a, b) => a > b ? a : b);
    final total = done.values.fold<int>(0, (a, s) => a + s.length);

    // Completions per day for the last 7 days.
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day - 6 + i),
    );
    final counts = [
      for (final d in days)
        done.values.where((s) => s.contains(dayKey(d))).length,
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Stats',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _StatCard(
              label: 'Last 7 days',
              value: '${(rate * 100).round()}%',
              icon: Icons.percent,
            ),
            const SizedBox(width: 12),
            _StatCard(
              label: 'Top streak',
              value: '$topStreak',
              icon: Icons.local_fire_department,
            ),
            const SizedBox(width: 12),
            _StatCard(label: 'Check-ins', value: '$total', icon: Icons.check),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Check-ins per day',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 140,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${counts[i]}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                height: habits.isEmpty
                                    ? 4
                                    : 4 + 90 * counts[i] / habits.length,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                DateFormat('E').format(days[i]).substring(0, 1),
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Streaks', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (habits.isEmpty) const Text('Add a habit to see streaks.'),
        for (final h in habits)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text(h.emoji, style: const TextStyle(fontSize: 24)),
            title: Text(h.name),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.local_fire_department,
                  color: Colors.orange,
                  size: 18,
                ),
                Text(' ${streaks[h.id]}'),
              ],
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}
