// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wishlist_mutations_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(WishlistMutations)
final wishlistMutationsProvider = WishlistMutationsProvider._();

final class WishlistMutationsProvider
    extends $NotifierProvider<WishlistMutations, AsyncUpdate<void>> {
  WishlistMutationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'wishlistMutationsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$wishlistMutationsHash();

  @$internal
  @override
  WishlistMutations create() => WishlistMutations();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncUpdate<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncUpdate<void>>(value),
    );
  }
}

String _$wishlistMutationsHash() => r'2eed0b13868c9b9f0865be4a0ef409899f605e52';

abstract class _$WishlistMutations extends $Notifier<AsyncUpdate<void>> {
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
