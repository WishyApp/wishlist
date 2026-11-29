import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository_provider.dart';

class _UserIdNotifier extends CurrentUserIdNotifier {
  @override
  String? build() => 'user-1';
}

class _FakeCurrencyRepository implements CurrencyRepository {
  _FakeCurrencyRepository({
    this.stored,
    this.failOnSet = false,
    this.failOnRates = false,
    this.hang = false,
    this.failOnGet = false,
  });

  String? stored;
  final bool failOnSet;
  final bool failOnRates;
  final bool hang;
  final bool failOnGet;
  final List<String> setCalls = [];

  @override
  Future<String?> getCurrentUserCurrency() {
    if (failOnGet) {
      throw Exception('read failed');
    }
    if (hang) {
      return Completer<String?>().future;
    }
    return Future.value(stored);
  }

  @override
  Future<void> setCurrentUserCurrency(String code) async {
    setCalls.add(code);
    if (failOnSet) {
      throw Exception('write failed');
    }
    stored = code;
  }

  @override
  Future<Map<String, double>> getExchangeRates() async {
    if (failOnRates) {
      throw Exception('rates failed');
    }
    return {'USD': 1, 'EUR': 0.5};
  }
}

ProviderContainer _container(_FakeCurrencyRepository repo, String? country) {
  final container = ProviderContainer(
    overrides: [
      currencyRepositoryProvider.overrideWithValue(repo),
      deviceCountryCodeProvider.overrideWithValue(country),
      currentUserIdProvider.overrideWith(_UserIdNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('null profile currency is computed from the country and saved',
      () async {
    final repo = _FakeCurrencyRepository();
    final container = _container(repo, 'CA');

    expect(await container.read(currentUserCurrencyProvider.future), 'CAD');
    expect(repo.setCalls, ['CAD']);
  });

  test('stored currency is kept without a write', () async {
    final repo = _FakeCurrencyRepository(stored: 'JPY');
    final container = _container(repo, 'CA');

    expect(await container.read(currentUserCurrencyProvider.future), 'JPY');
    expect(repo.setCalls, isEmpty);
  });

  test('a failing write still returns the computed currency', () async {
    final repo = _FakeCurrencyRepository(failOnSet: true);
    final container = _container(repo, 'CA');

    expect(await container.read(currentUserCurrencyProvider.future), 'CAD');
  });

  test('viewer currency falls back to the device country while loading', () {
    final repo = _FakeCurrencyRepository(hang: true);
    final container = _container(repo, 'US');

    expect(container.read(viewerCurrencyProvider), 'USD');
  });

  test('viewer currency falls back to the device country on error', () async {
    final repo = _FakeCurrencyRepository(failOnGet: true);
    final container = _container(repo, 'US');
    container.listen(currentUserCurrencyProvider, (previous, next) {});

    await expectLater(
      container.read(currentUserCurrencyProvider.future),
      throwsException,
    );
    expect(container.read(viewerCurrencyProvider), 'USD');
  });

  test('exchange rates error gives empty rates', () async {
    final container = _container(
      _FakeCurrencyRepository(failOnRates: true),
      'US',
    );

    expect(
      await container.read(exchangeRatesProvider.future),
      same(ExchangeRates.empty),
    );
  });

  test('exchange rates are loaded', () async {
    final container = _container(_FakeCurrencyRepository(), 'US');

    final rates = await container.read(exchangeRatesProvider.future);
    expect(rates.convert(10, from: 'USD', to: 'EUR'), 5);
  });
}
