import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';
import 'package:wishlist/shared/infra/native_link_preview.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';

part 'link_preview_provider.g.dart';

const _edgeFunctionTimeout = Duration(seconds: 25);

/// Délai de la lecture faite par le téléphone (le code natif coupe à 15 s).
const _nativePreviewTimeout = Duration(seconds: 20);

/// Récupère image + titre pour une URL via l'Edge Function "link-preview",
/// complétés sur iOS par l'aperçu lu par le téléphone
/// ([nativeLinkPreviewProvider]) quand le serveur n'a pas trouvé l'image ou
/// le titre.
///
/// Émet le résultat du serveur dès sa réponse, sans attendre le téléphone :
/// [LinkPreviewData.isImagePending] signale alors une image encore cherchée.
@riverpod
Stream<LinkPreviewData> linkPreviewData(Ref ref, String pageUrl) async* {
  final url = pageUrl.trim();
  if (url.isEmpty) {
    yield const LinkPreviewData();
    return;
  }
  // Lancée en même temps que l'Edge Function : quand celle-ci ne trouve pas
  // l'image, l'aperçu du téléphone est déjà prêt ou presque.
  final fetchNative = ref.read(nativeLinkPreviewProvider);
  final nativePreview =
      fetchNative == null ? null : _nativePreview(fetchNative, url);
  final server = await _serverPreview(ref, url);
  if (nativePreview == null || (server.image != null && server.title != null)) {
    yield server;
    return;
  }
  yield LinkPreviewData(
    image: server.image,
    title: server.title,
    price: server.price,
    currency: server.currency,
    isImagePending: server.image == null,
  );
  yield mergeNativeLinkPreview(server, await nativePreview);
}

/// Aperçu du téléphone, vide en cas d'erreur ou de délai dépassé. Ne lève
/// jamais : il peut échouer pendant qu'on attend le serveur, ou ne pas être
/// attendu du tout.
Future<LinkPreviewData> _nativePreview(
  NativeLinkPreviewFetcher fetch,
  String url,
) async {
  try {
    return await fetch(url).timeout(_nativePreviewTimeout);
  } on Object catch (e) {
    if (kDebugMode) {
      debugPrint('[Wishy link_preview] native preview: $e');
    }
    return const LinkPreviewData();
  }
}

Future<LinkPreviewData> _serverPreview(Ref ref, String url) async {
  try {
    final client = ref.read(supabaseClientProvider);
    // La langue choisie dans l'app, pas seulement celle du téléphone. Lue sans
    // watch : changer de langue ne doit pas relancer la requête, ni vider un
    // aperçu déjà chargé.
    final locale = previewLocaleFor(
      ref.read(appLanguageProvider),
      ref.read(deviceLocalesProvider),
    );
    return await fetchPreviewDataViaEdgeFunction(
      client,
      url,
      locale: locale,
    ).timeout(_edgeFunctionTimeout);
  } on TimeoutException {
    if (kDebugMode) {
      debugPrint('[Wishy link_preview] linkPreviewData: timeout');
    }
    return const LinkPreviewData();
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('[Wishy link_preview] linkPreviewData: $e');
      debugPrint(st.toString());
    }
    return const LinkPreviewData();
  }
}
