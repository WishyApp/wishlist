import 'dart:async';

import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/app/config/config.dart';
import 'package:wishlist/app/config/config_provider.dart';
import 'package:wishlist/app/config/deeplink_config.dart';
import 'package:wishlist/main.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/non_null_extensions/go_true_client_non_null_getter_user_extension.dart';
import 'package:wishlist/shared/infra/social_sign_in_client.dart';
import 'package:wishlist/shared/infra/user_auth_providers_extension.dart';
import 'package:wishlist/shared/infra/utils/auth_user_message_key.dart';
import 'package:wishlist/shared/infra/utils/network_error.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/push/push_token_service.dart';

class AuthService {
  AuthService({
    GoTrueClient? auth,
    FunctionsClient? functions,
    SocialSignInClient? socialSignIn,
    GoogleSignInConfig? googleSignInConfig,
    Future<void> Function()? unregisterPushToken,
  })  : _unregisterPushToken = unregisterPushToken,
        _authOverride = auth,
        _functionsOverride = functions,
        _socialSignIn = socialSignIn ?? SocialSignInClient(),
        _googleSignInConfig = googleSignInConfig;

  /// Stops this phone's push notifications for the account about to leave.
  final Future<void> Function()? _unregisterPushToken;

  final GoTrueClient? _authOverride;
  final FunctionsClient? _functionsOverride;
  final SocialSignInClient _socialSignIn;

  /// Null when Google sign-in is not configured.
  final GoogleSignInConfig? _googleSignInConfig;

  GoTrueClient get _auth => _authOverride ?? supabase.auth;

  FunctionsClient get _functions => _functionsOverride ?? supabase.functions;

  Future<void> signOut(BuildContext context, WidgetRef ref) async {
    // Read before the sign-out, which clears the current user.
    final hasGoogleSignIn = _auth.currentUser?.hasGoogleSignIn ?? false;
    // While the session is still valid: the server call needs it. Account B
    // signing in on this phone must not leave A's notifications flowing here.
    await _unregisterPush();
    await _auth.signOut();
    if (hasGoogleSignIn) {
      await _signOutOfGoogle();
    }
  }

  Future<void> _unregisterPush() async {
    try {
      await _unregisterPushToken?.call();
    } catch (e) {
      // Signing out matters more than cleaning the token.
      debugPrint('Could not unregister the push token: $e');
    }
  }

  Future<void> _signOutOfGoogle() async {
    final config = _googleSignInConfig;
    if (config == null) {
      return;
    }
    try {
      await _socialSignIn.signOutOfGoogle(config);
    } catch (e) {
      // The Supabase session is gone, which is what signing out means: a
      // Google account still remembered only skips the picker next time.
      debugPrint('Could not sign out of Google: $e');
    }
  }

