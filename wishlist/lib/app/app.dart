import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/app/dev/store_screenshot_mode.dart';
import 'package:wishlist/app/navigation/router.dart';
import 'package:wishlist/app/version_gate/app_version_gate.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/share_intent_handler.dart';
import 'package:wishlist/shared/theme/theme.dart';

/// The Widget that configures your application.
class MyApp extends ConsumerWidget {
  const MyApp({super.key, this.routerOverride});

  /// Replaces the app's global router, so tests can mount [MyApp] without
  /// Supabase.
  @visibleForTesting
  final GoRouter? routerOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appRouter = routerOverride ?? router;
    return MaterialApp.router(
      // ignore: avoid_redundant_argument_values
      debugShowCheckedModeBanner: !StoreScreenshotMode.enabled,
      restorationScopeId: 'app',
      onGenerateTitle: (context) => 'Wishy',
      // Several dependencies are still built on package:flutter/material
      // (animated_reorderable_list, implicitly_animated_list, like_button,
      // pattern_box, cached_network_image, sentry_flutter, supabase_flutter):
      // the bridge gives them the legacy Theme and Localizations they look up.
      // TODO: remove once all of them support material_ui.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(
        child: ShareIntentHandler(
          child: AppVersionGate(
            navigatorKey: appRouter.routerDelegate.navigatorKey,
            child: child ??
                const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
          ),
        ),
      ),
      // Material, Cupertino and Widgets delegates, from material_ui.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      // Null follows the phone, else the language picked in the settings
      locale: ref.watch(appLocaleProvider),
      supportedLocales: appSupportedLocales,
      routerConfig: appRouter,
      theme: theme,
    );
  }
}
