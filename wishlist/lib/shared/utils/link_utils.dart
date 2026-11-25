/// Transforme un lien saisi par l'utilisateur en [Uri] web ouvrable, ou
/// renvoie `null` si le lien n'est pas exploitable.
///
/// - Ajoute `https://` quand le schéma est absent (ex. "amazon.fr/produit").
/// - N'accepte que les schémas http et https.
/// - Exige un nom de domaine avec au moins un point (ex. "amazon.fr").
///
/// Exemples:
/// - "https://amazon.fr/produit" -> https://amazon.fr/produit
/// - "www.amazon.fr" -> https://www.amazon.fr
/// - "pas un lien" -> null
Uri? parseWebLink(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) {
    return null;
  }

  final hasScheme = RegExp('^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(trimmed);
  final uri = Uri.tryParse(hasScheme ? trimmed : 'https://$trimmed');
  if (uri == null) {
    return null;
  }

  final isWebScheme = uri.scheme == 'http' || uri.scheme == 'https';
  final host = uri.host;
  final hasValidHost = host.contains('.') &&
      !host.startsWith('.') &&
      !host.endsWith('.') &&
      !host.contains('..');

  return isWebScheme && hasValidHost ? uri : null;
}

/// Query parameters that only track the click (campaign, ad click id) and
/// can be dropped from any link without changing the page.
final _trackingParam = RegExp(
  '^(utm_.*|fbclid|gclid|gbraid|wbraid|dclid|msclkid|igshid|mc_cid|mc_eid|'
  r'_gl)$',
);

/// Amazon's own referral and tracking parameters, dropped on Amazon only:
/// elsewhere names like `ref` or `tag` can select the page content.
final _amazonTrackingParam = RegExp(
  '^(ref|ref_|pd_rd_.*|pf_rd_.*|content-id|sp_csd|smid|linkCode|linkId|tag|'
  'ascsubtag|creativeASIN|crid|dib|dib_tag|qid|sprefix|sr|social_share|'
  r'starsLeft|skipTwisterOG|_encoding|psc|th)$',
);

/// Amazon product paths that carry the 10-character ASIN.
final _amazonAsin = RegExp(
  r'/(?:dp|gp/product|gp/aw/d|exec/obidos/ASIN)/([A-Z0-9]{10})(?:[/?]|$)',
  caseSensitive: false,
);

/// Shortens a shared or pasted link before it lands in the wish link field.
///
/// Amazon links (often more than 500 characters with their tracking
/// parameters) become `https://<host>/dp/<ASIN>`. Other links lose their
/// tracking query parameters ([_trackingParam], plus [_amazonTrackingParam]
/// on an Amazon page without an ASIN). Text that is not a web
/// link is returned trimmed and otherwise untouched.
String cleanWishLink(String raw) {
  final trimmed = raw.trim();
  final uri = parseWebLink(trimmed);
  if (uri == null) {
    return trimmed;
  }

  final host = uri.host.toLowerCase();
  final isAmazon = RegExp(r'(^|\.)amazon\.[a-z.]+$').hasMatch(host);
  if (isAmazon) {
    final asin = _amazonAsin.firstMatch(uri.path)?.group(1);
    if (asin != null) {
      return 'https://$host/dp/${asin.toUpperCase()}';
    }
  }

  if (!uri.hasQuery) {
    return trimmed;
  }
  final kept = uri.queryParametersAll.entries
      .where(
        (e) =>
            !_trackingParam.hasMatch(e.key) &&
            !(isAmazon && _amazonTrackingParam.hasMatch(e.key)),
      )
      .toList();
  if (kept.length == uri.queryParametersAll.length) {
    return trimmed;
  }
  if (kept.isNotEmpty) {
    return uri.replace(queryParameters: Map.fromEntries(kept)).toString();
  }
  // Uri.replace keeps the original query when given null, so rebuild it.
  return Uri(
    scheme: uri.scheme,
    userInfo: uri.userInfo.isEmpty ? null : uri.userInfo,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: uri.path,
    fragment: uri.hasFragment ? uri.fragment : null,
  ).toString();
}
