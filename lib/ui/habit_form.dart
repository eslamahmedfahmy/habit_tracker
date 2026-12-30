import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/providers.dart';
import 'today_screen.dart' show formatMinutes;

const habitColors = [
  Color(0xFF3F51B5),
  Color(0xFF009688),
  Color(0xFFE91E63),
  Color(0xFFFF9800),
  Color(0xFF8BC34A),
  Color(0xFF9C27B0),
];
const habitEmojis = ['💧', '📚', '🏃', '🧘', '🥗', '😴', '✍️', '🎸'];

Future<void> showHabitForm(
  BuildContext context,
  WidgetRef ref, {
  Habit? habit,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => HabitForm(habit: habit, parentRef: ref),
  );
}

class HabitForm extends StatefulWidget {
  const HabitForm({super.key, this.habit, required this.parentRef});
  final Habit? habit;
  final WidgetRef parentRef;
  @override
  State<HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends State<HabitForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.habit?.name ?? '',
  );
  late String _emoji = widget.habit?.emoji ?? habitEmojis.first;
  late int _color = widget.habit?.colorValue ?? habitColors.first.toARGB32();
  late int? _reminder = widget.habit?.reminderMinutes;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final init = TimeOfDay(
      hour: (_reminder ?? 540) ~/ 60,
      minute: (_reminder ?? 540) % 60,
    );
    final t = await showTimePicker(context: context, initialTime: init);
    if (t != null) setState(() => _reminder = t.hour * 60 + t.minute);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give your habit a name');
      return;
    }
    final ref = widget.parentRef;
    final db = ref.read(databaseProvider);
    final reminders = ref.read(remindersProvider);
    final messenger = ScaffoldMessenger.of(context);
    int id;
    if (widget.habit == null) {
      id = await db.addHabit(
        HabitsCompanion.insert(
          name: name,
          emoji: Value(_emoji),
          colorValue: _color,
          reminderMinutes: Value(_reminder),
          createdAt: Value(ref.read(nowProvider)),
        ),
      );
    } else {
      id = widget.habit!.id;
      await db.updateHabit(
        widget.habit!.copyWith(
          name: name,
          emoji: _emoji,
          colorValue: _color,
          reminderMinutes: Value(_reminder),
        ),
      );
    }
    if (_reminder != null) {
      final status = await reminders.requestPermission();
      await reminders.schedule(id, name, _reminder!);
      ref.invalidate(reminderStatusProvider);
      if (!status.canRemind) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Habit saved, but notifications are off, so the reminder will not show. Tap Fix on the Today screen.',
            ),
          ),
        );
      }
    } else {
      await reminders.cancel(id);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.habit == null ? 'New habit' : 'Edit habit',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('habit-name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Name',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final e in habitEmojis)
                  ChoiceChip(
                    label: Text(e, style: const TextStyle(fontSize: 20)),
                    selected: _emoji == e,
                    onSelected: (_) => setState(() => _emoji = e),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final c in habitColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c.toARGB32()),
                    child: Container(
                      width: 36,
                      height: 36,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 3,
                          color: _color == c.toARGB32()
                              ? Theme.of(context).colorScheme.onSurface
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_outlined),
              title: Text(
                _reminder == null
                    ? 'Daily reminder: off'
                    : 'Daily reminder: ${formatMinutes(_reminder!)}',
              ),
              trailing: _reminder == null
                  ? TextButton(onPressed: _pickTime, child: const Text('Set'))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: _pickTime,
                          child: const Text('Change'),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _reminder = null),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('habit-save'),
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
