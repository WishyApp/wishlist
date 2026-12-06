import 'package:wishlist/l10n/l10n.dart';

class PasswordValidator {
  static const int minLength = 8;

  /// Mesuré sur la valeur brute : le mot de passe n'est jamais rogné, il est
  /// envoyé tel que saisi au serveur, qui exige aussi [minLength] caractères.
  static bool hasMinLength(String password) {
    return password.length >= minLength;
  }

  static bool hasUppercase(String password) {
    return password.contains(RegExp('[A-Z]'));
  }

  static bool hasLowercase(String password) {
    return password.contains(RegExp('[a-z]'));
  }

  static bool hasNumber(String password) {
    return password.contains(RegExp('[0-9]'));
  }

  /// Symbols the server accepts for `password_requirements =
  /// "lower_upper_letters_digits_symbols"` (supabase/config.toml): GoTrue's
  /// set, i.e. every ASCII punctuation character. Anything else (€, §, é,
  /// space...) doesn't count as a symbol, here or on the server.
  static const symbols = r'''!@#$%^&*()_+-=[]{};'\:"|<>?,./`~''';

  static bool hasSpecialChar(String password) {
    return password.split('').any(symbols.contains);
  }

  static bool isValid(String? password) {
    if (password == null || password.isEmpty) {
      return false;
    }
    return hasMinLength(password) &&
        hasUppercase(password) &&
        hasLowercase(password) &&
        hasNumber(password) &&
        hasSpecialChar(password);
  }
}

String? passwordSecurityValidator(String? value, AppLocalizations l10n) {
  if (!PasswordValidator.isValid(value)) {
    return l10n.passwordSecurityError;
  }
  return null;
}
