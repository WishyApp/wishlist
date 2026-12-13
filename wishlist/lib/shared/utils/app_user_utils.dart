import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/utils/string_utils.dart';

/// Sorts a list of [AppUser] alphabetically by pseudo, ignoring case and
/// accents: "Émilie" comes before "Zoé", not after.
List<AppUser> sortAppUsersByPseudo(Iterable<AppUser> users) {
  // Normalized once per user, not at each comparison
  final keyed = [
    for (final user in users)
      (
        user: user,
        key: normalizeString(user.profile.pseudo),
        lower: user.profile.pseudo.toLowerCase(),
      ),
  ]..sort((a, b) {
      final byKey = a.key.compareTo(b.key);
      // Same letters ("Elodie", "Élodie"): a fixed order, the plain one first
      return byKey != 0 ? byKey : a.lower.compareTo(b.lower);
    });
  return [for (final entry in keyed) entry.user];
}
