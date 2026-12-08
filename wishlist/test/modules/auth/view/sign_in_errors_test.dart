import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/auth/view/auth_screen.dart';
import 'package:wishlist/shared/infra/auth_service.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/widgets/text_form_fields/input_password.dart';

import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

class _MockAuthService extends Mock implements AuthService {}

/// What the sign-in screen shows for each failure of `AuthService.signIn`:
/// the Auth code decides, not the status alone, for a pseudo as for an email.
void main() {
  late _MockAuthService authService;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    authService = _MockAuthService();
  });

  void stubSignInError(Object error) {
    when(
      () => authService.signIn(
        identifier: any(named: 'identifier'),
        password: any(named: 'password'),
      ),
    ).thenThrow(error);
  }

  void stubSignUpError(Object error) {
    when(
      () => authService.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenThrow(error);
  }

  Future<AppLocalizations> signIn(
    WidgetTester tester, {
    String identifier = 'alice',
    bool signUp = false,
  }) async {
    await tester.pumpRouterApp(
      '/auth',
      routes: [
        GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),
      ],
      overrides: [
        configOverride(),
        authServiceProvider.overrideWithValue(authService),
      ],
    );
    await tester.pumpAndSettle();
    final l10n = tester.element(find.byType(AuthScreen)).l10n;
    if (!signUp) {
      // First launch: the screen opens in sign-up mode.
      await tester.tap(find.text(l10n.haveAccount));
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(TextFormField).first, identifier);
    await tester.enterText(
      find.descendant(
        of: find.byType(InputPassword),
        matching: find.byType(TextFormField),
      ),
      'Abcdef1!',
    );
    await tester.tap(find.byType(PrimaryButton));
    // Let the post-frame snackbar show, without waiting for it to close.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return l10n;
  }

  for (final identifier in ['alice', 'alice@example.com']) {
    for (final code in ['invalid_credentials', 'validation_failed']) {
      testWidgets('$code shows wrong credentials ($identifier)',
          (tester) async {
        stubSignInError(
          AuthApiException('x', statusCode: '400', code: code),
        );

        final l10n = await signIn(tester, identifier: identifier);

        expect(find.text(l10n.invalidLoginCredentials), findsOneWidget);
      });
    }

    testWidgets('email_not_confirmed has its own message ($identifier)',
        (tester) async {
      stubSignInError(
        const AuthApiException(
          'Email not confirmed',
          statusCode: '400',
          code: 'email_not_confirmed',
        ),
      );

      final l10n = await signIn(tester, identifier: identifier);

      expect(find.text(l10n.emailNotConfirmed), findsOneWidget);
      expect(find.text(l10n.invalidLoginCredentials), findsNothing);
    });

    for (final error in [
      const AuthApiException('x', statusCode: '400', code: 'some_new_code'),
      const AuthApiException('x', statusCode: '400'),
      const AuthApiException(
        'x',
        statusCode: '422',
        code: 'email_provider_disabled',
      ),
      const AuthApiException('x', statusCode: '422'),
    ]) {
      testWidgets(
          'a ${error.statusCode} ${error.code} at sign-in shows the generic '
          'error ($identifier)', (tester) async {
        stubSignInError(error);

        final l10n = await signIn(tester, identifier: identifier);

        expect(find.text(l10n.genericError), findsOneWidget);
        expect(find.text(l10n.invalidLoginCredentials), findsNothing);
        expect(find.text(l10n.userAlreadyRegistered), findsNothing);
      });
    }
  }

  for (final error in [
    const AuthApiException('x', statusCode: '422', code: 'user_already_exists'),
    const AuthApiException('x', statusCode: '422', code: 'email_exists'),
    const AuthApiException('x', statusCode: '422'),
  ]) {
    testWidgets('a sign-up refused with ${error.code} shows already registered',
        (tester) async {
      stubSignUpError(error);

      final l10n = await signIn(tester, identifier: 'a@b.fr', signUp: true);

      expect(find.text(l10n.userAlreadyRegistered), findsOneWidget);
    });
  }

  testWidgets('a sign-up refused with validation_failed asks for a valid email',
      (tester) async {
    stubSignUpError(
      const AuthApiException(
        'Unable to validate email address: invalid format',
        statusCode: '400',
        code: 'validation_failed',
      ),
    );

    final l10n = await signIn(tester, identifier: 'a@b.fr', signUp: true);

    expect(find.text(l10n.validEmailError), findsOneWidget);
    expect(find.text(l10n.invalidLoginCredentials), findsNothing);
  });

  testWidgets('a sign-up refused with another 422 shows the generic error',
      (tester) async {
    stubSignUpError(
      const AuthApiException('x', statusCode: '422', code: 'signup_disabled'),
    );

    final l10n = await signIn(tester, identifier: 'a@b.fr', signUp: true);

    expect(find.text(l10n.genericError), findsOneWidget);
    expect(find.text(l10n.userAlreadyRegistered), findsNothing);
  });

  for (final error in [
    const AuthApiException('Not found', statusCode: '404', code: 'NOT_FOUND'),
    const AuthApiException('Invalid JWT', statusCode: '401'),
    const AuthApiException(
      'Too many',
      statusCode: '429',
      code: 'over_request_rate_limit',
    ),
    AuthRetryableFetchException(message: 'Sign-in failed', statusCode: '500'),
  ]) {
    testWidgets('a ${error.statusCode} shows the generic error',
        (tester) async {
      stubSignInError(error);

      final l10n = await signIn(tester);

      expect(find.text(l10n.genericError), findsOneWidget);
      expect(find.text(l10n.invalidLoginCredentials), findsNothing);
    });
  }

  testWidgets('a network failure shows the network error', (tester) async {
    stubSignInError(AuthRetryableFetchException(message: 'offline'));

    final l10n = await signIn(tester);

    expect(find.text(l10n.networkError), findsOneWidget);
  });

  testWidgets('an unexpected error shows the generic error and stops loading',
      (tester) async {
    stubSignInError(StateError('bug'));

    final l10n = await signIn(tester);

    expect(find.text(l10n.genericError), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
      isFalse,
    );
  });
}
