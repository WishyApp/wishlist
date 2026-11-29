import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository_provider.dart';
import 'package:wishlist/shared/infra/utils/network_error.dart';

/// Country of the device locale (overridden in tests).
final deviceCountryCodeProvider = Provider<String?>(
  (ref) => PlatformDispatcher.instance.locale.countryCode,
);

/// Delay before a failed read (currency, rates) is tried again.
const currencyRetryDelay = Duration(seconds: 30);

/// Currency of the user whose id is the argument, kept for the whole
/// session: screens come and go without reading it again, and keying it by
/// user means a sign-out then sign-in as someone else never shows the
/// previous user's currency.
///
/// Existing accounts get theirs here, at the first screen that needs it: a
/// null or unsupported value is replaced by the default of the device country
/// and saved. A failed read is tried again after [currencyRetryDelay].
final userCurrencyProvider =
    FutureProvider.family<String, String>((ref, userId) async {
  final repository = ref.watch(currencyRepositoryProvider);
  final countryCode = ref.watch(deviceCountryCodeProvider);

  final String? stored;
  try {
    stored = await repository.getUserCurrency(userId);
  } on Object {
    final retry = Timer(currencyRetryDelay, ref.invalidateSelf);
    ref.onDispose(retry.cancel);
    rethrow;
  }
  if (stored != null && isSupportedCurrency(stored)) {
    return stored;
  }

  final computed = defaultCurrencyForCountry(countryCode);
  try {
    await repository.setUserCurrency(userId, computed);
  } on Object {
    // Not saved: it will be computed again next session.
  }
  return computed;
});

/// Currency of the signed-in user: loading while signed out (the screens
/// using it are going away) or while it is read.
final currentUserCurrencyProvider =
    Provider.autoDispose<AsyncValue<String>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return const AsyncLoading<String>();
  }
  return ref.watch(userCurrencyProvider(userId));
});

/// Currency the screens show prices in: the user's, or the device default
/// while it loads.
final viewerCurrencyProvider = Provider.autoDispose<String>((ref) {
  final fallback = defaultCurrencyForCountry(
    ref.watch(deviceCountryCodeProvider),
  );
  return ref.watch(currentUserCurrencyProvider).valueOrNull ?? fallback;
});

/// Sends a failed read of the exchange rates to Sentry as a warning.
/// Replaced in tests.
@visibleForTesting
Future<void> Function(Object error, StackTrace stackTrace)
    captureExchangeRatesFailure =
    (error, stackTrace) => Sentry.captureException(
          error,
          stackTrace: stackTrace,
          withScope: (scope) {
            scope.level = SentryLevel.warning;
            return scope.setTag('exchange_rates', 'failed');
          },
        ).then<void>((_) {});

bool _exchangeRatesFailureReported = false;

@visibleForTesting
void resetExchangeRatesFailureReport() => _exchangeRatesFailureReported = false;

/// Sends [error] to Sentry once per session, unless it is a missing network
/// or a passing server error: offline, the retry every
/// [currencyRetryDelay] would otherwise queue a report each time.
void _reportExchangeRatesFailure(Object error, StackTrace stackTrace) {
  if (_exchangeRatesFailureReported ||
      isNetworkError(error) ||
      isTransientServerError(error)) {
    return;
  }
  _exchangeRatesFailureReported = true;
  try {
    unawaited(
      captureExchangeRatesFailure(error, stackTrace).catchError((Object _) {}),
    );
  } on Object {
    // Reporting must never break the fallback.
  }
}

/// One read per session. An error gives empty rates, never an exception, and
/// the read is tried again after [currencyRetryDelay].
final exchangeRatesProvider = FutureProvider<ExchangeRates>((ref) async {
  try {
    return ExchangeRates(
      await ref.watch(currencyRepositoryProvider).getExchangeRates(),
    );
  } on Object catch (error, stackTrace) {
    _reportExchangeRatesFailure(error, stackTrace);
    final retry = Timer(currencyRetryDelay, ref.invalidateSelf);
    ref.onDispose(retry.cancel);
    return ExchangeRates.empty;
  }
});