  /// Returns false when the user dismissed the Google sheet.
  ///
  /// A first sign-in creates the account: the router then asks for the
  /// pseudo, as after an email sign-up. Only called when Google sign-in is
  /// configured: the button is hidden otherwise.
  Future<bool> signInWithGoogle() async {
    final config = _googleSignInConfig;
    if (config == null) {
      throw StateError('Google sign-in is not configured');
    }
    final token = await _socialSignIn.googleIdToken(config);
    if (token == null) {
      return false;
    }

    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: token.idToken,
      nonce: token.rawNonce,
    );
    return true;
  }

  /// Returns false when the user dismissed the Apple sheet.
  Future<bool> signInWithApple() async {
    final token = await _socialSignIn.appleIdToken();
    if (token == null) {
      return false;
    }

    await _auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: token.idToken,
      nonce: token.rawNonce,
    );
    return true;
  }

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    if (EmailValidator.validate(identifier)) {
      await _auth.signInWithPassword(email: identifier, password: password);
      return;
    }
    await _signInWithPseudo(identifier, password);
  }

  /// The email is resolved server-side by an Edge Function, which only returns
  /// the session tokens: the email of a pseudo never reaches the client.
  ///
  /// Every expected failure is an [AuthException], as for
  /// `signInWithPassword`, so the sign-in screen handles both identifiers the
  /// same way. An unexpected error (a bug) is rethrown as is.
  Future<void> _signInWithPseudo(String pseudo, String password) async {
    final FunctionResponse response;
    try {
      response = await _functions.invoke(
        'sign-in-with-pseudo',
        body: {'pseudo': pseudo, 'password': password},
      );
    } on FunctionException catch (e) {
      // A 400 is about what the user typed (wrong credentials, invalid
      // input). The other statuses keep their code, so the sign-in screen
      // tells them from a network failure and reports the unexpected ones:
      // 5xx as retryable like GoTrue's own, 4xx (429 rate limit, 404 function
      // missing, 401 key refused by the gateway) as API errors.
      final details = e.details;
      final message = details is Map ? details['message'] : null;
      final code = details is Map ? details['code'] : null;
      final text = message is String
          ? message
          : 'Sign-in function failed with status ${e.status}';
      if (e.status >= 500) {
        throw AuthRetryableFetchException(
          message: text,
          statusCode: '${e.status}',
        );
      }
      throw AuthApiException(
        text,
        statusCode: '${e.status}',
        code: code is String ? code : null,
      );
    } catch (e) {
      // Network failure or timeout: no status code, so the screen shows its
      // network error. Anything else (a bug) propagates as is.
      if (!isNetworkError(e)) {
        rethrow;
      }
      throw AuthRetryableFetchException(message: 'Sign-in request failed: $e');
    }

    final data = response.data;
    final accessToken = data is Map ? data['access_token'] : null;
    final refreshToken = data is Map ? data['refresh_token'] : null;
    if (accessToken is! String || refreshToken is! String) {
      throw const AuthException('Sign-in response has no session');
    }
    await _auth.setSession(refreshToken, accessToken: accessToken);
  }

  Future<void> signUp({required String email, required String password}) async {
    await _auth.signUp(email: email, password: password);
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final bool oldPasswordIsCorrect;
    try {
      oldPasswordIsCorrect = await confirmPasswordIsCorrect(oldPassword);
    } on AuthException catch (e) {
      // Network failures (AuthRetryableFetchException, no status code) and
      // server errors: not a wrong password. Keep the original as the cause.
      final statusCode = e.statusCode;
      throw AppException(
        statusCode: statusCode != null ? int.parse(statusCode) : 500,
        message: e.message,
        cause: e,
      );
    } on AppException {
      // Not signed in (currentUserNonNull): already an AppException.
      rethrow;
    } catch (e) {
      // Anything else unexpected: still not a wrong password.
      throw AppException(
        statusCode: 500,
        message: 'Could not verify the old password',
        cause: e,
      );
    }
    if (!oldPasswordIsCorrect) {
      throw AppException(
        statusCode: 403,
        message: 'Old password is incorrect',
        userMessageKey: AppUserMessageKey.oldPasswordIncorrect,
      );
    }
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      final statusCode = e.statusCode;
      final statusCodeInt = statusCode != null ? int.parse(statusCode) : 500;

      throw AppException(
        statusCode: statusCodeInt,
        message: e.message,
        userMessageKey: userMessageKeyForAuthException(e),
        cause: e,
      );
    }
  }

  /// Returns false only when the credentials are rejected; any other failure
  /// (network, server) propagates so callers don't report it as a wrong
  /// password.
  ///
  /// Re-signs in with the current user's email: gotrue offers no password-only
  /// check (`reauthenticate` sends an email nonce instead), so this refreshes
  /// the session of the same user and emits an auth state change.
  Future<bool> confirmPasswordIsCorrect(String password) async {
    final user = _auth.currentUserNonNull;
    try {
      await _auth.signInWithPassword(
        email: user.email,
        password: password,
      );
      return true;
    } on AuthException catch (e) {
      if (isInvalidCredentialsException(e)) {
        return false;
      }
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      final resetPasswordRouteLocation = ResetPasswordRoute().location;

      final redirectUrl = DeeplinkConfig.buildDeeplinkUri(
        path: resetPasswordRouteLocation,
      ).toString();

      await _auth.resetPasswordForEmail(email, redirectTo: redirectUrl);
    } on AuthException catch (e) {
      final statusCode = e.statusCode;
      throw AppException(
        statusCode: statusCode != null ? int.parse(statusCode) : 500,
        message: e.message,
        cause: e,
      );
    }
  }

  Future<void> resetPassword({required String newPassword}) async {
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      final statusCode = e.statusCode;
      final statusCodeInt = statusCode != null ? int.parse(statusCode) : 500;

      throw AppException(
        statusCode: statusCodeInt,
        message: e.message,
        userMessageKey: userMessageKeyForAuthException(e),
        cause: e,
      );
    }
  }

  /// An Apple account first goes through the Apple sheet again: its fresh
  /// authorization code lets the server revoke the account's Apple tokens,
  /// as the App Store requires. Closing the sheet cancels the deletion;
  /// an Apple failure (no Apple ID on the device…) deletes the account
  /// without revoking, reported to Sentry.
  ///
  /// Only where Apple sign-in is offered: an Apple account deleted from
  /// Android (it also has a password or Google) is not revoked, which the
  /// server logs.
  Future<void> deleteAccount() async {
    // Read before the deletion, which signs the user out.
    final user = _auth.currentUser;
    final hasGoogleSignIn = user?.hasGoogleSignIn ?? false;
    try {
      String? appleAuthorizationCode;
      if (SocialSignInClient.isAppleAvailable &&
          (user?.hasAppleSignIn ?? false)) {
        try {
          appleAuthorizationCode = await _socialSignIn.appleAuthorizationCode();
          if (appleAuthorizationCode == null) {
            return;
          }
        } on SignInWithAppleException catch (e, stackTrace) {
          // The user must still be able to leave, as when the server fails
          // to revoke. Any other error is a bug and fails the deletion. No
          // Apple ID on the device is expected: not worth a Sentry event.
          if (!SocialSignInClient.isUserSideFailure(e)) {
            unawaited(Sentry.captureException(e, stackTrace: stackTrace));
          }
        }
      }

      // Appeler une Edge Function qui gère toute la suppression côté serveur
      // (fichiers du storage + suppression de l'utilisateur)
      await _functions.invoke(
        'delete-user-account',
        body: {
          if (appleAuthorizationCode != null)
            'appleAuthorizationCode': appleAuthorizationCode,
        },
      );

      // Déconnecter l'utilisateur après la suppression
      await _auth.signOut();
      if (hasGoogleSignIn) {
        await _signOutOfGoogle();
      }
    } catch (e) {
      if (e is AuthException) {
        final statusCode = e.statusCode;
        throw AppException(
          statusCode: statusCode != null ? int.parse(statusCode) : 500,
          message: e.message,
          cause: e,
        );
      }
      throw AppException(
        statusCode: 500,
        message: 'Failed to delete account',
        cause: e,
      );
    }
  }
}

final authServiceProvider = Provider(
  (ref) => AuthService(
    googleSignInConfig: ref.watch(googleSignInConfigProvider),
    unregisterPushToken: () => ref.read(pushTokenServiceProvider).unregister(),
  ),
);

/// Null when the environment has no Google client ID: the Google button is
/// then hidden.
final googleSignInConfigProvider = Provider<GoogleSignInConfig?>(
  (ref) => ref.watch(configProvider).googleSignInConfig,
);
