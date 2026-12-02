import 'package:clock/clock.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';

class SupabaseCurrencyRepository implements CurrencyRepository {
  SupabaseCurrencyRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<String?> getUserCurrency(String userId) {
    return executeSafely(
      () async {
        final row = await _client
            .from('profiles')
            .select('currency')
            .eq('id', userId)
            .maybeSingle();
        return row?['currency'] as String?;
      },
      errorMessage: 'Failed to get user currency',
    );
  }

  @override
  Future<void> setUserCurrency(String userId, String code) {
    return executeSafely(
      () async {
        await _client
            .from('profiles')
            .update({'currency': code}).eq('id', userId);
      },
      errorMessage: 'Failed to set user currency',
    );
  }

  @override
  Future<Map<String, double>> getExchangeRates() {
    return executeSafely(
      () async {
        final rows = await _client
            .from('exchange_rates')
            .select('currency, rate, updated_at');
        // Rates the daily refresh stopped updating are left out.
        return freshExchangeRates(rows, now: clock.now());
      },
      errorMessage: 'Failed to get exchange rates',
    );
  }
}
