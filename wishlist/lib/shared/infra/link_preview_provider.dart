import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';

part 'link_preview_provider.g.dart';

const _edgeFunctionTimeout = Duration(seconds: 25);

/// Récupère image + titre pour une URL via l'Edge Function "link-preview".
@riverpod
Future<LinkPreviewData> linkPreviewData(Ref ref, String pageUrl) async {
  final url = pageUrl.trim();
  if (url.isEmpty) {
    return const LinkPreviewData();
  }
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
