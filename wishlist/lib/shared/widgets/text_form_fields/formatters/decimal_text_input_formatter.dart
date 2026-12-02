import 'package:flutter/services.dart';
import 'package:wishlist/shared/currency/currencies.dart';

/// Formatter qui permet la saisie avec virgule ou point
/// pour les nombres décimaux, limités à [maxDecimals] chiffres après le
/// séparateur (0 : aucun séparateur).
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.maxDecimals = 2});

  final int maxDecimals;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Permet uniquement les chiffres, point et virgule
    final text = newValue.text;
    if (text.isEmpty) {
      return newValue;
    }

    // Vérifie que le texte ne contient que des chiffres, point ou virgule
    if (!RegExp(r'^[0-9.,]*$').hasMatch(text)) {
      return oldValue;
    }

    // Permet un seul séparateur décimal (point ou virgule)
    final commaCount = ','.allMatches(text).length;
    final dotCount = '.'.allMatches(text).length;
    if (commaCount + dotCount > 1) {
      return oldValue;
    }

    if (commaCount + dotCount == 1) {
      final separator = RegExp('[.,]');
      final decimals = text.length - text.indexOf(separator) - 1;
      final oldIndex = oldValue.text.indexOf(separator);
      // An edit that does not add decimals is always accepted, so a value
      // left over from another currency (`12,5` then JPY) never traps the user.
      final oldDecimals =
          oldIndex < 0 ? null : oldValue.text.length - oldIndex - 1;
      final grows = oldDecimals == null || decimals > oldDecimals;
      if ((maxDecimals == 0 && oldDecimals == null) ||
          (decimals > maxDecimals && grows)) {
        // A paste (several characters at once) is rounded rather than
        // refused, so `4500.00` pasted in a JPY field is not silently lost.
        if (text.length - oldValue.text.length > 1) {
          final rounded = roundPriceText(text, maxDecimals);
          return TextEditingValue(
            text: rounded,
            selection: TextSelection.collapsed(offset: rounded.length),
          );
        }
        return oldValue;
      }
    }

    return newValue;
  }
}
