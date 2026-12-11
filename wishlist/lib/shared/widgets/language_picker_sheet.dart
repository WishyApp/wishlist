import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:gap/gap.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';

/// What the user did with the language sheet.
sealed class LanguagePick {
  const LanguagePick();
}

/// Follow the phone's language.
class PhoneLanguagePick extends LanguagePick {
  const PhoneLanguagePick();
}

/// Always show the app in [code].
class FixedLanguagePick extends LanguagePick {
  const FixedLanguagePick(this.code);

  final String code;
}

/// Lets the user pick the app's language, or follow the phone's. [selected]
/// is the current choice, null for the phone's. Returns null when the sheet
/// is closed without a choice.
Future<LanguagePick?> showLanguagePickerSheet(
  BuildContext context, {
  required String? selected,
}) async {
  LanguagePick? picked;
  await showAppBottomSheet(
    context,
    expandToFillHeight: false,
    body: LanguagePickerSheet(
      selected: selected,
      onPicked: (pick) => picked = pick,
    ),
  );
  return picked;
}

class LanguagePickerSheet extends StatelessWidget {
  const LanguagePickerSheet({
    super.key,
    required this.selected,
    required this.onPicked,
  });

  final String? selected;
  final ValueChanged<LanguagePick> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    void pick(LanguagePick pick) {
      onPicked(pick);
      Navigator.of(context).pop();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l10n.languagePickerTitle,
            style: AppTextStyles.medium.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        _LanguageRow(
          title: l10n.settingsLanguagePhone,
          code: null,
          isSelected: selected == null,
          onTap: () => pick(const PhoneLanguagePick()),
        ),
        for (final code in appLanguageCodes)
          _LanguageRow(
            title: appLanguageNames[code]!,
            code: code,
            isSelected: selected == code,
            onTap: () => pick(FixedLanguagePick(code)),
          ),
        const Gap(16),
      ],
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.title,
    required this.code,
    required this.isSelected,
    required this.onTap,
  });

  final String title;

  /// The language of [title], null when it is written in the app's own
  /// language ("Phone language").
  final String? code;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        isSelected ? Theme.of(context).primaryColor : AppColors.darkGrey;

    return ListTile(
      selected: isSelected,
      title: _LanguageName(
        title: title,
        code: code,
        style: AppTextStyles.medium.copyWith(
          color: color,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected ? Icon(Icons.check, color: color) : null,
      onTap: onTap,
    );
  }
}

/// A language written in itself: the text takes that language's font, and
/// screen readers switch to its voice instead of reading it with the app's.
class _LanguageName extends StatelessWidget {
  const _LanguageName({
    required this.title,
    required this.code,
    required this.style,
  });

  final String title;
  final String? code;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final code = this.code;
    if (code == null) {
      return Text(title, style: style);
    }
    final locale = Locale(code);
    return Semantics(
      attributedLabel: AttributedString(
        title,
        attributes: [
          LocaleStringAttribute(
            range: TextRange(start: 0, end: title.length),
            locale: locale,
          ),
        ],
      ),
      excludeSemantics: true,
      child: Text(title, locale: locale, style: style),
    );
  }
}
