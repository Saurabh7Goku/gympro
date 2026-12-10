// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nutrition_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(nutritionRepository)
final nutritionRepositoryProvider = NutritionRepositoryProvider._();

final class NutritionRepositoryProvider
    extends
        $FunctionalProvider<
          NutritionRepository,
          NutritionRepository,
          NutritionRepository
        >
    with $Provider<NutritionRepository> {
  NutritionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nutritionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nutritionRepositoryHash();

  @$internal
  @override
  $ProviderElement<NutritionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NutritionRepository create(Ref ref) {
    return nutritionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NutritionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NutritionRepository>(value),
    );
  }
}

String _$nutritionRepositoryHash() =>
    r'a1c8262a97e6ff7da20eedf0338a0338a0b4a3f8';

@ProviderFor(nutritionEstimateService)
final nutritionEstimateServiceProvider = NutritionEstimateServiceProvider._();

final class NutritionEstimateServiceProvider
    extends
        $FunctionalProvider<
          NutritionEstimateService,
          NutritionEstimateService,
          NutritionEstimateService
        >
    with $Provider<NutritionEstimateService> {
  NutritionEstimateServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nutritionEstimateServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nutritionEstimateServiceHash();

  @$internal
  @override
  $ProviderElement<NutritionEstimateService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NutritionEstimateService create(Ref ref) {
    return nutritionEstimateService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NutritionEstimateService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NutritionEstimateService>(value),
    );
  }
}

String _$nutritionEstimateServiceHash() =>
    r'7cc38ac61c1f6b35374c176718e8f0a500058af6';

@ProviderFor(nutritionDay)
final nutritionDayProvider = NutritionDayFamily._();

final class NutritionDayProvider
    extends
        $FunctionalProvider<
          AsyncValue<NutritionDay>,
          NutritionDay,
          Stream<NutritionDay>
        >
    with $FutureModifier<NutritionDay>, $StreamProvider<NutritionDay> {
  NutritionDayProvider._({
    required NutritionDayFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'nutritionDayProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$nutritionDayHash();

  @override
  String toString() {
    return r'nutritionDayProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<NutritionDay> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<NutritionDay> create(Ref ref) {
    final argument = this.argument as String;
    return nutritionDay(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is NutritionDayProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$nutritionDayHash() => r'8f4086b8717a62c6ecd03c17bf96edd6c438a594';

final class NutritionDayFamily extends $Family
    with $FunctionalFamilyOverride<Stream<NutritionDay>, String> {
  NutritionDayFamily._()
    : super(
        retry: null,
        name: r'nutritionDayProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  NutritionDayProvider call(String localDate) =>
      NutritionDayProvider._(argument: localDate, from: this);

  @override
  String toString() => r'nutritionDayProvider';
}

@ProviderFor(recentNutritionDays)
final recentNutritionDaysProvider = RecentNutritionDaysProvider._();

final class RecentNutritionDaysProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<NutritionDay>>,
          List<NutritionDay>,
          Stream<List<NutritionDay>>
        >
    with
        $FutureModifier<List<NutritionDay>>,
        $StreamProvider<List<NutritionDay>> {
  RecentNutritionDaysProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentNutritionDaysProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentNutritionDaysHash();

  @$internal
  @override
  $StreamProviderElement<List<NutritionDay>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<NutritionDay>> create(Ref ref) {
    return recentNutritionDays(ref);
  }
}

String _$recentNutritionDaysHash() =>
    r'd60139a8c636ec9268192cf4d70f1c02fad81e6b';
