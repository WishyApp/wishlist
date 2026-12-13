import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/modules/home/cards/card_builders.dart';
import 'package:wishlist/modules/home/cards/card_selection.dart';
import 'package:wishlist/modules/home/cards/home_card_candidate.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/birthday.dart';
import 'package:wishlist/shared/models/booked_wish_removal.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/card_state.dart';
import 'package:wishlist/shared/models/home_card_definition.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';
import 'package:wishlist/shared/models/year_recap/year_recap.dart';
import 'package:wishlist/shared/push/push_permission.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_year_recap.dart';

HomeCardDefinition def(
  String key, {
  int priority = 10,
  Map<String, dynamic> params = const {},
}) {
  return HomeCardDefinition(
    key: key,
    kind: HomeCardKind.computed,
    priority: priority,
    params: params,
  );
}

final friendBirthdayToday = def('friend_birthday_today');
final friendBirthdaySoon = def(
  'friend_birthday',
  params: {
    'reminder_days': [30, 7],
    'highlight_days': 7,
  },
);
final afterPartyDef = def('after_party', params: {'days_after': 7});
final bookedReminderDef = def('booked_reminder', params: {'days_before': 14});
final removedDef = def('booked_wish_removed');
final acceptedDef = def('friend_accepted', params: {'days': 7});
final receiptRequestDef = def('receipt_request');
final receiptConfirmedDef = def('receipt_confirmed', params: {'days': 7});

ReceiptRequest receiptRequest(
  String id, {
  ReceiptAnswer? answer,
  DateTime? requestedAt,
  DateTime? answeredAt,
  String? wishName = 'Lamp',
  int? wishlistId = 1,
}) {
  return ReceiptRequest(
    id: id,
    bookerId: 'booker',
    wishId: 10,
    ownerId: 'owner',
    bookerPseudo: 'Bob',
    ownerPseudo: 'Alice',
    requestedAt: requestedAt ?? DateTime.utc(2026, 12, 1, 9),
    answer: answer,
    answeredAt: answeredAt,
    wishName: wishName,
    wishlistId: wishlistId,
  );
}

final christmasDef = def(
  'christmas',
  params: {
    'reminder_days': [30, 7],
    'highlight_days': 7,
    'keywords': ['noel', 'christmas', 'xmas'],
  },
);
final staleDef = def(
  'stale_wishlist',
  params: {'stale_days': 90, 'snooze_days': 60},
);

/// A local day, for dates the analyzer would flag for their default parts.
DateTime on(int year, int month, int day) => DateTime(year, month, day);

final yearRecapDef = def(
  'year_recap',
  params: {
    'month': 0,
    'start': [12, 26],
    'end': [1, 15],
  },
);
final onboardingDef = def('onboarding', params: {'optional_steps_hours': 48});

Wishlist wishlist(
  int id,
  String name, {
  String owner = fakeCurrentUserId,
  bool isClosed = false,
}) {
  return Wishlist(
    id: id,
    createdAt: fakeCreatedAt,
    name: name,
    idOwner: owner,
    isClosed: isClosed,
    color: fakeColorBlue,
    canOwnerSeeTakenWish: true,
    order: 0,
    updatedBy: fakeCurrentUserId,
    updatedAt: fakeUpdatedAt,
  );
}

BookedWishRemoval removal(int id, {String ownerPseudo = 'Alice'}) {
  return BookedWishRemoval(
    id: id,
    ownerId: 'owner',
    ownerPseudo: ownerPseudo,
    wishId: 40 + id,
    wishName: 'Wish $id',
    quantity: 1,
    wishlistName: 'Liste',
    removedAt: DateTime.utc(2026, 10, 29),
  );
}

