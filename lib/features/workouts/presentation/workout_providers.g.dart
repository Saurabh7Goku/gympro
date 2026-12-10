// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(workoutRepository)
final workoutRepositoryProvider = WorkoutRepositoryProvider._();

final class WorkoutRepositoryProvider
    extends
        $FunctionalProvider<
          WorkoutRepository,
          WorkoutRepository,
          WorkoutRepository
        >
    with $Provider<WorkoutRepository> {
  WorkoutRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutRepositoryHash();

  @$internal
  @override
  $ProviderElement<WorkoutRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutRepository create(Ref ref) {
    return workoutRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutRepository>(value),
    );
  }
}

String _$workoutRepositoryHash() => r'3d66b8b6fd58e4899c0a39738a6d8d328d056224';

@ProviderFor(recentWorkouts)
final recentWorkoutsProvider = RecentWorkoutsProvider._();

final class RecentWorkoutsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<WorkoutEntry>>,
          List<WorkoutEntry>,
          Stream<List<WorkoutEntry>>
        >
    with
        $FutureModifier<List<WorkoutEntry>>,
        $StreamProvider<List<WorkoutEntry>> {
  RecentWorkoutsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentWorkoutsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentWorkoutsHash();

  @$internal
  @override
  $StreamProviderElement<List<WorkoutEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<WorkoutEntry>> create(Ref ref) {
    return recentWorkouts(ref);
  }
}

String _$recentWorkoutsHash() => r'fc7d36836284a6ef90be1f235014d7da2f5a1e13';

@ProviderFor(activeWorkout)
final activeWorkoutProvider = ActiveWorkoutProvider._();

final class ActiveWorkoutProvider
    extends
        $FunctionalProvider<
          AsyncValue<WorkoutEntry?>,
          WorkoutEntry?,
          Stream<WorkoutEntry?>
        >
    with $FutureModifier<WorkoutEntry?>, $StreamProvider<WorkoutEntry?> {
  ActiveWorkoutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeWorkoutProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeWorkoutHash();

  @$internal
  @override
  $StreamProviderElement<WorkoutEntry?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<WorkoutEntry?> create(Ref ref) {
    return activeWorkout(ref);
  }
}

String _$activeWorkoutHash() => r'476c46240b25bcca6d8d86285621ac3aa6fc727b';
