import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/push/push_route.dart';

void main() {
  test('keeps an in-app route', () {
    expect(safePushRoute('/friend/abc'), '/friend/abc');
    expect(safePushRoute('/?tab=2'), '/?tab=2');
  });

  test('rejects anything that is not an in-app path', () {
    expect(safePushRoute('https://x'), isNull);
    expect(safePushRoute('//evil'), isNull);
    expect(safePushRoute(42), isNull);
    expect(safePushRoute(null), isNull);
  });
}
