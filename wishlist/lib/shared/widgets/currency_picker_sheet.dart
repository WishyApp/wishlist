import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/recent_currencies_provider.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';

/// Lets the user pick a currency. Returns its code, or null when the sheet is
/// closed without a choice. The pick is also remembered as a recent currency.
Future<String?> showCurrencyPickerSheet(
  BuildContext context, {
  required String selected,
}) async {
  String? picked;
  await showAppBottomSheet(
    context,
    body: CurrencyPickerSheet(
      selected: selected,
      onPicked: (code) => picked = code,
    ),
  );
  return picked;
}

class CurrencyPickerSheet extends ConsumerStatefulWidget {
  const CurrencyPickerSheet({
    super.key,
    required this.selected,
    required this.onPicked,
  });

  final String selected;
  final ValueChanged<String> onPicked;

  @override
  ConsumerState<CurrencyPickerSheet> createState() =>
      _CurrencyPickerSheetState();
}

const _searchFieldBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(16)),
  borderSide: BorderSide.none,
);

class _CurrencyPickerSheetState extends ConsumerState<CurrencyPickerSheet> {
  String _query = '';
  List<String>? _results;
  String? _resultsLanguage;

  void _pick(String code) {
    ref.read(recentCurrenciesProvider.notifier).add(code);
    widget.onPicked(code);
    Navigator.of(context).pop();
  }

  /// The default currency, then the recent ones, each once.
  List<String> _shortcuts() {
    final defaultCurrency = ref.watch(viewerCurrencyProvider);
    final recents = ref.watch(recentCurrenciesProvider);
    return {defaultCurrency, ...recents}.toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = Localizations.localeOf(context).languageCode;
    final isSearching = _query.trim().isNotEmpty;
    final shortcuts = isSearching ? const <String>[] : _shortcuts();
    // Filtered when the query or the language changes, not on every rebuild.
    if (_results == null || _resultsLanguage != languageCode) {
      _results = searchCurrencies(_query, languageCode);
      _resultsLanguage = languageCode;
    }
    final results = _results!;
    final header = shortcuts.isEmpty ? 0 : 1;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l10n.currencyPickerTitle,
            style: AppTextStyles.large.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            onChanged: (value) => setState(() {
              _query = value;
              _results = null;
            }),
            style: AppTextStyles.medium.copyWith(color: AppColors.darkGrey),
            cursorColor: Theme.of(context).primaryColor,
            decoration: InputDecoration(
              hintText: l10n.currencyPickerSearchHint,
              hintStyle: AppTextStyles.medium.copyWith(color: AppColors.makara),
              prefixIcon: const Icon(Icons.search, color: AppColors.makara),
              filled: true,
              fillColor: AppColors.gainsboro,
              // All three set, so the theme's orange underline never shows
              // on focus. Same focus ring as AppSearchBar, in the context's
              // primary color (the wishlist's one inside a wishlist).
              border: _searchFieldBorder,
              enabledBorder: _searchFieldBorder,
              focusedBorder: _searchFieldBorder.copyWith(
                borderSide: BorderSide(
                  color: Theme.of(context).primaryColor,
                  width: 2,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: shortcuts.length + header + results.length,
            itemBuilder: (context, index) {
              if (index < shortcuts.length) {
                final code = shortcuts[index];
                return _CurrencyRow(
                  key: ValueKey('currency-shortcut-$code'),
                  code: code,
                  languageCode: languageCode,
                  isSelected: code == widget.selected,
                  onTap: () => _pick(code),
                );
              }
              if (header == 1 && index == shortcuts.length) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    l10n.currencyPickerAllCurrencies,
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.makara,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }
              final code = results[index - shortcuts.length - header];
              return _CurrencyRow(
                key: ValueKey('currency-$code'),
                code: code,
                languageCode: languageCode,
                isSelected: code == widget.selected,
                onTap: () => _pick(code),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow({
    super.key,
    required this.code,
    required this.languageCode,
    required this.isSelected,
    required this.onTap,
  });

  final String code;
  final String languageCode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        isSelected ? Theme.of(context).primaryColor : AppColors.darkGrey;

    return ListTile(
      title: Text(
        currencyName(code, languageCode),
        style: AppTextStyles.medium.copyWith(
          color: color,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(code, style: AppTextStyles.small.copyWith(color: color)),
          if (isSelected) ...[
            const SizedBox(width: 8),
            Icon(Icons.check, color: color),
          ],
        ],
      ),
      onTap: onTap,
    );
  }
}
