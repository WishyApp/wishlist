import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository_provider.dart';

import '../../fixtures/override_utils.dart';

/// Signed in as 'user-1'; [set] switches user like an auth event would.
class _UserIdNotifier extends CurrentUserIdNotifier {
  @override
  String? build() => 'user-1';

  // ignore: use_setters_to_change_properties
  void set(String? id) => state = id;
}

class _FakeCurrencyRepository implements CurrencyRepository {
  _FakeCurrencyRepository({
    String? stored,
    this.failOnSet = false,
    this.rateFailures = 0,
    this.hang = false,
    this.getFailures = 0,
    this.emptyRates = false,
    this.hangRatesAfterFirst = false,
  }) {
    if (stored != null) {
      storedByUser['user-1'] = stored;
    }
  }

  final Map<String, String> storedByUser = {};
  final bool failOnSet;
  int rateFailures;
  Exception rateError = Exception('rates failed');
  final bool hang;
  int getFailures;

  /// The rates read succeed but the table is empty.
  bool emptyRates;

  /// Every rates read after the first never completes (offline).
  bool hangRatesAfterFirst;

  /// Users whose read never completes.
  final Set<String> hangingUsers = {};
  final List<String> getCalls = [];
  final List<(String, String)> setCalls = [];
  int rateCalls = 0;

  @override
  Future<String?> getUserCurrency(String userId) {
    getCalls.add(userId);
    if (getFailures > 0) {
      getFailures--;
      throw Exception('read failed');
    }
    if (hang || hangingUsers.contains(userId)) {
      return Completer<String?>().future;
    }
    return Future.value(storedByUser[userId]);
  }

  @override
  Future<void> setUserCurrency(String userId, String code) async {
    setCalls.add((userId, code));
    if (failOnSet) {
      throw Exception('write failed');
    }
    storedByUser[userId] = code;
  }

  @override
  Future<Map<String, double>> getExchangeRates() async {
    rateCalls++;
    if (hangRatesAfterFirst && rateCalls > 1) {
      return Completer<Map<String, double>>().future;
    }
    if (rateFailures > 0) {
      rateFailures--;
      throw rateError;
    }
    return emptyRates ? {} : {'USD': 1, 'EUR': 0.5};
  }
}

ProviderContainer _container(_FakeCurrencyRepository repo, String? country) {
  final container = ProviderContainer(
    retry: noRetry,
    overrides: lastOverrideWins([
      currencyRepositoryProvider.overrideWithValue(repo),
      deviceCountryCodeProvider.overrideWithValue(country),
      currentUserIdProvider.overrideWith(_UserIdNotifier.new),
    ]),
  );
  addTearDown(container.dispose);
  return container;
}

Future<String> _currentUserCurrency(ProviderContainer container) =>
    container.read(userCurrencyProvider('user-1').future);

