import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/utils/app_user_utils.dart';

import '../../fixtures/fake_data.dart';

void main() {
  group('sortAppUsersByName', () {
    test('sorts by pseudo by default', () {
      final sorted =
          sortAppUsersByName([fakeFriendAppUser2, fakeFriendAppUser1]);

      expect(sorted, [fakeFriendAppUser1, fakeFriendAppUser2]);
    });

    test('ignores case and accents in the names shown', () {
      final names = {
        fakeFriendAppUser1.user.id: 'zoé',
        fakeFriendAppUser2.user.id: 'Élodie',
        fakePendingAppUser.user.id: 'adam',
      };

      final sorted = sortAppUsersByName(
        [fakeFriendAppUser1, fakeFriendAppUser2, fakePendingAppUser],
        nameOf: (user) => names[user.user.id]!,
      );

      expect(
        sorted.map((user) => names[user.user.id]),
        ['adam', 'Élodie', 'zoé'],
      );
    });
  });
}
