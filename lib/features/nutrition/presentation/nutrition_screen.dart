import '../../../core/widgets/premium_layout.dart';
import '../../../core/config/ai_error_message.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../data/nutrition_repository.dart';
import '../domain/nutrition_targets.dart';
import 'nutrition_providers.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});
  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  final _picker = ImagePicker();
  bool _busy = false;
  String? _error;
  String get _today => _date(DateTime.now());

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String get _yesterday =>
      _date(DateTime.now().subtract(const Duration(days: 1)));

  Future<void> _manualMeal({
    NutritionMeal? existing,
    NutritionMeal? suggestion,
    List<String> assumptions = const [],
    String? uncertainty,
  }) async {
    final initial = existing ?? suggestion;
    final reviewAssumptions = assumptions.isEmpty
        ? suggestion?.assumptions ?? const <String>[]
        : assumptions;
    final reviewUncertainty = uncertainty ?? suggestion?.uncertainty;
    final name = TextEditingController(text: initial?.name ?? '');
    final calories = TextEditingController(
      text: initial?.calories.toStringAsFixed(0) ?? '',
    );
    final protein = TextEditingController(
      text: initial?.proteinG.toStringAsFixed(1) ?? '',
    );
    final carbs = TextEditingController(
      text: initial?.carbsG.toStringAsFixed(1) ?? '',
    );
    final fat = TextEditingController(
      text: initial?.fatG.toStringAsFixed(1) ?? '',
    );
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'Review meal' : 'Edit meal'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (reviewAssumptions.isNotEmpty) ...[
                  Text(
                    'Estimate uncertainty: ${reviewUncertainty ?? 'unknown'}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  for (final item in reviewAssumptions)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('• $item'),
                    ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Meal name'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a name.' : null,
                ),
                TextFormField(
                  controller: calories,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Calories'),
                  validator: _numberValidator,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: protein,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Protein g',
                        ),
                        validator: _numberValidator,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: carbs,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Carbs g'),
                        validator: _numberValidator,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: fat,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Fat g'),
                        validator: _numberValidator,
                      ),
                    ),
                  ],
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
                  'calories': double.parse(calories.text),
                  'proteinG': double.parse(protein.text),
                  'carbsG': double.parse(carbs.text),
                  'fatG': double.parse(fat.text),
                });
            },
            child: const Text('Save meal'),
          ),
        ],
      ),
    );
    name.dispose();
    calories.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
    if (result == null) return;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final meal = NutritionMeal(
      id: existing?.id ?? suggestion?.id ?? const Uuid().v4(),
      name: result['name'] as String,
      calories: result['calories'] as double,
      proteinG: result['proteinG'] as double,
      carbsG: result['carbsG'] as double,
      fatG: result['fatG'] as double,
      loggedAt: existing?.loggedAt ?? suggestion?.loggedAt ?? DateTime.now(),
      assumptions: reviewAssumptions,
      uncertainty: reviewUncertainty,
      sourceMealId: existing?.sourceMealId,
    );
    await _run(() async {
      final repo = ref.read(nutritionRepositoryProvider);
      if (existing == null)
        await repo.addMeal(uid, _today, meal);
      else
        await repo.editMeal(uid, _today, meal);
      ref.invalidate(nutritionDayProvider(_today));
    }, success: existing == null ? 'Meal saved.' : 'Meal updated.');
  }

  String? _numberValidator(String? value) {
    final number = double.tryParse(value ?? '');
    return number == null || !number.isFinite || number < 0 || number > 10000
        ? 'Enter a valid amount.'
        : null;
  }

  Future<void> _run(
    Future<void> Function() action, {
    required String success,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (mounted)
        setState(
          () => _error =
              'The change could not be saved: ${aiErrorMessage(error)}',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _clarification(String question) async {
    final controller = TextEditingController();
    final answer = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clarify portion'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(question),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Your answer'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return answer;
  }

  Future<void> _estimateText() async {
    final profile = ref.read(currentProfileProvider).value;
    if (profile == null || !profile.aiProcessingConsent) {
      setState(
        () => _error = 'Enable AI processing consent in Settings before requesting an estimate.',
      );
      return;
    }
    final input = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Estimate from description'),
        content: TextField(
          controller: input,
          maxLines: 4,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Describe food and approximate portions',
            hintText: '2 rotis, one bowl of dal, paneer curry',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input.text.trim()),
            child: const Text('Estimate'),
          ),
        ],
      ),
    );
    input.dispose();
    if (text == null || text.isEmpty) return;
    await _run(() async {
      var estimate = await ref
          .read(nutritionEstimateServiceProvider)
          .estimateText(profile, text);
      if (estimate['needsClarification'] == true &&
          estimate['clarificationQuestion'] is String) {
        final answer = await _clarification(
          estimate['clarificationQuestion'] as String,
        );
        if (answer == null || answer.isEmpty)
          throw StateError(
            'Add the requested portion detail before saving this estimate.',
          );
        estimate = await ref
            .read(nutritionEstimateServiceProvider)
            .estimateText(profile, '$text\nPortion clarification: $answer');
      }
      await _reviewEstimate(estimate);
    }, success: 'Estimate saved after your review.');
  }

  Future<void> _estimatePhoto() async {
    final profile = ref.read(currentProfileProvider).value;
    if (profile == null || !profile.aiProcessingConsent) {
      setState(
        () => _error = 'Enable AI processing consent in Settings before requesting an estimate.',
      );
      return;
    }
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      final mimeType = switch (photo.mimeType) {
        'image/png' => 'image/png',
        'image/webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      await _run(() async {
        var estimate = await ref
            .read(nutritionEstimateServiceProvider)
            .estimatePhoto(profile, bytes, mimeType);
        if (estimate['needsClarification'] == true &&
            estimate['clarificationQuestion'] is String) {
          final answer = await _clarification(
            estimate['clarificationQuestion'] as String,
          );
          if (answer == null || answer.isEmpty)
            throw StateError(
              'Add the requested portion detail before saving this estimate.',
            );
          estimate = await ref
              .read(nutritionEstimateServiceProvider)
              .estimatePhoto(profile, bytes, mimeType, clarification: answer);
        }
        await _reviewEstimate(estimate);
      }, success: 'Estimate saved after your review.');
    } catch (error) {
      if (mounted)
        setState(
          () => _error = 'Photo estimate failed: ${aiErrorMessage(error)}',
        );
    }
  }

  Future<void> _reviewEstimate(Map<String, dynamic> estimate) async {
    final foods = List<Map<String, dynamic>>.from(
      (estimate['foods'] as List).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
    final name = foods.map((food) => food['name'] as String).join(', ');
    final assumptions = [
      for (final food in foods) '${food['name']}: ${food['portionAssumption']}',
      ...List<String>.from(estimate['assumptions'] as List? ?? const []),
    ];
    final meal = NutritionMeal(
      id: const Uuid().v4(),
      name: name,
      calories: foods.fold<double>(
        0,
        (sum, food) => sum + (food['calories'] as num).toDouble(),
      ),
      proteinG: foods.fold<double>(
        0,
        (sum, food) => sum + (food['proteinG'] as num).toDouble(),
      ),
      carbsG: foods.fold<double>(
        0,
        (sum, food) => sum + (food['carbsG'] as num).toDouble(),
      ),
      fatG: foods.fold<double>(
        0,
        (sum, food) => sum + (food['fatG'] as num).toDouble(),
      ),
      loggedAt: DateTime.now(),
      assumptions: assumptions,
      uncertainty: estimate['uncertainty'] as String?,
    );
    await _manualMeal(suggestion: meal);
  }

  Future<void> _deleteMeal(String uid, String id) async => _run(() async {
    await ref.read(nutritionRepositoryProvider).deleteMeal(uid, _today, id);
    ref.invalidate(nutritionDayProvider(_today));
  }, success: 'Meal deleted.');

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(currentProfileProvider).value;
    final log = ref.watch(nutritionDayProvider(_today));
    final targets = profile == null ? null : NutritionTargets.estimate(profile);
    return AppPage(
      appBar: AppBar(title: const Text('Nutrition')),
      body: log.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: AppLayout.pagePadding(context),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Nutrition log could not be loaded: $error'),
                TextButton(
                  onPressed: () => ref.invalidate(nutritionDayProvider(_today)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (day) => ListView(
          padding: AppLayout.pagePadding(context),
          children: [
            Text(
              'Today · ${day.localDate}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (day.pending)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Some changes are waiting to sync.'),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('YOUR DAILY NOURISHMENT'),
                    const SizedBox(height: 18),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${day.calories.round()}',
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            targets?.calories == null
                                ? 'kcal logged'
                                : '/ ${targets!.calories!.round()} kcal estimated target',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    if (targets?.calories != null) ...[
                      const SizedBox(height: 18),
                      LinearProgressIndicator(
                        value: (day.calories / targets!.calories!).clamp(0, 1),
                        minHeight: 6,
                      ),
                    ],
                    const SizedBox(height: 24),
                    AdaptivePanels(
                      minWidth: 120,
                      gap: 12,
                      children: [
                        for (final macro in [
                          ('Protein', day.proteinG, targets?.proteinG),
                          ('Carbs', day.carbsG, targets?.carbsG),
                          ('Fats', day.fatG, targets?.fatG),
                        ])
                          MetricTile(
                            label: macro.$1,
                            value: '${macro.$2.round()}',
                            unit: 'grams logged',
                            note: macro.$3 == null
                                ? null
                                : 'of ${macro.$3!.round()} g estimated',
                          ),
                      ],
                    ),
                    if (targets?.warning != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          targets!.warning!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.water_drop_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Water logged',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${day.waterMl} ml',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _busy || user == null
                          ? null
                          : () => _run(() async {
                              await ref
                                  .read(nutritionRepositoryProvider)
                                  .addWater(user.uid, _today, 250);
                              ref.invalidate(nutritionDayProvider(_today));
                            }, success: '250 ml water added.'),
                      child: const Text('+250 ml'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Meals',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Add meal manually',
                  onPressed: _busy ? null : () => _manualMeal(),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (day.meals.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'No meals logged today. Add a real meal or review an estimate before saving it.',
                  ),
                ),
              ),
            for (final meal in day.meals)
              Card(
                child: ListTile(
                  title: Text(meal.name),
                  subtitle: Text(
                    '${meal.calories.round()} kcal · P ${meal.proteinG.round()} g · C ${meal.carbsG.round()} g · F ${meal.fatG.round()} g${meal.uncertainty == null ? '' : ' · ${meal.uncertainty} uncertainty'}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (user == null) return;
                      if (value == 'edit') _manualMeal(existing: meal);
                      if (value == 'delete') _deleteMeal(user.uid, meal.id);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _estimateText,
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Estimate from text with Gemini'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _estimatePhoto,
              icon: const Icon(Icons.photo_outlined),
              label: const Text('Estimate from a meal photo'),
            ),
            OutlinedButton.icon(
              onPressed: _busy || user == null
                  ? null
                  : () => _run(() async {
                      await ref
                          .read(nutritionRepositoryProvider)
                          .repeatYesterday(user.uid, _yesterday, _today);
                      ref.invalidate(nutritionDayProvider(_today));
                    }, success: 'Yesterday’s meals copied without duplicates.'),
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text('Repeat yesterday’s meals'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            const Text(
              'Calories and macros are estimates. Meal-photo inference is uncertain and uses the image only for this request; the photo is not saved to your account by this flow.',
            ),
          ],
        ),
      ),
    );
  }
}
