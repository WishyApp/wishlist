/// The in-app route a notification carries, or null when [raw] is not a safe
/// one. Only paths of the app are accepted: no scheme, no `//host`.
String? safePushRoute(Object? raw) {
  if (raw is! String || !raw.startsWith('/') || raw.startsWith('//')) {
    return null;
  }
  return raw;
}
