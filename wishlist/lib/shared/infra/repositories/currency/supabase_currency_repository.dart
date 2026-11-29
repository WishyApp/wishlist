import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/non_null_extensions/go_true_client_non_null_getter_user_extension.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';

class SupabaseCurrencyRepository implements CurrencyRepository {
  SupabaseCurrencyRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<String?> getCurrentUserCurrency() {
    return executeSafely(
      () async {
        final row = await _client
            .from('profiles')
            .select('currency')
            .eq('id', _client.auth.currentUserNonNull.id)
            .maybeSingle();
        return row?['currency'] as String?;
      },
      errorMessage: 'Failed to get user currency',
    );
  }

  @override
  Future<void> setCurrentUserCurrency(String code) {
    return executeSafely(
      () async {
        final userId = _client.auth.currentUserNonNull.id;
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
        final rows =
            await _client.from('exchange_rates').select('currency, rate');
        return {
          for (final row in rows)
            row['currency'] as String: (row['rate'] as num).toDouble(),
        };
      },
      errorMessage: 'Failed to get exchange rates',
    );
  }
}
