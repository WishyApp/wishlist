import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';

/// The ids of the channels below.
const pushChannelIds = {
  'friends',
  'friend_birthdays',
  'bookings',
  'shared_lists',
  'receipt_requests',
  'reminders',
};

/// [id] if it is one of ours, else 'friends': an unknown id would create a
/// channel named after it in the Android settings.
String pushChannelIdOrDefault(String? id) =>
    pushChannelIds.contains(id) ? id! : 'friends';

/// The six Android notification channels. Their ids are shared with the
/// `send-push` Edge Function and must not change.
List<AndroidNotificationChannel> pushChannels(AppLocalizations l10n) {
  AndroidNotificationChannel channel(
    String id,
    String name,
    String description,
  ) {
    return AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: Importance.high,
    );
  }

  return [
    channel(
      'friends',
      l10n.pushChannelFriendsName,
      l10n.pushChannelFriendsDescription,
    ),
    channel(
      'friend_birthdays',
      l10n.pushChannelFriendBirthdaysName,
      l10n.pushChannelFriendBirthdaysDescription,
    ),
    channel(
      'bookings',
      l10n.pushChannelBookingsName,
      l10n.pushChannelBookingsDescription,
    ),
    channel(
      'shared_lists',
      l10n.pushChannelSharedListsName,
      l10n.pushChannelSharedListsDescription,
    ),
    channel(
      'receipt_requests',
      l10n.pushChannelReceiptRequestsName,
      l10n.pushChannelReceiptRequestsDescription,
    ),
    channel(
      'reminders',
      l10n.pushChannelRemindersName,
      l10n.pushChannelRemindersDescription,
    ),
  ];
}
