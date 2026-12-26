import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/wish_contribution_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/utils/double_extension.dart';
import 'package:wishlist/shared/utils/formatters.dart';
import 'package:wishlist/shared/utils/group_gift_format.dart';
import 'package:wishlist/shared/widgets/dialogs/app_dialog.dart';
import 'package:wishlist/shared/widgets/text_form_fields/formatters/decimal_text_input_formatter.dart';

/// Asks how much to pledge towards the group gift [wish], or with a pledge
/// already made, its new amount, then saves it. The dialog then pops the
/// wish screen too, as after a booking.
Future<void> showContributionDialog(
  BuildContext context,
  WidgetRef ref, {
  required Wish wish,
}) async {
  final l10n = context.l10n;
  final myAmount = wish.groupGiftProgress?.myAmount;
  final isModifying = myAmount != null;
  var amount = myAmount ?? 0;
  final isValidNotifier = ValueNotifier<bool>(isModifying);

  await showAppDialog(
    context,
    title: isModifying ? l10n.groupGiftModify : l10n.groupGiftContribute,
    content: ContributionDialogContent(
      wish: wish,
      onAmountChanged: (value, {required isValid}) {
        amount = value;
        isValidNotifier.value = isValid;
      },
    ),
    confirmButtonLabel: l10n.confirmDialogConfirmButtonLabel,
    isConfirmEnabled: isValidNotifier,
    onCancel: () {},
    onConfirm: () async {
      await ref
          .read(wishContributionServiceProvider)
          .contribute(wish, amount: amount);
      if (context.mounted) {
        // Closes the dialog; its own layout then pops the wish screen right
        // after we return, as after a booking.
        context.pop();
        showAppSnackBar(
          context,
          l10n.groupGiftContributionSaved,
          type: SnackBarType.success,
        );
      }
    },
  );
}

/// Amount field of the pledge dialog, with quick amounts. Public for its
/// tests.
class ContributionDialogContent extends ConsumerStatefulWidget {
  const ContributionDialogContent({
    super.key,
    required this.wish,
    required this.onAmountChanged,
  });

  final Wish wish;

  /// The amount typed, in the wish's currency, and whether it can be pledged:
  /// positive and within what is left.
  final void Function(double amount, {required bool isValid}) onAmountChanged;

  @override
  ConsumerState<ContributionDialogContent> createState() =>
      _ContributionDialogContentState();
}

class _ContributionDialogContentState
    extends ConsumerState<ContributionDialogContent> {
  late final TextEditingController _controller;

  Wish get _wish => widget.wish;
  int get _decimals => currencyDecimalDigits(_wish.currency);

  /// The most the user may pledge: what is left, plus their own pledge when
  /// they change it. Null when the progress is not known.
  late final double? _max = () {
    final remaining = _wish.groupGiftRemaining;
    if (remaining == null) {
      return null;
    }
    // Down to the decimals of the currency: never above what is left
    final factor = pow(10, _decimals);
    final max = remaining + (_wish.groupGiftProgress?.myAmount ?? 0);
    return ((max * factor) + 1e-6).floor() / factor;
  }();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _amountText(_wish.groupGiftProgress?.myAmount),
    )..addListener(_onChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  String _amountText(double? amount) => amount == null
      ? ''
      : roundPriceText(amount.toStringWithout0(), _decimals);

  double get _amount =>
      double.tryParse(_controller.text.trim().replaceAll(',', '.')) ?? 0;

  bool get _isOverMax {
    final max = _max;
    return max != null && _amount > max + 1e-9;
  }

  void _onChanged() {
    setState(() {});
    widget.onAmountChanged(
      _amount,
      isValid: _amount > 0 && !_isOverMax,
    );
  }

  void _fill(double amount) {
    final text = _amountText(amount);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final viewerCurrency = ref.watch(viewerCurrencyProvider);
    String format(double amount, String currency) => Formatters.currency(
          amount,
          currencyCode: currency,
          viewerCurrencyCode: viewerCurrency,
          locale: locale,
        );

    final target = _wish.price;
    final max = _max;
    final quickAmounts = target == null
        ? const <double>[]
        : groupGiftQuickAmounts(target: target, max: max);

    // "≈" in the user's currency, once their currency and the rates are known
    final converted = _amount <= 0 ||
            _wish.currency == viewerCurrency ||
            !ref.watch(currentUserCurrencyProvider).hasValue
        ? null
        : ref.watch(exchangeRatesProvider).value?.convert(
              _amount,
              from: _wish.currency,
              to: viewerCurrency,
            );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _wish.name,
          style: AppTextStyles.small.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const Gap(16),
        TextField(
          key: const ValueKey('contribution-amount'),
          controller: _controller,
          autofocus: _controller.text.isEmpty,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(
            decimal: _decimals > 0,
          ),
          inputFormatters: [DecimalTextInputFormatter(maxDecimals: _decimals)],
          style: AppTextStyles.large.copyWith(fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: Formatters.currencyLabel(
              _wish.currency,
              viewerCurrencyCode: viewerCurrency,
              locale: locale,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(context).primaryColor,
                width: 2,
              ),
            ),
          ),
        ),
        if (converted != null) ...[
          const Gap(4),
          Text(
            '≈ ${format(converted, viewerCurrency)}',
            textAlign: TextAlign.center,
            style: AppTextStyles.smaller.copyWith(color: AppColors.makara),
          ),
        ],
        if (_isOverMax && max != null) ...[
          const Gap(4),
          Text(
            l10n.groupGiftAmountOverRemaining(format(max, _wish.currency)),
            textAlign: TextAlign.center,
            style: AppTextStyles.smaller.copyWith(color: AppColors.danger),
          ),
        ],
        if (quickAmounts.isNotEmpty || (max != null && max > 0)) ...[
          const Gap(12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amount in quickAmounts)
                _AmountChip(
                  label: format(amount, _wish.currency),
                  onPressed: () => _fill(amount),
                ),
              if (max != null && max > 0)
                _AmountChip(
                  key: const ValueKey('contribution-remaining'),
                  label: l10n.groupGiftTheRest(format(max, _wish.currency)),
                  onPressed: () => _fill(max),
                ),
            ],
          ),
        ],
        const Gap(16),
        Text(
          l10n.groupGiftNoMoneyReminder,
          textAlign: TextAlign.center,
          style: AppTextStyles.smaller.copyWith(color: AppColors.makara),
        ),
      ],
    );
  }
}

/// A quick amount, in the app's font (the Material chip theme is not set up
/// in the app).
class _AmountChip extends StatelessWidget {
  const _AmountChip({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      labelStyle: AppTextStyles.smaller.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.darkGrey,
      ),
      backgroundColor: AppColors.gainsboro,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      onPressed: onPressed,
    );
  }
}
