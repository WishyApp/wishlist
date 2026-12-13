import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/profile.dart';
import 'package:wishlist/shared/utils/app_user_utils.dart';

AppUser _user(String pseudo) => AppUser(
      profile: Profile(id: pseudo, pseudo: pseudo),
      user: User(
        id: pseudo,
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00.000Z',
      ),
    );

List<String> _sorted(List<String> pseudos) => sortAppUsersByName(
      pseudos.map(_user),
    ).map((user) => user.profile.pseudo).toList();

void main() {
  group('sortAppUsersByName', () {
    test('ignores the case', () {
      expect(_sorted(['bob', 'Alice', 'Chloé']), ['Alice', 'bob', 'Chloé']);
    });

    test('ignores the accents', () {
      expect(
        _sorted(['Zoé', 'Émilie', 'Arthur', 'élodie', 'Inès', 'Ines']),
        ['Arthur', 'élodie', 'Émilie', 'Ines', 'Inès', 'Zoé'],
      );
    });

    test('puts the same letters in a fixed order, the plain one first', () {
      expect(_sorted(['Élodie', 'Elodie']), ['Elodie', 'Élodie']);
      expect(_sorted(['Elodie', 'Élodie']), ['Elodie', 'Élodie']);
    });

    test('sorts by the name given, ignoring case and accents', () {
      final names = {'u1': 'zoé', 'u2': 'Élodie', 'u3': 'adam'};

      final sorted = sortAppUsersByName(
        [_user('u1'), _user('u2'), _user('u3')],
        nameOf: (user) => names[user.user.id]!,
      );

      expect(sorted.map((user) => user.user.id), ['u3', 'u2', 'u1']);
    });

    test('asks each name once', () {
      var calls = 0;

      sortAppUsersByName(
        ['d', 'c', 'b', 'a'].map(_user),
        nameOf: (user) {
          calls++;
          return user.profile.pseudo;
        },
      );

      expect(calls, 4);
    });

    test('leaves the input untouched', () {
      final users = [_user('Zoé'), _user('Alice')];
      sortAppUsersByName(users);
      expect(users.map((u) => u.profile.pseudo), ['Zoé', 'Alice']);
    });
  });
}
