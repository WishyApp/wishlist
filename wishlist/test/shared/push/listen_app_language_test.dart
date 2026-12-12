import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/push/push_token_service.dart';

class _FakeService extends Fake implements PushTokenService {
  int registrations = 0;

  @override
  Future<void> registerIfAllowed() async => registrations++;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('registers once per language change, not when it is the same', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final service = _FakeService();
    listenAppLanguage(container, service);

    await container.read(appLanguageProvider.notifier).set('hy');
    expect(service.registrations, 1);

    await container.read(appLanguageProvider.notifier).set('hy');
    expect(service.registrations, 1);

    await container.read(appLanguageProvider.notifier).set(null);
    expect(service.registrations, 2);
  });
}
