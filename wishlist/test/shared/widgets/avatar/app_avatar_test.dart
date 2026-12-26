import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/avatar_service.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/widgets/app_cached_network_image.dart';
import 'package:wishlist/shared/widgets/avatar/app_avatar.dart';

import '../../../pump_app.dart';

class _MockAvatarService extends Mock implements AvatarService {}

void main() {
  late _MockAvatarService avatarService;

  setUp(() {
    avatarService = _MockAvatarService();
    when(() => avatarService.getAvatarUrl(any())).thenAnswer(
      (invocation) => invocation.positionalArguments.single as String? ?? '',
    );
  });

  Future<void> pump(WidgetTester tester, AppAvatar avatar) {
    return tester.pumpApp(
      InheritedCachedImageOverride(
        defaultImage: const ColoredBox(color: Colors.blue),
        child: Center(child: avatar),
      ),
      overrides: [avatarServiceProvider.overrideWithValue(avatarService)],
    );
  }

  /// The brown circle around the photo, or behind the default icon.
  Finder frame() => find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            switch (widget.decoration) {
              BoxDecoration(:final border?) =>
                border.top.color == AppColors.makara,
              BoxDecoration(:final color) => color == AppColors.makara,
              _ => false,
            },
      );

  group('AppAvatar.unframedPhoto', () {
    testWidgets('shows a photo without a frame', (tester) async {
      await pump(
        tester,
        const AppAvatar.unframedPhoto(
          avatarUrl: 'https://img.test/a.png',
          size: 40,
        ),
      );

      expect(find.byType(ClipOval), findsOneWidget);
      expect(frame(), findsNothing);
    });

    testWidgets('keeps the circle of the default avatar', (tester) async {
      for (final avatarUrl in [null, '']) {
        await pump(
          tester,
          AppAvatar.unframedPhoto(avatarUrl: avatarUrl, size: 40),
        );

        expect(find.byIcon(Icons.account_circle), findsOneWidget);
        expect(frame(), findsOneWidget);
      }
    });
  });

  testWidgets('frames a photo by default', (tester) async {
    await pump(
      tester,
      const AppAvatar(avatarUrl: 'https://img.test/a.png', size: 40),
    );

    expect(frame(), findsOneWidget);
  });
}
