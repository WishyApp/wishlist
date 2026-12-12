final _allowedRoutes = RegExp(
  r'^(/|/\?tab=[12]|/friend/[^/?#]+|/wishlist/\d+|/wishlist/\d+/wish/\d+)$',
);

/// The in-app route a notification carries, or null when [raw] is not one of
/// the shapes the server sends. Anything else is ignored, so an unknown path
/// never reaches the router.
String? safePushRoute(Object? raw) {
  if (raw is! String || !_allowedRoutes.hasMatch(raw)) {
    return null;
  }
  return raw;
}
