import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
/// only a 400 means wrong credentials.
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

  Future<AppLocalizations> signIn(WidgetTester tester) async {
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
    await tester.tap(find.text(l10n.haveAccount));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'alice');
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

  testWidgets('a 400 shows wrong credentials', (tester) async {
    stubSignInError(
      const AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      ),
    );

    final l10n = await signIn(tester);

    expect(find.text(l10n.invalidLoginCredentials), findsOneWidget);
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
