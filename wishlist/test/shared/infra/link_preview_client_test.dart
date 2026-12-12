import 'dart:ui';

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

  group('previewLocaleTag', () {
    test('language and country', () {
      expect(previewLocaleTag(const Locale('en', 'US')), 'en-US');
    });

    test('numeric UN M.49 region passes through', () {
      expect(previewLocaleTag(const Locale('es', '419')), 'es-419');
    });

    test('language only', () {
      expect(previewLocaleTag(const Locale('fr')), 'fr');
      expect(previewLocaleTag(const Locale('fr', '')), 'fr');
    });

    test('script code is dropped', () {
      expect(
        previewLocaleTag(
          const Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hans',
            countryCode: 'CN',
          ),
        ),
        'zh-CN',
      );
    });

    test('undetermined language gives no tag', () {
      expect(previewLocaleTag(const Locale('und')), isNull);
    });
  });

  group('linkPreviewRequestBody', () {
    test('includes the locale tag', () {
      expect(
        linkPreviewRequestBody('https://a.b', const Locale('en', 'US')),
        {'url': 'https://a.b', 'locale': 'en-US'},
      );
    });

    test('omits the locale key when undetermined', () {
      expect(
        linkPreviewRequestBody('https://a.b', const Locale('und')),
        {'url': 'https://a.b'},
      );
    });
  });

  group('previewLocaleFor', () {
    test('follows the phone when no language is picked', () {
      expect(
        previewLocaleFor(null, const [Locale('fr', 'FR')]),
        const Locale('fr', 'FR'),
      );
      expect(
        previewLocaleFor(null, const [Locale('en', 'US')]),
        const Locale('en', 'US'),
      );
    });

    test("sends the language the app shows, not the phone's untranslated one",
        () {
      expect(
        previewLocaleFor(null, const [Locale('de', 'DE')]),
        const Locale('fr', 'DE'),
      );
    });

    test('takes the language the app displays from the whole phone list', () {
      expect(
        previewLocaleFor(null, const [Locale('de', 'DE'), Locale('en', 'US')]),
        const Locale('en', 'DE'),
      );
    });

    test('keeps the phone country with the picked language', () {
      expect(
        previewLocaleFor('en', const [Locale('fr', 'FR')]),
        const Locale('en', 'FR'),
      );
    });

    test('has no country when the phone has none', () {
      expect(previewLocaleFor('hy', const [Locale('fr')]), const Locale('hy'));
    });
  });
}
