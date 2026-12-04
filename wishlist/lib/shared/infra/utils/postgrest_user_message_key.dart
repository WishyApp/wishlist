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
