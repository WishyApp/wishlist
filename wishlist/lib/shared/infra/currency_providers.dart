import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository_provider.dart';

/// Country of the device locale (overridden in tests).
final deviceCountryCodeProvider = Provider<String?>(
  (ref) => PlatformDispatcher.instance.locale.countryCode,
);

/// Currency of the current user. Existing accounts get theirs here, at the
/// first screen that needs it: a null or unsupported value is replaced by the
/// default of the device country and saved.
final currentUserCurrencyProvider =
    FutureProvider.autoDispose<String>((ref) async {
  final repository = ref.watch(currencyRepositoryProvider);
  final countryCode = ref.watch(deviceCountryCodeProvider);
  final currentUserId = ref.watch(currentUserIdProvider);
  if (currentUserId == null) {
    // Signed out: the screens using it are going away, keep it loading.
    return Completer<String>().future;
  }

  final stored = await repository.getCurrentUserCurrency();
  if (stored != null && isSupportedCurrency(stored)) {
    return stored;
  }

  final computed = defaultCurrencyForCountry(countryCode);
  try {
    await repository.setCurrentUserCurrency(computed);
  } on Object {
    // Not saved: it will be computed again next time.
  }
  return computed;
});

/// Currency the screens show prices in: the user's, or the device default
/// while it loads.
final viewerCurrencyProvider = Provider.autoDispose<String>((ref) {
  final fallback = defaultCurrencyForCountry(
    ref.watch(deviceCountryCodeProvider),
  );
  return ref.watch(currentUserCurrencyProvider).valueOrNull ?? fallback;
});

/// One read per session. An error gives empty rates, never an exception.
final exchangeRatesProvider = FutureProvider<ExchangeRates>((ref) async {
  try {
    return ExchangeRates(
      await ref.watch(currencyRepositoryProvider).getExchangeRates(),
    );
  } on Object {
    return ExchangeRates.empty;
  }
});
