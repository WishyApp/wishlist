import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/widgets/text_form_fields/formatters/decimal_text_input_formatter.dart';

void main() {
  TextEditingValue v(String t) => TextEditingValue(text: t);

  String apply(DecimalTextInputFormatter f, String old, String next) =>
      f.formatEditUpdate(v(old), v(next)).text;

  group('default (2 decimals)', () {
    final f = DecimalTextInputFormatter();

    test('keeps the existing rules', () {
      expect(apply(f, '', '12'), '12');
      expect(apply(f, '12', '12,5'), '12,5');
      expect(apply(f, '12', '12.5'), '12.5');
      expect(apply(f, '12,5', '12,5,'), '12,5');
      expect(apply(f, '12', '12a'), '12');
      expect(apply(f, '12', ''), '');
    });

    test('refuses a third decimal', () {
      expect(apply(f, '12,34', '12,345'), '12,34');
      expect(apply(f, '12.3', '12.34'), '12.34');
    });
  });

  group('leading separator', () {
    test('is accepted when decimals are allowed', () {
      expect(apply(DecimalTextInputFormatter(), '', '.5'), '.5');
      expect(apply(DecimalTextInputFormatter(), '', ',55'), ',55');
    });
  });

  group('3 decimals', () {
    final f = DecimalTextInputFormatter(maxDecimals: 3);

    test('accepts a third decimal, not a fourth', () {
      expect(apply(f, '12,34', '12,345'), '12,345');
      expect(apply(f, '12,345', '12,3456'), '12,345');
    });
  });

  group('0 decimals', () {
    final f = DecimalTextInputFormatter(maxDecimals: 0);

    test('lets the user delete a leftover decimal', () {
      expect(apply(f, '12,5', '12,'), '12,');
      expect(apply(f, '12,', '12'), '12');
      expect(apply(f, '12,5', '12,55'), '12,5');
    });

    test('refuses any separator', () {
      expect(apply(f, '45', '45.'), '45');
      expect(apply(f, '45', '45,'), '45');
      expect(apply(f, '', ','), '');
      expect(apply(f, '45', '455'), '455');
    });
  });

  group('paste over a selection', () {
    String over(DecimalTextInputFormatter f, String old, String next) => f
        .formatEditUpdate(
          TextEditingValue(
            text: old,
            selection: TextSelection(
              baseOffset: 0,
              extentOffset: old.length,
            ),
          ),
          v(next),
        )
        .text;

    test('is rounded like a paste', () {
      expect(over(DecimalTextInputFormatter(), '12,34', '9,9999'), '10,00');
      expect(
        over(DecimalTextInputFormatter(maxDecimals: 0), '100', '1.5'),
        '2',
      );
    });

    test('one typed character over a one-char selection is typing', () {
      final f = DecimalTextInputFormatter(maxDecimals: 0);
      expect(over(f, '5', ','), '5');
    });
  });

  group('paste noise', () {
    final f = DecimalTextInputFormatter();
    test('drops spaces, currency signs and thousands separators', () {
      expect(apply(f, '', '4,500.00'), '4500.00');
      expect(apply(f, '', '4.500,00'), '4500,00');
      expect(apply(f, '', '4 500,00'), '4500,00');
      expect(apply(f, '', '€12'), '12');
      expect(apply(f, '', '4,500,000'), '4500000');
    });
    test('reads a lone separator before 3 digits as thousands', () {
      expect(apply(f, '', '4,500'), '4500');
      expect(apply(f, '', '1.234'), '1234');
      expect(
        apply(DecimalTextInputFormatter(maxDecimals: 0), '', '1,234'),
        '1234',
      );
    });
    test('keeps it as a decimal when 3 decimals are allowed', () {
      expect(
        apply(DecimalTextInputFormatter(maxDecimals: 3), '', '1,234'),
        '1,234',
      );
    });
  });

  group('paste', () {
    test('rounds too many decimals instead of refusing', () {
      final jpy = DecimalTextInputFormatter(maxDecimals: 0);
      expect(apply(jpy, '', '4500.00'), '4500');
      expect(apply(jpy, '', '12,5'), '13');
      expect(apply(DecimalTextInputFormatter(), '', '1,0051'), '1,01');
      expect(apply(DecimalTextInputFormatter(), '12', '12,9999'), '13,00');
    });

    test('keeps refusing a single typed character', () {
      expect(
        apply(DecimalTextInputFormatter(maxDecimals: 0), '45', '45,'),
        '45',
      );
      expect(apply(DecimalTextInputFormatter(), '12,34', '12,345'), '12,34');
    });

    test('still refuses invalid pastes', () {
      expect(apply(DecimalTextInputFormatter(), '', '1.2.3'), '');
      expect(apply(DecimalTextInputFormatter(), '', '12abc'), '');
    });
  });
}
