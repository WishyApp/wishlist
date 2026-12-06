import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';

/// Raised by restore_completed_wish (20261204130000_shared_completed_wishes).
const wishReceivedByOthersMessage =
    'A wish received by others cannot be restored to another wishlist';

/// Retourne la clé de message utilisateur pour [e] si reconnue (ex. saisie
/// trop longue, pseudo déjà utilisé), sinon null. Testable unitairement.
AppUserMessageKey? userMessageKeyForPostgrestException(PostgrestException e) {
  if (e.code == '23514' && e.message.contains('_max_length')) {
    return AppUserMessageKey.inputTooLong;
  }
  if (e.code == '23514' && e.message.contains('wish_overbooked')) {
    return AppUserMessageKey.wishOverbooked;
  }
  if (e.code == '23514' && e.message.contains('wish_quantity_below_booked')) {
    return AppUserMessageKey.wishQuantityBelowBooked;
  }
  // restore_completed_wish: other users received the wish (a former member
  // keeps their row), so it cannot go back to one of the user's wishlists. The
  // app does not read the rows of the others to hide the option.
  if (e.code == 'P0001' && e.message == wishReceivedByOthersMessage) {
    return AppUserMessageKey.wishReceivedByOthers;
  }
  if (e.code == '23505' && e.message.contains('pseudo')) {
    return AppUserMessageKey.pseudoAlreadyExists;
  }
  return null;
}
