import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';
import 'package:wishlist/shared/push/push_channels.dart';
import 'package:wishlist/shared/push/push_locale.dart';
import 'package:wishlist/shared/push/push_route.dart';
import 'package:wishlist/shared/theme/colors.dart';

/// Android channels, display of notifications received while the app is open,
/// and routing of notification taps.
///
/// Like the deep link navigator, it only hands a location to `navigate`
/// (`router.go`): the router redirect decides what a signed-out user sees.
class PushMessaging {
  const PushMessaging._();

  static const _androidIcon = 'ic_notification';

  /// Safe to call once, before `runApp`. Errors are logged, never thrown: a
  /// push problem must not stop the app from starting.
  static Future<void> start({
    required void Function(String location) navigate,
    String? pickedLanguage,
  }) async {
    try {
      await _start(navigate, pickedLanguage);
    } catch (error) {
      debugPrint('Could not start push messaging: $error');
    }
  }

  static Future<void> _start(
    void Function(String location) navigate,
    String? pickedLanguage,
  ) async {
    void open(Object? rawRoute) {
      final route = safePushRoute(rawRoute);
      if (route != null) {
        navigate(route);
      }
    }

    final messaging = FirebaseMessaging.instance;

    // Tap on a notification the system showed (app in background or closed).
    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => open(message.data['route']),
    );

    if (Platform.isIOS) {
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        sound: true,
      );
    }

    if (Platform.isAndroid) {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_androidIcon),
        ),
        // Tap on a notification shown by us while the app was open.
        onDidReceiveNotificationResponse: (response) => open(response.payload),
      );

      // Launched by a tap on a notification shown by us.
      final launch = await plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        open(launch?.notificationResponse?.payload);
      }

      final android = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final l10n = lookupAppLocalizations(
        Locale(
          pushLocaleFor(pickedLanguage, PlatformDispatcher.instance.locales),
        ),
      );
      for (final channel in pushChannels(l10n)) {
        await android?.createNotificationChannel(channel);
      }

      // Android does not display FCM notifications while the app is open.
      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification == null) {
          return;
        }
        final channelId =
            pushChannelIdOrDefault(notification.android?.channelId);
        unawaited(
          plugin.show(
            id: message.messageId?.hashCode ??
                DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: notification.title,
            body: notification.body,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                channelId,
                channelId,
                icon: _androidIcon,
                // The manifest colour only applies to what FCM displays.
                color: AppColors.primary,
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
            payload: safePushRoute(message.data['route']),
          ),
        );
      });
    }

    // Tap that launched the app from the closed state.
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      open(initial.data['route']);
    }
  }
}
