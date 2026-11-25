import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/utils/link_utils.dart';

void main() {
  group('parseWebLink', () {
    test('keeps a valid https link as is', () {
      expect(
        parseWebLink('https://www.amazon.fr/dp/B0CHX1W1XY?ref=abc'),
        Uri.parse('https://www.amazon.fr/dp/B0CHX1W1XY?ref=abc'),
      );
    });

    test('accepts http links', () {
      expect(
        parseWebLink('http://example.com'),
        Uri.parse('http://example.com'),
      );
    });

    test('adds https when the scheme is missing', () {
      expect(
        parseWebLink('amazon.fr/produit'),
        Uri.parse('https://amazon.fr/produit'),
      );
      expect(parseWebLink('www.fnac.com'), Uri.parse('https://www.fnac.com'));
    });

    test('trims surrounding whitespace', () {
      expect(
        parseWebLink('  https://apple.com  '),
        Uri.parse('https://apple.com'),
      );
    });

    test('rejects empty or null input', () {
      expect(parseWebLink(null), isNull);
      expect(parseWebLink(''), isNull);
      expect(parseWebLink('   '), isNull);
    });

    test('rejects plain text', () {
      expect(parseWebLink('pas un lien'), isNull);
      expect(parseWebLink('cadeau'), isNull);
      expect(parseWebLink('https://cadeau'), isNull);
    });

    test('rejects malformed hosts', () {
      expect(parseWebLink('https://.com'), isNull);
      expect(parseWebLink('https://amazon.'), isNull);
      expect(parseWebLink('https://amazon..fr'), isNull);
      expect(parseWebLink('https://'), isNull);
    });

    test('rejects non web schemes', () {
      expect(parseWebLink('ftp://example.com'), isNull);
      expect(parseWebLink('javascript://example.com'), isNull);
    });
  });

  group('cleanWishLink', () {
    test('reduces an Amazon product link to its ASIN', () {
      const shared =
          'https://www.amazon.fr/Apple-AirPods-Pro-2e-g%C3%A9n%C3%A9ration/dp/B0CHX1W1XY/ref=sr_1_1?__mk_fr_FR=%C3%85M%C3%85%C5%BD%C3%95%C3%91&crid=2W7&dib=eyJ2IjoiMSJ9.abc&keywords=airpods&qid=1700000000&sprefix=airpo%2Caps%2C90&sr=8-1&th=1';
      expect(cleanWishLink(shared), 'https://www.amazon.fr/dp/B0CHX1W1XY');
    });

    test('reads the ASIN from the other Amazon product paths', () {
      expect(
        cleanWishLink('https://www.amazon.com/gp/product/b0chx1w1xy?psc=1'),
        'https://www.amazon.com/dp/B0CHX1W1XY',
      );
      expect(
        cleanWishLink('https://amazon.co.uk/gp/aw/d/B0CHX1W1XY/ref=abc'),
        'https://amazon.co.uk/dp/B0CHX1W1XY',
      );
    });

    test('keeps Amazon links without an ASIN, minus their tracking', () {
      expect(
        cleanWishLink('https://www.amazon.fr/stores/page/ABC?ref_=ast&tag=x'),
        'https://www.amazon.fr/stores/page/ABC',
      );
      expect(
        cleanWishLink('https://www.amazon.fr/s?k=lego&ref=nb_sb_noss'),
        'https://www.amazon.fr/s?k=lego',
      );
    });

    test('leaves short Amazon links alone', () {
      expect(
        cleanWishLink('https://amzn.eu/d/3xYzAbC'),
        'https://amzn.eu/d/3xYzAbC',
      );
    });

    test('drops campaign parameters elsewhere but keeps the others', () {
      expect(
        cleanWishLink(
          'https://www.fnac.com/a123/Livre?utm_source=x&utm_medium=y&color=red'
          '&fbclid=abc#avis',
        ),
        'https://www.fnac.com/a123/Livre?color=red#avis',
      );
      expect(
        cleanWishLink('https://shop.example.com/p?ref=home&tag=gift'),
        'https://shop.example.com/p?ref=home&tag=gift',
      );
    });

    test('removes the query mark when every parameter was tracking', () {
      expect(
        cleanWishLink('https://www.decathlon.fr/p/velo?gclid=abc&utm_id=1'),
        'https://www.decathlon.fr/p/velo',
      );
    });

    test('does not throw on percent escapes that are not UTF-8', () {
      // Latin-1 escapes (%E9 = é) made Uri.queryParametersAll throw.
      expect(
        cleanWishLink('https://boutique.fr/p?nom=%E9t%E9&utm_source=x'),
        'https://boutique.fr/p?nom=%E9t%E9',
      );
      expect(
        cleanWishLink('https://boutique.fr/p?nom=%E9t%E9&taille=M'),
        'https://boutique.fr/p?nom=%E9t%E9&taille=M',
      );
      expect(
        cleanWishLink('https://boutique.fr/p?a=%ZZ&b=%&fbclid=1'),
        'https://boutique.fr/p?a=%ZZ&b=%',
      );
    });

    test('keeps the other parameters byte for byte', () {
      expect(
        cleanWishLink('https://shop.com/p?flag&filters=a,b&utm_source=x'),
        'https://shop.com/p?flag&filters=a,b',
      );
      expect(
        cleanWishLink(
          'https://shop.com/p?c=1&c=2&next=/a:b&gclid=z&q=a+b%20c#/route?x=1',
        ),
        'https://shop.com/p?c=1&c=2&next=/a:b&q=a+b%20c#/route?x=1',
      );
    });

    test('keeps a link typed without its scheme as typed', () {
      expect(
        cleanWishLink('fnac.com/livre?utm_source=x&id=3'),
        'fnac.com/livre?id=3',
      );
    });

    test('only treats real Amazon domains as Amazon', () {
      expect(
        cleanWishLink('https://amazon.example-shop.com/item?tag=blue&ref=gift'),
        'https://amazon.example-shop.com/item?tag=blue&ref=gift',
      );
      expect(
        cleanWishLink('https://shop.amazon.fakestore.net/dp/B0CHX1W1XY?th=1'),
        'https://shop.amazon.fakestore.net/dp/B0CHX1W1XY?th=1',
      );
      expect(
        cleanWishLink('https://www.amazon.com.be/dp/B0CHX1W1XY?th=1'),
        'https://www.amazon.com.be/dp/B0CHX1W1XY',
      );
      expect(
        cleanWishLink('https://smile.amazon.co.jp/gp/product/B0CHX1W1XY'),
        'https://smile.amazon.co.jp/dp/B0CHX1W1XY',
      );
    });

    test('returns text that is not a web link trimmed', () {
      expect(cleanWishLink('  pas un lien  '), 'pas un lien');
      expect(cleanWishLink(''), '');
    });
  });
}
