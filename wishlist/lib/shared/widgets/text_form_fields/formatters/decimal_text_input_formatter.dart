import 'package:flutter/services.dart';
import 'package:wishlist/shared/currency/currencies.dart';

/// Formatter qui permet la saisie avec virgule ou point
/// pour les nombres décimaux, limités à [maxDecimals] chiffres après le
/// séparateur (0 : aucun séparateur).
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.maxDecimals = 2});

  final int maxDecimals;

  /// Spaces and currency signs a paste may carry.
  static final _noise = RegExp(r'[\s\u00A0\u202F€$£¥]');

  /// Cleans a pasted text: drops spaces and currency signs and, when the
  /// separators are unambiguous, the thousands one (`4,500.00`, `4,500,000`).
  /// A lone separator followed by three digits (`4,500`) is a thousands one
  /// when the currency has fewer than 3 decimals, and stays a decimal one
  /// (ambiguous) otherwise.
  static String _cleanPaste(String raw, int maxDecimals) {
    var text = raw.replaceAll(_noise, '');
    final commas = ','.allMatches(text).length;
    final dots = '.'.allMatches(text).length;
    if (commas > 0 && dots > 0) {
      final decimal = text.lastIndexOf('.') > text.lastIndexOf(',') ? '.' : ',';
      final group = decimal == '.' ? ',' : '.';
      final intPart = text.substring(0, text.lastIndexOf(decimal));
      if (RegExp('^\\d{1,3}(${RegExp.escape(group)}\\d{3})+\$')
          .hasMatch(intPart)) {
        text = text.replaceAll(group, '');
      }
    } else if (commas > 1 || dots > 1) {
      final group = commas > 1 ? ',' : '.';
      if (RegExp('^\\d{1,3}(${RegExp.escape(group)}\\d{3})+\$')
          .hasMatch(text)) {
        text = text.replaceAll(group, '');
      }
    } else if (maxDecimals < 3 &&
        RegExp(r'^\d{1,3}[.,]\d{3}$').hasMatch(text)) {
      text = text.replaceAll(RegExp('[.,]'), '');
    }
    return text;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final selection = oldValue.selection;
    final selected = selection.isValid && selection.start >= 0
        ? selection.end - selection.start
        : 0;
    final isPaste =
        newValue.text.length - (oldValue.text.length - selected) > 1;

    var accepted = newValue;
    if (isPaste) {
      final cleaned = _cleanPaste(newValue.text, maxDecimals);
      if (cleaned != newValue.text) {
        accepted = TextEditingValue(
          text: cleaned,
          selection: TextSelection.collapsed(offset: cleaned.length),
        );
      }
    }
    final text = accepted.text;
    if (text.isEmpty) {
      return accepted;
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
        if (isPaste) {
          final rounded = roundPriceText(text, maxDecimals);
          return TextEditingValue(
            text: rounded,
            selection: TextSelection.collapsed(offset: rounded.length),
          );
        }
        return oldValue;
      }
    }

    return accepted;
  }
}
