// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(planRepository)
final planRepositoryProvider = PlanRepositoryProvider._();

final class PlanRepositoryProvider
    extends $FunctionalProvider<PlanRepository, PlanRepository, PlanRepository>
    with $Provider<PlanRepository> {
  PlanRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlanRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlanRepository create(Ref ref) {
    return planRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlanRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlanRepository>(value),
    );
  }
}

String _$planRepositoryHash() => r'4ba677a013485cb6f1943b47e582858b00bb699f';

@ProviderFor(exerciseCatalogueRepository)
final exerciseCatalogueRepositoryProvider =
    ExerciseCatalogueRepositoryProvider._();

final class ExerciseCatalogueRepositoryProvider
    extends
        $FunctionalProvider<
          ExerciseCatalogueRepository,
          ExerciseCatalogueRepository,
          ExerciseCatalogueRepository
        >
    with $Provider<ExerciseCatalogueRepository> {
  ExerciseCatalogueRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exerciseCatalogueRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exerciseCatalogueRepositoryHash();

  @$internal
  @override
  $ProviderElement<ExerciseCatalogueRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExerciseCatalogueRepository create(Ref ref) {
    return exerciseCatalogueRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExerciseCatalogueRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExerciseCatalogueRepository>(value),
    );
  }
}

String _$exerciseCatalogueRepositoryHash() =>
    r'de412dfd24907ea012fd8acc987345cfa70c7913';

@ProviderFor(planGenerationService)
final planGenerationServiceProvider = PlanGenerationServiceProvider._();

final class PlanGenerationServiceProvider
    extends
        $FunctionalProvider<
          PlanGenerationService,
          PlanGenerationService,
          PlanGenerationService
        >
    with $Provider<PlanGenerationService> {
  PlanGenerationServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planGenerationServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planGenerationServiceHash();

  @$internal
  @override
  $ProviderElement<PlanGenerationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlanGenerationService create(Ref ref) {
    return planGenerationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlanGenerationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlanGenerationService>(value),
    );
  }
}

String _$planGenerationServiceHash() =>
    r'0cffe3371bbf6fff6102c8ad4c2a0da42b3cf9ff';

@ProviderFor(currentPlans)
final currentPlansProvider = CurrentPlansProvider._();

final class CurrentPlansProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlanRecord>>,
          List<PlanRecord>,
          Stream<List<PlanRecord>>
        >
    with $FutureModifier<List<PlanRecord>>, $StreamProvider<List<PlanRecord>> {
  CurrentPlansProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentPlansProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPlansHash();

  @$internal
  @override
  $StreamProviderElement<List<PlanRecord>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PlanRecord>> create(Ref ref) {
    return currentPlans(ref);
  }
}

String _$currentPlansHash() => r'5a1780c1bc06a1ec5ca355d57b7c81631f664273';
