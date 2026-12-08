// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'share_intent_payload_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// **Flux (un seul consommateur par partage) :**
/// 1. **Écriture** : `ShareIntentHandler` appelle `setPayload` après avoir
///    traité l'intent, puis navigue vers add-wish.
/// 2. **Lecture** : `AddWishScreen` appelle `consume` une fois au mount. Le
///    payload entier (prefill et image) est vidé immédiatement : rien ne reste
///    en mémoire si l'utilisateur n'atteint pas le formulaire. L'image est
///    ensuite transmise au formulaire par la route (`$extra`), pas par ce
///    provider.
///
/// Sur Android, un second partage est livré à l'activité existante
/// (ShareReceiverActivity → onNewIntent) ; le handler écrase le payload avant
/// navigation.

@ProviderFor(ShareIntentPayloadNotifier)
final shareIntentPayloadProvider = ShareIntentPayloadNotifierProvider._();

/// **Flux (un seul consommateur par partage) :**
/// 1. **Écriture** : `ShareIntentHandler` appelle `setPayload` après avoir
///    traité l'intent, puis navigue vers add-wish.
/// 2. **Lecture** : `AddWishScreen` appelle `consume` une fois au mount. Le
///    payload entier (prefill et image) est vidé immédiatement : rien ne reste
///    en mémoire si l'utilisateur n'atteint pas le formulaire. L'image est
///    ensuite transmise au formulaire par la route (`$extra`), pas par ce
///    provider.
///
/// Sur Android, un second partage est livré à l'activité existante
/// (ShareReceiverActivity → onNewIntent) ; le handler écrase le payload avant
/// navigation.
final class ShareIntentPayloadNotifierProvider
    extends $NotifierProvider<ShareIntentPayloadNotifier, ShareIntentPayload> {
  /// **Flux (un seul consommateur par partage) :**
  /// 1. **Écriture** : `ShareIntentHandler` appelle `setPayload` après avoir
  ///    traité l'intent, puis navigue vers add-wish.
  /// 2. **Lecture** : `AddWishScreen` appelle `consume` une fois au mount. Le
  ///    payload entier (prefill et image) est vidé immédiatement : rien ne reste
  ///    en mémoire si l'utilisateur n'atteint pas le formulaire. L'image est
  ///    ensuite transmise au formulaire par la route (`$extra`), pas par ce
  ///    provider.
  ///
  /// Sur Android, un second partage est livré à l'activité existante
  /// (ShareReceiverActivity → onNewIntent) ; le handler écrase le payload avant
  /// navigation.
  ShareIntentPayloadNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'shareIntentPayloadProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$shareIntentPayloadNotifierHash();

  @$internal
  @override
  ShareIntentPayloadNotifier create() => ShareIntentPayloadNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShareIntentPayload value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShareIntentPayload>(value),
    );
  }
}

String _$shareIntentPayloadNotifierHash() =>
    r'954ad0b36a2b6049bb501dd8d61bff9c24e4f3d8';

/// **Flux (un seul consommateur par partage) :**
/// 1. **Écriture** : `ShareIntentHandler` appelle `setPayload` après avoir
///    traité l'intent, puis navigue vers add-wish.
/// 2. **Lecture** : `AddWishScreen` appelle `consume` une fois au mount. Le
///    payload entier (prefill et image) est vidé immédiatement : rien ne reste
///    en mémoire si l'utilisateur n'atteint pas le formulaire. L'image est
///    ensuite transmise au formulaire par la route (`$extra`), pas par ce
///    provider.
///
/// Sur Android, un second partage est livré à l'activité existante
/// (ShareReceiverActivity → onNewIntent) ; le handler écrase le payload avant
/// navigation.

abstract class _$ShareIntentPayloadNotifier
    extends $Notifier<ShareIntentPayload> {
  ShareIntentPayload build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ShareIntentPayload, ShareIntentPayload>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<ShareIntentPayload, ShareIntentPayload>,
        ShareIntentPayload,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}
