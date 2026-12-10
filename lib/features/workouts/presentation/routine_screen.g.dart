// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'routine_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(routineRepository)
final routineRepositoryProvider = RoutineRepositoryProvider._();

final class RoutineRepositoryProvider
    extends
        $FunctionalProvider<
          RoutineRepository,
          RoutineRepository,
          RoutineRepository
        >
    with $Provider<RoutineRepository> {
  RoutineRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routineRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routineRepositoryHash();

  @$internal
  @override
  $ProviderElement<RoutineRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RoutineRepository create(Ref ref) {
    return routineRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoutineRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoutineRepository>(value),
    );
  }
}

String _$routineRepositoryHash() => r'cc4bca0587bb12bc226777d19acec90f0266e3ba';

@ProviderFor(savedRoutines)
final savedRoutinesProvider = SavedRoutinesProvider._();

final class SavedRoutinesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RoutineRecord>>,
          List<RoutineRecord>,
          Stream<List<RoutineRecord>>
        >
    with
        $FutureModifier<List<RoutineRecord>>,
        $StreamProvider<List<RoutineRecord>> {
  SavedRoutinesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedRoutinesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedRoutinesHash();

  @$internal
  @override
  $StreamProviderElement<List<RoutineRecord>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<RoutineRecord>> create(Ref ref) {
    return savedRoutines(ref);
  }
}

String _$savedRoutinesHash() => r'a092b4191363b9e6b3ca39a9eb7ed3c18354e7dd';
