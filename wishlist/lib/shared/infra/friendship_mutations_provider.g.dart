// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'friendship_mutations_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(FriendshipMutations)
final friendshipMutationsProvider = FriendshipMutationsProvider._();

final class FriendshipMutationsProvider
    extends $NotifierProvider<FriendshipMutations, AsyncUpdate<void>> {
  FriendshipMutationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'friendshipMutationsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$friendshipMutationsHash();

  @$internal
  @override
  FriendshipMutations create() => FriendshipMutations();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncUpdate<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncUpdate<void>>(value),
    );
  }
}

String _$friendshipMutationsHash() =>
    r'0e1cee2cad26e60963880375e9ee7bfc6a7e7e44';

abstract class _$FriendshipMutations extends $Notifier<AsyncUpdate<void>> {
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
