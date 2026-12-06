import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';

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
  if (e.code == '23514' &&
      e.message.contains('receipt_request_already_given')) {
    return AppUserMessageKey.receiptRequestAlreadyGiven;
  }
  if (e.code == '23514' && e.message.contains('receipt_request_too_soon')) {
    return AppUserMessageKey.receiptRequestTooSoon;
  }
  if (e.code == '23514' && e.message.contains('booking_already_received')) {
    return AppUserMessageKey.bookingAlreadyReceived;
  }
  if (e.code == '23505' && e.message.contains('pseudo')) {
    return AppUserMessageKey.pseudoAlreadyExists;
  }
  return null;
}
