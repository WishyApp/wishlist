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
  // The app cleans and measures the name before sending it: only a rule of
  // the database it does not know of gets here
  if (e.code == '23514' &&
      e.message.contains('profile_friend_names_valid_name')) {
    return AppUserMessageKey.friendNameInvalid;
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
  // Group gifts (20261213120000_group_gift_mode,
  // 20261213120001_wish_contributions)
  if (e.code == '23514') {
    final groupGiftKey = _groupGiftKeys.entries
        .where((entry) => e.message.contains(entry.key))
        .firstOrNull
        ?.value;
    if (groupGiftKey != null) {
      return groupGiftKey;
    }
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
  // respond_to_invitation: cancelled by the owner, the friendship ended, the
  // wishlist archived, or already answered
  if (e.code == 'P0001' && e.message == _invitationNotFound) {
    return AppUserMessageKey.invitationNoLongerValid;
  }
  return null;
}

const _invitationNotFound = 'Invitation not found';

/// Messages raised by the group gift triggers (check_violation).
const _groupGiftKeys = {
  'group_gift_over_target': AppUserMessageKey.groupGiftOverTarget,
  'group_gift_received': AppUserMessageKey.groupGiftReceived,
  'group_gift_disabled': AppUserMessageKey.groupGiftDisabled,
  'wish_is_group_gift': AppUserMessageKey.wishIsGroupGift,
  'wish_has_bookings': AppUserMessageKey.wishHasBookings,
  'group_gift_has_contributions': AppUserMessageKey.groupGiftHasContributions,
  'group_gift_currency_locked': AppUserMessageKey.groupGiftCurrencyLocked,
  'group_gift_currency_changed': AppUserMessageKey.groupGiftCurrencyChanged,
};

/// [error] says that the invitation was answered or cancelled meanwhile.
bool isInvitationNoLongerValid(Object? error) =>
    error is AppException &&
    error.userMessageKey == AppUserMessageKey.invitationNoLongerValid;

/// [error] says that remove_collaborator found no one to remove: the invitee
/// declined or the member left meanwhile, which is what the owner wanted.
bool isCollaboratorAlreadyGone(Object? error) {
  final cause = unwrapCause(error);
  return cause is PostgrestException &&
      cause.code == 'P0001' &&
      cause.message.startsWith('Collaborator not found');
}
