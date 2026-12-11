import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
      builder: (context, child) => ShareIntentHandler(
        child: AppVersionGate(
          navigatorKey: appRouter.routerDelegate.navigatorKey,
          child: child ??
              const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
        ),
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Null follows the phone, else the language picked in the settings
      locale: ref.watch(appLocaleProvider),
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
        Locale('hy'),
      ],
      routerConfig: appRouter,
      theme: theme,
    );
  }
}
