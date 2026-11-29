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

  group('3 decimals', () {
    final f = DecimalTextInputFormatter(maxDecimals: 3);

    test('accepts a third decimal, not a fourth', () {
      expect(apply(f, '12,34', '12,345'), '12,345');
      expect(apply(f, '12,345', '12,3456'), '12,345');
    });
  });

  group('0 decimals', () {
    final f = DecimalTextInputFormatter(maxDecimals: 0);

    test('refuses any separator', () {
      expect(apply(f, '45', '45.'), '45');
      expect(apply(f, '45', '45,'), '45');
      expect(apply(f, '', ','), '');
      expect(apply(f, '45', '455'), '455');
    });
  });
}
