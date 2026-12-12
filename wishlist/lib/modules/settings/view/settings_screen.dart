import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/infra/app_info_provider.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/auth_service.dart';
import 'package:wishlist/shared/infra/crash_reports_consent.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/current_user_email_provider.dart';
import 'package:wishlist/shared/infra/current_user_has_password_provider.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository_provider.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/app_switch.dart';
import 'package:wishlist/shared/widgets/currency_picker_sheet.dart';
import 'package:wishlist/shared/widgets/dialogs/confirm_dialog.dart';
import 'package:wishlist/shared/widgets/language_picker_sheet.dart';
import 'package:wishlist/shared/widgets/page_layout.dart';
import 'package:wishlist/shared/widgets/settings_line.dart';
import 'package:wishlist/shared/widgets/settings_section.dart';

/// Opens a legal page of the site. Replaced in tests.
@visibleForTesting
Future<bool> Function(Uri url) launchLegalPage = launchUrl;

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// The terms of use in the app's language: the French page, which is
  /// binding, in French, its English translation otherwise.
  static Uri _termsOfUseUrl(Locale locale) =>
      _legalPageUrl(locale, french: 'conditions', english: 'terms');

  /// The privacy policy in the app's language, see [_termsOfUseUrl].
  static Uri _privacyPolicyUrl(Locale locale) =>
      _legalPageUrl(locale, french: 'confidentialite', english: 'privacy');

  static Uri _legalPageUrl(
    Locale locale, {
    required String french,
    required String english,
  }) =>
      Uri.https('wishy-app.fr', locale.languageCode == 'fr' ? french : english);

  void _onTermsOfUseTap(BuildContext context) {
    launchLegalPage(_termsOfUseUrl(Localizations.localeOf(context)));
  }

  void _onPrivacyPolicyTap(BuildContext context) {
    launchLegalPage(_privacyPolicyUrl(Localizations.localeOf(context)));
  }

  void _onSignOutTap(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    showConfirmDialog(
      context,
      title: l10n.settingsScreenDisconnectDialogTitle,
      explanation: l10n.settingsScreenDisconnectDialogExplanation,
      onConfirm: () async {
        await ref.read(authServiceProvider).signOut(context, ref);
      },
    );
  }

  void _onDeleteAccountTap(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    showConfirmDialog(
      context,
      title: l10n.settingsScreenDeleteAccountDialogTitle,
      explanation: l10n.settingsScreenDeleteAccountDialogExplanation,
      onConfirm: () async {
        try {
          // Returns without deleting when the user closes the Apple sheet:
          // the dialog is already closed, the screen stays as it is.
          await ref.read(authServiceProvider).deleteAccount();
        } catch (e) {
          if (context.mounted) {
            showAppSnackBar(
              context,
              l10n.genericError,
              type: SnackBarType.error,
            );
          }
        }
      },
    );
  }

  Future<void> _onCurrencyTap(BuildContext context, WidgetRef ref) async {
    // Everything ref gives is read before the first await: the screen may be
    // gone when the sheet closes. The write goes to the user who opened it.
    final current = ref.read(viewerCurrencyProvider);
    final userId = ref.read(currentUserIdProvider);
    final repository = ref.read(currencyRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    if (userId == null) {
      return;
    }
    final picked = await showCurrencyPickerSheet(context, selected: current);
    // What is saved, read once the sheet is closed (the profile may have
    // loaded meanwhile), not what is shown: while it loads (or failed to read)
    // the shown currency is the phone's, and picking it must still save.
    final saved = container.read(userCurrencyProvider(userId)).valueOrNull;
    if (picked == null || picked == saved) {
      return;
    }
    try {
      await repository.setUserCurrency(userId, picked);
      container.invalidate(userCurrencyProvider(userId));
    } on Object catch (e, st) {
      if (context.mounted) {
        showGenericError(context, error: e, stackTrace: st);
      }
    }
  }

  Future<void> _onLanguageTap(BuildContext context, WidgetRef ref) async {
    // Read before the await: the screen may be gone when the sheet closes
    final notifier = ref.read(appLanguageProvider.notifier);
    final picked = await showLanguagePickerSheet(
      context,
      selected: ref.read(appLanguageProvider),
    );
    switch (picked) {
      case null:
        return;
      case PhoneLanguagePick():
        await notifier.set(null);
      case FixedLanguagePick(:final code):
        await notifier.set(code);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currentUserEmail = ref.watch(currentUserEmailProvider);
    final appInfo = ref.watch(appInfoProvider);
    final hasPassword = ref.watch(currentUserHasPasswordProvider);
    final crashReportsEnabled = ref.watch(crashReportsEnabledProvider);
    // No value while it loads: the line keeps its place, no spinner.
    final currency = ref.watch(currentUserCurrencyProvider).valueOrNull;
    final languageCode = Localizations.localeOf(context).languageCode;
    final pickedLanguage = ref.watch(appLanguageProvider);

    void setCrashReports({required bool enabled}) {
      ref.read(crashReportsEnabledProvider.notifier).set(enabled: enabled);
    }

    return PageLayout.scrolling(
      title: l10n.settingsScreenTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Gap(8),
          SettingsSection(
            title: l10n.settingsGeneral,
            children: [
              // Null in the frame after a sign-out, before the
              // redirect
              if (currentUserEmail != null)
                SettingsLine(
                  title: l10n.settingsSignedInAs,
                  value: currentUserEmail,
                ),
              SettingsLine(
                title: l10n.settingsCurrency,
                value: currency == null
                    ? null
                    : '${currencyName(currency, languageCode)} ($currency)',
                onTap: () => _onCurrencyTap(context, ref),
              ),
              SettingsLine(
                title: l10n.settingsLanguage,
                value: pickedLanguage == null
                    ? l10n.settingsLanguagePhone
                    : appLanguageNames[pickedLanguage],
                onTap: () => _onLanguageTap(context, ref),
              ),
              if (hasPassword)
                SettingsLine(
                  title: l10n.settingsScreenPasswordModify,
                  onTap: () {
                    ChangePasswordRoute().push(context);
                  },
                ),
              SettingsLine(
                title: l10n.settingsScreenDeleteAccount,
                onTap: () {
                  _onDeleteAccountTap(context, ref);
                },
              ),
            ],
          ),
          const Gap(16),
          SettingsSection(
            title: l10n.settingsPrivacy,
            children: [
              SettingsLine(
                title: l10n.settingsCrashReports,
                description: l10n.settingsCrashReportsDescription,
                onTap: () => setCrashReports(enabled: !crashReportsEnabled),
                trailing: AppSwitch(
                  value: crashReportsEnabled,
                  activeIcon: Icons.check_rounded,
                  inactiveIcon: Icons.close_rounded,
                  onChanged: (value) => setCrashReports(enabled: value),
                ),
              ),
            ],
          ),
          const Gap(16),
          SettingsSection(
            title: l10n.settingsAbout,
            children: [
              SettingsLine(
                title: l10n.settingsTermsOfUse,
                onTap: () => _onTermsOfUseTap(context),
              ),
              SettingsLine(
                title: l10n.settingsPrivacyPolicy,
                onTap: () => _onPrivacyPolicyTap(context),
              ),
            ],
          ),
          const Gap(24),
          PrimaryButton(
            text: l10n.settingsScreenDisconnect,
            onPressed: () => _onSignOutTap(context, ref),
            style: BaseButtonStyle.medium,
          ),
          const Gap(24),
          _AppVersionInfo(appInfo: appInfo),
        ],
      ),
    );
  }
}

class _AppVersionInfo extends StatelessWidget {
  const _AppVersionInfo({required this.appInfo});

  final AsyncValue<PackageInfo> appInfo;

  @override
  Widget build(BuildContext context) {
    return appInfo.when(
      data: (info) => Center(
        child: Text(
          '${info.appName} v${info.version} (${info.buildNumber})',
          style: AppTextStyles.smaller.copyWith(
            color: Colors.grey,
          ),
        ),
      ),
      loading: SizedBox.shrink,
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
