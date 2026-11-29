import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';

void main() {
  group('parsePreviewPrice', () {
    test('reads a price and its currency', () {
      final r = parsePreviewPrice({
        'title': 't',
        'imageUrl': null,
        'price': 29.99,
        'currency': 'USD',
      });
      expect(r.price, 29.99);
      expect(r.currency, 'USD');
    });

    test('accepts an integer price', () {
      final r = parsePreviewPrice({'price': 12, 'currency': 'EUR'});
      expect(r.price, 12.0);
      expect(r.price, isA<double>());
      expect(r.currency, 'EUR');
    });

    for (final entry in <String, Map<String, dynamic>>{
      'string price': {'price': '29.99', 'currency': 'USD'},
      'lowercase currency': {'price': 10, 'currency': 'usd'},
      'unsupported currency': {'price': 10, 'currency': 'XYZ'},
      'zero price': {'price': 0, 'currency': 'EUR'},
      'negative price': {'price': -3, 'currency': 'EUR'},
      'non finite price': {'price': double.infinity, 'currency': 'EUR'},
      'non string currency': {'price': 10, 'currency': 5},
      'price without currency': {'price': 10, 'currency': null},
      'currency without price': {'price': null, 'currency': 'EUR'},
      'absent keys': {'title': 't'},
    }.entries) {
      test('ignores ${entry.key}', () {
        final r = parsePreviewPrice(entry.value);
        expect(r.price, isNull);
        expect(r.currency, isNull);
      });
    }
  });
}
