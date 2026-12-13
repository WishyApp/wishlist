import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/utils/string_utils.dart';

/// Sorts a list of [AppUser] alphabetically (case and accent insensitive) by
/// the name [nameOf] gives, their pseudo by default. Screens pass the name
/// they show (see `DisplayNameRef`), so that the order follows what is read.
List<AppUser> sortAppUsersByName(
  Iterable<AppUser> users, {
  String Function(AppUser user)? nameOf,
}) {
  String name(AppUser user) =>
      normalizeString(nameOf?.call(user) ?? user.profile.pseudo);
  return users.toList()..sort((a, b) => name(a).compareTo(name(b)));
}
