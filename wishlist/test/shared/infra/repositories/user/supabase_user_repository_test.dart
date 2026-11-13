import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/user/supabase_user_repository.dart';
import 'package:wishlist/shared/models/birthday.dart';
import 'package:wishlist/shared/models/profile.dart';

import '../../../../fixtures/mock_supabase.dart';

void main() {
  group('getCurrentUserEmail', () {
    test('is null, without throwing, when nobody is signed in', () {
      final session = FakeAuthSession();
      addTearDown(session.close);

      final repository = SupabaseUserRepository(session.client);

      expect(repository.getCurrentUserEmail(), isNull);
    });

    test('is the email of the signed-in user', () {
      final session = FakeAuthSession(userId: 'user-a', email: 'a@x.fr');
      addTearDown(session.close);

      expect(
        SupabaseUserRepository(session.client).getCurrentUserEmail(),
        'a@x.fr',
      );
    });

    test('is null when the signed-in account has no email', () {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);

      final repository = SupabaseUserRepository(session.client);

      expect(repository.getCurrentUserEmail(), isNull);
    });
  });

  group('getVisibleBirthdays', () {
    test('skips a malformed row without dropping the others', () async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      final table = _MockQueryBuilder();
      when(() => session.client.from('profile_birthdays'))
          .thenAnswer((_) => table);
      final rows = _FakeRows([
        {'profile_id': 'a', 'month': 3, 'day': 12},
        {'profile_id': 'b', 'month': 4, 'day': 31},
        {'profile_id': 'c', 'month': 'x', 'day': 1},
        {'profile_id': 'd', 'month': 13, 'day': 1},
        {'profile_id': null, 'month': 1, 'day': 1},
        {'profile_id': 'e', 'month': 2, 'day': 29},
      ]);
      when(() => table.select('profile_id, month, day'))
          .thenAnswer((_) => rows);

      final birthdays = await SupabaseUserRepository(session.client)
          .getVisibleBirthdays({'a', 'b', 'c', 'd', 'e'}.toISet());

      expect(birthdays, {
        'a': const Birthday(month: 3, day: 12),
        'e': const Birthday(month: 2, day: 29),
      });
      // Only the friends' rows are asked for
      expect(rows.filteredColumn, 'profile_id');
      expect(rows.filteredValues, unorderedEquals(['a', 'b', 'c', 'd', 'e']));
    });

    test('does not query anything without friends', () async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);

      final birthdays = await SupabaseUserRepository(session.client)
          .getVisibleBirthdays(const ISetConst({}));

      expect(birthdays, isEmpty);
      verifyNever(() => session.client.from(any()));
    });
  });

  group('createUserProfile', () {
    late FakeAuthSession session;
    late _MockQueryBuilder table;

    final profile = Profile(id: 'user-a', pseudo: 'Tanguy_M');
    const existingProfile = PostgrestException(
      message: 'duplicate key value violates unique constraint '
          '"profiles_pkey"',
      code: '23505',
    );
    const pseudoTaken = PostgrestException(
      message: 'duplicate key value violates unique constraint '
          '"profiles_pseudo_key"',
      code: '23505',
    );

    setUp(() {
      session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      table = _MockQueryBuilder();
      when(() => session.client.from('profiles')).thenAnswer((_) => table);
      when(() => session.auth.refreshSession())
          .thenAnswer((_) async => AuthResponse());
    });

    test('creates the profile and refreshes the session', () async {
      when(() => table.insert(any())).thenAnswer((_) => _FakeWrite());

      await SupabaseUserRepository(session.client).createUserProfile(profile);

      verify(() => table.insert(profile.toJson())).called(1);
      verifyNever(() => table.update(any()));
      verify(() => session.auth.refreshSession()).called(1);
    });

    test(
        'an existing profile takes the pseudo just typed, '
        'and the session is refreshed', () async {
      when(() => table.insert(any()))
          .thenAnswer((_) => _FakeWrite(error: existingProfile));
      final update = _FakeWrite();
      when(() => table.update(any())).thenAnswer((_) => update);

      await SupabaseUserRepository(session.client).createUserProfile(profile);

      verify(() => table.update({'pseudo': 'Tanguy_M'})).called(1);
      expect(update.filters, {'id': 'user-a'});
      verify(() => session.auth.refreshSession()).called(1);
    });

    test('an existing profile with a pseudo taken says so', () async {
      when(() => table.insert(any()))
          .thenAnswer((_) => _FakeWrite(error: existingProfile));
      when(() => table.update(any()))
          .thenAnswer((_) => _FakeWrite(error: pseudoTaken));

      await expectLater(
        SupabaseUserRepository(session.client).createUserProfile(profile),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having(
                (e) => e.userMessageKey,
                'userMessageKey',
                AppUserMessageKey.pseudoAlreadyExists,
              ),
        ),
      );
      verifyNever(() => session.auth.refreshSession());
    });

    test('a pseudo taken on creation says so, without updating', () async {
      when(() => table.insert(any()))
          .thenAnswer((_) => _FakeWrite(error: pseudoTaken));

      await expectLater(
        SupabaseUserRepository(session.client).createUserProfile(profile),
        throwsA(
          isA<AppException>().having(
            (e) => e.userMessageKey,
            'userMessageKey',
            AppUserMessageKey.pseudoAlreadyExists,
          ),
        ),
      );
      verifyNever(() => table.update(any()));
    });

    test('another database error keeps its own code and cause', () async {
      const rlsRefusal = PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      );
      when(() => table.insert(any()))
          .thenAnswer((_) => _FakeWrite(error: rlsRefusal));

      await expectLater(
        SupabaseUserRepository(session.client).createUserProfile(profile),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 42501)
              .having((e) => e.message, 'message', rlsRefusal.message)
              .having((e) => e.cause, 'cause', rlsRefusal),
        ),
      );
    });
  });
}

class _MockQueryBuilder extends Mock implements SupabaseQueryBuilder {}

// ignore: must_be_immutable
class _FakeRows extends Fake implements PostgrestFilterBuilder<PostgrestList> {
  _FakeRows(this._rows);
  final PostgrestList _rows;
  String? filteredColumn;
  List<dynamic>? filteredValues;

  @override
  PostgrestFilterBuilder<PostgrestList> inFilter(String column, List values) {
    filteredColumn = column;
    filteredValues = values;
    return this;
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(PostgrestList value) onValue, {
    Function? onError,
  }) =>
      Future.value(_rows).then(onValue, onError: onError);
}

/// An insert or update, resolving to null or failing with [error].
// ignore: must_be_immutable
class _FakeWrite extends Fake implements PostgrestFilterBuilder<dynamic> {
  _FakeWrite({this.error});
  final PostgrestException? error;
  final filters = <String, Object?>{};

  @override
  PostgrestFilterBuilder<dynamic> eq(String column, Object value) {
    filters[column] = value;
    return this;
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(dynamic value) onValue, {
    Function? onError,
  }) {
    final error = this.error;
    return (error == null
            ? Future<dynamic>.value()
            : Future<dynamic>.error(error))
        .then(onValue, onError: onError);
  }
}
