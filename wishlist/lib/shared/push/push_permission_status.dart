import 'package:firebase_messaging/firebase_messaging.dart';

enum PushPermissionStatus { notAsked, granted, denied }

/// Set once our own request ran (the explanation accepted), whatever the
/// system answered.
const pushPermissionAskedKey = 'push_permission_asked';

/// The flag is per account: the opt-in of one person does not carry over to
/// the next one signing in on the same phone, and a backup restored on a new
/// phone only brings back the choice of the same account. (The plugin's own
/// record of the request is excluded from the backup: see backup_rules.xml.)
String pushPermissionAskedKeyFor(String? userId) =>
    '$pushPermissionAskedKey:${userId ?? ''}';

/// Where the user stands, from what the system reports.
///
/// "Granted" also needs [asked], on both platforms: the signed-in account went
/// through our explanation and accepted it. That is the consent the device
/// token relies on. The system alone says too little: before Android 13
/// notifications are on by default, and on an iPhone already authorized by a
/// previous account the next one has chosen nothing.
PushPermissionStatus pushPermissionStatusOf(
  AuthorizationStatus authorization, {
  required bool isIOS,
  required bool asked,
}) {
  // The plugin knows it never asked the system (on Android its own record is
  // not restored by a backup), even if a flag restored from a backup says we
  // did. Before Android 13 it never answers notDetermined.
  if (authorization == AuthorizationStatus.notDetermined) {
    return PushPermissionStatus.notAsked;
  }
  final authorized = authorization == AuthorizationStatus.authorized ||
      authorization == AuthorizationStatus.provisional;
  if (authorized) {
    // Authorized by the system but not accepted by this account: the offer
    // is shown, and accepting only has to record it (no system prompt).
    return asked ? PushPermissionStatus.granted : PushPermissionStatus.notAsked;
  }
  // iOS asks the system once: a refusal stays a refusal, whatever the flag.
  // Android cannot tell "never asked" from "refused": the flag does.
  return isIOS || asked
      ? PushPermissionStatus.denied
      : PushPermissionStatus.notAsked;
}