void main() {
  // A Friday, local time.
  final now = DateTime(2026, 10, 30, 10);
  final friend = fakeFriendAppUser1;
  final friendId = friend.user.id;

  group('friendBirthdayCards', () {
    List<HomeCardCandidate> build(
      DateTime at,
      Birthday? birthday, {
      HomeCardDefinition? today,
      HomeCardDefinition? soon,
    }) {
      return friendBirthdayCards(
        friends: [friend],
        birthdays: {if (birthday != null) friendId: birthday},
        today: today ?? friendBirthdayToday,
        soon: soon ?? friendBirthdaySoon,
        now: at,
      );
    }

    Birthday inDays(int days) {
      final date = DateTime(now.year, now.month, now.day + days);
      return Birthday(month: date.month, day: date.day);
    }

    test('30 days ahead gives a light card', () {
      final cards = build(now, inDays(30));

      expect(cards, hasLength(1));
      expect(cards.single.type, 'friend_birthday');
      expect(cards.single.tone, HomeCardTone.light);
      expect(cards.single.dismissable, isTrue);
      expect(cards.single.eventAt, DateTime(2026, 11, 29));
      // The day itself gives the "today" card, under another key
      expect(cards.single.lastDay, DateTime(2026, 11, 28));
      expect(cards.single.stateKey, 'friend_birthday:$friendId@2026');
      final content = cards.single.content as FriendBirthdaySoon;
      expect(content.days, 30);
      expect(content.friend, friend);
    });

    test('the day before, "Later" has nowhere to go: it is the last day', () {
      final cards = build(now, inDays(1));

      final today = DateTime(now.year, now.month, now.day);
      expect(cards.single.type, 'friend_birthday');
      expect(cards.single.lastDay, today);
      // later_days = 1 comes back on the birthday, a different card
      expect(
        DateTime(today.year, today.month, today.day + 1)
            .isAfter(cards.single.lastDay!),
        isTrue,
      );
    });

    test('7 days ahead gives a highlighted card', () {
      final cards = build(now, inDays(7));

      expect(cards.single.type, 'friend_birthday');
      expect(cards.single.tone, HomeCardTone.highlighted);
    });

    test('31 days ahead gives nothing', () {
      expect(build(now, inDays(31)), isEmpty);
    });

    test('the day itself gives the highlighted "today" card', () {
      final cards = build(now, inDays(0));

      expect(cards.single.type, 'friend_birthday_today');
      expect(cards.single.tone, HomeCardTone.highlighted);
      expect(cards.single.stateKey, 'friend_birthday_today:$friendId@2026');
      expect(cards.single.content, isA<FriendBirthdayToday>());
      // Today is the only day: nothing to postpone to
      expect(cards.single.lastDay, cards.single.eventAt);
    });

    test('a friend without a visible birthday gives nothing', () {
      expect(build(now, null), isEmpty);
    });

    test('a friend born on January 3 seen on December 20 has the key of 2027',
        () {
      final cards = build(
        DateTime(2026, 12, 20, 9),
        const Birthday(month: 1, day: 3),
      );

      expect(cards.single.stateKey, 'friend_birthday:$friendId@2027');
      expect(cards.single.eventAt, DateTime(2027, 1, 3));
    });

    test('a disabled type gives no card', () {
      final birthday = inDays(0);
      expect(
        friendBirthdayCards(
          friends: [friend],
          birthdays: {friendId: birthday},
          today: null,
          soon: friendBirthdaySoon,
          now: now,
        ),
        isEmpty,
      );
      expect(
        friendBirthdayCards(
          friends: [friend],
          birthdays: {friendId: inDays(10)},
          today: friendBirthdayToday,
          soon: null,
          now: now,
        ),
        isEmpty,
      );
    });
  });

  group('afterPartyCards', () {
    final holiday = wishlist(9, 'Vacances');

    List<HomeCardCandidate> build(
      DateTime at, {
      Birthday? mine,
      List<Wishlist>? wishlists,
      HomeCardDefinition? definition,
    }) {
      return afterPartyCards(
        myBirthday: mine,
        wishlists: wishlists ?? [holiday, wishlist(8, 'Maison')],
        userId: fakeCurrentUserId,
        definition: definition ?? afterPartyDef,
        christmas: christmasDef,
        now: at,
      );
    }

    test('the day after my birthday gives a card', () {
      final cards = build(now, mine: const Birthday(month: 10, day: 29));

      expect(cards.single.type, 'after_party');
      expect(cards.single.stateKey, 'after_party:birthday@2026');
      final content = cards.single.content as AfterParty;
      expect(content.occasion, AfterPartyOccasion.birthday);
      expect(content.daysAgo, 1);
      expect(content.wishlist, isNull);
      expect(content.partyDay, DateTime(2026, 10, 29));

      // days_after: 7 days after the party, the day of it included
      expect(cards.single.lastDay, DateTime(2026, 11, 5));
    });

    test('without any wishlist there is no card, whatever the occasion', () {
      expect(
        build(
          now,
          mine: const Birthday(month: 10, day: 29),
          wishlists: const [],
        ),
        isEmpty,
      );
      expect(
        build(DateTime(2026, 12, 27, 9), wishlists: const []),
        isEmpty,
      );
    });

    test('closed or foreign wishlists do not count', () {
      final closed = wishlist(1, 'Noël 2026', isClosed: true);
      final foreign = wishlist(2, 'Noël 2026', owner: 'other');
      expect(
        build(DateTime(2026, 12, 27, 9), wishlists: [closed, foreign]),
        isEmpty,
      );
    });

    test('only my open wishlists count for the birthday one', () {
      final open = wishlist(1, 'Vacances');
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [
          open,
          wishlist(2, 'Ancienne', isClosed: true),
          wishlist(3, 'Autre', owner: 'other'),
        ],
      );

      expect((cards.single.content as AfterParty).wishlist, open);
    });

    test('the birthday itself gives nothing', () {
      expect(build(now, mine: const Birthday(month: 10, day: 30)), isEmpty);
    });

    test('8 days after with days_after = 7 gives nothing', () {
      expect(build(now, mine: const Birthday(month: 10, day: 22)), isEmpty);
    });

    test('a single wishlist is the one of the birthday', () {
      final single = wishlist(1, 'Vacances');
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [single],
      );

      expect((cards.single.content as AfterParty).wishlist, single);
    });

    test('several wishlists leave the birthday one unknown', () {
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [wishlist(1, 'Vacances'), wishlist(2, 'Maison')],
      );

      expect((cards.single.content as AfterParty).wishlist, isNull);
    });

    test('the birthday wishlist is found by its name among several', () {
      final anniv = wishlist(3, 'Anniv 2026');
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [wishlist(1, 'Vacances'), wishlist(2, 'Maison'), anniv],
      );

      expect((cards.single.content as AfterParty).wishlist, anniv);
    });

    test('a birthday wishlist of another year is discarded', () {
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [wishlist(1, 'Anniv 2025'), wishlist(2, 'Anniv 26')],
      );

      expect((cards.single.content as AfterParty).wishlist?.id, 2);

      final wrong = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [wishlist(1, 'Anniv 2025'), wishlist(2, 'Maison')],
      );
      expect((wrong.single.content as AfterParty).wishlist, isNull);
    });

    test('the birthday keywords come from the params', () {
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [wishlist(1, 'Fête'), wishlist(2, 'Anniv')],
        definition: def(
          'after_party',
          params: {
            'days_after': 7,
            'birthday_keywords': ['fete'],
          },
        ),
      );

      expect((cards.single.content as AfterParty).wishlist?.id, 1);
    });

    test('no name matching a single wishlist falls back to it', () {
      final single = wishlist(1, 'Vacances');
      final cards = build(
        now,
        mine: const Birthday(month: 10, day: 29),
        wishlists: [single, wishlist(2, 'Anniv 2024', isClosed: true)],
      );

      expect((cards.single.content as AfterParty).wishlist, single);
    });

    group('the single open wishlist fallback for a birthday', () {
      List<HomeCardCandidate> buildWith(String name) => build(
            now,
            mine: const Birthday(month: 10, day: 29),
            wishlists: [wishlist(1, name)],
          );

      test('is refused when its name is a birthday of another year', () {
        expect(
          (buildWith('Anniv 2025').single.content as AfterParty).wishlist,
          isNull,
        );
      });

      test('is refused when its name is a Christmas list', () {
        expect(
          (buildWith('Noël 2026').single.content as AfterParty).wishlist,
          isNull,
        );
      });

      test('is used when its name has no occasion keyword', () {
        final maison = wishlist(1, 'Maison');
        final cards = build(
          now,
          mine: const Birthday(month: 10, day: 29),
          wishlists: [maison],
        );
        expect((cards.single.content as AfterParty).wishlist, maison);
      });
    });

    test('the birthday year is the one of the birthday, not of today', () {
      const birthday = Birthday(month: 12, day: 30);
      final at = DateTime(2027, 1, 2, 9);
      final anniv2026 = wishlist(1, 'Anniv 2026');
      final anniv2027 = wishlist(1, 'Anniv 2027');
      final holiday = wishlist(2, 'Vacances');

      final right = build(at, mine: birthday, wishlists: [anniv2026, holiday]);
      expect((right.single.content as AfterParty).wishlist, anniv2026);

      final wrong = build(at, mine: birthday, wishlists: [anniv2027, holiday]);
      expect((wrong.single.content as AfterParty).wishlist, isNull);
    });

    test('empty birthday keywords fall back to the default ones', () {
      final anniv = wishlist(1, 'Anniv 2026');
      for (final keywords in [<String>[], 'oops']) {
        final cards = build(
          now,
          mine: const Birthday(month: 10, day: 29),
          wishlists: [anniv, wishlist(2, 'Vacances')],
          definition: def(
            'after_party',
            params: {'days_after': 7, 'birthday_keywords': keywords},
          ),
        );
        expect((cards.single.content as AfterParty).wishlist, anniv);
      }
    });

    group('birthday list matching', () {
      AfterParty partyOf(
        List<Wishlist> lists, {
        Map<String, Object?> extra = const {},
      }) =>
          build(
            now,
            mine: const Birthday(month: 10, day: 29),
            wishlists: lists,
            definition: def(
              'after_party',
              params: {'days_after': 7, ...extra},
            ),
          ).single.content as AfterParty;

      test('an age is not read as a year', () {
        final anniv = wishlist(1, 'Anniv 25 ans');
        expect(partyOf([anniv, wishlist(2, 'Maison')]).wishlist, anniv);
        expect(partyOf([anniv]).wishlist, anniv);
      });

      test('a wedding list is excluded', () {
        final anniv = wishlist(1, 'Anniv 2026');
        final wedding = wishlist(2, 'Anniversaire de mariage 2026');
        expect(partyOf([anniv, wedding]).wishlist, anniv);
      });

      test('a wedding list alone is never proposed', () {
        expect(
          partyOf([wishlist(1, 'Anniversaire de mariage')]).wishlist,
          isNull,
        );
        expect(partyOf([wishlist(1, 'Mariage')]).wishlist, isNull);
      });

      test('two matching lists give no button', () {
        expect(
          partyOf([wishlist(1, 'Anniv'), wishlist(2, 'Anniversaire')]).wishlist,
          isNull,
        );
      });

      test('a single match gives the button', () {
        final anniv = wishlist(2, 'Anniversaire');
        expect(partyOf([wishlist(1, 'Maison'), anniv]).wishlist, anniv);
      });

      test('exclude keywords come from the params', () {
        final cards = partyOf(
          [wishlist(1, 'Anniv enfant'), wishlist(2, 'Anniv 2026')],
          extra: {
            'birthday_exclude_keywords': ['enfant'],
          },
        );
        expect(cards.wishlist?.id, 2);
      });

      test('only invalid keyword entries fall back to the defaults', () {
        final anniv = wishlist(1, 'Anniv 2026');
        final wedding = wishlist(2, 'Mariage 2026');
        final cards = partyOf(
          [anniv, wedding],
          extra: {
            'birthday_keywords': ['mon anniv'],
            'birthday_exclude_keywords': ['mon mariage'],
          },
        );
        expect(cards.wishlist, anniv);
      });
    });

    test('a birthday in December still counts in January, with its year', () {
      final cards = build(
        DateTime(2027, 1, 2, 9),
        mine: const Birthday(month: 12, day: 30),
      );

      expect(cards.single.stateKey, 'after_party:birthday@2026');
    });

    test('December 27 gives the Christmas card with the Christmas wishlist',
        () {
      final christmas = wishlist(2, 'Noël 2026');
      final cards = build(
        DateTime(2026, 12, 27, 9),
        wishlists: [wishlist(1, 'Vacances'), christmas],
      );

      expect(cards.single.stateKey, 'after_party:christmas@2026');
      final content = cards.single.content as AfterParty;
      expect(content.occasion, AfterPartyOccasion.christmas);
      expect(content.daysAgo, 2);
      expect(content.wishlist, christmas);
      expect(content.partyDay, DateTime(2026, 12, 25));
      // days_after: 7 days after Christmas, the day of it included
      expect(cards.single.lastDay, DateTime(2027));
    });

    test('without the Christmas definition, the default keywords apply', () {
      final christmas = wishlist(2, 'Noël 2026');
      final cards = afterPartyCards(
        myBirthday: null,
        wishlists: [wishlist(1, 'Vacances'), christmas],
        userId: fakeCurrentUserId,
        definition: afterPartyDef,
        christmas: null,
        now: DateTime(2026, 12, 27, 9),
      );

      expect((cards.single.content as AfterParty).wishlist, christmas);
    });

    test('a Christmas definition without keywords uses the default ones', () {
      final christmas = wishlist(2, 'Noël 2026');
      final cards = afterPartyCards(
        myBirthday: null,
        wishlists: [wishlist(1, 'Vacances'), christmas],
        userId: fakeCurrentUserId,
        definition: afterPartyDef,
        christmas: def(
          'christmas',
          params: {
            'reminder_days': [7],
          },
        ),
        now: DateTime(2026, 12, 27, 9),
      );

      expect((cards.single.content as AfterParty).wishlist, christmas);
    });

    test('two wishlists without a Christmas name leave the list null', () {
      final cards = build(
        DateTime(2026, 12, 27, 9),
        wishlists: [wishlist(1, 'Vacances'), wishlist(2, 'Maison')],
      );

      expect((cards.single.content as AfterParty).wishlist, isNull);
    });

    test('Christmas day itself gives nothing', () {
      expect(build(DateTime(2026, 12, 25, 9)), isEmpty);
    });

    test('February 29 is celebrated on February 28 in a common year', () {
      final cards = build(
        DateTime(2027, 3, 1, 9),
        mine: const Birthday(month: 2, day: 29),
      );

      expect((cards.single.content as AfterParty).daysAgo, 1);
      expect(cards.single.stateKey, 'after_party:birthday@2027');
      expect(
        build(
          DateTime(2027, 2, 28, 9),
          mine: const Birthday(month: 2, day: 29),
        ),
        isEmpty,
      );
    });

    test('February 29 is celebrated on February 29 in a leap year', () {
      final cards = build(
        DateTime(2028, 3, 1, 9),
        mine: const Birthday(month: 2, day: 29),
      );

      expect((cards.single.content as AfterParty).daysAgo, 1);
      expect(cards.single.stateKey, 'after_party:birthday@2028');
      expect(
        build(
          DateTime(2028, 2, 29, 9),
          mine: const Birthday(month: 2, day: 29),
        ),
        isEmpty,
      );
    });

    test('a disabled type gives no card', () {
      final cards = afterPartyCards(
        myBirthday: const Birthday(month: 10, day: 29),
        wishlists: const [],
        userId: fakeCurrentUserId,
        definition: null,
        christmas: christmasDef,
        now: now,
      );
      expect(cards, isEmpty);
    });
  });

  group('bookedReminderCards', () {
    List<HomeCardCandidate> build(
      DateTime at,
      List<BookedWishWithDetails> bookings,
      Map<String, Birthday> birthdays,
    ) {
      return bookedReminderCards(
        bookings: bookings,
        birthdays: birthdays,
        definition: bookedReminderDef,
        christmas: christmasDef,
        now: at,
      );
    }

    BookedWishWithDetails onList(BookedWishWithDetails booking, String name) {
      return booking.copyWith(wishlistName: name);
    }

    test('an owner born in 10 days gives a card', () {
      final date = DateTime(2026, 11, 9);
      final cards = build(
        now,
        [fakeBookedWish1],
        {fakeBookedWish1.ownerId: Birthday(month: date.month, day: date.day)},
      );

      expect(cards.single.type, 'booked_reminder');
      expect(
        cards.single.stateKey,
        'booked_reminder:${fakeBookedWish1.wish.id}-birthday@2026',
      );
      final content = cards.single.content as BookedReminder;
      expect(content.days, 10);
      expect(content.occasion, ReminderOccasion.ownerBirthday);
      expect(content.booking, fakeBookedWish1);
      expect(cards.single.eventAt, date);
      expect(cards.single.lastDay, date);
    });

    test('an owner born in 20 days with days_before = 14 gives nothing', () {
      final date = DateTime(2026, 11, 19);
      expect(
        build(
          now,
          [fakeBookedWish1],
          {fakeBookedWish1.ownerId: Birthday(month: date.month, day: date.day)},
        ),
        isEmpty,
      );
    });

    test('a given wish gives nothing', () {
      final date = DateTime(2026, 11, 9);
      expect(fakeBookedWishGiven.isGiven, isTrue);
      expect(
        build(
          now,
          [fakeBookedWishGiven],
          {
            fakeBookedWishGiven.ownerId:
                Birthday(month: date.month, day: date.day),
          },
        ),
        isEmpty,
      );
    });

    test('a wish on a Christmas list gives the Christmas reminder', () {
      final wish = onList(fakeBookedWish1, 'Noël 2026');
      final cards = build(
        DateTime(2026, 12, 15, 9),
        [wish],
        // Born in 5 days: the list, not the closest date, decides.
        {wish.ownerId: const Birthday(month: 12, day: 20)},
      );

      final content = cards.single.content as BookedReminder;
      expect(content.occasion, ReminderOccasion.christmas);
      expect(content.days, 10);
      expect(
        cards.single.stateKey,
        'booked_reminder:${wish.wish.id}-christmas@2026',
      );
      expect(cards.single.eventAt, DateTime(2026, 12, 25));
      expect(cards.single.lastDay, DateTime(2026, 12, 25));
    });

    test('a wish on a Christmas list far from Christmas gives nothing', () {
      final wish = onList(fakeBookedWish1, 'Noël');

      expect(build(now, [wish], const {}), isEmpty);
    });

    test('a wish on another list gives the birthday reminder only', () {
      final wish = onList(fakeBookedWish1, 'Anniv');
      final cards = build(
        DateTime(2026, 12, 15, 9),
        [wish],
        {wish.ownerId: const Birthday(month: 12, day: 20)},
      );

      final content = cards.single.content as BookedReminder;
      expect(content.occasion, ReminderOccasion.ownerBirthday);
      expect(content.days, 5);
    });

    test('a wish on another list without a known birthday gives nothing', () {
      final wish = onList(fakeBookedWish1, 'Mariage');

      expect(build(DateTime(2026, 12, 15, 9), [wish], const {}), isEmpty);
    });

    test('without the Christmas definition the default keywords apply', () {
      final cards = bookedReminderCards(
        bookings: [onList(fakeBookedWish1, 'Xmas')],
        birthdays: const {},
        definition: bookedReminderDef,
        christmas: null,
        now: DateTime(2026, 12, 15, 9),
      );

      expect(
        (cards.single.content as BookedReminder).occasion,
        ReminderOccasion.christmas,
      );
    });

    test('an owner born on January 3 seen on December 26 has the key of 2027',
        () {
      final cards = build(
        DateTime(2026, 12, 26, 9),
        [fakeBookedWish1],
        {fakeBookedWish1.ownerId: const Birthday(month: 1, day: 3)},
      );

      expect(
        cards.single.stateKey,
        'booked_reminder:${fakeBookedWish1.wish.id}-birthday@2027',
      );
      expect(cards.single.eventAt, DateTime(2027, 1, 3));
    });

    test('hiding the birthday reminder does not hide the Christmas one', () {
      final wishId = fakeBookedWish1.wish.id;
      final owner = {
        fakeBookedWish1.ownerId: const Birthday(month: 3, day: 10),
      };
      final march = build(DateTime(2026, 3, 1, 9), [fakeBookedWish1], owner);
      final december = build(
        DateTime(2026, 12, 20, 9),
        [onList(fakeBookedWish1, 'Noël')],
        const {},
      );

      expect(march.single.stateKey, 'booked_reminder:$wishId-birthday@2026');
      expect(
        december.single.stateKey,
        'booked_reminder:$wishId-christmas@2026',
      );
      final hiddenMarch = {
        march.single.stateKey: CardState(
          cardKey: march.single.stateKey,
          shownCount: 1,
          dismissedAt: DateTime.utc(2026, 3),
        ),
      };
      final shown = selectHomeCards(
        candidates: december,
        definitions: {'booked_reminder': bookedReminderDef},
        states: hiddenMarch,
        maxCards: 3,
        now: DateTime(2026, 12, 20, 9),
      );
      expect(shown, hasLength(1));
    });

    test('counts whole days across a daylight saving change', () {
      // days_before is wide enough to reach Christmas from far away. Run the
      // file under TZ=Europe/Paris (change on March 29) and
      // TZ=America/Santiago (change on September 6) to exercise it.
      for (final start in [
        DateTime(2026, 3, 20, 12),
        DateTime(2026, 8, 31, 12),
      ]) {
        final expected = DateTime.utc(2026, 12, 25)
            .difference(DateTime.utc(start.year, start.month, start.day))
            .inDays;
        final cards = bookedReminderCards(
          bookings: [onList(fakeBookedWish1, 'Noël')],
          birthdays: const {},
          definition: def('booked_reminder', params: {'days_before': 400}),
          christmas: christmasDef,
          now: start,
        );

        expect((cards.single.content as BookedReminder).days, expected);
      }
    });

    test('a disabled type gives no card', () {
      expect(
        bookedReminderCards(
          bookings: [fakeBookedWish1],
          birthdays: const {},
          definition: null,
          christmas: christmasDef,
          now: DateTime(2026, 12, 15),
        ),
        isEmpty,
      );
    });
  });

  group('bookedWishRemovedCards', () {
    test('gives one card per alert, keyed by the alert id', () {
      final cards = bookedWishRemovedCards(
        removals: [removal(1), removal(2, ownerPseudo: '')],
        definition: removedDef,
        withOpenList: {2},
      );

      expect(cards.map((c) => c.stateKey), [
        'booked_wish_removed:1',
        'booked_wish_removed:2',
      ]);
      expect(cards.first.type, 'booked_wish_removed');
      expect(
        (cards.first.content as BookedWishRemoved).removal.ownerPseudo,
        'Alice',
      );
      expect(cards.first.eventAt, DateTime.utc(2026, 10, 29));
      expect((cards.first.content as BookedWishRemoved).canOpenList, isFalse);
      expect((cards.last.content as BookedWishRemoved).canOpenList, isTrue);
    });

    test('a disabled type gives no card', () {
      expect(
        bookedWishRemovedCards(
          removals: [removal(1)],
          definition: null,
          withOpenList: {1},
        ),
        isEmpty,
      );
    });
  });

  group('receiptRequestCards', () {
    test('gives one card per waiting request, keyed by its sending', () {
      final sentAt = DateTime.utc(2026, 12, 1, 9);
      final cards = receiptRequestCards(
        requests: [receiptRequest('r1', requestedAt: sentAt)],
        definition: receiptRequestDef,
      );

      expect(cards.single.type, 'receipt_request');
      expect(
        cards.single.stateKey,
        'receipt_request:r1-${sentAt.millisecondsSinceEpoch ~/ 1000}@2026',
      );
      expect(
        (cards.single.content as ReceiptRequestToAnswer).request.id,
        'r1',
      );
      expect(cards.single.eventAt, sentAt);
      expect(cards.single.dismissable, isTrue);
    });

    test('a request sent again is a new card', () {
      final first = receiptRequestCards(
        requests: [receiptRequest('r1')],
        definition: receiptRequestDef,
      ).single;
      final again = receiptRequestCards(
        requests: [
          receiptRequest('r1', requestedAt: DateTime.utc(2026, 12, 5)),
        ],
        definition: receiptRequestDef,
      ).single;

      expect(again.stateKey, isNot(first.stateKey));
    });

    test('answered requests and unreadable wishes give no card', () {
      final cards = receiptRequestCards(
        requests: [
          receiptRequest(
            'answered',
            answer: ReceiptAnswer.notReceived,
            answeredAt: DateTime.utc(2026, 12, 2),
          ),
          receiptRequest('no-wish', wishName: null, wishlistId: null),
        ],
        definition: receiptRequestDef,
      );

      expect(cards, isEmpty);
    });

    test('a disabled type gives no card', () {
      expect(
        receiptRequestCards(
          requests: [receiptRequest('r1')],
          definition: null,
        ),
        isEmpty,
      );
    });
  });

  group('pushPermissionCards', () {
    final definition = def('push_permission');

    test('gives a hideable card only while the permission was never asked', () {
      final cards = pushPermissionCards(
        status: PushPermissionStatus.notAsked,
        nextFriend: fakeFriendAppUser1,
        definition: definition,
      );

      expect(cards, hasLength(1));
      expect(cards.single.type, 'push_permission');
      expect(cards.single.stateKey, 'push_permission');
      expect(cards.single.dismissable, isTrue);
      final content = cards.single.content as PushPermissionCard;
      expect(content.friendId, fakeFriendAppUser1.user.id);
      expect(content.friendPseudo, fakeFriendAppUser1.profile.pseudo);
    });

    test('gives nothing once granted or denied, or without a definition', () {
      for (final status in [
        PushPermissionStatus.granted,
        PushPermissionStatus.denied,
      ]) {
        expect(
          pushPermissionCards(status: status, definition: definition),
          isEmpty,
        );
      }
      expect(
        pushPermissionCards(
          status: PushPermissionStatus.notAsked,
          definition: null,
        ),
        isEmpty,
      );
    });
  });

  group('privateNameCards', () {
    final definition = def('private_name', params: {'last_day': '2027-01-31'});

    test('gives a hideable card to a user with a friend and no private name',
        () {
      final cards = privateNameCards(
        hasPrivateName: false,
        friendCount: 1,
        definition: definition,
        now: DateTime(2026, 12, 20, 10),
      );

      expect(cards, hasLength(1));
      expect(cards.single.type, 'private_name');
      expect(cards.single.stateKey, 'private_name');
      expect(cards.single.dismissable, isTrue);
      expect(cards.single.content, isA<PrivateNameAnnouncement>());
      expect(cards.single.lastDay, DateTime(2027, 1, 31));
    });

    test(
        'gives nothing with a private name, without friends, or without a '
        'definition', () {
      final now = DateTime(2026, 12, 20, 10);
      expect(
        privateNameCards(
          hasPrivateName: true,
          friendCount: 3,
          definition: definition,
          now: now,
        ),
        isEmpty,
      );
      expect(
        privateNameCards(
          hasPrivateName: false,
          friendCount: 0,
          definition: definition,
          now: now,
        ),
        isEmpty,
      );
      expect(
        privateNameCards(
          hasPrivateName: false,
          friendCount: 1,
          definition: null,
          now: now,
        ),
        isEmpty,
      );
    });

    test('is still there on its last day, gone the day after', () {
      List<HomeCardCandidate> at(DateTime now) => privateNameCards(
            hasPrivateName: false,
            friendCount: 1,
            definition: definition,
            now: now,
          );

      expect(at(DateTime(2027, 1, 31, 23, 59)), hasLength(1));
      expect(at(DateTime(2027, 2, 1, 0, 1)), isEmpty);
    });

    test('has no end without a valid last day', () {
      for (final params in [
        const <String, dynamic>{},
        {'last_day': 'soon'},
        {'last_day': 20270131},
      ]) {
        final cards = privateNameCards(
          hasPrivateName: false,
          friendCount: 1,
          definition: def('private_name', params: params),
          now: DateTime(2030, 6, 2),
        );
        expect(cards, hasLength(1), reason: '$params');
        expect(cards.single.lastDay, isNull);
      }
    });
  });

  group('nextFriendBirthday', () {
    final now = DateTime(2026, 10, 28, 10);

    test('is the friend whose birthday comes first', () {
      final friend = nextFriendBirthday(
        friends: [fakeFriendAppUser1, fakeFriendAppUser2],
        birthdays: {
          fakeFriendAppUser1.user.id: const Birthday(month: 12, day: 1),
          fakeFriendAppUser2.user.id: const Birthday(month: 11, day: 8),
        },
        now: now,
      );

      expect(friend, fakeFriendAppUser2);
    });

    test('skips the birthdays the server no longer announces (7 days or less)',
        () {
      final friend = nextFriendBirthday(
        friends: [fakeFriendAppUser1, fakeFriendAppUser2],
        birthdays: {
          // Today, in 3 days: too late. Friend 2 comes later.
          fakeFriendAppUser1.user.id: const Birthday(month: 10, day: 31),
          fakeFriendAppUser2.user.id: const Birthday(month: 12, day: 1),
        },
        now: now,
      );

      expect(friend, fakeFriendAppUser2);
    });

    test('keeps a birthday in 8 days, drops one in 7 and one today', () {
      AppUser? friendFor(Birthday birthday) => nextFriendBirthday(
            friends: [fakeFriendAppUser1],
            birthdays: {fakeFriendAppUser1.user.id: birthday},
            now: now,
          );

      expect(
        friendFor(const Birthday(month: 11, day: 5)),
        fakeFriendAppUser1,
      );
      expect(friendFor(const Birthday(month: 11, day: 4)), isNull);
      expect(friendFor(const Birthday(month: 10, day: 28)), isNull);
    });

    test('is null without a known birthday among the friends', () {
      expect(
        nextFriendBirthday(
          friends: [fakeFriendAppUser1],
          birthdays: const {},
          now: now,
        ),
        isNull,
      );
    });
  });

  group('wishlistInvitationCards', () {
    WishlistInvitation invitation(int wishlistId) => WishlistInvitation(
          id: 'row-$wishlistId',
          wishlistId: wishlistId,
          wishlistName: 'Crémaillère',
          wishlistColor: '#FFAA00',
          ownerId: 'romain',
          ownerPseudo: 'Romain',
          createdAt: DateTime.utc(2026, 11, wishlistId),
        );

    test(
        'gives one card per invitation, keyed by the wishlist, that cannot be '
        'hidden', () {
      final cards = wishlistInvitationCards(
        invitations: [invitation(3), invitation(5)],
        definition: def('wishlist_invitation'),
      );

      expect(cards.map((c) => c.stateKey), [
        'wishlist_invitation:3',
        'wishlist_invitation:5',
      ]);
      expect(cards.first.type, 'wishlist_invitation');
      expect(cards.every((c) => !c.dismissable), isTrue);
      expect(cards.first.eventAt, DateTime.utc(2026, 11, 3));
      expect(
        (cards.first.content as WishlistInvitationReceived)
            .invitation
            .wishlistId,
        3,
      );
    });

    test('a disabled type gives no card', () {
      expect(
        wishlistInvitationCards(
          invitations: [invitation(3)],
          definition: null,
        ),
        isEmpty,
      );
    });
  });

  group('receiptConfirmedCards', () {
    final answeredAt = DateTime(2026, 12, 3, 18);

    BookedWishWithDetails withRequest(ReceiptRequest? request) {
      return fakeBookedWish1.copyWith(receiptRequest: request);
    }

    List<HomeCardCandidate> build(
      DateTime at,
      List<BookedWishWithDetails> bookings,
    ) {
      return receiptConfirmedCards(
        bookings: bookings,
        definition: receiptConfirmedDef,
        now: at,
      );
    }

    test('a gift confirmed within `days` days gives a card', () {
      final booking = withRequest(
        receiptRequest(
          'r1',
          answer: ReceiptAnswer.received,
          answeredAt: answeredAt,
        ),
      );
      final cards = build(DateTime(2026, 12, 5), [booking]);

      expect(cards.single.type, 'receipt_confirmed');
      expect(cards.single.stateKey, 'receipt_confirmed:r1@2026');
      expect((cards.single.content as ReceiptConfirmed).booking, booking);
      expect(cards.single.eventAt, answeredAt);
      expect(cards.single.lastDay, DateTime(2026, 12, 10));
    });

    test('nothing after `days` days', () {
      final booking = withRequest(
        receiptRequest(
          'r1',
          answer: ReceiptAnswer.received,
          answeredAt: answeredAt,
        ),
      );

      expect(build(DateTime(2026, 12, 10, 19), [booking]), isEmpty);
    });

    test('nothing without a "received" answer', () {
      final bookings = [
        withRequest(null),
        withRequest(receiptRequest('waiting')),
        withRequest(
          receiptRequest(
            'not-yet',
            answer: ReceiptAnswer.notReceived,
            answeredAt: answeredAt,
          ),
        ),
      ];

      expect(build(DateTime(2026, 12, 5), bookings), isEmpty);
    });

    test('a disabled type gives no card', () {
      final booking = withRequest(
        receiptRequest(
          'r1',
          answer: ReceiptAnswer.received,
          answeredAt: answeredAt,
        ),
      );

      expect(
        receiptConfirmedCards(
          bookings: [booking],
          definition: null,
          now: DateTime(2026, 12, 5),
        ),
        isEmpty,
      );
    });
  });

  group('removalsWithOpenList', () {
    final open = wishlist(1, 'Liste');

    // The public wishlists of the owner, [friend] or not.
    Set<int> build(List<Wishlist> lists, {bool friend = true}) {
      return removalsWithOpenList(
        removals: [removal(1)],
        friendIds: friend ? const {'owner'} : const {},
        publicWishlists: {'owner': lists},
        now: now,
      );
    }

    test('a friend with an open wishlist keeps the button', () {
      expect(build([open]), {1});
    });

    test('an end date today or later is still open', () {
      expect(build([open.copyWith(endDate: DateTime(2026, 10, 30))]), {1});
    });

    test('someone who is no longer a friend loses the button', () {
      expect(build([open], friend: false), isEmpty);
    });

    test('a closed wishlist loses the button', () {
      expect(build([open.copyWith(isClosed: true)]), isEmpty);
    });

    test('an end date in the past loses the button', () {
      expect(build([open.copyWith(endDate: DateTime(2026, 10, 29))]), isEmpty);
    });

    test('a wishlist no longer visible (archived, private) loses it', () {
      expect(build(const []), isEmpty);
      expect(
        removalsWithOpenList(
          removals: [removal(1)],
          friendIds: const {'owner'},
          publicWishlists: const {},
          now: now,
        ),
        isEmpty,
      );
    });

    test('another open wishlist is not the one of the wish', () {
      expect(build([wishlist(2, 'Autre')]), isEmpty);
    });
  });

  group('friendAcceptedCards', () {
    List<HomeCardCandidate> build(Duration ago) {
      return friendAcceptedCards(
        accepted: [(friend: friend, acceptedAt: now.subtract(ago))],
        definition: acceptedDef,
        now: now,
      );
    }

    test('accepted 2 days ago gives a card', () {
      final cards = build(const Duration(days: 2));

      expect(cards.single.type, 'friend_accepted');
      expect(cards.single.stateKey, 'friend_accepted:$friendId@2026');
      final content = cards.single.content as FriendAccepted;
      expect(content.friend, friend);
    });

    test('a new acceptance the next year is another card', () {
      final cards = friendAcceptedCards(
        accepted: [(friend: friend, acceptedAt: DateTime(2027, 1, 2))],
        definition: acceptedDef,
        now: DateTime(2027, 1, 3),
      );

      expect(cards.single.stateKey, 'friend_accepted:$friendId@2027');
    });

    test('accepted 8 days ago with days = 7 gives nothing', () {
      expect(build(const Duration(days: 8)), isEmpty);
    });

    test('a disabled type gives no card', () {
      expect(
        friendAcceptedCards(
          accepted: [(friend: friend, acceptedAt: now)],
          definition: null,
          now: now,
        ),
        isEmpty,
      );
    });
  });

  group('christmasCards', () {
    List<HomeCardCandidate> build(
      DateTime at, [
      List<Wishlist> wishlists = const [],
    ]) {
      return christmasCards(
        wishlists: wishlists,
        userId: fakeCurrentUserId,
        definition: christmasDef,
        now: at,
      );
    }

    test('November 26 (29 days ahead) gives a light card', () {
      final cards = build(DateTime(2026, 11, 26, 9));

      expect(cards.single.type, 'christmas');
      expect(cards.single.tone, HomeCardTone.light);
      expect(cards.single.stateKey, 'christmas@2026');
      expect(cards.single.eventAt, DateTime(2026, 12, 25));
      expect(cards.single.lastDay, DateTime(2026, 12, 25));
      expect((cards.single.content as Christmas).days, 29);
    });

    test('December 20 gives a highlighted card', () {
      expect(
        build(DateTime(2026, 12, 20, 9)).single.tone,
        HomeCardTone.highlighted,
      );
    });

    test('Christmas day gives a card when a Christmas wishlist is found', () {
      final christmas = wishlist(2, 'Noël 2026');
      final cards = build(DateTime(2026, 12, 25, 9), [christmas]);

      final content = cards.single.content as Christmas;
      expect(content.days, 0);
      expect(content.wishlist, christmas);
    });

    test(
        'Christmas day without a Christmas list but an open one still gives it',
        () {
      final cards = build(DateTime(2026, 12, 25, 9), [wishlist(1, 'Vacances')]);

      final content = cards.single.content as Christmas;
      expect(content.days, 0);
      expect(content.wishlist, isNull);
    });

    test('Christmas day without an open own wishlist gives nothing', () {
      final day = DateTime(2026, 12, 25, 9);
      expect(build(day), isEmpty);
      expect(
        build(day, [wishlist(1, 'Vacances', isClosed: true)]),
        isEmpty,
      );
      expect(
        build(day, [wishlist(1, 'Vacances', owner: 'other')]),
        isEmpty,
      );
    });

    test('December 24 without a Christmas wishlist still gives the card', () {
      final content =
          build(DateTime(2026, 12, 24, 9)).single.content as Christmas;

      expect(content.days, 1);
      expect(content.wishlist, isNull);
    });

    test('December 26 gives nothing', () {
      expect(build(DateTime(2026, 12, 26, 9)), isEmpty);
    });

    test('too early gives nothing', () {
      expect(build(DateTime(2026, 11, 20, 9)), isEmpty);
    });

    test('the Christmas wishlist is found by its name, else null', () {
      final christmas = wishlist(2, 'Noël 2026');
      final found = build(
        DateTime(2026, 12, 1, 9),
        [wishlist(1, 'Vacances'), christmas],
      );
      final missing =
          build(DateTime(2026, 12, 1, 9), [wishlist(1, 'Vacances')]);

      expect((found.single.content as Christmas).wishlist, christmas);
      expect((missing.single.content as Christmas).wishlist, isNull);
    });

    test('a Christmas wishlist of another user is ignored', () {
      final cards = christmasCards(
        wishlists: [wishlist(2, 'Noël 2026')],
        userId: 'someone-else',
        definition: christmasDef,
        now: DateTime(2026, 12, 1, 9),
      );

      expect((cards.single.content as Christmas).wishlist, isNull);
    });

    test('a disabled type gives no card', () {
      expect(
        christmasCards(
          wishlists: const [],
          userId: fakeCurrentUserId,
          definition: null,
          now: DateTime(2026, 12),
        ),
        isEmpty,
      );
    });
  });

  group('onboardingCards', () {
    List<HomeCardCandidate> build({
      int wishlistCount = 1,
      int friendCount = 1,
      bool hasBirthday = false,
      bool hasAvatar = false,
      Map<String, CardState> states = const {},
    }) {
      return onboardingCards(
        wishlistCount: wishlistCount,
        friendCount: friendCount,
        hasBirthday: hasBirthday,
        hasAvatar: hasAvatar,
        states: states,
        definition: onboardingDef,
        now: now,
      );
    }

    CardState state(
      String key, {
      DateTime? lastShownAt,
      DateTime? dismissedAt,
    }) {
      return CardState(
        cardKey: key,
        shownCount: 1,
        lastShownAt: lastShownAt,
        dismissedAt: dismissedAt,
      );
    }

    OnboardingStep step(List<HomeCardCandidate> cards) =>
        (cards.single.content as Onboarding).step;

    test('no wishlist gives step 1, which cannot be dismissed', () {
      final cards = build(wishlistCount: 0);

      expect(step(cards), OnboardingStep.firstWishlist);
      expect(cards.single.type, 'onboarding');
      expect(cards.single.dismissable, isFalse);
      expect(cards.single.stateKey, 'onboarding:firstWishlist');
    });

    test('a wishlist and no friend gives step 2, not dismissable', () {
      final cards = build(friendCount: 0);

      expect(step(cards), OnboardingStep.firstFriend);
      expect(cards.single.dismissable, isFalse);
    });

    test('an old account with wishlists and friends still gets step 3', () {
      // No account-age gate: everyone missing a birthday sees it once.
      final cards = build(wishlistCount: 6, friendCount: 12);

      expect(step(cards), OnboardingStep.birthday);
    });

    test('a wishlist, a friend and no birthday gives step 3', () {
      final cards = build();

      expect(step(cards), OnboardingStep.birthday);
      expect(cards.single.dismissable, isTrue);
      expect(cards.single.stateKey, 'onboarding:birthday');
    });

    test('a dismissed birthday step leaves step 4 when there is no photo', () {
      final cards = build(
        states: {
          'onboarding:birthday': state(
            'onboarding:birthday',
            dismissedAt: now,
          ),
        },
      );

      expect(step(cards), OnboardingStep.photo);
      expect(cards.single.stateKey, 'onboarding:photo');
    });

    test('a birthday set leaves step 4', () {
      expect(step(build(hasBirthday: true)), OnboardingStep.photo);
    });

    test('the optional steps end 48 hours after the window opened', () {
      final cards = build(
        states: {
          'onboarding:optional_window': state(
            'onboarding:optional_window',
            lastShownAt: now.subtract(const Duration(hours: 49)),
          ),
        },
      );

      expect(cards, isEmpty);
    });

    test('the optional steps stay inside the window', () {
      final cards = build(
        states: {
          'onboarding:optional_window': state(
            'onboarding:optional_window',
            lastShownAt: now.subtract(const Duration(hours: 47)),
          ),
        },
      );

      expect(step(cards), OnboardingStep.birthday);
    });

    test('the window does not hide steps 1 and 2', () {
      final cards = build(
        wishlistCount: 0,
        states: {
          'onboarding:optional_window': state(
            'onboarding:optional_window',
            lastShownAt: now.subtract(const Duration(days: 10)),
          ),
        },
      );

      expect(step(cards), OnboardingStep.firstWishlist);
    });

    test('a dismissed photo step is not shown', () {
      final cards = build(
        hasBirthday: true,
        states: {
          'onboarding:photo': state('onboarding:photo', dismissedAt: now),
        },
      );

      expect(cards, isEmpty);
    });

    test('everything filled in gives nothing', () {
      expect(build(hasBirthday: true, hasAvatar: true), isEmpty);
    });

    test('a disabled type gives no card', () {
      expect(
        onboardingCards(
          wishlistCount: 0,
          friendCount: 0,
          hasBirthday: false,
          hasAvatar: false,
          states: const {},
          definition: null,
          now: now,
        ),
        isEmpty,
      );
    });
  });

  group('staleWishlistCandidates', () {
    List<HomeCardCandidate> build(
      List<Wishlist> wishlists,
      Map<int, DateTime> lastActivity, {
      HomeCardDefinition? definition,
    }) {
      return staleWishlistCandidates(
        wishlists: wishlists,
        lastActivity: lastActivity,
        definition: definition ?? staleDef,
        now: now,
      );
    }

    DateTime daysAgo(int days) =>
        DateTime(now.year, now.month, now.day - days, 15);

    test('a list idle for 95 days gives a card', () {
      final cards = build([wishlist(1, 'Anniversaire')], {1: daysAgo(95)});

      expect(cards.single.type, 'stale_wishlist');
      expect(cards.single.stateKey, 'stale_wishlist:1');
      expect(cards.single.tone, HomeCardTone.light);
      expect(cards.single.isQueue, isTrue);
      final content = cards.single.content as StaleWishlist;
      expect(content.wishlist.id, 1);
      expect(content.monthsIdle, 3);
    });

    test('90 days is enough, 85 is not', () {
      expect(build([wishlist(1, 'A')], {1: daysAgo(90)}), hasLength(1));
      expect(build([wishlist(1, 'A')], {1: daysAgo(85)}), isEmpty);
    });

    test('every idle list gives a card, the oldest first', () {
      final cards = build(
        [wishlist(1, 'A'), wishlist(2, 'B'), wishlist(3, 'C')],
        {1: daysAgo(120), 2: daysAgo(400), 3: daysAgo(100)},
      );

      expect(
        cards.map((card) => card.stateKey),
        ['stale_wishlist:2', 'stale_wishlist:1', 'stale_wishlist:3'],
      );
      expect((cards.first.content as StaleWishlist).monthsIdle, 13);
    });

    test('two lists idle the same day: the smaller id comes first', () {
      final cards = build(
        [wishlist(5, 'A'), wishlist(4, 'B')],
        {5: daysAgo(200), 4: daysAgo(200)},
      );

      expect(cards.first.stateKey, 'stale_wishlist:4');
    });

    test('a list without a known activity is ignored', () {
      expect(build([wishlist(1, 'A')], {2: daysAgo(200)}), isEmpty);
    });

    test('a closed list is ignored', () {
      expect(
        build([wishlist(1, 'A', isClosed: true)], {1: daysAgo(200)}),
        isEmpty,
      );
    });

    test('a disabled type gives nothing', () {
      expect(
        staleWishlistCandidates(
          wishlists: [wishlist(1, 'A')],
          lastActivity: {1: daysAgo(200)},
          definition: null,
          now: now,
        ),
        isEmpty,
      );
    });
  });

  group('yearRecapYear', () {
    test('from December 26, the year that ends', () {
      expect(yearRecapYear(yearRecapDef, DateTime(2026, 12, 26)), 2026);
      expect(yearRecapYear(yearRecapDef, DateTime(2026, 12, 31, 23)), 2026);
    });

    test('until January 15, still the year before', () {
      expect(yearRecapYear(yearRecapDef, DateTime(2027)), 2026);
      expect(yearRecapYear(yearRecapDef, DateTime(2027, 1, 15, 23)), 2026);
    });

    test('nothing before Christmas is over nor after the window', () {
      expect(yearRecapYear(yearRecapDef, DateTime(2026, 12)), isNull);
      expect(yearRecapYear(yearRecapDef, DateTime(2026, 12, 25, 23)), isNull);
      expect(yearRecapYear(yearRecapDef, DateTime(2027, 1, 16)), isNull);
      expect(yearRecapYear(yearRecapDef, DateTime(2027, 6)), isNull);
    });

    test('without start and end, the default window', () {
      // The params of 1.1.0, before the migration
      final old = def('year_recap', params: {'month': 12});

      expect(yearRecapYear(old, DateTime(2026, 12, 10)), isNull);
      expect(yearRecapYear(old, DateTime(2026, 12, 28)), 2026);
      expect(yearRecapYear(old, DateTime(2027, 1, 15)), 2026);
    });

    test('a window in January only, for the year before', () {
      final january = def(
        'year_recap',
        params: {
          'start': [1, 2],
          'end': [1, 31],
        },
      );

      expect(yearRecapYear(january, DateTime(2027, 1, 10)), 2026);
      expect(yearRecapYear(january, DateTime(2027)), isNull);
      expect(yearRecapYear(january, DateTime(2026, 12, 28)), isNull);
    });

    test('a window in December only, for the year that ends', () {
      final december = def(
        'year_recap',
        params: {
          'start': [12, 1],
          'end': [12, 31],
        },
      );

      expect(yearRecapYear(december, DateTime(2026, 12, 10)), 2026);
      expect(yearRecapYear(december, DateTime(2026, 11, 30)), isNull);
      expect(yearRecapYear(december, DateTime(2027)), isNull);
    });

    test('a disabled type has no window', () {
      expect(yearRecapYear(null, DateTime(2026, 12, 28)), isNull);
    });
  });

  group('yearRecapCards', () {
    final afterChristmas = DateTime(2026, 12, 27, 9);
    final recap = fakeYearRecap(
      stats: const YearRecapStats(received: 3, offered: 2),
    );

    test('a dark card on December 27 with received and offered wishes', () {
      final cards = yearRecapCards(
        recap: recap,
        definition: yearRecapDef,
        now: afterChristmas,
      );

      expect(cards.single.type, 'year_recap');
      expect(cards.single.stateKey, 'year_recap@2026');
      expect(cards.single.tone, HomeCardTone.dark);
      expect((cards.single.content as YearRecap).recap, recap);
      // Gone after January 15: "Later" past it would act as a hide.
      expect(cards.single.lastDay, DateTime(2027, 1, 15));
    });

    test('in January, the same card for the year that ended', () {
      final cards = yearRecapCards(
        recap: recap,
        definition: yearRecapDef,
        now: DateTime(2027, 1, 10, 9),
      );

      // Same key as in December: a card hidden then stays hidden
      expect(cards.single.stateKey, 'year_recap@2026');
      expect(cards.single.lastDay, DateTime(2027, 1, 15));
    });

    test('nothing before Christmas is over', () {
      expect(
        yearRecapCards(
          recap: recap,
          definition: yearRecapDef,
          now: DateTime(2026, 12, 25, 23),
        ),
        isEmpty,
      );
    });

    test('the window comes from the definition', () {
      final cards = yearRecapCards(
        recap: recap,
        definition: def(
          'year_recap',
          params: {
            'start': [12, 1],
            'end': [12, 31],
          },
        ),
        now: DateTime(2026, 12, 10),
      );

      expect(cards.single.lastDay, DateTime(2026, 12, 31));
    });

    test('nothing without any activity in the year', () {
      expect(
        yearRecapCards(
          recap: fakeYearRecap(),
          definition: yearRecapDef,
          now: afterChristmas,
        ),
        isEmpty,
      );
    });

    test('a disabled type gives nothing', () {
      expect(
        yearRecapCards(recap: recap, definition: null, now: afterChristmas),
        isEmpty,
      );
    });
  });

  group('hideUntil', () {
    final definitions = {
      'friend_birthday': friendBirthdaySoon,
      'christmas': christmasDef,
      'booked_reminder': bookedReminderDef,
      'stale_wishlist': staleDef,
    };

    test('a friend birthday at 20 days comes back at 7 days', () {
      final date = DateTime(now.year, now.month, now.day + 20);
      final cards = friendBirthdayCards(
        friends: [friend],
        birthdays: {friendId: Birthday(month: date.month, day: date.day)},
        today: friendBirthdayToday,
        soon: friendBirthdaySoon,
        now: now,
      );

      expect(
        hideUntil(cards.single, definitions, now),
        DateTime(date.year, date.month, date.day - 7),
      );
    });

    test('Christmas at 20 days comes back at 7 days', () {
      final at = DateTime(2026, 12, 5, 9);
      final cards = christmasCards(
        wishlists: const [],
        userId: fakeCurrentUserId,
        definition: christmasDef,
        now: at,
      );

      expect(hideUntil(cards.single, definitions, at), DateTime(2026, 12, 18));
    });

    test('a stale wishlist comes back in 60 days', () {
      final cards = staleWishlistCandidates(
        wishlists: [wishlist(1, 'A')],
        lastActivity: {1: on(2026, 1, 1)},
        definition: staleDef,
        now: now,
      );

      expect(
        hideUntil(cards.single, definitions, now),
        DateTime(2026, 12, 29, 10),
      );
    });

    test('any type whose definition has reminder_days comes back', () {
      final eventAt = DateTime(2026, 12, 25);
      final card = HomeCardCandidate(
        type: 'some_event',
        stateKey: 'some_event@2026',
        content: const Christmas(20, null),
        eventAt: eventAt,
      );
      final at = DateTime(2026, 12, 5, 9);

      expect(
        hideUntil(
          card,
          {
            'some_event': def(
              'some_event',
              params: {
                'reminder_days': [30, 7],
              },
            ),
          },
          at,
        ),
        DateTime(2026, 12, 18),
      );
    });

    test('a booked reminder is hidden for good', () {
      final cards = bookedReminderCards(
        bookings: [fakeBookedWish2],
        birthdays: const {},
        definition: bookedReminderDef,
        christmas: christmasDef,
        now: DateTime(2026, 12, 15),
      );

      expect(hideUntil(cards.single, definitions, now), isNull);
    });
  });
}
