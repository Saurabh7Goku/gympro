import '../../../core/widgets/premium_layout.dart';
import 'profile_widgets.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as timezone;

import '../../../core/units/fitness_calculations.dart';
import '../../../core/units/unit_system.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/domain/readiness_policy.dart';
import '../../profile/presentation/profile_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _trainingMonths = TextEditingController(text: '0');
  final _currentFrequency = TextEditingController(text: '0');
  final _targetWeight = TextEditingController();
  final _restingHr = TextEditingController();
  final _bodyFat = TextEditingController();
  final _limitations = TextEditingController();
  final _reminderTime = TextEditingController(text: '18:00');
  final _continuousJog = TextEditingController();
  final _targetDate = TextEditingController();

  int _step = 0;
  bool _imperial = false;
  bool _acknowledged = false;
  bool? _readinessFlag;
  bool _aiConsent = false;
  bool _locationConsent = false;
  bool _healthConsent = false;
  bool _hydrated = false;
  bool _saving = false;
  FormulaSex _formulaSex = FormulaSex.notProvided;
  String _goal = 'general_fitness';
  String _experience = 'beginner';
  String _diet = 'custom';
  String _outsideActivity = 'light';
  int _trainingDays = 3;
  int _sessionMinutes = 60;
  final Set<int> _weekdays = {1, 3, 5};
  final Set<String> _equipment = {};
  final Set<String> _cardio = {'none'};
  final Set<String> _priorityMuscles = {};
  String? _error;

  static const _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const _equipmentOptions = [
    'full_gym',
    'home_dumbbells',
    'bodyweight',
    'bands',
    'custom',
  ];
  static const _cardioOptions = [
    'running',
    'cycling',
    'swimming',
    'walking',
    'rowing',
    'elliptical',
    'treadmill',
    'hiit',
    'none',
  ];
  static const _muscles = [
    'chest',
    'back',
    'shoulders',
    'arms',
    'core',
    'glutes',
    'quads',
    'hamstrings',
    'calves',
  ];

  @override
  void initState() {
    super.initState();
    _name.text =
        ref.read(authRepositoryProvider).currentUser?.displayName ?? '';
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    if (uid != null) _restoreDraft(uid);
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _age,
      _height,
      _weight,
      _trainingMonths,
      _currentFrequency,
      _targetWeight,
      _restingHr,
      _bodyFat,
      _limitations,
      _reminderTime,
      _continuousJog,
      _targetDate,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _hydrate(UserProfile profile) {
    if (_hydrated) return;
    _hydrated = true;
    _name.text = profile.displayName;
    _age.text = '${profile.age}';
    _imperial = profile.units == UnitSystem.imperial;
    _height.text =
        '${_imperial ? Units.cmToInches(profile.heightCm) : profile.heightCm}';
    _weight.text =
        '${_imperial ? Units.kgToPounds(profile.weightKg) : profile.weightKg}';
    _trainingMonths.text = '${profile.trainingMonths}';
    _currentFrequency.text = '${profile.currentFrequency}';
    _targetWeight.text = profile.targetWeightKg == null
        ? ''
        : '${_imperial ? Units.kgToPounds(profile.targetWeightKg!) : profile.targetWeightKg}';
    _restingHr.text = profile.restingHeartRate?.toString() ?? '';
    _bodyFat.text = profile.bodyFatPercent?.toString() ?? '';
    _limitations.text = profile.limitations;
    _reminderTime.text = profile.preferredReminderTime;
    _continuousJog.text = profile.continuousJogMinutes?.toString() ?? '';
    _targetDate.text = profile.targetDate ?? '';
    _goal = profile.goal;
    _experience = profile.experience;
    _diet = profile.dietPreference ?? 'custom';
    _outsideActivity = profile.activityOutsideTraining ?? 'light';
    _trainingDays = profile.trainingDays;
    _sessionMinutes = profile.sessionMinutes;
    _weekdays
      ..clear()
      ..addAll(profile.preferredWeekdays);
    _equipment
      ..clear()
      ..addAll(profile.equipment);
    _cardio
      ..clear()
      ..addAll(profile.cardioPreferences);
    _priorityMuscles
      ..clear()
      ..addAll(profile.priorityMuscles);
    _formulaSex = profile.formulaSex;
    _acknowledged = profile.readinessAcknowledged;
    _readinessFlag = profile.readinessFlag;
    _aiConsent = profile.aiProcessingConsent;
    _locationConsent = profile.locationConsent;
    _healthConsent = profile.healthDataConsent;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentProfileProvider, (_, next) {
      final profile = next.value;
      if (profile != null && !_hydrated) setState(() => _hydrate(profile));
    });
    final existing = ref.watch(currentProfileProvider).value;
    if (existing != null && !_hydrated) _hydrate(existing);
    final user = ref.watch(authStateProvider).value;
    final theme = Theme.of(context);
    return Scaffold(
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: AppLayout.gutter(context),
            vertical: 14,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      if (_step > 0) ...[
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() {
                                  _step--;
                                  _error = null;
                                }),
                          child: const Text('Back'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _saving
                              ? null
                              : () => _continue(user?.uid),
                          child: _saving
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_step == 3 ? 'Save profile' : 'Continue'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppLayout.gutter(context),
                      18,
                      AppLayout.gutter(context),
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your training profile',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var index = 0; index < 4; index++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: index == 3 ? 0 : 8,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: index <= _step ? 1 : 0,
                                          minHeight: 4,
                                          color: theme.colorScheme.secondary,
                                          backgroundColor:
                                              theme.colorScheme.outlineVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        [
                                          'Basics',
                                          'Training',
                                          'Readiness',
                                          'Review',
                                        ][index],
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: index == _step
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: index == _step
                                                  ? theme.colorScheme.onSurface
                                                  : theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      key: ValueKey('profile-step-$_step'),
                      padding: AppLayout.pagePadding(context),
                      children: [_stepContent(context)],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepContent(BuildContext context) => switch (_step) {
    0 => _basicStep(context),
    1 => _trainingStep(context),
    2 => _readinessStep(context),
    _ => _reviewStep(context),
  };

  Widget _heading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow('Step ${_step + 1} / 04'),
        const SizedBox(height: 10),
        Text(title, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 10),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    ),
  );

  static String _display(String value) => switch (value) {
    'hypertrophy' => 'Build muscle',
    'full_gym' => 'Full gym',
    'home_dumbbells' => 'Dumbbells',
    'hiit' => 'HIIT',
    'none' => 'No cardio',
    _ =>
      value.isEmpty
          ? ''
          : '${value[0].toUpperCase()}${value.substring(1).replaceAll('_', ' ')}',
  };

  Widget _label(String title) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Text(title, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _basicStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Let’s start with you.',
        'Your age and measurements help tailor your training and estimates.',
      ),
      const SizedBox(height: 18),
      ProfilePanel(
        title: 'The essentials',
        icon: Icons.person_outline_rounded,
        children: [
          TextFormField(
            style: Theme.of(context).textTheme.titleMedium,
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (v) =>
                v == null || v.trim().length < 2 ? 'Enter your name.' : null,
          ),
          const SizedBox(height: 12),
          _numberField(
            _age,
            'Age',
            suffix: 'years',
            decimal: false,
            validator: (v) {
              final value = int.tryParse(v ?? '');
              return value == null || value < 18 || value > 80
                  ? 'FitForge plans support adults aged 18–80.'
                  : null;
            },
          ),
        ],
      ),
      ProfilePanel(
        title: 'Your measurements',
        icon: Icons.straighten_rounded,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use pounds and inches'),
            subtitle: const Text('Turn off to use kilograms and centimetres.'),
            value: _imperial,
            onChanged: _changeUnits,
          ),
          _numberField(
            _height,
            'Height',
            suffix: _imperial ? 'in' : 'cm',
            validator: (v) {
              final value = double.tryParse(v ?? '');
              final cm = value == null
                  ? 0
                  : (_imperial ? Units.inchesToCm(value) : value);
              return cm < 100 || cm > 230
                  ? 'Enter a height between 100 and 230 cm.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          _numberField(
            _weight,
            'Current weight',
            suffix: _imperial ? 'lb' : 'kg',
            validator: (v) {
              final value = double.tryParse(v ?? '');
              final kg = value == null
                  ? 0
                  : (_imperial ? Units.poundsToKg(value) : value);
              return kg < 30 || kg > 300
                  ? 'Enter a weight between 30 and 300 kg.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
      ProfilePanel(
        title: 'Energy estimates',
        icon: Icons.bolt_outlined,
        description:
            'Optional · Used only for resting and daily energy estimates.',
        children: [
          DropdownButtonFormField<FormulaSex>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _formulaSex,
            decoration: const InputDecoration(labelText: 'Formula coefficient'),
            items: const [
              DropdownMenuItem(
                value: FormulaSex.male,
                child: Text('Male coefficient'),
              ),
              DropdownMenuItem(
                value: FormulaSex.female,
                child: Text('Female coefficient'),
              ),
              DropdownMenuItem(
                value: FormulaSex.notProvided,
                child: Text('Prefer not to say / other'),
              ),
            ],
            onChanged: (v) =>
                setState(() => _formulaSex = v ?? FormulaSex.notProvided),
          ),
          const SizedBox(height: 6),
          Text(
            'The formula uses a male or female coefficient. Choose “Prefer not to say / other” to skip calorie estimates.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ],
  );

  void _changeUnits(bool imperial) {
    if (imperial == _imperial) return;
    setState(() {
      for (final controller in [_weight, _targetWeight]) {
        final value = double.tryParse(controller.text);
        if (value != null) {
          controller.text =
              (imperial ? Units.kgToPounds(value) : Units.poundsToKg(value))
                  .toStringAsFixed(1);
        }
      }
      final height = double.tryParse(_height.text);
      if (height != null) {
        _height.text =
            (imperial ? Units.cmToInches(height) : Units.inchesToCm(height))
                .toStringAsFixed(1);
      }
      _imperial = imperial;
    });
  }

  Widget _trainingStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Make it fit your life.',
        'Choose a goal and a schedule you can come back to each week.',
      ),
      const SizedBox(height: 18),
      ProfilePanel(
        title: 'Your main focus',
        icon: Icons.flag_outlined,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _goal,
            decoration: const InputDecoration(labelText: 'Primary goal'),
            items: const [
              DropdownMenuItem(value: 'fat_loss', child: Text('Fat loss')),
              DropdownMenuItem(
                value: 'hypertrophy',
                child: Text('Muscle gain'),
              ),
              DropdownMenuItem(value: 'strength', child: Text('Strength')),
              DropdownMenuItem(
                value: 'general_fitness',
                child: Text('General fitness'),
              ),
              DropdownMenuItem(value: 'endurance', child: Text('Endurance')),
              DropdownMenuItem(
                value: 'recomposition',
                child: Text('Recomposition'),
              ),
            ],
            onChanged: (v) => setState(() => _goal = v ?? _goal),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _experience,
            decoration: const InputDecoration(labelText: 'Experience'),
            items: const [
              DropdownMenuItem(value: 'beginner', child: Text('Beginner')),
              DropdownMenuItem(
                value: 'intermediate',
                child: Text('Intermediate'),
              ),
              DropdownMenuItem(value: 'advanced', child: Text('Advanced')),
            ],
            onChanged: (v) => setState(() => _experience = v ?? _experience),
          ),
          const SizedBox(height: 12),
        ],
      ),
      ProfilePanel(
        title: 'Your training history',
        icon: Icons.history_rounded,
        description: 'A starting point for your training volume.',
        children: [
          _numberField(
            _trainingMonths,
            'Time training',
            suffix: 'months',
            decimal: false,
            optional: true,
            validator: (v) {
              final n = v == null || v.isEmpty ? 0 : int.tryParse(v);
              return n == null || n < 0 || n > 600
                  ? 'Enter months from 0 to 600.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          _numberField(
            _currentFrequency,
            'Current training frequency',
            suffix: 'days/week',
            decimal: false,
            optional: true,
            validator: (v) {
              final n = v == null || v.isEmpty ? 0 : int.tryParse(v);
              return n == null || n < 0 || n > 7 ? 'Enter 0–7 days.' : null;
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
      ProfilePanel(
        title: 'Your weekly rhythm',
        icon: Icons.calendar_today_outlined,
        children: [
          DropdownButtonFormField<int>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _trainingDays,
            decoration: const InputDecoration(
              labelText: 'Available days per week',
            ),
            items: [
              for (var i = 2; i <= 7; i++)
                DropdownMenuItem(value: i, child: Text('$i days')),
            ],
            onChanged: (v) => setState(() {
              _trainingDays = v ?? 3;
              while (_weekdays.length > _trainingDays) {
                _weekdays.remove(_weekdays.last);
              }
              for (var i = 1; _weekdays.length < _trainingDays && i <= 7; i++) {
                _weekdays.add(i);
              }
            }),
          ),
          const SizedBox(height: 8),
          _label('Preferred weekdays'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 1; i <= 7; i++)
                FilterChip(
                  label: Text(_weekdayLabels[i - 1]),
                  selected: _weekdays.contains(i),
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      if (_weekdays.length < _trainingDays) _weekdays.add(i);
                    } else if (_weekdays.length > 1)
                      _weekdays.remove(i);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _sessionMinutes,
            decoration: const InputDecoration(labelText: 'Session length'),
            items: const [30, 45, 60, 75, 90]
                .map(
                  (i) => DropdownMenuItem(value: i, child: Text('$i minutes')),
                )
                .toList(),
            onChanged: (v) => setState(() => _sessionMinutes = v ?? 60),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _reminderTime,
            decoration: const InputDecoration(
              labelText: 'Preferred reminder time',
              hintText: '18:00',
              helperText: '24-hour local time; reminders are optional.',
            ),
            validator: (value) {
              final parts = (value ?? '').split(':');
              final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
              final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
              return hour == null ||
                      minute == null ||
                      hour < 0 ||
                      hour > 23 ||
                      minute < 0 ||
                      minute > 59
                  ? 'Use 24-hour time such as 18:00.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
      ProfilePanel(
        title: 'Your training setup',
        icon: Icons.fitness_center_outlined,
        children: [
          _label('Equipment you can use'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _equipmentOptions)
                FilterChip(
                  label: Text(_display(item)),
                  selected: _equipment.contains(item),
                  onSelected: (v) => setState(
                    () => v ? _equipment.add(item) : _equipment.remove(item),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _label('Cardio preferences'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _cardioOptions)
                FilterChip(
                  label: Text(_display(item)),
                  selected: _cardio.contains(item),
                  onSelected: (v) => setState(() {
                    if (item == 'none' && v) {
                      _cardio
                        ..clear()
                        ..add('none');
                    } else {
                      _cardio.remove('none');
                      if (v)
                        _cardio.add(item);
                      else
                        _cardio.remove(item);
                      if (_cardio.isEmpty) _cardio.add('none');
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
      ProfilePanel(
        title: 'Preferences and targets',
        icon: Icons.tune_rounded,
        description: 'Optional · Leave these blank if you’re not sure.',
        children: [
          _numberField(
            _continuousJog,
            'Comfortable continuous jogging time',
            suffix: 'minutes',
            decimal: false,
            optional: true,
            validator: (value) {
              if (value == null || value.trim().isEmpty) return null;
              final number = int.tryParse(value);
              return number == null || number < 1 || number > 600
                  ? 'Enter a duration from 1 to 600 minutes.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _diet,
            decoration: const InputDecoration(
              labelText: 'Diet preference (optional)',
            ),
            items: const [
              DropdownMenuItem(
                value: 'custom',
                child: Text('Custom / not set'),
              ),
              DropdownMenuItem(value: 'vegetarian', child: Text('Vegetarian')),
              DropdownMenuItem(
                value: 'non_vegetarian',
                child: Text('Non-vegetarian'),
              ),
              DropdownMenuItem(value: 'vegan', child: Text('Vegan')),
              DropdownMenuItem(value: 'eggetarian', child: Text('Eggetarian')),
            ],
            onChanged: (v) => setState(() => _diet = v ?? _diet),
          ),
          const SizedBox(height: 12),
          _label('Priority muscle groups (optional)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _muscles)
                FilterChip(
                  label: Text(_display(item)),
                  selected: _priorityMuscles.contains(item),
                  onSelected: (v) => setState(
                    () => v
                        ? _priorityMuscles.add(item)
                        : _priorityMuscles.remove(item),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            style: Theme.of(context).textTheme.titleSmall,
            value: _outsideActivity,
            decoration: const InputDecoration(
              labelText: 'Activity outside training',
            ),
            items: const [
              DropdownMenuItem(
                value: 'sedentary',
                child: Text('Mostly seated'),
              ),
              DropdownMenuItem(value: 'light', child: Text('Light movement')),
              DropdownMenuItem(
                value: 'moderate',
                child: Text('Moderately active'),
              ),
              DropdownMenuItem(value: 'high', child: Text('Very active')),
            ],
            onChanged: (v) =>
                setState(() => _outsideActivity = v ?? _outsideActivity),
          ),
          const SizedBox(height: 12),
          _numberField(
            _targetWeight,
            'Target weight (optional)',
            suffix: _imperial ? 'lb' : 'kg',
            optional: true,
            validator: (value) {
              if (value == null || value.trim().isEmpty) return null;
              final parsed = double.tryParse(value);
              final kg = parsed == null
                  ? 0
                  : (_imperial ? Units.poundsToKg(parsed) : parsed);
              return parsed == null || !kg.isFinite || kg < 30 || kg > 300
                  ? 'Enter a target weight from 30 to 300 kg.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _targetDate,
            decoration: const InputDecoration(
              labelText: 'Target date (optional)',
              hintText: 'YYYY-MM-DD',
            ),
            validator: _targetDateValidator,
          ),
          const SizedBox(height: 12),
          _numberField(
            _restingHr,
            'Resting heart rate (optional)',
            suffix: 'bpm',
            decimal: false,
            optional: true,
            validator: (value) {
              if (value == null || value.trim().isEmpty) return null;
              final number = int.tryParse(value);
              return number == null || number < 30 || number > 120
                  ? 'Enter a resting heart rate from 30 to 120 bpm.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          _numberField(
            _bodyFat,
            'Body fat (optional estimate)',
            suffix: '%',
            optional: true,
            validator: (value) {
              if (value == null || value.trim().isEmpty) return null;
              final number = double.tryParse(value);
              return number == null ||
                      !number.isFinite ||
                      number < 2 ||
                      number > 75
                  ? 'Enter a percentage from 2 to 75.'
                  : null;
            },
          ),
        ],
      ),
    ],
  );

  Widget _readinessStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Train with confidence.',
        'A quick readiness check, followed by the permissions you control.',
      ),
      const SizedBox(height: 18),
      ProfilePanel(
        title: 'Before you begin',
        icon: Icons.favorite_border_rounded,
        description: 'Think about the past 12 months.',
        children: [
          Text(
            'Have you experienced any of these?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          for (final item in [
            'Chest pain during activity or fainting',
            'A medical restriction on exercise',
            'Another concern that makes exercise feel unsafe',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Icon(Icons.circle, size: 5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          AdaptivePanels(
            minWidth: 140,
            gap: 10,
            children: [
              ProfileChoice(
                title: 'No concerns',
                description: 'None of these apply to me.',
                icon: Icons.check_circle_outline_rounded,
                selected: _readinessFlag == false,
                onTap: () => setState(() => _readinessFlag = false),
              ),
              ProfileChoice(
                title: 'Yes / unsure',
                description: 'One applies, or I’m not sure.',
                icon: Icons.health_and_safety_outlined,
                selected: _readinessFlag == true,
                onTap: () => setState(() => _readinessFlag = true),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_readinessFlag == true) ...[
            const ProfileNotice(
              title: 'Get qualified advice first',
              message: ReadinessPolicy.guidance,
              warning: true,
            ),
            const SizedBox(height: 18),
          ],
          TextField(
            controller: _limitations,
            minLines: 2,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Anything else to consider?',
              hintText: 'Limitations, injuries or context',
              helperText: 'Optional · Share only what you’re comfortable with.',
            ),
          ),
          CheckboxListTile(
            value: _acknowledged,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (v) => setState(() => _acknowledged = v ?? false),
            title: Text(
              'I understand this is a self-check',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            subtitle: const Text(
              'This is not medical clearance. I’ll seek qualified advice if a concern applies.',
            ),
          ),
        ],
      ),
      ProfilePanel(
        title: 'You’re in control',
        icon: Icons.verified_user_outlined,
        description: 'All permissions below are optional. Change them any time in Settings.',
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _aiConsent,
            onChanged: (v) => setState(() => _aiConsent = v),
            title: const Text('AI coaching'),
            subtitle: const Text(
              'Send relevant profile details and training summaries to Firebase AI Logic when you request coaching or a plan.',
            ),
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _locationConsent,
            onChanged: (v) => setState(() => _locationConsent = v),
            title: const Text('GPS routes'),
            subtitle: const Text(
              'Save activity routes privately in your account. Manual cardio logging works without this.',
            ),
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _healthConsent,
            onChanged: (v) => setState(() => _healthConsent = v),
            title: const Text('Health data'),
            subtitle: const Text(
              'Read steps, workouts and heart-rate samples after you grant device permissions.',
            ),
          ),
        ],
      ),
    ],
  );

  Widget _reviewStep(BuildContext context) {
    final age = int.tryParse(_age.text);
    final height = double.tryParse(_height.text);
    final weight = double.tryParse(_weight.text);
    FitnessEstimate? estimate;
    if (age != null &&
        age >= 18 &&
        age <= 80 &&
        height != null &&
        weight != null &&
        height.isFinite &&
        weight.isFinite &&
        height > 0 &&
        weight > 0) {
      estimate = FitnessCalculations.estimate(
        age: age,
        heightCm: _imperial ? Units.inchesToCm(height) : height,
        weightKg: _imperial ? Units.poundsToKg(weight) : weight,
        formulaSex: _formulaSex,
        activityFactor: switch (_outsideActivity) {
          'sedentary' => 1.2,
          'moderate' => 1.55,
          'high' => 1.725,
          _ => 1.375,
        },
        restingHeartRate: int.tryParse(_restingHr.text),
      );
    }
    final theme = Theme.of(context);
    final weekdays = _weekdays.toList()..sort();
    final ready = _acknowledged && _readinessFlag == false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          'Your starting point.',
          'Check your details before saving. You can adjust your profile any time.',
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('YOUR TRAINING BLUEPRINT'),
              const SizedBox(height: 14),
              Text(_name.text.trim(), style: theme.textTheme.headlineMedium),
              const SizedBox(height: 7),
              Text(
                '${_display(_goal)} · ${_display(_experience)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              AdaptivePanels(
                minWidth: 105,
                gap: 20,
                children: [
                  _summaryNumber('$_trainingDays', 'days per week'),
                  _summaryNumber('$_sessionMinutes', 'min per session'),
                ],
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final day in weekdays)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _weekdayLabels[day - 1],
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ProfileNotice(
          title: ready
              ? (_aiConsent
                    ? 'Ready to review a plan'
                    : 'Profile ready · AI coaching is off')
              : 'Training plans are restricted',
          message: ready
              ? (_aiConsent
                    ? 'Save your profile, then request and review your training plan.'
                    : 'You can log training manually. Enable AI coaching in Settings to request a plan.')
              : 'Speak with a qualified healthcare professional before following a prescriptive plan. Logging remains available.',
          icon: ready
              ? Icons.check_circle_outline_rounded
              : Icons.health_and_safety_outlined,
          warning: !ready,
        ),
        const SizedBox(height: 24),
        ProfilePanel(
          title: 'Your details',
          icon: Icons.person_outline_rounded,
          children: [
            ProfileFact(label: 'Age', value: '${_age.text} years'),
            ProfileFact(
              label: 'Height',
              value: '${_height.text} ${_imperial ? 'in' : 'cm'}',
            ),
            ProfileFact(
              label: 'Weight',
              value: '${_weight.text} ${_imperial ? 'lb' : 'kg'}',
            ),
            ProfileFact(
              label: 'Equipment',
              value: _equipment.map(_display).join(', '),
            ),
            ProfileFact(
              label: 'Cardio',
              value: _cardio.map(_display).join(', '),
            ),
          ],
        ),
        if (estimate != null) ...[
          _label('Your estimated baseline'),
          Text(
            'Reference values, not a calorie prescription or medical assessment.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          if (estimate.bmrKcal != null) ...[
            AdaptivePanels(
              minWidth: 135,
              gap: 12,
              children: [
                MetricTile(
                  label: 'Resting energy',
                  value: '${estimate.bmrKcal!.round()}',
                  unit: 'kcal / day',
                  note: 'BMR · energy at rest',
                ),
                MetricTile(
                  label: 'Daily energy',
                  value: '${estimate.tdeeKcal!.round()}',
                  unit: 'kcal / day',
                  note: 'TDEE · includes activity',
                  highlight: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ] else ...[
            const ProfileNotice(
              title: 'Calorie estimates skipped',
              message: 'No formula coefficient was selected. Your training profile can still be saved.',
            ),
            const SizedBox(height: 12),
          ],
          AdaptivePanels(
            minWidth: 135,
            gap: 12,
            children: [
              MetricTile(
                label: 'BMI estimate',
                value: estimate.bmi!.toStringAsFixed(1),
                note: 'From your height and weight',
              ),
              MetricTile(
                label: 'Maximum heart rate',
                value: '${estimate.maxHeartRate}',
                unit: 'bpm · estimated',
              ),
            ],
          ),
          const SizedBox(height: 20),
          ProfilePanel(
            title: 'Heart-rate zones',
            icon: Icons.monitor_heart_outlined,
            description: _restingHr.text.isNotEmpty
                ? 'Estimated with your resting heart rate (Karvonen).'
                : 'Estimated as a percentage of your maximum heart rate.',
            children: [
              for (final zone in estimate.heartRateZones)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: zone.zone == 2
                              ? theme.colorScheme.secondaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Z${zone.zone}',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          [
                            'Easy',
                            'Steady',
                            'Moderate',
                            'Hard',
                            'Peak',
                          ][zone.zone - 1],
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${zone.lowerBpm}–${zone.upperBpm} bpm',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                'Zones are estimates. Adjust effort to your response and professional guidance.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ] else
          const ProfileNotice(
            title: 'Estimates unavailable',
            message: 'Add valid age, height and weight in Basics to see your baseline.',
          ),
        ProfilePanel(
          title: 'Your permissions',
          icon: Icons.shield_outlined,
          children: [
            ProfileFact(
              label: 'AI coaching',
              value: _aiConsent ? 'Enabled' : 'Off',
            ),
            ProfileFact(
              label: 'GPS routes',
              value: _locationConsent ? 'Enabled' : 'Off',
            ),
            ProfileFact(
              label: 'Health data',
              value: _healthConsent ? 'Enabled' : 'Off',
            ),
          ],
        ),
      ],
    );
  }

  Widget _summaryNumber(String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Theme.of(context).textTheme.displaySmall),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  Widget _numberField(
    TextEditingController controller,
    String label, {
    String? suffix,
    bool decimal = true,
    bool optional = false,
    String? Function(String?)? validator,
  }) => TextFormField(
    style: Theme.of(context).textTheme.titleMedium,
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    decoration: InputDecoration(
      labelText: label,
      suffixText: suffix,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      helperText: optional ? 'Optional' : null,
    ),
    validator:
        validator ??
        (value) {
          if (optional && (value == null || value.isEmpty)) return null;
          return double.tryParse(value ?? '') == null
              ? 'Enter a valid number.'
              : null;
        },
  );

  String? _targetDateValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(value.trim());
    final formatted = parsed == null
        ? ''
        : '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
    if (parsed == null || formatted != value.trim())
      return 'Use a real date in YYYY-MM-DD format.';
    final today = DateTime.now();
    if (DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
    ).isBefore(DateTime(today.year, today.month, today.day)))
      return 'Choose today or a future date.';
    return null;
  }

  Future<void> _continue(String? uid) async {
    setState(() => _error = null);
    if (_step < 3) {
      if (_step == 0 && !_form.currentState!.validate()) return;
      if (_step == 1) {
        if (!_form.currentState!.validate()) return;
        if (_equipment.isEmpty) {
          setState(
            () => _error = 'Choose at least one available equipment option.',
          );
          return;
        }
        if (_weekdays.length != _trainingDays) {
          setState(
            () => _error = 'Choose exactly $_trainingDays preferred weekdays.',
          );
          return;
        }
      }
      if (_step == 2 && (!_acknowledged || _readinessFlag == null)) {
        setState(
          () => _error = 'Answer the readiness question and acknowledge the information to continue.',
        );
        return;
      }
      if (uid != null) await _saveDraft(uid);
      if (mounted) setState(() => _step++);
      return;
    }
    if (uid == null) {
      setState(() => _error = 'Sign in again to save your profile.');
      return;
    }
    final parsedAge = int.tryParse(_age.text);
    final heightInput = double.tryParse(_height.text);
    final weightInput = double.tryParse(_weight.text);
    final heightCm = heightInput == null
        ? 0
        : (_imperial ? Units.inchesToCm(heightInput) : heightInput);
    final weightKg = weightInput == null
        ? 0
        : (_imperial ? Units.poundsToKg(weightInput) : weightInput);
    final validProfile =
        parsedAge != null &&
        parsedAge >= 18 &&
        parsedAge <= 80 &&
        heightCm >= 100 &&
        heightCm <= 230 &&
        weightKg >= 30 &&
        weightKg <= 300 &&
        _name.text.trim().length >= 2 &&
        (int.tryParse(_trainingMonths.text) ?? -1) >= 0 &&
        (int.tryParse(_trainingMonths.text) ?? 601) <= 600 &&
        (int.tryParse(_currentFrequency.text) ?? -1) >= 0 &&
        (int.tryParse(_currentFrequency.text) ?? 8) <= 7 &&
        _trainingDays >= 2 &&
        _trainingDays <= 7 &&
        [30, 45, 60, 75, 90].contains(_sessionMinutes);
    if (!validProfile ||
        !_acknowledged ||
        _readinessFlag == null ||
        _equipment.isEmpty ||
        _weekdays.length != _trainingDays) {
      setState(
        () => _error = 'Check required fields and readiness acknowledgment.',
      );
      return;
    }
    final h = heightInput!;
    final w = weightInput!;
    final target = double.tryParse(_targetWeight.text);
    final hr = int.tryParse(_restingHr.text);
    final bodyFat = double.tryParse(_bodyFat.text);
    final jog = int.tryParse(_continuousJog.text);
    final months = int.tryParse(_trainingMonths.text) ?? 0;
    final frequency = int.tryParse(_currentFrequency.text) ?? 0;
    final profile = UserProfile(
      schemaVersion: 1,
      displayName: _name.text.trim(),
      age: parsedAge,
      heightCm: _imperial ? Units.inchesToCm(h) : h,
      weightKg: _imperial ? Units.poundsToKg(w) : w,
      units: _imperial ? UnitSystem.imperial : UnitSystem.metric,
      goal: _goal,
      experience: _experience,
      trainingMonths: months,
      currentFrequency: frequency,
      trainingDays: _trainingDays,
      preferredWeekdays: _weekdays.toList()..sort(),
      sessionMinutes: _sessionMinutes,
      preferredReminderTime: _reminderTime.text.trim().isEmpty
          ? '18:00'
          : _reminderTime.text.trim(),
      timezoneId: timezone.local.name,
      equipment: _equipment.toList()..sort(),
      cardioPreferences: _cardio.toList()..sort(),
      continuousJogMinutes: jog,
      priorityMuscles: _priorityMuscles.toList()..sort(),
      formulaSex: _formulaSex,
      readinessAcknowledged: _acknowledged,
      readinessFlag: _readinessFlag == true,
      limitations: _limitations.text.trim(),
      aiProcessingConsent: _aiConsent,
      locationConsent: _locationConsent,
      healthDataConsent: _healthConsent,
      targetWeightKg: target == null
          ? null
          : (_imperial ? Units.poundsToKg(target) : target),
      dietPreference: _diet == 'custom' ? null : _diet,
      restingHeartRate: hr?.toDouble(),
      bodyFatPercent: bodyFat,
      targetDate: _targetDate.text.trim().isEmpty
          ? null
          : _targetDate.text.trim(),
      activityOutsideTraining: _outsideActivity,
    );
    final previousProfile = ref.read(currentProfileProvider).value;
    final materialChange =
        previousProfile != null &&
        (previousProfile.goal != profile.goal ||
            previousProfile.experience != profile.experience ||
            previousProfile.weightKg != profile.weightKg ||
            previousProfile.age != profile.age ||
            previousProfile.heightCm != profile.heightCm ||
            previousProfile.trainingDays != profile.trainingDays ||
            previousProfile.sessionMinutes != profile.sessionMinutes ||
            !listEquals(
              previousProfile.preferredWeekdays,
              profile.preferredWeekdays,
            ) ||
            !listEquals(previousProfile.equipment, profile.equipment) ||
            !listEquals(
              previousProfile.cardioPreferences,
              profile.cardioPreferences,
            ) ||
            previousProfile.limitations != profile.limitations);
    var openPlan = false;
    if (materialChange) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Update your training profile?'),
          content: const Text(
            'Saving these changes will not rewrite your accepted plan or any completed workout. You can review a fresh plan proposal after saving.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Save profile'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save and review plans'),
            ),
          ],
        ),
      );
      if (choice == null) return;
      openPlan = choice;
    }
    setState(() => _saving = true);
    try {
      await ref.read(profileRepositoryProvider).saveOnboarding(uid, profile);
      await ref
          .read(authRepositoryProvider)
          .currentUser
          ?.updateDisplayName(profile.displayName);
      ref.invalidate(currentProfileProvider);
      if (mounted) context.go(openPlan ? '/plan' : '/home');
    } catch (error) {
      if (mounted)
        setState(() => _error = 'Your profile could not be saved: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveDraft(String uid) async {
    final draft = <String, dynamic>{
      'step': _step,
      'displayName': _name.text.trim(),
      'age': _age.text,
      'heightInput': _height.text,
      'weightInput': _weight.text,
      'units': _imperial ? 'imperial' : 'metric',
      'goal': _goal,
      'experience': _experience,
      'trainingDays': _trainingDays,
      'weekdays': _weekdays.toList(),
      'sessionMinutes': _sessionMinutes,
      'equipment': _equipment.toList(),
      'cardioPreferences': _cardio.toList(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
    try {
      await ref.read(profileRepositoryProvider).saveDraft(uid, draft);
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'The draft could not sync. Check your connection; your entries are still on this screen.',
        );
    }
  }

  Future<void> _restoreDraft(String uid) async {
    try {
      final draft = await ref.read(profileRepositoryProvider).loadDraft(uid);
      if (draft == null || !mounted || _hydrated) return;
      setState(() {
        _step = ((draft['step'] as num?)?.toInt() ?? 0).clamp(0, 3);
        _name.text = draft['displayName'] as String? ?? _name.text;
        _age.text = draft['age'] as String? ?? '';
        _height.text = draft['heightInput'] as String? ?? '';
        _weight.text = draft['weightInput'] as String? ?? '';
        _imperial = draft['units'] == 'imperial';
        _goal = draft['goal'] as String? ?? _goal;
        _experience = draft['experience'] as String? ?? _experience;
        _trainingDays =
            (draft['trainingDays'] as num?)?.toInt() ?? _trainingDays;
        _sessionMinutes =
            (draft['sessionMinutes'] as num?)?.toInt() ?? _sessionMinutes;
        _weekdays
          ..clear()
          ..addAll(
            (draft['weekdays'] as List? ?? const []).whereType<num>().map(
              (v) => v.toInt(),
            ),
          );
        _equipment
          ..clear()
          ..addAll(
            (draft['equipment'] as List? ?? const []).whereType<String>(),
          );
        _cardio
          ..clear()
          ..addAll(
            (draft['cardioPreferences'] as List? ?? const [])
                .whereType<String>(),
          );
      });
    } catch (_) {
      // The form remains usable and can write a draft when connectivity returns.
    }
  }
}
