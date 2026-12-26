import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';

/// Lit l'aperçu d'un lien depuis le téléphone. Ne lève jamais d'exception :
/// un échec donne un [LinkPreviewData] vide.
typedef NativeLinkPreviewFetcher = Future<LinkPreviewData> Function(String url);

/// Aperçu lu par le téléphone en complément de l'Edge Function `link-preview`,
/// ou null quand la plateforme n'en a pas.
///
/// Sur iOS, LinkPresentation (le moteur des aperçus de Messages) charge la
/// page avec l'IP du téléphone : il trouve l'image là où l'Edge Function est
/// bloquée (Amazon). Android n'en a pas besoin pour le partage depuis l'app
/// Amazon, qui envoie déjà l'image (`imgUrl`).
final nativeLinkPreviewProvider = Provider<NativeLinkPreviewFetcher?>(
  (ref) => Platform.isIOS ? fetchNativeLinkPreview : null,
);

const _channel = MethodChannel('com.raphtang.wishy/link_metadata');

/// Aperçu lu par iOS via le canal `link_metadata` (ios/Runner/
/// LinkMetadataChannel.swift) : titre et image enregistrée dans un fichier
/// temporaire. Jamais de prix.
Future<LinkPreviewData> fetchNativeLinkPreview(String url) async {
  try {
    final result = await _channel.invokeMapMethod<String, String>(
      'fetch',
      {'url': url},
    );
    return nativeLinkPreviewFromResult(result);
  } on MissingPluginException {
    // Canal absent (build sans le code natif) : pas d'aperçu.
  } on Object catch (e) {
    if (kDebugMode) {
      debugPrint('[Wishy link_preview] native preview: $e');
    }
  }
  return const LinkPreviewData();
}

/// Convertit la réponse du canal (`title`, `imagePath`) en [LinkPreviewData].
/// Une image dont le fichier n'existe plus est ignorée.
@visibleForTesting
LinkPreviewData nativeLinkPreviewFromResult(Map<String, String>? result) {
  if (result == null) {
    return const LinkPreviewData();
  }
  final imagePath = result['imagePath'];
  final image = imagePath == null || imagePath.isEmpty ? null : File(imagePath);
  return LinkPreviewData(
    title: cleanNativeTitle(result['title']),
    image: image != null && image.existsSync() ? image : null,
  );
}

/// Amazon met le nom du site dans le titre de ses pages :
/// « Nom du produit : Amazon.fr: Jeux et Jouets » ou
/// « Amazon.fr : Nom du produit ».
final _amazonTitleSuffix =
    RegExp(r'\s*[:|]\s*Amazon\.[a-z.]+\s*(?::.*)?$', caseSensitive: false);
final _amazonTitlePrefix =
    RegExp(r'^Amazon\.[a-z.]+\s*[:|]\s*', caseSensitive: false);

/// Titre lu par LinkPresentation (souvent la balise `<title>`), nettoyé comme
/// le fait l'Edge Function : null pour un titre trop court, un slug technique
/// ou un simple nom de domaine (pages de blocage : « amazon.fr »).
String? cleanNativeTitle(String? raw) {
  final title = raw
      ?.trim()
      .replaceFirst(_amazonTitleSuffix, '')
      .replaceFirst(_amazonTitlePrefix, '')
      .trim();
  if (title == null || title.length < 3) {
    return null;
  }
  final isSlug = RegExp(r'^[a-z0-9]+(?:[_-][a-z0-9]+)+$', caseSensitive: false)
      .hasMatch(title);
  final isDomain =
      RegExp(r'^[a-z0-9-]+(?:\.[a-z0-9-]+)+$', caseSensitive: false)
          .hasMatch(title);
  return isSlug || isDomain ? null : title;
}

/// Complète l'aperçu de l'Edge Function ([server]) avec celui du téléphone
/// ([native]) : l'image et le titre du serveur restent prioritaires, le prix
/// ne vient que du serveur.
LinkPreviewData mergeNativeLinkPreview(
  LinkPreviewData server,
  LinkPreviewData native,
) {
  return LinkPreviewData(
    image: server.image ?? native.image,
    title: server.title ?? native.title,
    price: server.price,
    currency: server.currency,
  );
}
