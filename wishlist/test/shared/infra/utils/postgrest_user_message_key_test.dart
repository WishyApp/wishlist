import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/utils/postgrest_user_message_key.dart';

void main() {
  group('userMessageKeyForPostgrestException', () {
    test('recognizes a wish received by others, which cannot be restored', () {
      const e = PostgrestException(
        message: wishReceivedByOthersMessage,
        code: 'P0001',
      );

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.wishReceivedByOthers,
      );
    });

    test(
        'should return inputTooLong when code is 23514 and message contains '
        '_max_length', () {
      const e = PostgrestException(
        message: 'violation of check constraint "some_max_length"',
        code: '23514',
      );

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.inputTooLong,
      );
    });

    test('recognizes a friend name refused by the database', () {
      const e = PostgrestException(
        message: 'new row for relation "profile_friend_names" violates check '
            'constraint "profile_friend_names_valid_name"',
        code: '23514',
      );

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.friendNameInvalid,
      );
    });

    test(
        'should return null when code is 23514 and message does not contain '
        '_max_length', () {
      const e = PostgrestException(
        message: 'other constraint violation',
        code: '23514',
      );

      expect(userMessageKeyForPostgrestException(e), isNull);
    });

    test(
        'should return pseudoAlreadyExists when code is 23505 and message '
        'contains pseudo', () {
      const e = PostgrestException(
        message: 'duplicate key value violates unique constraint '
            '"profiles_pseudo_key"',
        code: '23505',
      );

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.pseudoAlreadyExists,
      );
    });

    test(
        'should return null when code is 23505 and message does not contain '
        'pseudo', () {
      const e = PostgrestException(
        message: 'duplicate key value violates unique constraint "other_key"',
        code: '23505',
      );

      expect(userMessageKeyForPostgrestException(e), isNull);
    });

    test(
        'should return wishOverbooked when code is 23514 and message is '
        'wish_overbooked', () {
      const e = PostgrestException(message: 'wish_overbooked', code: '23514');

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.wishOverbooked,
      );
    });

    test(
        'should return wishQuantityBelowBooked when code is 23514 and message '
        'is wish_quantity_below_booked', () {
      const e = PostgrestException(
        message: 'wish_quantity_below_booked',
        code: '23514',
      );

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.wishQuantityBelowBooked,
      );
    });

    test(
        'should return the receipt request keys when code is 23514 and '
        'message is theirs', () {
      expect(
        userMessageKeyForPostgrestException(
          const PostgrestException(
            message: 'receipt_request_already_given',
            code: '23514',
          ),
        ),
        AppUserMessageKey.receiptRequestAlreadyGiven,
      );
      expect(
        userMessageKeyForPostgrestException(
          const PostgrestException(
            message: 'receipt_request_too_soon',
            code: '23514',
          ),
        ),
        AppUserMessageKey.receiptRequestTooSoon,
      );
      expect(
        userMessageKeyForPostgrestException(
          const PostgrestException(
            message: 'booking_already_received',
            code: '23514',
          ),
        ),
        AppUserMessageKey.bookingAlreadyReceived,
      );
      expect(
        userMessageKeyForPostgrestException(
          const PostgrestException(
            message: 'receipt_request_no_booking',
            code: '23514',
          ),
        ),
        isNull,
      );
    });

    test('should return null when code is null', () {
      const e = PostgrestException(
        message: 'something with _max_length',
      );

      expect(userMessageKeyForPostgrestException(e), isNull);
    });
  });
  group('collaboration errors', () {
    test('an invitation not found is no longer valid', () {
      const e = PostgrestException(
        message: 'Invitation not found',
        code: 'P0001',
      );

      expect(
        userMessageKeyForPostgrestException(e),
        AppUserMessageKey.invitationNoLongerValid,
      );
      expect(
        isInvitationNoLongerValid(
          AppException(
            statusCode: 400,
            userMessageKey: userMessageKeyForPostgrestException(e),
            cause: e,
          ),
        ),
        isTrue,
      );
    });

    test('another raised error is not recognized', () {
      const e = PostgrestException(
        message: 'p_accept must be true or false',
        code: 'P0001',
      );

      expect(userMessageKeyForPostgrestException(e), isNull);
    });

    test('a collaborator not found is already gone, wrapped or not', () {
      const e = PostgrestException(
        message: 'Collaborator not found or wishlist not owned by current user',
        code: 'P0001',
      );

      expect(isCollaboratorAlreadyGone(e), isTrue);
      expect(
        isCollaboratorAlreadyGone(AppException(statusCode: 400, cause: e)),
        isTrue,
      );
      expect(
        isCollaboratorAlreadyGone(
          const PostgrestException(message: 'denied', code: '42501'),
        ),
        isFalse,
      );
    });

    group('group gifts', () {
      const cases = {
        'group_gift_over_target': AppUserMessageKey.groupGiftOverTarget,
        'group_gift_received': AppUserMessageKey.groupGiftReceived,
        'group_gift_disabled': AppUserMessageKey.groupGiftDisabled,
        'wish_is_group_gift': AppUserMessageKey.wishIsGroupGift,
        'wish_has_bookings': AppUserMessageKey.wishHasBookings,
        'group_gift_has_contributions':
            AppUserMessageKey.groupGiftHasContributions,
        'group_gift_currency_locked': AppUserMessageKey.groupGiftCurrencyLocked,
        'group_gift_currency_changed':
            AppUserMessageKey.groupGiftCurrencyChanged,
      };

      for (final MapEntry(key: message, value: key) in cases.entries) {
        test('recognizes $message', () {
          final e = PostgrestException(message: message, code: '23514');

          expect(userMessageKeyForPostgrestException(e), key);
        });
      }

      test('only as a check violation', () {
        const e = PostgrestException(
          message: 'group_gift_over_target',
          code: 'P0001',
        );

        expect(userMessageKeyForPostgrestException(e), isNull);
      });
    });
  });
}
