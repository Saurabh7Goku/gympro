import '../../../core/widgets/premium_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/habit_repository.dart';
import 'habit_providers.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});
  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _busy = false;
  String? _error;

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _addHabit(String uid) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a personal habit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(hintText: 'Stretch for 5 minutes'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add habit'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    await _run(() => ref.read(habitRepositoryProvider).addGoal(uid, name));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = 'Habit could not be saved: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int _streak(HabitGoal habit, List<HabitCheckIn> checks) {
    final dates = checks
        .where((item) => item.habitId == habit.id)
        .map((item) => item.localDate)
        .toSet();
    var cursor = DateTime.now();
    if (!dates.contains(_date(cursor)))
      cursor = cursor.subtract(const Duration(days: 1));
    var days = 0;
    while (dates.contains(_date(cursor))) {
      days++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return days;
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null)
      return const AppPage(
        body: Center(child: Text('Sign in to track habits.')),
      );
    final goals = ref.watch(habitGoalsProvider(uid));
    final checks = ref.watch(habitCheckInsProvider(uid));
    final selectedLocalDate = _date(_selectedDate);
    return AppPage(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          IconButton(
            tooltip: 'Choose date',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () async {
              final value = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now(),
              );
              if (value != null) setState(() => _selectedDate = value);
            },
          ),
          IconButton(
            tooltip: 'Add habit',
            icon: const Icon(Icons.add),
            onPressed: () => _addHabit(uid),
          ),
        ],
      ),
      body: goals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Habits could not be loaded: $error')),
        data: (items) => checks.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              Center(child: Text('Check-ins could not be loaded: $error')),
          data: (logs) {
            final completed = logs
                .where((item) => item.localDate == selectedLocalDate)
                .map((item) => item.habitId)
                .toSet();
            return ListView(
              padding: AppLayout.pagePadding(context),
              children: [
                Text(
                  'Your habits · $selectedLocalDate',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'These goals are the ones you chose. A check-in records completion for one local calendar date; no activity is inferred.',
                ),
                const SizedBox(height: 14),
                if (items.isEmpty)
                  Card(
                    child: Padding(
                      padding: AppLayout.pagePadding(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'No habits yet. Add a personal goal such as stretching, walking, or preparing a meal.',
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: () => _addHabit(uid),
                            icon: const Icon(Icons.add),
                            label: const Text('Add habit'),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final habit in items)
                  Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: completed.contains(habit.id),
                        onChanged: _busy
                            ? null
                            : (value) => _run(
                                () => ref
                                    .read(habitRepositoryProvider)
                                    .setCheckIn(
                                      uid,
                                      habitId: habit.id,
                                      localDate: selectedLocalDate,
                                      complete: value == true,
                                    ),
                              ),
                      ),
                      title: Text(habit.name),
                      subtitle: Text(
                        '${_streak(habit, logs)} day streak based on saved check-ins',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'archive')
                            _run(
                              () => ref
                                  .read(habitRepositoryProvider)
                                  .archiveGoal(uid, habit.id),
                            );
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'archive',
                            child: Text('Archive habit'),
                          ),
                        ],
                      ),
                      onTap: _busy
                          ? null
                          : () => _run(
                              () => ref
                                  .read(habitRepositoryProvider)
                                  .setCheckIn(
                                    uid,
                                    habitId: habit.id,
                                    localDate: selectedLocalDate,
                                    complete: !completed.contains(habit.id),
                                  ),
                            ),
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
