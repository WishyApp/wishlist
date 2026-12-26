import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/avatar_service.dart';
import 'package:wishlist/shared/theme/colors.dart';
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

  testWidgets('the ring takes the colour of the surface', (tester) async {
    final avatarService = MockAvatarService();
    when(() => avatarService.getAvatarUrl(any())).thenReturn('');
    await tester.pumpApp(
      const Center(
        child: StackedAvatars(
          avatarUrls: [null, null, null, null],
          size: 24,
          borderColor: AppColors.gainsboro,
        ),
      ),
      overrides: [avatarServiceProvider.overrideWithValue(avatarService)],
    );

    // Three avatars and the "+X" badge
    final rings = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.border != null && d.shape == BoxShape.circle)
        .toList();
    expect(rings, hasLength(4));
    for (final ring in rings) {
      expect((ring.border! as Border).top.color, AppColors.gainsboro);
    }
  });
}
