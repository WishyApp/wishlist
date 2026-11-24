import 'package:google_sign_in/google_sign_in.dart';

/// Whether the Google sheet could not open on iOS: it runs in an
/// `ASWebAuthenticationSession`, which refuses to start when Safari is
/// blocked (Screen Time) or Guided Access is on (WISHY-2, seen on an Apple
/// test device).
///
/// Only the text tells this case apart: AppAuth's
/// `OIDErrorCodeSafariOpenError` reaches Dart as `unknownError`, with nothing
/// but `NSLocalizedDescription` in the details (google_sign_in_ios 6.3.8).
/// If a plugin update rewords it, the generic error is back and the Sentry
/// level goes back to error.
bool isSafariUnavailable(Object? error) =>
    error is GoogleSignInException &&
    error.code == GoogleSignInExceptionCode.unknownError &&
    (error.description?.contains('Unable to open Safari') ?? false);

/// Whether Android found no Google account to sign in with: none added on the
/// device, or none chosen in Credential Manager (WISHY-8, seen on a Pixel 8
/// Pro). A misconfigured Android OAuth client raises the same exception, with
/// nothing in it to tell the two apart. Only one cause was ruled out: the
/// Android client was checked against the SHA-1 of the Play signing key. A
/// wrong serverClientId (GOOGLE_WEB_CLIENT_ID, read from the dotenv of each
/// build) or a new signing key would still look like this case: if these
/// failures rise, check those first. With the button flow Android may offer
/// to add an account rather than fail, so the message does not blame the
/// phone.
///
/// Only the text tells this case from other unknown errors: Credential
/// Manager's `NoCredentialException` reaches Dart as `unknownError`, the
/// plugin prefixing its message with `No credential available:`
/// (google_sign_in_android 7.2.11, `_authenticate`). If a plugin update
/// rewords it or gives it its own code, the generic message is back.
bool isGoogleCredentialUnavailable(Object? error) =>
    error is GoogleSignInException &&
    error.code == GoogleSignInExceptionCode.unknownError &&
    (error.description?.startsWith('No credential available:') ?? false);
