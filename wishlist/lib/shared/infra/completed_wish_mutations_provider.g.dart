// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'completed_wish_mutations_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CompletedWishMutations)
final completedWishMutationsProvider = CompletedWishMutationsProvider._();

final class CompletedWishMutationsProvider
    extends $NotifierProvider<CompletedWishMutations, AsyncUpdate<void>> {
  CompletedWishMutationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'completedWishMutationsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$completedWishMutationsHash();

  @$internal
  @override
  CompletedWishMutations create() => CompletedWishMutations();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncUpdate<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncUpdate<void>>(value),
    );
  }
}

String _$completedWishMutationsHash() =>
    r'c7e2cb7af8a562929d62207de7c44c334963168b';

abstract class _$CompletedWishMutations extends $Notifier<AsyncUpdate<void>> {
  AsyncUpdate<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncUpdate<void>, AsyncUpdate<void>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncUpdate<void>, AsyncUpdate<void>>,
        AsyncUpdate<void>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}
