import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/avatar_service.dart';
import 'package:wishlist/shared/widgets/avatar/app_avatar.dart';
import 'package:wishlist/shared/widgets/avatar/stacked_avatars.dart';

import '../../../pump_app.dart';

class MockAvatarService extends Mock implements AvatarService {}

void main() {
  testWidgets('each avatar is centred in its border, on the row', (
    tester,
  ) async {
    final avatarService = MockAvatarService();
    when(() => avatarService.getAvatarUrl(any())).thenReturn('');
    await tester.pumpApp(
      const Center(
        child: StackedAvatars(avatarUrls: [null, null], size: 24),
      ),
      overrides: [avatarServiceProvider.overrideWithValue(avatarService)],
    );

    final stack = tester.getRect(find.byType(StackedAvatars));
    final avatars = find.byType(AppAvatar);
    expect(avatars, findsNWidgets(2));
    for (final avatar in avatars.evaluate()) {
      final rect = tester.getRect(find.byWidget(avatar.widget));
      // Inside a 2px border: as far from the top as from the bottom
      expect(rect.height, 20);
      expect(rect.top - stack.top, 2);
      expect(stack.bottom - rect.bottom, 2);
    }
  });
}
