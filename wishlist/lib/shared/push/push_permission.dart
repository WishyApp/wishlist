import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/push/push_permission_status.dart';
import 'package:wishlist/shared/push/push_token_service.dart';
import 'package:wishlist/shared/push/view/push_explanation_sheet.dart';

export 'package:wishlist/shared/push/push_permission_status.dart';

/// Why the explanation is offered: the action the user just made, which
/// notifications are about.
enum PushAskReason {
  friendRequestSent,
  friendRequestAccepted,
  wishBooked,
  collaboratorInvited,
  invitationAccepted,
  receiptRequested,
}

/// The state of the notification permission, and the only place that asks
/// the system for it. Nothing here runs at launch: the app asks after a
/// meaningful action, and never again once the system popup was refused.
class PushPermission {
  PushPermission(
    this._messaging,
    this._prefs, {
    required bool isIOS,
    required Future<void> Function() registerIfAllowed,
    String? userId,
    VoidCallback? onChanged,
    DateTime Function()? now,
    Future<int> Function()? androidSdkInt,
    Future<void> Function()? openNotificationSettings,
  })  : _isIOS = isIOS,
        _userId = userId,
        _askedKey = pushPermissionAskedKeyFor(userId),
        _laterKey = laterKeyFor(userId),
        _androidSdkInt = androidSdkInt ?? _nativeSdkInt,
        _openNotificationSettings =
            openNotificationSettings ?? _nativeOpenNotificationSettings,
        _registerIfAllowed = registerIfAllowed,
        _onChanged = onChanged,
        _now = now ?? DateTime.now;

  /// When the user last answered "Later" to the explanation (or closed it),
  /// in milliseconds since epoch. One per account, like the opt-in.
  static const laterKeyPrefix = 'push_permission_later_at';

  static String laterKeyFor(String? userId) =>
      '$laterKeyPrefix:${userId ?? ''}';

  /// Removes the keys of the versions that were not per account. Best effort.
  static Future<void> removeLegacyKeys(SharedPreferences prefs) async {
    try {
      await prefs.remove(pushPermissionAskedKey);
      await prefs.remove(laterKeyPrefix);
    } catch (e) {
      debugPrint('Could not remove the legacy push keys: $e');
    }
  }

  /// How long the explanation is not offered again after "Later".
  static const laterCooldown = Duration(days: 7);

  final FirebaseMessaging _messaging;
  final SharedPreferences _prefs;
  final bool _isIOS;
  final String? _userId;
  final String _askedKey;
  final String _laterKey;
  final Future<void> Function() _registerIfAllowed;
  final VoidCallback? _onChanged;
  final DateTime Function() _now;
  final Future<int> Function() _androidSdkInt;
  final Future<void> Function() _openNotificationSettings;

  /// First Android version with a system popup for the permission.
  static const _androidPopupSdk = 33;

  Future<PushPermissionStatus> status() async {
    final settings = await _messaging.getNotificationSettings();
    return pushPermissionStatusOf(
      settings.authorizationStatus,
      isIOS: _isIOS,
      asked: _prefs.getBool(_askedKey) ?? false,
    );
  }

  /// False within [laterCooldown] after [markLater]. A clock set back before
  /// the stored time offers again rather than wait.
  bool canOfferExplanation() {
    final laterAt = _prefs.getInt(_laterKey);
    if (laterAt == null) {
      return true;
    }
    final elapsed =
        _now().difference(DateTime.fromMillisecondsSinceEpoch(laterAt));
    return elapsed.isNegative || elapsed >= laterCooldown;
  }

  /// The user declined the explanation for now.
  Future<void> markLater() async {
    if (_userId == null) {
      return;
    }
    await _prefs.setInt(_laterKey, _now().millisecondsSinceEpoch);
  }

