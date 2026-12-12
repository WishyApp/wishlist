// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wish_mutations_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(WishMutations)
final wishMutationsProvider = WishMutationsProvider._();

final class WishMutationsProvider
    extends $NotifierProvider<WishMutations, AsyncUpdate<void>> {
  WishMutationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'wishMutationsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$wishMutationsHash();

  @$internal
  @override
  WishMutations create() => WishMutations();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncUpdate<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncUpdate<void>>(value),
    );
  }
}

String _$wishMutationsHash() => r'73100564432cdf1a454fb8b8da27fae501cf0839';

abstract class _$WishMutations extends $Notifier<AsyncUpdate<void>> {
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
