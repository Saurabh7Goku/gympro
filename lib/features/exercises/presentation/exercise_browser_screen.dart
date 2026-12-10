import '../../../core/widgets/premium_layout.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../auth/presentation/auth_providers.dart';
import 'exercise_technique_section.dart';
import '../../plans/presentation/plan_providers.dart';

class ExerciseBrowserScreen extends ConsumerStatefulWidget {
  const ExerciseBrowserScreen({super.key});
  @override
  ConsumerState<ExerciseBrowserScreen> createState() =>
      _ExerciseBrowserScreenState();
}

class _ExerciseBrowserScreenState extends ConsumerState<ExerciseBrowserScreen> {
  final _search = TextEditingController();
  String? _muscle;
  String? _equipment;
  String? _difficulty;
  bool _favoritesOnly = false;
  Future<List<Map<String, dynamic>>>? _items;
  Future<Set<String>>? _favorites;
  bool _saving = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _load() {
    final repository = ref.read(exerciseCatalogueRepositoryProvider);
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    setState(() {
      _items = repository.browse(
        uid: uid,
        search: _search.text,
        muscle: _muscle,
        equipment: _equipment,
        difficulty: _difficulty,
      );
      _favorites = repository.favorites(uid);
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
    appBar: AppBar(
      title: const Text('Exercise library'),
      actions: [
        IconButton(
          tooltip: 'Add custom exercise',
          onPressed: _customExercise,
          icon: const Icon(Icons.add),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _search,
            onChanged: (_) {
              _searchDebounce?.cancel();
              _searchDebounce = Timer(const Duration(milliseconds: 300), _load);
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: 'Search exercises',
              suffixIcon: IconButton(
                onPressed: () {
                  _search.clear();
                  _load();
                },
                icon: const Icon(Icons.clear),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _filter('Muscle', _muscle, [
                'chest',
                'back',
                'shoulders',
                'biceps',
                'triceps',
                'core',
                'quads',
                'hamstrings',
                'glutes',
                'calves',
              ], (value) => setState(() => _muscle = value)),
              _filter('Equipment', _equipment, [
                'barbell',
                'dumbbell',
                'cable',
                'machine',
                'bodyweight',
                'bands',
              ], (value) => setState(() => _equipment = value)),
              _filter('Difficulty', _difficulty, [
                'beginner',
                'intermediate',
                'advanced',
              ], (value) => setState(() => _difficulty = value)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: const Text('Favorites'),
                  selected: _favoritesOnly,
                  onSelected: (value) {
                    setState(() => _favoritesOnly = value);
                    _load();
                  },
                ),
              ),
              IconButton(
                tooltip: 'Apply filters',
                onPressed: _load,
                icon: const Icon(Icons.filter_alt_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _items,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError)
                return Center(
                  child: Padding(
                    padding: AppLayout.pagePadding(context),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Exercise catalogue could not be loaded.'),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              final items = snapshot.data ?? const [];
              if (items.isEmpty)
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      'No exercises match your filters. Try another muscle group or clear your search.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              return FutureBuilder<Set<String>>(
                future: _favorites,
                builder: (context, favoriteSnapshot) {
                  final favorites = favoriteSnapshot.data ?? <String>{};
                  final visibleItems = _favoritesOnly
                      ? items
                            .where((item) => favorites.contains(item['id']))
                            .toList(growable: false)
                      : items;
                  if (visibleItems.isEmpty)
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          _favoritesOnly
                              ? 'You have not favorited any matching exercises yet.'
                              : 'No exercises match this search.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  return ListView.builder(
                    itemCount: visibleItems.length,
                    itemBuilder: (context, index) {
                      final item = visibleItems[index];
                      final id = item['id'] as String;
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.fitness_center),
                          ),
                          title: Text(item['name'] as String? ?? 'Exercise'),
                          subtitle: Text(
                            '${item['primaryMuscle'] ?? 'Muscle'} · ${(item['equipment'] as List? ?? const []).join(', ')}',
                          ),
                          trailing: IconButton(
                            tooltip: favorites.contains(id)
                                ? 'Remove favorite'
                                : 'Add favorite',
                            onPressed: () =>
                                _toggleFavorite(id, favorites.contains(id)),
                            icon: Icon(
                              favorites.contains(id)
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                            ),
                          ),
                          onTap: () => _showDetails(item),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        if (_saving) const LinearProgressIndicator(),
      ],
    ),
  );

  Widget _filter(
    String label,
    String? selected,
    List<String> values,
    ValueChanged<String?> onChanged,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: DropdownButton<String?>(
      value: selected,
      hint: Text(label),
      underline: const SizedBox.shrink(),
      items: [
        DropdownMenuItem<String?>(value: null, child: Text('All $label')),
        for (final value in values)
          DropdownMenuItem<String?>(value: value, child: Text(value)),
      ],
      onChanged: (value) {
        onChanged(value);
        _load();
      },
    ),
  );

  Future<void> _toggleFavorite(String id, bool currentlyFavorite) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    try {
      await ref
          .read(exerciseCatalogueRepositoryProvider)
          .toggleFavorite(uid, id, !currentlyFavorite);
      _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Favorite could not be saved: $error')),
        );
    }
  }

  void _showDetails(Map<String, dynamic> item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.all(22),
            children: [
              Text(
                item['name'] as String? ?? 'Exercise',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                '${item['primaryMuscle'] ?? 'Muscle'} · ${(item['equipment'] as List? ?? const []).join(', ')} · ${item['difficulty'] ?? 'difficulty not listed'}',
              ),
              const SizedBox(height: 14),
              ExerciseTechniqueSection(exercise: item),
              const SizedBox(height: 18),
              const Text(
                'Instructions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final (index, instruction)
                  in (item['instructions'] as List? ?? const []).indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('${index + 1}. $instruction'),
                ),
              if ((item['commonMistakes'] as List? ?? const []).isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Common mistakes',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final value in item['commonMistakes']) Text('• $value'),
              ],
              if ((item['tips'] as List? ?? const []).isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Tips',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final value in item['tips']) Text('• $value'),
              ],
              if ((item['cautions'] as List? ?? const []).isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Cautions',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final value in item['cautions']) Text('• $value'),
              ],
              const SizedBox(height: 12),
              Text(
                'Source: ${item['attribution'] ?? 'user-created exercise'} · ${item['license'] ?? 'user-authored'}',
              ),
              const SizedBox(height: 12),
              const Text(
                'Videos in search results are third-party content and are not reviewed endorsements.',
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final uri = Uri.https('www.youtube.com', '/results', {
                    'search_query': '${item['name']} exercise form',
                  });
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.play_circle_outline),
                label: const Text('Watch form video'),
              ),
              if (item['source'] == 'user_custom')
                OutlinedButton.icon(
                  onPressed: () async {
                    final uid = ref.read(authStateProvider).value?.uid;
                    if (uid == null) return;
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete custom exercise?'),
                        content: const Text(
                          'This removes the exercise from your account. Existing workout snapshots will keep their saved name.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Keep'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true) return;
                    try {
                      await ref
                          .read(exerciseCatalogueRepositoryProvider)
                          .deleteCustom(uid, item['id'] as String);
                      if (context.mounted) {
                        Navigator.pop(context);
                        _load();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Custom exercise deleted.'),
                          ),
                        );
                      }
                    } catch (error) {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Exercise could not be deleted: $error',
                            ),
                          ),
                        );
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete custom exercise'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _customExercise() async {
    final name = TextEditingController();
    final instruction = TextEditingController();
    var muscle = 'chest';
    var equipment = 'bodyweight';
    var tracking = 'weight_reps';
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Custom exercise'),
          content: Form(
            key: form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v == null || v.trim().length < 2
                        ? 'Enter a name.'
                        : null,
                  ),
                  DropdownButtonFormField<String>(
                    value: muscle,
                    decoration: const InputDecoration(
                      labelText: 'Primary muscle',
                    ),
                    items:
                        const [
                              'chest',
                              'back',
                              'shoulders',
                              'biceps',
                              'triceps',
                              'core',
                              'quads',
                              'hamstrings',
                              'glutes',
                              'calves',
                              'cardio',
                              'mobility',
                            ]
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                    onChanged: (v) => update(() => muscle = v ?? muscle),
                  ),
                  DropdownButtonFormField<String>(
                    value: equipment,
                    decoration: const InputDecoration(labelText: 'Equipment'),
                    items:
                        const [
                              'bodyweight',
                              'barbell',
                              'dumbbell',
                              'cable',
                              'machine',
                              'bands',
                              'none',
                            ]
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                    onChanged: (v) => update(() => equipment = v ?? equipment),
                  ),
                  DropdownButtonFormField<String>(
                    value: tracking,
                    decoration: const InputDecoration(
                      labelText: 'Tracking type',
                    ),
                    items:
                        const [
                              'weight_reps',
                              'reps_only',
                              'time',
                              'distance_time',
                            ]
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                    onChanged: (v) => update(() => tracking = v ?? tracking),
                  ),
                  TextFormField(
                    controller: instruction,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Instructions',
                    ),
                    validator: (v) => v == null || v.trim().length < 10
                        ? 'Add a short instruction.'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate())
                  Navigator.pop(context, {
                    'name': name.text.trim(),
                    'primaryMuscle': muscle,
                    'equipment': [equipment],
                    'trackingType': tracking,
                    'instructions': instruction.text
                        .split('\n')
                        .where((v) => v.trim().isNotEmpty)
                        .toList(),
                    'secondaryMuscles': <String>[],
                    'aliases': <String>[],
                    'movementPattern': 'custom',
                    'difficulty': 'intermediate',
                    'isCompound': false,
                    'commonMistakes': <String>[],
                    'tips': <String>[],
                    'cautions': <String>[],
                    'alternatives': <String>[],
                    'unilateral': false,
                  });
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    instruction.dispose();
    if (result == null) return;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      final id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
      await ref.read(exerciseCatalogueRepositoryProvider).saveCustom(uid, {
        ...result,
        'id': id,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Custom exercise saved to your account.'),
          ),
        );
        _load();
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exercise could not be saved: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