/// The app goes to the background then comes back.
void _backgroundThenResume() {
  WidgetsBinding.instance
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
    ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final capturedRateErrors = <Object>[];

  setUp(() {
    capturedRateErrors.clear();
    resetExchangeRatesFailureReport();
    captureExchangeRatesFailure = (error, stackTrace) async {
      capturedRateErrors.add(error);
    };
  });

  test('null profile currency is computed from the country and saved',
      () async {
    final repo = _FakeCurrencyRepository();
    final container = _container(repo, 'CA');

    expect(await _currentUserCurrency(container), 'CAD');
    expect(repo.setCalls, [('user-1', 'CAD')]);
  });

  test('stored currency is kept without a write', () async {
    final repo = _FakeCurrencyRepository(stored: 'JPY');
    final container = _container(repo, 'CA');

    expect(await _currentUserCurrency(container), 'JPY');
    expect(repo.setCalls, isEmpty);
  });

  test('a stored but unsupported currency is replaced and saved', () async {
    final repo = _FakeCurrencyRepository(stored: 'XYZ');
    final container = _container(repo, 'CA');

    expect(await _currentUserCurrency(container), 'CAD');
    expect(repo.setCalls, [('user-1', 'CAD')]);
  });

  test('a failing write still returns the computed currency', () async {
    final repo = _FakeCurrencyRepository(failOnSet: true);
    final container = _container(repo, 'CA');

    expect(await _currentUserCurrency(container), 'CAD');
  });

  test('current user currency follows the signed-in user', () async {
    final repo = _FakeCurrencyRepository(stored: 'JPY');
    final container = _container(repo, 'CA');
    container.listen(currentUserCurrencyProvider, (previous, next) {});

    await _currentUserCurrency(container);
    expect(container.read(currentUserCurrencyProvider).value, 'JPY');

    (container.read(currentUserIdProvider.notifier) as _UserIdNotifier)
        .set(null);
    expect(container.read(currentUserCurrencyProvider).isLoading, isTrue);
  });

  test('viewer currency falls back to the device country while loading', () {
    final repo = _FakeCurrencyRepository(hang: true);
    final container = _container(repo, 'US');

    expect(container.read(viewerCurrencyProvider), 'USD');
  });

  test('viewer currency falls back to the device country on error', () async {
    final repo = _FakeCurrencyRepository(getFailures: 1);
    final container = _container(repo, 'US');
    container.listen(viewerCurrencyProvider, (previous, next) {});

    await expectLater(_currentUserCurrency(container), throwsException);
    expect(container.read(viewerCurrencyProvider), 'USD');
  });

  test('a failed currency read is tried again later', () {
    fakeAsync((async) {
      final repo = _FakeCurrencyRepository(stored: 'JPY', getFailures: 1);
      final container = _container(repo, 'US');
      container.listen(viewerCurrencyProvider, (previous, next) {});
      async.flushMicrotasks();
      expect(container.read(viewerCurrencyProvider), 'USD');

      async
        ..elapse(currencyRetryDelay)
        ..flushMicrotasks();

      expect(container.read(viewerCurrencyProvider), 'JPY');
      expect(repo.getCalls, ['user-1', 'user-1']);
    });
  });

  test("a second user never sees the first user's currency", () async {
    final repo = _FakeCurrencyRepository(stored: 'JPY')
      ..hangingUsers.add('user-2');
    final container = _container(repo, 'US');
    final seen = <String>[];
    container.listen(
      viewerCurrencyProvider,
      (previous, next) => seen.add(next),
      fireImmediately: true,
    );
    await _currentUserCurrency(container);
    expect(container.read(viewerCurrencyProvider), 'JPY');
    seen.clear();

    final userId = container.read(currentUserIdProvider.notifier);
    (userId as _UserIdNotifier).set(null);
    await Future<void>.delayed(Duration.zero);
    userId.set('user-2');
    await Future<void>.delayed(Duration.zero);

    // user-2's read never completes: the device default, not JPY.
    expect(container.read(viewerCurrencyProvider), 'USD');
    expect(container.read(currentUserCurrencyProvider).value, isNull);
    expect(seen, isNotEmpty);
    expect(seen, isNot(contains('JPY')));
    expect(repo.getCalls, ['user-1', 'user-2']);
  });

  test('the currency is not read again when a screen is re-created', () async {
    final repo = _FakeCurrencyRepository(stored: 'JPY');
    final container = _container(repo, 'US');

    final first = container.listen(viewerCurrencyProvider, (_, __) {});
    await _currentUserCurrency(container);
    expect(first.read(), 'JPY');
    first.close();
    // Lets the autoDispose providers go away, like a screen that is closed.
    await Future<void>.delayed(Duration.zero);

    final second = container.listen(viewerCurrencyProvider, (_, __) {});
    expect(second.read(), 'JPY');
    expect(repo.getCalls, ['user-1']);
  });

  test('exchange rates error gives empty rates and is reported', () async {
    final container = _container(
      _FakeCurrencyRepository(rateFailures: 1),
      'US',
    );

    expect(
      await container.read(exchangeRatesProvider.future),
      same(ExchangeRates.empty),
    );
    expect(capturedRateErrors, hasLength(1));
  });

  test('a failing Sentry report still gives empty rates', () async {
    captureExchangeRatesFailure = (error, stackTrace) => throw StateError('x');
    final container = _container(
      _FakeCurrencyRepository(rateFailures: 1),
      'US',
    );

    expect(
      await container.read(exchangeRatesProvider.future),
      same(ExchangeRates.empty),
    );
  });

  test('exchange rates are read again after a failure', () {
    fakeAsync((async) {
      final repo = _FakeCurrencyRepository(rateFailures: 1);
      final container = _container(repo, 'US');
      container.listen(exchangeRatesProvider, (previous, next) {});
      async.flushMicrotasks();
      expect(
        container.read(exchangeRatesProvider).value,
        same(ExchangeRates.empty),
      );

      async
        ..elapse(currencyRetryDelay)
        ..flushMicrotasks();

      final rates = container.read(exchangeRatesProvider).value;
      expect(rates?.convert(10, from: 'USD', to: 'EUR'), 5);
      expect(repo.rateCalls, 2);
    });
  });

  test('two failures in a row are reported once', () {
    fakeAsync((async) {
      final repo = _FakeCurrencyRepository(rateFailures: 2);
      final container = _container(repo, 'US');
      container.listen(exchangeRatesProvider, (previous, next) {});
      async.flushMicrotasks();

      async
        ..elapse(currencyRetryDelay)
        ..flushMicrotasks();

      expect(repo.rateCalls, 2);
      expect(capturedRateErrors, hasLength(1));
    });
  });

  test('a network error is not reported', () async {
    final repo = _FakeCurrencyRepository(rateFailures: 1)
      ..rateError = const SocketException('offline');
    final container = _container(repo, 'US');

    expect(
      await container.read(exchangeRatesProvider.future),
      same(ExchangeRates.empty),
    );
    expect(capturedRateErrors, isEmpty);
  });

  test('exchange rates are loaded', () async {
    final container = _container(_FakeCurrencyRepository(), 'US');

    final rates = await container.read(exchangeRatesProvider.future);
    expect(rates.convert(10, from: 'USD', to: 'EUR'), 5);
  });

  group('exchange rates on return to the foreground', () {
    test('are read again when the last read is old', () {
      fakeAsync((async) {
        final repo = _FakeCurrencyRepository();
        final container = _container(repo, 'US');
        container.listen(exchangeRatesProvider, (previous, next) {});
        async.flushMicrotasks();
        expect(repo.rateCalls, 1);

        async.elapse(exchangeRatesRefreshAge + const Duration(minutes: 1));
        _backgroundThenResume();
        // The rebuild of an invalidated provider is scheduled, not immediate.
        async
          ..elapse(Duration.zero)
          ..flushMicrotasks();

        expect(repo.rateCalls, 2);
      });
    });

    test('are kept when the last read is recent', () {
      fakeAsync((async) {
        final repo = _FakeCurrencyRepository();
        final container = _container(repo, 'US');
        container.listen(exchangeRatesProvider, (previous, next) {});
        async.flushMicrotasks();

        async.elapse(exchangeRatesRefreshAge - const Duration(minutes: 1));
        _backgroundThenResume();
        // The rebuild of an invalidated provider is scheduled, not immediate.
        async
          ..elapse(Duration.zero)
          ..flushMicrotasks();

        expect(repo.rateCalls, 1);
      });
    });

    test('a read in flight is not restarted by another resume', () {
      fakeAsync((async) {
        final repo = _FakeCurrencyRepository(
          emptyRates: true,
          hangRatesAfterFirst: true,
        );
        final container = _container(repo, 'US');
        container.listen(exchangeRatesProvider, (previous, next) {});
        async.flushMicrotasks();

        for (var i = 0; i < 3; i++) {
          async.elapse(const Duration(minutes: 1));
          _backgroundThenResume();
          async
            ..elapse(Duration.zero)
            ..flushMicrotasks();
        }

        // The first read, then one re-read still in flight.
        expect(repo.rateCalls, 2);
      });
    });

    test('are read again when the table was empty', () {
      fakeAsync((async) {
        final repo = _FakeCurrencyRepository(emptyRates: true);
        final container = _container(repo, 'US');
        container.listen(exchangeRatesProvider, (previous, next) {});
        async.flushMicrotasks();
        expect(container.read(exchangeRatesProvider).value?.perUsd, isEmpty);

        repo.emptyRates = false;
        async.elapse(const Duration(minutes: 1));
        _backgroundThenResume();
        // The rebuild of an invalidated provider is scheduled, not immediate.
        async
          ..elapse(Duration.zero)
          ..flushMicrotasks();

        expect(repo.rateCalls, 2);
        final rates = container.read(exchangeRatesProvider).value;
        expect(rates?.convert(10, from: 'USD', to: 'EUR'), 5);
      });
    });
  });
}
