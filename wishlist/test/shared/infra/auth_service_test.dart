import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/app/config/config.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/auth_service.dart';
import 'package:wishlist/shared/infra/social_sign_in_client.dart';
import 'package:wishlist/shared/infra/utils/auth_user_message_key.dart';
import 'package:wishlist/shared/infra/utils/network_error.dart';

import '../../fixtures/mock_supabase.dart';

class MockSocialSignInClient extends Mock implements SocialSignInClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(UserAttributes());
    registerFallbackValue(OAuthProvider.google);
    registerFallbackValue(const GoogleSignInConfig(webClientId: 'web'));
  });

  late MockGoTrueClient auth;
  late MockFunctionsClient functions;
  late MockSocialSignInClient socialSignIn;
  late MockUser user;
  late AuthService service;

  setUp(() {
    auth = MockGoTrueClient();
    user = MockUser();
    when(() => user.email).thenReturn('me@example.com');
    when(() => auth.currentUser).thenReturn(user);
    socialSignIn = MockSocialSignInClient();
    functions = MockFunctionsClient();
    service = AuthService(
      auth: auth,
      functions: functions,
      socialSignIn: socialSignIn,
      googleSignInConfig: const GoogleSignInConfig(webClientId: 'web'),
    );
  });

  void stubSignIn(Object error) {
    when(
      () => auth.signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenThrow(error);
  }

  const invalidCredentials = AuthApiException(
    'Invalid login credentials',
    statusCode: '400',
    code: 'invalid_credentials',
  );

  final networkError = AuthRetryableFetchException(
    message: 'ClientException with SocketException: Failed host lookup',
  );
  final rateLimited = AuthApiException(
    'Too many requests',
    statusCode: '429',
    code: ErrorCode.overRequestRateLimit.code,
  );

  group('AuthService.confirmPasswordIsCorrect', () {
    test('returns true when the sign-in succeeds', () async {
      when(
        () => auth.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => AuthResponse());

      expect(await service.confirmPasswordIsCorrect('pwd'), isTrue);
    });

    test('returns false for invalid credentials', () async {
      stubSignIn(invalidCredentials);

      expect(await service.confirmPasswordIsCorrect('bad'), isFalse);
    });

    test('returns false for invalid credentials without error code', () async {
      stubSignIn(
        const AuthApiException(
          'Invalid login credentials',
          statusCode: '400',
        ),
      );

      expect(await service.confirmPasswordIsCorrect('bad'), isFalse);
    });

    test('propagates a network error', () async {
      stubSignIn(networkError);

      await expectLater(
        service.confirmPasswordIsCorrect('pwd'),
        throwsA(same(networkError)),
      );
    });

    test('propagates a rate limit error', () async {
      stubSignIn(rateLimited);

      await expectLater(
        service.confirmPasswordIsCorrect('pwd'),
        throwsA(same(rateLimited)),
      );
    });

    test('propagates a server error', () async {
      stubSignIn(
        const AuthApiException(
          'Internal error',
          statusCode: '500',
          code: 'unexpected_failure',
        ),
      );

      await expectLater(
        service.confirmPasswordIsCorrect('pwd'),
        throwsA(isA<AuthException>()),
      );
    });
  });

  group('AuthService.changePassword', () {
    test('reports an incorrect old password with its user message', () async {
      stubSignIn(invalidCredentials);

      await expectLater(
        service.changePassword(oldPassword: 'bad', newPassword: 'new'),
        throwsA(
          isA<AppException>().having(
            (e) => e.userMessageKey,
            'userMessageKey',
            AppUserMessageKey.oldPasswordIncorrect,
          ),
        ),
      );
    });

    for (final entry in {
      'a network error': networkError,
      'a rate limit error': rateLimited,
    }.entries) {
      test('turns ${entry.key} into a generic AppException', () async {
        stubSignIn(entry.value);

        await expectLater(
          service.changePassword(oldPassword: 'pwd', newPassword: 'new'),
          throwsA(
            isA<AppException>()
                .having((e) => e.userMessageKey, 'userMessageKey', isNull)
                .having((e) => e.cause, 'cause', same(entry.value)),
          ),
        );
        verifyNever(() => auth.updateUser(any()));
      });
    }
  });

  group('AuthService network errors keep their cause', () {
    void stubUpdateUser(Object error) {
      when(() => auth.updateUser(any())).thenThrow(error);
    }

    test('changePassword, on the updateUser step', () async {
      when(
        () => auth.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => AuthResponse());
      stubUpdateUser(networkError);

      await expectLater(
        service.changePassword(oldPassword: 'pwd', newPassword: 'new'),
        throwsA(
          isA<AppException>().having((e) => e.cause, 'cause', networkError),
        ),
      );
    });

    test('resetPassword', () async {
      stubUpdateUser(networkError);

      await expectLater(
        service.resetPassword(newPassword: 'new'),
        throwsA(
          isA<AppException>().having((e) => e.cause, 'cause', networkError),
        ),
      );
    });

    test('sendPasswordResetEmail', () async {
      when(
        () => auth.resetPasswordForEmail(
          any(),
          redirectTo: any(named: 'redirectTo'),
        ),
      ).thenThrow(networkError);

      await expectLater(
        service.sendPasswordResetEmail(email: 'me@example.com'),
        throwsA(
          isA<AppException>().having((e) => e.cause, 'cause', networkError),
        ),
      );
    });
  });

  group('social sign-in', () {
    const googleConfig = GoogleSignInConfig(webClientId: 'web');
    const token = SocialIdToken(idToken: 'id-token', rawNonce: 'raw-nonce');

    void stubSignInWithIdToken() {
      when(
        () => auth.signInWithIdToken(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          nonce: any(named: 'nonce'),
        ),
      ).thenAnswer((_) async => AuthResponse());
    }

    test('Google: signs in to Supabase with the ID token and raw nonce',
        () async {
      when(() => socialSignIn.googleIdToken(googleConfig))
          .thenAnswer((_) async => token);
      stubSignInWithIdToken();

      expect(await service.signInWithGoogle(), isTrue);

      verify(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: 'id-token',
          nonce: 'raw-nonce',
        ),
      ).called(1);
    });

    test('Google: does nothing when the user dismisses the sheet', () async {
      when(() => socialSignIn.googleIdToken(any()))
          .thenAnswer((_) async => null);

      expect(await service.signInWithGoogle(), isFalse);

      verifyNever(
        () => auth.signInWithIdToken(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          nonce: any(named: 'nonce'),
        ),
      );
    });

    test('Apple: signs in to Supabase with the ID token and raw nonce',
        () async {
      when(() => socialSignIn.appleIdToken()).thenAnswer((_) async => token);
      stubSignInWithIdToken();

      expect(await service.signInWithApple(), isTrue);

      verify(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.apple,
          idToken: 'id-token',
          nonce: 'raw-nonce',
        ),
      ).called(1);
    });

    test('Apple: does nothing when the user dismisses the sheet', () async {
      when(() => socialSignIn.appleIdToken()).thenAnswer((_) async => null);

      expect(await service.signInWithApple(), isFalse);

      verifyNever(
        () => auth.signInWithIdToken(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          nonce: any(named: 'nonce'),
        ),
      );
    });

    test('propagates a Supabase rejection of the token', () async {
      when(() => socialSignIn.appleIdToken()).thenAnswer((_) async => token);
      when(
        () => auth.signInWithIdToken(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          nonce: any(named: 'nonce'),
        ),
      ).thenThrow(const AuthApiException('Bad ID token', statusCode: '400'));

      await expectLater(
        service.signInWithApple(),
        throwsA(isA<AuthApiException>()),
      );
    });
  });

  group('AuthService.signIn', () {
    void stubInvokeData(Object? data) {
      when(
        () => functions.invoke(any(), body: any(named: 'body')),
      ).thenAnswer((_) async => FunctionResponse(status: 200, data: data));
    }

    void stubInvokeError(Object error) {
      when(
        () => functions.invoke(any(), body: any(named: 'body')),
      ).thenThrow(error);
    }

    setUp(() {
      when(
        () => auth.setSession(any(), accessToken: any(named: 'accessToken')),
      ).thenAnswer((_) async => AuthResponse());
    });

    test('signs in an email identifier directly, without the function',
        () async {
      when(
        () => auth.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => AuthResponse());

      await service.signIn(identifier: 'me@example.com', password: 'pwd');

      verify(
        () => auth.signInWithPassword(email: 'me@example.com', password: 'pwd'),
      ).called(1);
      verifyNever(() => functions.invoke(any(), body: any(named: 'body')));
    });

    test('signs in a pseudo through the function and sets the session',
        () async {
      stubInvokeData({'access_token': 'access', 'refresh_token': 'refresh'});

      await service.signIn(identifier: 'alice', password: 'pwd');

      verify(
        () => functions.invoke(
          'sign-in-with-pseudo',
          body: {'pseudo': 'alice', 'password': 'pwd'},
        ),
      ).called(1);
      verify(() => auth.setSession('refresh', accessToken: 'access')).called(1);
      verifyNever(
        () => auth.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    test('passes the pseudo as given by the caller', () async {
      stubInvokeData({'access_token': 'access', 'refresh_token': 'refresh'});

      await service.signIn(identifier: ' alice ', password: 'pwd');

      verify(
        () => functions.invoke(
          'sign-in-with-pseudo',
          body: {'pseudo': ' alice ', 'password': 'pwd'},
        ),
      ).called(1);
    });

    test('maps a 400 invalid_credentials to an invalid-credentials error',
        () async {
      stubInvokeError(
        const FunctionException(
          status: 400,
          details: {
            'code': 'invalid_credentials',
            'message': 'Invalid login credentials',
          },
        ),
      );

      await expectLater(
        service.signIn(identifier: 'alice', password: 'bad'),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', '400')
              .having((e) => e.code, 'code', 'invalid_credentials')
              .having((e) => e.message, 'message', 'Invalid login credentials')
              .having(isInvalidCredentialsException, 'invalid', isTrue),
        ),
      );
      verifyNever(
        () => auth.setSession(any(), accessToken: any(named: 'accessToken')),
      );
    });

    for (final status in [401, 404, 429]) {
      test('keeps the status and code of a $status', () async {
        stubInvokeError(
          FunctionException(
            status: status,
            details: const {'code': 'some_code', 'message': 'Some message'},
          ),
        );

        await expectLater(
          service.signIn(identifier: 'alice', password: 'pwd'),
          throwsA(
            isA<AuthApiException>()
                .having((e) => e.statusCode, 'statusCode', '$status')
                .having((e) => e.code, 'code', 'some_code')
                .having(isNetworkError, 'network error', isFalse)
                .having(isInvalidCredentialsException, 'invalid', isFalse),
          ),
        );
      });
    }

    for (final status in [500, 502, 546]) {
      test('turns a $status into a retryable error with its status', () async {
        stubInvokeError(
          FunctionException(
            status: status,
            details: const {
              'code': 'unexpected_failure',
              'message': 'Sign-in failed',
            },
          ),
        );

        await expectLater(
          service.signIn(identifier: 'alice', password: 'pwd'),
          throwsA(
            isA<AuthRetryableFetchException>()
                .having((e) => e.statusCode, 'statusCode', '$status')
                .having(isNetworkError, 'network error', isFalse),
          ),
        );
      });
    }

    test('keeps the status of an error without details', () async {
      stubInvokeError(const FunctionException(status: 404));

      await expectLater(
        service.signIn(identifier: 'alice', password: 'pwd'),
        throwsA(
          isA<AuthApiException>()
              .having((e) => e.statusCode, 'statusCode', '404')
              .having((e) => e.code, 'code', isNull),
        ),
      );
    });

    test('lets an unexpected error through', () async {
      stubInvokeError(StateError('bug'));

      await expectLater(
        service.signIn(identifier: 'alice', password: 'pwd'),
        throwsA(isA<StateError>()),
      );
    });

    test('tolerates 400 error details that are not a map', () async {
      stubInvokeError(
        const FunctionException(status: 400, details: 'Bad request'),
      );

      await expectLater(
        service.signIn(identifier: 'alice', password: 'pwd'),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', '400')
              .having((e) => e.code, 'code', isNull),
        ),
      );
    });

    test('turns a network error into a retryable error without status',
        () async {
      stubInvokeError(const SocketException('Failed host lookup'));

      await expectLater(
        service.signIn(identifier: 'alice', password: 'pwd'),
        throwsA(
          isA<AuthRetryableFetchException>()
              .having((e) => e.statusCode, 'statusCode', isNull)
              .having(isNetworkError, 'network error', isTrue),
        ),
      );
    });

    test('fails when the response has no tokens', () async {
      stubInvokeData({'access_token': 'access'});

      await expectLater(
        service.signIn(identifier: 'alice', password: 'pwd'),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', isNull),
        ),
      );
      verifyNever(
        () => auth.setSession(any(), accessToken: any(named: 'accessToken')),
      );
    });
  });

  group('AuthService.deleteAccount', () {
    void stubProviders(List<String> providers) {
      when(() => user.appMetadata).thenReturn({'providers': providers});
    }

    void stubInvoke() {
      when(
        () => functions.invoke(any(), body: any(named: 'body')),
      ).thenAnswer((_) async => const FunctionResponse(status: 200));
    }

    setUp(() {
      when(() => auth.signOut()).thenAnswer((_) async {});
      when(() => socialSignIn.signOutOfGoogle(any())).thenAnswer((_) async {});
    });

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('deletes an email account without the Apple sheet', () async {
      stubProviders(['email']);
      stubInvoke();

      await service.deleteAccount();

      verify(
        () => functions.invoke('delete-user-account', body: <String, Object>{}),
      ).called(1);
      verifyNever(() => socialSignIn.appleAuthorizationCode());
      verify(() => auth.signOut()).called(1);
    });

    test('sends a fresh Apple code for an Apple account on iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      stubProviders(['apple']);
      stubInvoke();
      when(() => socialSignIn.appleAuthorizationCode())
          .thenAnswer((_) async => 'apple-code');

      await service.deleteAccount();

      verify(
        () => functions.invoke(
          'delete-user-account',
          body: {'appleAuthorizationCode': 'apple-code'},
        ),
      ).called(1);
    });

    test('deletes nothing when the Apple sheet is dismissed', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      stubProviders(['apple']);
      when(() => socialSignIn.appleAuthorizationCode())
          .thenAnswer((_) async => null);

      await service.deleteAccount();

      verifyNever(() => functions.invoke(any(), body: any(named: 'body')));
      verifyNever(() => auth.signOut());
    });

    test('deletes without revoking when the Apple sheet fails', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      stubProviders(['apple']);
      stubInvoke();
      when(() => socialSignIn.appleAuthorizationCode()).thenThrow(
        const SignInWithAppleAuthorizationException(
          code: AuthorizationErrorCode.failed,
          message: 'No iCloud account',
        ),
      );

      await service.deleteAccount();

      verify(
        () => functions.invoke('delete-user-account', body: <String, Object>{}),
      ).called(1);
    });

    test('skips the Apple sheet outside iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      stubProviders(['apple', 'email']);
      stubInvoke();

      await service.deleteAccount();

      verifyNever(() => socialSignIn.appleAuthorizationCode());
      verify(
        () => functions.invoke('delete-user-account', body: <String, Object>{}),
      ).called(1);
    });

    test('fails without deleting on an unexpected sheet error', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      stubProviders(['apple']);
      when(() => socialSignIn.appleAuthorizationCode())
          .thenThrow(StateError('bug'));

      await expectLater(service.deleteAccount(), throwsA(isA<AppException>()));
      verifyNever(() => functions.invoke(any(), body: any(named: 'body')));
    });

    test('signs out of Google after deleting a Google account', () async {
      stubProviders(['google']);
      stubInvoke();

      await service.deleteAccount();

      verify(
        () => socialSignIn.signOutOfGoogle(
          const GoogleSignInConfig(webClientId: 'web'),
        ),
      ).called(1);
    });

    test('wraps a failure of the function', () async {
      stubProviders(['email']);
      when(
        () => functions.invoke(any(), body: any(named: 'body')),
      ).thenThrow(const FunctionException(status: 500));

      await expectLater(service.deleteAccount(), throwsA(isA<AppException>()));
      verifyNever(() => auth.signOut());
    });
  });

  group('AuthService.signOut', () {
    const config = GoogleSignInConfig(webClientId: 'web');

    setUp(() {
      when(() => auth.signOut()).thenAnswer((_) async {});
      when(() => socialSignIn.signOutOfGoogle(config)).thenAnswer((_) async {});
    });

    test('signs out of Google too for a Google account', () async {
      when(() => user.appMetadata).thenReturn({
        'providers': ['google'],
      });

      await service.signOut(_FakeContext(), _FakeRef());

      verify(() => auth.signOut()).called(1);
      verify(() => socialSignIn.signOutOfGoogle(config)).called(1);
    });

    test('leaves Google alone for an email account', () async {
      when(() => user.appMetadata).thenReturn({
        'providers': ['email'],
      });

      await service.signOut(_FakeContext(), _FakeRef());

      verifyNever(() => socialSignIn.signOutOfGoogle(any()));
    });

    test('still signs out when Google fails', () async {
      when(() => user.appMetadata).thenReturn({
        'providers': ['google'],
      });
      when(() => socialSignIn.signOutOfGoogle(config))
          .thenThrow(Exception('Play services missing'));

      await service.signOut(_FakeContext(), _FakeRef());

      verify(() => auth.signOut()).called(1);
    });

    test('unregisters the push token before signing out', () async {
      when(() => user.appMetadata).thenReturn({
        'providers': ['email'],
      });
      final order = <String>[];
      when(() => auth.signOut()).thenAnswer((_) async {
        order.add('signOut');
      });
      final withPush = AuthService(
        auth: auth,
        socialSignIn: socialSignIn,
        googleSignInConfig: config,
        unregisterPushToken: () async => order.add('unregister'),
      );

      await withPush.signOut(_FakeContext(), _FakeRef());

      expect(order, ['unregister', 'signOut']);
    });

    test('still signs out when the push unregister fails', () async {
      when(() => user.appMetadata).thenReturn({
        'providers': ['email'],
      });
      final withPush = AuthService(
        auth: auth,
        socialSignIn: socialSignIn,
        googleSignInConfig: config,
        unregisterPushToken: () async => throw Exception('boom'),
      );

      await withPush.signOut(_FakeContext(), _FakeRef());

      verify(() => auth.signOut()).called(1);
    });
  });
}

class _FakeContext extends Fake implements BuildContext {}

class _FakeRef extends Fake implements WidgetRef {}
