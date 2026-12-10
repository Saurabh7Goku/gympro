// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cardio_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cardioRepository)
final cardioRepositoryProvider = CardioRepositoryProvider._();

final class CardioRepositoryProvider
    extends
        $FunctionalProvider<
          CardioRepository,
          CardioRepository,
          CardioRepository
        >
    with $Provider<CardioRepository> {
  CardioRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardioRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardioRepositoryHash();

  @$internal
  @override
  $ProviderElement<CardioRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CardioRepository create(Ref ref) {
    return cardioRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CardioRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CardioRepository>(value),
    );
  }
}

String _$cardioRepositoryHash() => r'd381b69e162c61c2f2d9cb6dc89d1ac4b7eb0f9d';

@ProviderFor(recentCardioEntries)
final recentCardioEntriesProvider = RecentCardioEntriesProvider._();

final class RecentCardioEntriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CardioEntry>>,
          List<CardioEntry>,
          Stream<List<CardioEntry>>
        >
    with
        $FutureModifier<List<CardioEntry>>,
        $StreamProvider<List<CardioEntry>> {
  RecentCardioEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentCardioEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentCardioEntriesHash();

  @$internal
  @override
  $StreamProviderElement<List<CardioEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<CardioEntry>> create(Ref ref) {
    return recentCardioEntries(ref);
  }
}

String _$recentCardioEntriesHash() =>
    r'f926d17554ea8b61d18826eac0e277dd754dc98f';
