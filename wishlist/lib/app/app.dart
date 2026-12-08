import 'package:material_ui/material_ui.dart';
import 'package:wishlist/app/dev/store_screenshot_mode.dart';
import 'package:wishlist/app/navigation/router.dart';
import 'package:wishlist/app/version_gate/app_version_gate.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/share_intent_handler.dart';
import 'package:wishlist/shared/theme/theme.dart';

/// The Widget that configures your application.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // ignore: avoid_redundant_argument_values
      debugShowCheckedModeBanner: !StoreScreenshotMode.enabled,
      restorationScopeId: 'app',
      onGenerateTitle: (context) => 'Wishy',
      // animated_reorderable_list is still built on package:flutter/material:
      // the bridge gives it the legacy Theme and Localizations it looks up.
      // TODO: remove once the package supports material_ui.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(
        child: ShareIntentHandler(
          child: AppVersionGate(
            navigatorKey: router.routerDelegate.navigatorKey,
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
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
        Locale('hy'),
      ],
      routerConfig: router,
      theme: theme,
    );
  }
}
