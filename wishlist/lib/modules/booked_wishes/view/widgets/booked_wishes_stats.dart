import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/currency/price_total.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/formatters.dart';

class BookedWishesStats extends ConsumerWidget {
  const BookedWishesStats({
    super.key,
    required this.bookedWishes,
    required this.countLabel,
  });

  final List<BookedWishWithDetails> bookedWishes;
  final String countLabel;

  PriceTotal? _totalBudget(String viewerCurrency, ExchangeRates? rates) {
    final prices = [
      for (final bookedWish in bookedWishes)
        // A pledge counts for its amount, not the price of the gift
        if (bookedWish.contributionAmount case final amount?)
          (amount: amount, currency: bookedWish.wish.currency)
        else if (bookedWish.wish.price case final price?)
          // The price is per unit: every booked copy counts.
          (
            amount: price * bookedWish.bookedQuantity,
            currency: bookedWish.wish.currency,
          ),
    ];
    // Rates still loading: only a total without conversion can be shown.
    if (rates == null &&
        prices.any((p) => p.amount > 0 && p.currency != viewerCurrency)) {
      return null;
    }
    return computePriceTotal(
      prices,
      target: viewerCurrency,
      rates: rates ?? ExchangeRates.empty,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewerCurrency = ref.watch(viewerCurrencyProvider);
    final rates = ref.watch(exchangeRatesProvider).value;
    final totalBudget = _totalBudget(viewerCurrency, rates);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(
            Icons.card_giftcard,
            size: 24,
            color: Theme.of(context).primaryColor,
          ),
          const Gap(6),
          Expanded(
            // Text.rich, unlike RichText, follows the system text scale
            child: Text.rich(
              TextSpan(
                style: AppTextStyles.small.copyWith(
                  color: AppColors.darkGrey,
                ),
                children: [
                  TextSpan(
                    text: countLabel,
                    style: const TextStyle(
                      color: AppColors.darkGrey,
                    ),
                  ),
                  if (totalBudget != null) ...[
                    const TextSpan(text: ' • '),
                    TextSpan(
                      text: Formatters.priceTotal(
                        totalBudget,
                        locale: Localizations.localeOf(context).languageCode,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
