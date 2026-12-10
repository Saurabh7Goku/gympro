import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

class HealthDaySteps {
  const HealthDaySteps({required this.day, required this.steps});

  final DateTime day;
  final int steps;
}

class HealthWeekSummary {
  const HealthWeekSummary({
    required this.days,
    required this.workoutCount,
    required this.workoutMinutes,
    required this.heartRateSamples,
    this.averageHeartRate,
    this.minimumHeartRate,
    this.maximumHeartRate,
    this.exerciseMinutes,
  });

  final List<HealthDaySteps> days;
  final int workoutCount;
  final int workoutMinutes;
  final int heartRateSamples;
  final double? averageHeartRate;
  final double? minimumHeartRate;
  final double? maximumHeartRate;
  final double? exerciseMinutes;

  int get totalSteps => days.fold(0, (sum, item) => sum + item.steps);
}

class HealthRepository {
  HealthRepository({Health? health}) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  Future<HealthWeekSummary> readLastSevenDays() async {
    if (kIsWeb ||
        !(defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      throw UnsupportedError(
        'Health data connections are available on Android and iOS.',
      );
    }

    if (!_configured) {
      await _health.configure();
      _configured = true;
    }

    if (defaultTargetPlatform == TargetPlatform.android &&
        !await _health.isHealthConnectAvailable()) {
      throw StateError(
        'Install or enable Google Health Connect, then try again.',
      );
    }

    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final firstDay = todayStart.subtract(const Duration(days: 6));
    final end = today;
    final types = <HealthDataType>[
      HealthDataType.STEPS,
      HealthDataType.HEART_RATE,
      HealthDataType.WORKOUT,
      if (defaultTargetPlatform == TargetPlatform.iOS)
        HealthDataType.EXERCISE_TIME,
    ];
    final granted = await _health.requestAuthorization(
      types,
      permissions: List<HealthDataAccess>.filled(
        types.length,
        HealthDataAccess.READ,
      ),
    );
    if (!granted) {
      throw StateError(
        'Health data permission was not granted. You can change this in your device health settings.',
      );
    }

    final dailySteps = <HealthDaySteps>[];
    for (var offset = 0; offset < 7; offset++) {
      final day = firstDay.add(Duration(days: offset));
      final nextDay = day.add(const Duration(days: 1));
      final intervalEnd = nextDay.isAfter(end) ? end : nextDay;
      final count = intervalEnd.isAfter(day)
          ? await _health.getTotalStepsInInterval(day, intervalEnd)
          : 0;
      dailySteps.add(HealthDaySteps(day: day, steps: count ?? 0));
    }

    final points = _health.removeDuplicates(
      await _health.getHealthDataFromTypes(
        types: types.where((type) => type != HealthDataType.STEPS).toList(),
        startTime: firstDay,
        endTime: end,
      ),
    );
    final heartRates = points
        .where((point) => point.type == HealthDataType.HEART_RATE)
        .map((point) => point.value)
        .whereType<NumericHealthValue>()
        .map((value) => value.numericValue.toDouble())
        .where((value) => value > 0 && value < 300)
        .toList(growable: false);
    final workouts = points
        .where((point) => point.type == HealthDataType.WORKOUT)
        .toList();
    final workoutMinutes = workouts.fold<int>(0, (sum, point) {
      final duration = point.dateTo.difference(point.dateFrom).inMinutes;
      return sum + (duration > 0 ? duration : 0);
    });
    final exerciseMinutes = points
        .where((point) => point.type == HealthDataType.EXERCISE_TIME)
        .map((point) => point.value)
        .whereType<NumericHealthValue>()
        .fold<double>(0, (sum, value) => sum + value.numericValue.toDouble());
    final sortedHeartRates = [...heartRates]..sort();

    return HealthWeekSummary(
      days: dailySteps,
      workoutCount: workouts.length,
      workoutMinutes: workoutMinutes,
      heartRateSamples: heartRates.length,
      averageHeartRate: heartRates.isEmpty
          ? null
          : heartRates.reduce((left, right) => left + right) /
                heartRates.length,
      minimumHeartRate: sortedHeartRates.isEmpty
          ? null
          : sortedHeartRates.first,
      maximumHeartRate: sortedHeartRates.isEmpty ? null : sortedHeartRates.last,
      exerciseMinutes: defaultTargetPlatform == TargetPlatform.iOS
          ? exerciseMinutes
          : null,
    );
  }
}
