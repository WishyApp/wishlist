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

/// Amazon's own domains (www., smile., m. and other subdomains included).
/// A look-alike host such as `shop.amazon.fakestore.net` is not Amazon.
final _amazonHost = RegExp(
  r'^(?:[a-z0-9-]+\.)*amazon\.(?:com|ca|com\.mx|com\.br|co\.uk|de|fr|it|es|'
  r'nl|be|com\.be|se|pl|ie|com\.tr|ae|sa|eg|in|co\.jp|sg|com\.au|co\.za|cn)$',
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
/// on an Amazon page without an ASIN). The query is filtered as raw text:
/// the kept parameters stay byte for byte, and escapes that are not UTF-8
/// (Latin-1 `%E9`) are never decoded. Text that is not a web link is
/// returned trimmed and otherwise untouched.
String cleanWishLink(String raw) {
  final trimmed = raw.trim();
  try {
    return _cleanWebLink(trimmed);
  } on FormatException {
    // Never block the form (prefill in initState) on a link Uri rejects.
    return trimmed;
  }
}

String _cleanWebLink(String trimmed) {
  final uri = parseWebLink(trimmed);
  if (uri == null) {
    return trimmed;
  }

  final host = uri.host.toLowerCase();
  final isAmazon = _amazonHost.hasMatch(host);
  if (isAmazon) {
    final asin = _amazonAsin.firstMatch(uri.path)?.group(1);
    if (asin != null) {
      return 'https://$host/dp/${asin.toUpperCase()}';
    }
  }

  // '#' cannot appear before the fragment, nor '?' before the query.
  final hashIndex = trimmed.indexOf('#');
  final beforeFragment =
      hashIndex < 0 ? trimmed : trimmed.substring(0, hashIndex);
  final fragment = hashIndex < 0 ? '' : trimmed.substring(hashIndex);
  final queryIndex = beforeFragment.indexOf('?');
  if (queryIndex < 0) {
    return trimmed;
  }

  final params = beforeFragment.substring(queryIndex + 1).split('&');
  final kept = params.where((param) {
    final key = _decodeKey(param.split('=').first);
    return !_trackingParam.hasMatch(key) &&
        !(isAmazon && _amazonTrackingParam.hasMatch(key));
  }).toList();
  if (kept.length == params.length) {
    return trimmed;
  }

  final base = beforeFragment.substring(0, queryIndex);
  final query = kept.where((param) => param.isNotEmpty).join('&');
  return '$base${query.isEmpty ? '' : '?$query'}$fragment';
}

/// Decodes a raw query key (`utm%5Fsource`), or keeps it raw when its escapes
/// are not valid UTF-8.
String _decodeKey(String rawKey) {
  try {
    return Uri.decodeQueryComponent(rawKey);
  } on FormatException {
    return rawKey;
  }
}
