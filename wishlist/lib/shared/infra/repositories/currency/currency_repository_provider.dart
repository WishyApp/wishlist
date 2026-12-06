import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository.dart';
import 'package:wishlist/shared/infra/repositories/currency/supabase_currency_repository.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';

final currencyRepositoryProvider = Provider<CurrencyRepository>((ref) {
  return SupabaseCurrencyRepository(ref.watch(supabaseClientProvider));
});
