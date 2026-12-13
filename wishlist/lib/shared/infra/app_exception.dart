import 'package:wishlist/l10n/l10n.dart';

/// Clés des messages utilisateur localisés (snackbars, etc.).
enum AppUserMessageKey {
  inputTooLong,
  wishOverbooked,
  wishQuantityBelowBooked,
  receiptRequestAlreadyGiven,
  receiptRequestTooSoon,
  bookingAlreadyReceived,
  wishReceivedByOthers,
  pseudoAlreadyExists,
  newPasswordShouldBeDifferent,
  oldPasswordIncorrect,
  passwordTooWeak,
  reauthenticationNeeded,
  invitationNoLongerValid,
  friendNameInvalid,
  groupGiftOverTarget,
  groupGiftReceived,
  groupGiftDisabled,
  wishIsGroupGift,
  wishHasBookings,
  groupGiftHasContributions,
  groupGiftCurrencyLocked,
  groupGiftCurrencyChanged;

  /// Message localisé pour cette clé.
  String toLocalizedString(AppLocalizations l10n) {
    switch (this) {
      case AppUserMessageKey.inputTooLong:
        return l10n.inputTooLong;
      case AppUserMessageKey.wishOverbooked:
        return l10n.wishOverbooked;
      case AppUserMessageKey.wishQuantityBelowBooked:
        return l10n.wishQuantityBelowBooked;
      case AppUserMessageKey.receiptRequestAlreadyGiven:
        return l10n.receiptRequestAlreadyGiven;
      case AppUserMessageKey.receiptRequestTooSoon:
        return l10n.receiptRequestTooSoon;
      case AppUserMessageKey.bookingAlreadyReceived:
        return l10n.bookingAlreadyReceived;
      case AppUserMessageKey.wishReceivedByOthers:
        return l10n.wishReceivedByOthers;
      case AppUserMessageKey.pseudoAlreadyExists:
        return l10n.pseudoAlreadyExists;
      case AppUserMessageKey.newPasswordShouldBeDifferent:
        return l10n.newPasswordShouldBeDifferent;
      case AppUserMessageKey.oldPasswordIncorrect:
        return l10n.oldPasswordIncorrect;
      case AppUserMessageKey.passwordTooWeak:
        return l10n.passwordTooWeak;
      case AppUserMessageKey.reauthenticationNeeded:
        return l10n.reauthenticationNeeded;
      case AppUserMessageKey.invitationNoLongerValid:
        return l10n.invitationNoLongerValid;
      case AppUserMessageKey.friendNameInvalid:
        return l10n.friendNameInvalid;
      case AppUserMessageKey.groupGiftOverTarget:
        return l10n.groupGiftOverTarget;
      case AppUserMessageKey.groupGiftReceived:
        return l10n.groupGiftReceived;
      case AppUserMessageKey.groupGiftDisabled:
        return l10n.groupGiftDisabled;
      case AppUserMessageKey.wishIsGroupGift:
        return l10n.wishIsGroupGift;
      case AppUserMessageKey.wishHasBookings:
        return l10n.wishHasBookings;
      case AppUserMessageKey.groupGiftHasContributions:
        return l10n.groupGiftHasContributions;
      case AppUserMessageKey.groupGiftCurrencyLocked:
        return l10n.groupGiftCurrencyLocked;
      case AppUserMessageKey.groupGiftCurrencyChanged:
        return l10n.groupGiftCurrencyChanged;
    }
  }
}

/// The original error of an [AppException] (repositories wrap it), or
/// [error] itself.
Object? unwrapCause(Object? error) =>
    error is AppException ? error.cause : error;

class AppException implements Exception {
  AppException({
    required this.statusCode,
    this.message,
    this.userMessageKey,
    this.cause,
  });

  final int statusCode;

  /// Message technique pour le debug / logs (jamais affiché à l'utilisateur).
  final String? message;

  /// Message utilisateur à afficher si reconnu (sinon message générique).
  final AppUserMessageKey? userMessageKey;

  /// Erreur d'origine, conservée pour le debug.
  final Object? cause;

  @override
  String toString() {
    final key = userMessageKey != null ? ', $userMessageKey' : '';
    final msg = message != null ? ', $message' : '';
    return 'AppException($statusCode$key$msg)';
  }
}