  /// Shows the system popup, then registers the token if it was accepted.
  Future<PushPermissionStatus> request() async {
    // Nothing is recorded for nobody: the opt-in belongs to an account.
    if (_userId == null) {
      return status();
    }
    // Read before asking: the plugin also reports deniedPermanently right
    // after a popup that was dismissed or refused twice, and the user who
    // just said no must not be sent to the settings.
    final before =
        (await _messaging.getNotificationSettings()).authorizationStatus;
    await _prefs.setBool(_askedKey, true);
    await _messaging.requestPermission();
    await _registerIfAllowed();
    _onChanged?.call();
    final result = await status();
    if (!_isIOS && result != PushPermissionStatus.granted) {
      await _openSettingsWhenNoPopup(before);
    }
    return result;
  }

  /// When no popup could be shown, only the system settings can switch the
  /// notifications on. That is the case when, before asking, the plugin
  /// already reported deniedPermanently (Android 13 and above no longer shows
  /// the popup), and before Android 13, which never has a popup: any refusal
  /// then means they are off for the app. A refusal in a popup that was shown
  /// is the user's answer: nothing more to do.
  Future<void> _openSettingsWhenNoPopup(AuthorizationStatus before) async {
    try {
      if (before == AuthorizationStatus.deniedPermanently ||
          await _androidSdkInt() < _androidPopupSdk) {
        await _openNotificationSettings();
      }
    } catch (e) {
      debugPrint('Could not open the notification settings: $e');
    }
  }
}

const _notificationsChannel = MethodChannel('com.raphtang.wishy/notifications');

/// 33 (no need for the settings) if the platform does not answer.
Future<int> _nativeSdkInt() async =>
    await _notificationsChannel.invokeMethod<int>('sdkInt') ?? 33;

Future<void> _nativeOpenNotificationSettings() =>
    _notificationsChannel.invokeMethod<void>('openNotificationSettings');

final firebaseMessagingProvider =
    Provider<FirebaseMessaging>((ref) => FirebaseMessaging.instance);

final FutureProvider<PushPermission> pushPermissionServiceProvider =
    FutureProvider<PushPermission>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  unawaited(PushPermission.removeLegacyKeys(prefs));
  final tokens = ref.read(pushTokenServiceProvider);
  // One opt-in per account, and a new service when the account changes.
  final userId = ref.watch(currentUserIdProvider);
  return PushPermission(
    ref.watch(firebaseMessagingProvider),
    prefs,
    isIOS: Platform.isIOS,
    registerIfAllowed: tokens.registerIfAllowed,
    userId: userId,
    onChanged: () => ref.invalidate(pushPermissionProvider),
  );
});

final FutureProvider<PushPermissionStatus> pushPermissionProvider =
    FutureProvider<PushPermissionStatus>((ref) async {
  final service = await ref.watch(pushPermissionServiceProvider.future);
  return service.status();
});

/// Offers to turn notifications on, once an action made them useful. Does
/// nothing unless the permission was never asked. "Later", or closing the
/// sheet, keeps it away for [PushPermission.laterCooldown]. Never throws:
/// push is a bonus.
Future<void> maybeAskPushPermission(
  BuildContext context,
  WidgetRef ref,
  PushAskReason reason, {
  String? pseudo,
}) =>
    _ask(context, ref.read, reason, pseudo);

/// Like [maybeAskPushPermission], for a caller whose widget may be gone by
/// then: it keeps no [WidgetRef], only the [container] and a [context] that
/// outlives it (the navigator's).
Future<void> maybeAskPushPermissionWith(
  BuildContext context,
  ProviderContainer container,
  PushAskReason reason, {
  String? pseudo,
}) =>
    _ask(context, container.read, reason, pseudo);

Future<void> _ask(
  BuildContext context,
  T Function<T>(ProviderListenable<T> provider) read,
  PushAskReason reason,
  String? pseudo,
) async {
  try {
    final status = await read(pushPermissionProvider.future);
    if (status != PushPermissionStatus.notAsked || !context.mounted) {
      return;
    }
    final service = await read(pushPermissionServiceProvider.future);
    if (!service.canOfferExplanation() || !context.mounted) {
      return;
    }
    final activate = await showPushExplanationSheet(
      context,
      reason: reason,
      pseudo: pseudo,
    );
    if (activate ?? false) {
      await service.request();
    } else {
      await service.markLater();
    }
  } catch (e) {
    debugPrint('Could not offer the notifications: $e');
  }
}
