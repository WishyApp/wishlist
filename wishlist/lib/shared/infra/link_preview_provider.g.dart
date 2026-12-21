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

@ProviderFor(linkPreviewData)
final linkPreviewDataProvider = LinkPreviewDataFamily._();

/// Récupère image + titre pour une URL via l'Edge Function "link-preview",
/// complétés sur iOS par l'aperçu lu par le téléphone
/// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
/// le titre.

final class LinkPreviewDataProvider extends $FunctionalProvider<
        AsyncValue<LinkPreviewData>, LinkPreviewData, FutureOr<LinkPreviewData>>
    with $FutureModifier<LinkPreviewData>, $FutureProvider<LinkPreviewData> {
  /// Récupère image + titre pour une URL via l'Edge Function "link-preview",
  /// complétés sur iOS par l'aperçu lu par le téléphone
  /// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
  /// le titre.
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
  $FutureProviderElement<LinkPreviewData> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<LinkPreviewData> create(Ref ref) {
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

String _$linkPreviewDataHash() => r'54ade905227b49b1bd29fc392ce1393f0d90cade';

/// Récupère image + titre pour une URL via l'Edge Function "link-preview",
/// complétés sur iOS par l'aperçu lu par le téléphone
/// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
/// le titre.

final class LinkPreviewDataFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<LinkPreviewData>, String> {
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

  LinkPreviewDataProvider call(
    String pageUrl,
  ) =>
      LinkPreviewDataProvider._(argument: pageUrl, from: this);

  @override
  String toString() => r'linkPreviewDataProvider';
}
