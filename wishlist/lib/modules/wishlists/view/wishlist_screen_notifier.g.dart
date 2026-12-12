// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wishlist_screen_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(WishlistScreenNotifier)
final wishlistScreenProvider = WishlistScreenNotifierFamily._();

final class WishlistScreenNotifierProvider
    extends $NotifierProvider<WishlistScreenNotifier, WishlistScreenState> {
  WishlistScreenNotifierProvider._(
      {required WishlistScreenNotifierFamily super.from,
      required int super.argument})
      : super(
          retry: null,
          name: r'wishlistScreenProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$wishlistScreenNotifierHash();

  @override
  String toString() {
    return r'wishlistScreenProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  WishlistScreenNotifier create() => WishlistScreenNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WishlistScreenState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WishlistScreenState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WishlistScreenNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$wishlistScreenNotifierHash() =>
    r'3696c93d48adb30fc0ceb66a7fcb0625bc5c86e2';

final class WishlistScreenNotifierFamily extends $Family
    with
        $ClassFamilyOverride<WishlistScreenNotifier, WishlistScreenState,
            WishlistScreenState, WishlistScreenState, int> {
  WishlistScreenNotifierFamily._()
      : super(
          retry: null,
          name: r'wishlistScreenProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  WishlistScreenNotifierProvider call(
    int wishlistId,
  ) =>
      WishlistScreenNotifierProvider._(argument: wishlistId, from: this);

  @override
  String toString() => r'wishlistScreenProvider';
}

abstract class _$WishlistScreenNotifier extends $Notifier<WishlistScreenState> {
  late final _$args = ref.$arg as int;
  int get wishlistId => _$args;

  WishlistScreenState build(
    int wishlistId,
  );
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WishlistScreenState, WishlistScreenState>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<WishlistScreenState, WishlistScreenState>,
        WishlistScreenState,
        Object?,
        Object?>;
    return element.handleCreate(
        ref,
        () => build(
              _$args,
            ));
  }
}
