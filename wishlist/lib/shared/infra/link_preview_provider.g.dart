// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'link_preview_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Récupère image + titre pour une URL via l'Edge Function "link-preview",
/// complétés sur iOS par l'aperçu lu par le téléphone
/// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
/// le titre.
///
/// Émet le résultat du serveur dès sa réponse, sans attendre le téléphone :
/// [LinkPreviewData.isImagePending] signale alors une image encore cherchée.

@ProviderFor(linkPreviewData)
final linkPreviewDataProvider = LinkPreviewDataFamily._();

/// Récupère image + titre pour une URL via l'Edge Function "link-preview",
/// complétés sur iOS par l'aperçu lu par le téléphone
/// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
/// le titre.
///
/// Émet le résultat du serveur dès sa réponse, sans attendre le téléphone :
/// [LinkPreviewData.isImagePending] signale alors une image encore cherchée.

final class LinkPreviewDataProvider extends $FunctionalProvider<
        AsyncValue<LinkPreviewData>, LinkPreviewData, Stream<LinkPreviewData>>
    with $FutureModifier<LinkPreviewData>, $StreamProvider<LinkPreviewData> {
  /// Récupère image + titre pour une URL via l'Edge Function "link-preview",
  /// complétés sur iOS par l'aperçu lu par le téléphone
  /// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
  /// le titre.
  ///
  /// Émet le résultat du serveur dès sa réponse, sans attendre le téléphone :
  /// [LinkPreviewData.isImagePending] signale alors une image encore cherchée.
  LinkPreviewDataProvider._(
      {required LinkPreviewDataFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'linkPreviewDataProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$linkPreviewDataHash();

  @override
  String toString() {
    return r'linkPreviewDataProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<LinkPreviewData> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<LinkPreviewData> create(Ref ref) {
    final argument = this.argument as String;
    return linkPreviewData(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LinkPreviewDataProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$linkPreviewDataHash() => r'15905a4ab97fc41183c2e24dacad03fb052d2031';

/// Récupère image + titre pour une URL via l'Edge Function "link-preview",
/// complétés sur iOS par l'aperçu lu par le téléphone
/// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
/// le titre.
///
/// Émet le résultat du serveur dès sa réponse, sans attendre le téléphone :
/// [LinkPreviewData.isImagePending] signale alors une image encore cherchée.

final class LinkPreviewDataFamily extends $Family
    with $FunctionalFamilyOverride<Stream<LinkPreviewData>, String> {
  LinkPreviewDataFamily._()
      : super(
          retry: null,
          name: r'linkPreviewDataProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// Récupère image + titre pour une URL via l'Edge Function "link-preview",
  /// complétés sur iOS par l'aperçu lu par le téléphone
  /// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
  /// le titre.
  ///
  /// Émet le résultat du serveur dès sa réponse, sans attendre le téléphone :
  /// [LinkPreviewData.isImagePending] signale alors une image encore cherchée.

  LinkPreviewDataProvider call(
    String pageUrl,
  ) =>
      LinkPreviewDataProvider._(argument: pageUrl, from: this);

  @override
  String toString() => r'linkPreviewDataProvider';
}
