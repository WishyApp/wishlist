import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/app/app.dart';
import 'package:wishlist/app/config/config.dart';
import 'package:wishlist/app/config/config_provider.dart';
import 'package:wishlist/app/config/environment.dart';
import 'package:wishlist/app/config/environment_provider.dart';
import 'package:wishlist/app/config/environment_service.dart';
import 'package:wishlist/app/dev/store_screenshot_mode.dart';
import 'package:wishlist/app/navigation/router.dart';
import 'package:wishlist/firebase_options.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/crash_reports_consent.dart';
import 'package:wishlist/shared/infra/deep_link_navigator.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/sentry_user_sync.dart';
import 'package:wishlist/shared/infra/supabase_postgrest_options.dart';
import 'package:wishlist/shared/push/push_messaging.dart';
import 'package:wishlist/shared/push/push_token_service.dart';
import 'package:wishlist/shared/utils/sentry_scrub.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Bord à bord sur Android 10+ comme Android 15+ l'impose : sans ça, la
  // barre système ne compte pas dans le viewPadding et la nav bar flottante
  // se colle à elle (Android 14 et moins). Sans effet avant Android 10.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(systemNavigationBarColor: Colors.transparent),
  );
  final environment = Environment.values.byName(EnvironmentService.appEnv);

  final config = await Config.load(environment: environment);

  final crashReportsConsent = await CrashReportsConsent.load();
  final appLanguage = await AppLanguageStore.load();

  final sentryDsn = config.sentryDsn;
  // Local debug runs never report, even with the dev DSN. A user who turned
  // crash reports off in the settings does not start Sentry at all.
  final isSentryEnabled =
      sentryDsn != null && kReleaseMode && crashReportsConsent.isEnabled;

  // Read by the push service before the container exists (it is built with
  // the service), always after it is assigned.
  late final ProviderContainer container;

  Future<void> startApp() async {
    // Push is a bonus: a Firebase failure (out-of-sync config file, native
    // error) must not keep the user on the launch screen.
    var isFirebaseReady = false;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseReady = true;
    } catch (error, stackTrace) {
      debugPrint('Could not initialize Firebase: $error');
      if (isSentryEnabled) {
        unawaited(Sentry.captureException(error, stackTrace: stackTrace));
      }
    }

    await Supabase.initialize(
      url: config.supabaseConfig.url,
      publishableKey: config.supabaseConfig.anonKey,
      postgrestOptions: supabasePostgrestOptions,
    );

    // Lives as long as the app, so it is never disposed. Registers the token
    // only once the notification permission is granted. Shared with the
    // providers so that sign-out unregisters this very instance. Without
    // Firebase there is no instance: the provider's default then fails on
    // sign-out, which AuthService swallows.
    PushTokenService? pushTokenService;
    if (isFirebaseReady) {
      pushTokenService = createPushTokenService(
        Supabase.instance.client,
        pickedLanguage: () => container.read(appLanguageProvider),
      );
      unawaited(pushTokenService.start());

      // Same navigation entry point as the deep links above.
      unawaited(
        PushMessaging.start(
          navigate: router.go,
          pickedLanguage: appLanguage,
        ),
      );
    }

    if (isSentryEnabled) {
      // Lives as long as the app, so it is never disposed.
      SentryUserSync(
        authStateChanges: Supabase.instance.client.auth.onAuthStateChange,
      ).start();
    }

    await StoreScreenshotMode.setUp();

    // Lives as long as the app, so it is never disposed.
    final appLinks = AppLinks();
    unawaited(
      DeepLinkNavigator(
        getInitialLink: appLinks.getInitialLink,
        links: appLinks.uriLinkStream,
        navigate: router.go,
      ).start(),
    );

    container = ProviderContainer(
      retry: noRetry,
      overrides: [
        configProvider.overrideWithValue(config),
        environmentProvider.overrideWithValue(environment),
        crashReportsConsentProvider.overrideWithValue(crashReportsConsent),
        initialAppLanguageProvider.overrideWithValue(appLanguage),
        if (pushTokenService != null)
          pushTokenServiceProvider.overrideWithValue(pushTokenService),
      ],
    );
    // A language picked in the settings changes the language of the push
    // texts: tell the server (no-op when the locale is the same).
    if (pushTokenService != null) {
      final service = pushTokenService;
      container.listen(
        appLanguageProvider,
        (_, __) => unawaited(service.registerIfAllowed()),
      );
    }
    runApp(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
  }

  if (isSentryEnabled) {
    await SentryFlutter.init(
      (options) {
        options
          ..dsn = sentryDsn
          ..environment = environment.name
          ..sendDefaultPii = false
          ..attachScreenshot = false
          // Turned off while the app runs: nothing more leaves the device
          ..beforeSend = crashReportsConsent.eventFilter(scrubSentryEvent)
          ..beforeSendTransaction = crashReportsConsent.transactionFilter;
      },
      appRunner: startApp,
    );
  } else {
    await startApp();
  }
}

// ignore: unreachable_from_main
final supabase = Supabase.instance.client;
