import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/push/push_route.dart';

void main() {
  test('keeps each route shape the server sends', () {
    for (final route in [
      '/',
      '/?tab=1',
      '/?tab=2',
      '/friend/abc',
      '/friend/0b1f-22',
      '/wishlist/12',
      '/wishlist/12/wish/34',
    ]) {
      expect(safePushRoute(route), route);
    }
  });

  test('rejects anything else', () {
    for (final route in [
      '/unknown',
      '/wishlist/abc',
      '/friend/',
      '/friend/a/b',
      '/?tab=9',
      '/wishlist/1/wish/',
      'https://x',
      '//evil',
    ]) {
      expect(safePushRoute(route), isNull, reason: route);
    }
    expect(safePushRoute(42), isNull);
    expect(safePushRoute(null), isNull);
  });
}
