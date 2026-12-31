import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final scheme = Theme.of(context).colorScheme;
    // While Habitly follows the phone the switch shows what the phone is
    // doing, so it never sits in a position the screen contradicts. Flipping
    // it is a choice, and from then on it holds whatever the phone does.
    final dark = switch (mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
      children: [
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MergeSemantics(
                  child: Row(
                    children: [
                      Icon(Icons.brightness_6_outlined, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Dark mode',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Switch(
                        key: const Key('dark-mode-switch'),
                        value: dark,
                        onChanged: (value) => ref
                            .read(themeModeProvider.notifier)
                            .select(value ? ThemeMode.dark : ThemeMode.light),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mode == ThemeMode.system
                      ? 'Following your phone right now. Flip the switch to '
                            'keep Habitly dark or light whatever the phone does.'
                      : mode == ThemeMode.dark
                      ? 'Habitly stays dark, whatever your phone does.'
                      : 'Habitly stays light, whatever your phone does.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
