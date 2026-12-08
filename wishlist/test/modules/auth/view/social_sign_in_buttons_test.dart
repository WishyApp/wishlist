import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/app/config/config.dart';
import 'package:wishlist/modules/auth/view/auth_screen.dart';
import 'package:wishlist/shared/infra/auth_service.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';

import '../../../pump_app.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  const googleConfig = GoogleSignInConfig(webClientId: 'web');

  late _MockAuthService authService;
  final captured = <(Object, SentryLevel)>[];
  final unexpected = <Object>[];
  final defaultCapture = captureSocialSignInFailure;
  final defaultUnexpectedCapture = captureUnexpectedError;

  setUp(() {
    captured.clear();
    unexpected.clear();
    captureSocialSignInFailure =
        (error, stackTrace, level) async => captured.add((error, level));
    captureUnexpectedError =
        (error, stackTrace, {appException}) async => unexpected.add(error);
    SharedPreferences.setMockInitialValues({});
    authService = _MockAuthService();
    when(() => authService.signInWithGoogle()).thenAnswer((_) async => true);
    when(() => authService.signInWithApple()).thenAnswer((_) async => true);
  });

  tearDown(() {
    captureSocialSignInFailure = defaultCapture;
    captureUnexpectedError = defaultUnexpectedCapture;
  });

  Future<void> pump(
    WidgetTester tester, {
    GoogleSignInConfig? config,
  }) async {
    await tester.pumpRouterApp(
      '/auth',
      routes: [
        GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),
      ],
      overrides: [
        authServiceProvider.overrideWithValue(authService),
        googleSignInConfigProvider.overrideWithValue(config),
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapGoogleAfterError(WidgetTester tester, Object error) async {
    when(() => authService.signInWithGoogle()).thenThrow(error);
    await pump(tester, config: googleConfig);
    await tester.ensureVisible(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('shows no social button on Android without Google config',
      (tester) async {
    await pump(tester);

    expect(find.text('Continuer avec Google'), findsNothing);
    expect(find.text('Continuer avec Apple'), findsNothing);
    expect(find.text('ou'), findsNothing);
  });

  testWidgets('signs in with Google when configured', (tester) async {
    await pump(tester, config: googleConfig);

    expect(find.text('Continuer avec Apple'), findsNothing);
    await tester.ensureVisible(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();

    verify(() => authService.signInWithGoogle()).called(1);
  });

  testWidgets('shows Apple then Google on iOS', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pump(tester, config: googleConfig);

      expect(find.text('Continuer avec Apple'), findsOneWidget);
      expect(find.text('Continuer avec Google'), findsOneWidget);

      await tester.ensureVisible(find.text('Continuer avec Apple'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer avec Apple'));
      await tester.pumpAndSettle();

      verify(() => authService.signInWithApple()).called(1);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('shows an error when the sign-in fails', (tester) async {
    when(() => authService.signInWithGoogle())
        .thenThrow(Exception('misconfigured'));
    await pump(tester, config: googleConfig);

    await tester.ensureVisible(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Une erreur'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // The buttons are usable again for another attempt.
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pump();
    verify(() => authService.signInWithGoogle()).called(2);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('explains that Google needs Safari when it cannot open',
      (tester) async {
    when(() => authService.signInWithGoogle()).thenThrow(
      const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'Unable to open Safari.',
      ),
    );
    await pump(tester, config: googleConfig);

    await tester.ensureVisible(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('a besoin de Safari'), findsOneWidget);
    expect(find.textContaining('Une erreur'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('explains that Google needs an account on the phone',
      (tester) async {
    await tapGoogleAfterError(
      tester,
      const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'No credential available: No credentials available on '
            'this device.',
      ),
    );

    expect(find.textContaining('Connexion Google impossible'), findsOneWidget);
    // Longer than the default 4 s, to read the email alternative
    for (var i = 0; i < 19; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.textContaining('Connexion Google impossible'), findsOneWidget);
    expect(find.textContaining('Une erreur'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  group('Sentry report of a failed sign-in', () {
    testWidgets('a misconfiguration is sent as an error', (tester) async {
      final error = Exception('misconfigured');
      await tapGoogleAfterError(tester, error);

      expect(captured, [(error, SentryLevel.error)]);
      expect(unexpected, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('Safari unavailable is sent as a warning', (tester) async {
      const error = GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'Unable to open Safari.',
      );
      await tapGoogleAfterError(tester, error);

      expect(captured, [(error, SentryLevel.warning)]);
      expect(unexpected, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('no usable Google account is sent as a warning', (
      tester,
    ) async {
      const error = GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'No credential available: No credentials available on '
            'this device.',
      );
      await tapGoogleAfterError(tester, error);

      expect(captured, [(error, SentryLevel.warning)]);
      expect(unexpected, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('a closed sheet is not sent', (tester) async {
      await tapGoogleAfterError(
        tester,
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      );

      expect(captured, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });

  testWidgets('shows the same footer in both modes', (tester) async {
    await pump(tester);
    // First launch: the screen is in sign-up mode.
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(find.textContaining('Vous avez déjà un compte'), findsOneWidget);

    await tester.tap(find.textContaining('Vous avez déjà un compte'));
    await tester.pumpAndSettle();

    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(find.textContaining("Vous n'avez pas de compte"), findsOneWidget);
  });

  group('layout', () {
    final footerLink = find.textContaining('Vous avez déjà un compte');

    Future<void> setScreen(
      WidgetTester tester,
      Size size, {
      double keyboardHeight = 0,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    /// Scrolls the screen until the footer shows: it is then on screen and
    /// tappable.
    Future<void> scrollToFooter(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        footerLink,
        100,
        // The text fields have their own scrollables.
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(footerLink.hitTestable(), findsOneWidget);
    }

    testWidgets('anchors the footer on a phone in portrait', (tester) async {
      await setScreen(tester, const Size(375, 667));
      await pump(tester, config: googleConfig);

      expect(tester.takeException(), isNull);
      // Visible without scrolling
      await tester.pumpAndSettle();
      expect(footerLink.hitTestable(), findsOneWidget);
    });

    for (final (name, size, keyboard, textScale) in [
      ('small phone with the keyboard', const Size(320, 480), 200.0, 1.0),
      ('phone in landscape', const Size(844, 390), 0.0, 1.0),
      ('phone with a very large text', const Size(375, 667), 0.0, 2.0),
    ]) {
      testWidgets('keeps the footer reachable on a $name', (tester) async {
        await setScreen(
          tester,
          size,
          keyboardHeight: keyboard,
          textScale: textScale,
        );
        await pump(tester, config: googleConfig);

        expect(tester.takeException(), isNull);
        await scrollToFooter(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('disables the links while a social sign-in is running',
      (tester) async {
    final signIn = Completer<bool>();
    when(() => authService.signInWithGoogle()).thenAnswer((_) => signIn.future);
    await pump(tester, config: googleConfig);

    await tester.ensureVisible(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pump();

    for (final link in ['Mot de passe oublié ?', 'Vous avez déjà un compte']) {
      final button = tester.widget<TextButton>(
        find.ancestor(
          of: find.textContaining(link),
          matching: find.byType(TextButton),
        ),
      );
      expect(button.onPressed, isNull, reason: link);
    }

    signIn.complete(false);
    await tester.pumpAndSettle();
  });

  // The widget tests replace the capture: this runs the real one, through
  // Sentry, for the alert rule on the tag to keep receiving it.
  group('default captureSocialSignInFailure', () {
    final sent = <SentryEvent>[];

    setUp(() async {
      sent.clear();
      await Sentry.init((options) {
        options
          ..dsn = 'https://public@example.com/1'
          ..beforeSend = (event, hint) {
            sent.add(event);
            return null;
          };
      });
    });

    tearDown(Sentry.close);

    test('sends no usable Google account as a tagged warning', () async {
      const error = GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'No credential available: No credentials available on '
            'this device.',
      );

      await defaultCapture(error, StackTrace.current, SentryLevel.warning);

      expect(sent, hasLength(1));
      expect(sent.single.level, SentryLevel.warning);
      expect(sent.single.tags, containsPair('google_sign_in', 'no_credential'));
    });
  });

  group('configureSocialSignInScope', () {
    test('sets the level and tags no usable Google account', () async {
      final scope = Scope(SentryOptions());

      await configureSocialSignInScope(
        scope,
        error: const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'No credential available: No credentials available on '
              'this device.',
        ),
        level: SentryLevel.warning,
      );

      expect(scope.level, SentryLevel.warning);
      expect(scope.tags, {'google_sign_in': 'no_credential'});
    });

    test('adds no tag to another failure', () async {
      final scope = Scope(SentryOptions());

      await configureSocialSignInScope(
        scope,
        error: const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'Something else went wrong.',
        ),
        level: SentryLevel.error,
      );

      expect(scope.level, SentryLevel.error);
      expect(scope.tags, isEmpty);
    });
  });
}
