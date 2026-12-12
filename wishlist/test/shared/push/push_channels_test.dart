import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';
import 'package:wishlist/shared/push/push_channels.dart';
import 'package:wishlist/shared/theme/colors.dart';

void main() {
  test('pushChannels has the six fixed ids', () {
    final channels = pushChannels(lookupAppLocalizations(const Locale('en')));

    expect(channels.map((c) => c.id).toSet(), {
      'friends',
      'friend_birthdays',
      'bookings',
      'shared_lists',
      'receipt_requests',
      'reminders',
    });
    expect(channels, hasLength(6));
    expect(channels.every((c) => c.importance == Importance.high), isTrue);
  });

  for (final code in ['fr', 'en', 'hy']) {
    test('channels have a name and a description in $code', () {
      for (final c in pushChannels(lookupAppLocalizations(Locale(code)))) {
        expect(c.name, isNotEmpty);
        expect(c.description, isNotEmpty);
      }
    });
  }

  test('an unknown channel id falls back to friends', () {
    expect(pushChannelIdOrDefault('promo'), 'friends');
    expect(pushChannelIdOrDefault(null), 'friends');
    for (final id in pushChannelIds) {
      expect(pushChannelIdOrDefault(id), id);
    }
  });

  test('the foreground notification colour is the manifest one', () {
    final colors =
        File('android/app/src/main/res/values/colors.xml').readAsStringSync();
    final hex = RegExp('name="notification_color">#([0-9A-Fa-f]{6})<')
        .firstMatch(colors)!
        .group(1)!;
    expect(
      // ignore: deprecated_member_use
      AppColors.primary.value & 0xFFFFFF,
      int.parse(hex, radix: 16),
    );
  });
}
