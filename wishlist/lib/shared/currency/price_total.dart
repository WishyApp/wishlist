import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';

sealed class PriceTotal {
  const PriceTotal();
}

/// Everything convertible, summed in [currency]. [isApproximate] when an
/// amount was converted or left out for lack of a rate.
final class ConvertedTotal extends PriceTotal {
  const ConvertedTotal({
    required this.amount,
    required this.currency,
    required this.isApproximate,
  });

  final double amount;
  final String currency;
  final bool isApproximate;
}

/// No rate available: one total per currency.
final class PerCurrencyTotals extends PriceTotal {
  const PerCurrencyTotals(this.totals);

  final IMap<String, double> totals;
}

/// Total of [prices] in [target], null without any positive amount.
PriceTotal? computePriceTotal(
  Iterable<({double amount, String currency})> prices, {
  required String target,
  required ExchangeRates rates,
}) {
  final positive = prices.where((p) => p.amount > 0).toList();
  if (positive.isEmpty) {
    return null;
  }

  var sum = 0.0;
  var converted = 0;
  var approximate = false;
  for (final price in positive) {
    final value = rates.convert(price.amount, from: price.currency, to: target);
    if (value == null) {
      approximate = true;
      continue;
    }
    converted++;
    sum += value;
    if (price.currency != target) {
      approximate = true;
    }
  }

  if (converted == 0) {
    final totals = <String, double>{};
    for (final price in positive) {
      totals.update(
        price.currency,
        (v) => v + price.amount,
        ifAbsent: () => price.amount,
      );
    }
    return PerCurrencyTotals(totals.toIMap());
  }

  return ConvertedTotal(
    amount: sum,
    currency: target,
    isApproximate: approximate,
  );
}
