import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/utils/string_utils.dart';

/// Sorts a list of [AppUser] alphabetically by the name [nameOf] gives, their
/// pseudo by default, ignoring case and accents: "Émilie" comes before "Zoé",
/// not after. Screens pass the name they show (see `DisplayNameRef`), so that
/// the order follows what is read.
List<AppUser> sortAppUsersByName(
  Iterable<AppUser> users, {
  String Function(AppUser user)? nameOf,
}) {
  // Named and normalized once per user, not at each comparison
  ({AppUser user, String key, String lower}) keyOf(AppUser user) {
    final name = nameOf?.call(user) ?? user.profile.pseudo;
    return (
      user: user,
      key: normalizeString(name),
      lower: name.toLowerCase(),
    );
  }

  final keyed = [for (final user in users) keyOf(user)]..sort((a, b) {
      final byKey = a.key.compareTo(b.key);
      // Same letters ("Elodie", "Élodie"): a fixed order, the plain one first
      return byKey != 0 ? byKey : a.lower.compareTo(b.lower);
    });
  return [for (final entry in keyed) entry.user];
}
