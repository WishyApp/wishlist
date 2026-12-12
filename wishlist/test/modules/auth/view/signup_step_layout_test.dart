import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/gen/assets.gen.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/auth/view/birthday_step_screen.dart';
import 'package:wishlist/modules/auth/view/pseudo_screen.dart';
import 'package:wishlist/modules/auth/view/widgets/signup_step_layout.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/widgets/birthday_picker.dart';
import 'package:wishlist/shared/widgets/illustrated_header.dart';

import '../../../fixtures/fake_providers.dart';
import '../../../fixtures/mock_supabase.dart';
import '../../../pump_app.dart';

void main() {
  testWidgets('the signup steps anchor their main button at the bottom',
      (tester) async {
    // iPhone 8
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final userService = MockUserService();

    Future<Rect> buttonRect(Widget screen) async {
      await tester.pumpRouterApp(
        '/',
        overrides: [
          ...pseudoScreenOverrides(),
          userServiceProvider.overrideWithValue(userService),
        ],
        routes: [GoRoute(path: '/', builder: (_, __) => screen)],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return tester.getRect(find.byType(PrimaryButton));
    }

    final pseudo = await buttonRect(const PseudoScreen());
    final birthday = await buttonRect(const BirthdayStepScreen());

    // 16 px of bottom padding under the button, on both steps
    expect(pseudo.bottom, 667 - 16);
    expect(birthday.bottom, 667 - 16);
  });

  testWidgets('the header sits at the top, the input right above the actions',
      (tester) async {
    // iPhone 13: room to spare between the two blocks
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final userService = MockUserService();

    Future<void> pump(Widget screen) async {
      await tester.pumpRouterApp(
        '/',
        overrides: [
          ...pseudoScreenOverrides(),
          userServiceProvider.overrideWithValue(userService),
        ],
        routes: [GoRoute(path: '/', builder: (_, __) => screen)],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await pump(const PseudoScreen());
    expect(tester.getTopLeft(find.byType(SvgPicture)).dy, 32);
    expect(
      tester.getBottomLeft(find.byType(TextFormField)).dy + 16,
      // The sign-out link, above the button
      tester.getTopLeft(find.byType(TextButton)).dy,
    );

    await pump(const BirthdayStepScreen());
    expect(tester.getTopLeft(find.byType(SvgPicture)).dy, 32);
    expect(
      tester.getBottomLeft(find.byType(BirthdayPicker)).dy + 16,
      tester.getTopLeft(find.byType(TextButton)).dy,
    );
  });

  testWidgets(
      'a secondary action moved above the header sits right on it, without '
      'a gap', (tester) async {
    // Small phone with large text (1.7x, no keyboard): the pseudo step moves
    // its sign-out link above the header. With a tall text, the step still
    // has free space to spread: it must go between the header and the input,
    // not above the header.
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.7;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpRouterApp(
      '/',
      overrides: [
        ...pseudoScreenOverrides(),
        userServiceProvider.overrideWithValue(MockUserService()),
      ],
      routes: [GoRoute(path: '/', builder: (_, __) => const PseudoScreen())],
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final link = tester.getRect(find.byType(TextButton));
    final illustration = tester.getRect(find.byType(SvgPicture));
    // Moved above the header: 667 < 400 x 1.7
    expect(link.top, 32);
    expect(illustration.top, link.bottom);
    // The free space went between the header and the field
    final explanation = find.text(AppLocalizationsFr().pseudoStepExplanation);
    expect(
      tester.getTopLeft(find.byType(TextFormField)).dy -
          tester.getBottomLeft(explanation).dy,
      greaterThan(24),
    );
  });

  testWidgets('the header is not remounted when the secondary action moves',
      (tester) async {
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> pump({required double minHeight}) => tester.pumpWidget(
          MaterialApp(
            home: SignupStepLayout(
              illustration: Assets.svg.birthday,
              title: 'Title',
              explanation: 'Explanation',
              input: const SizedBox(height: 56),
              primaryAction: const SizedBox(height: 48),
              secondaryAction: TextButton(
                onPressed: () {},
                child: const Text('Link'),
              ),
              secondaryActionOnTopBelowHeight: minHeight,
            ),
          ),
        );

    // Anchored above the main button
    await pump(minHeight: 100);
    expect(tester.takeException(), isNull);
    final header = tester.element(find.byType(IllustratedHeader));
    final linkTop = tester.getTopLeft(find.byType(TextButton)).dy;

    // Same screen, higher threshold: the link moves above the header
    await pump(minHeight: 2000);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byType(TextButton)).dy, lessThan(linkTop));
    expect(tester.element(find.byType(IllustratedHeader)), same(header));

    // And back
    await pump(minHeight: 100);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byType(TextButton)).dy, linkTop);
    expect(tester.element(find.byType(IllustratedHeader)), same(header));
  });

  testWidgets('the input is not remounted when the actions stop being anchored',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    Future<void> pump(Size size) async {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          home: SignupStepLayout(
            illustration: Assets.svg.birthday,
            title: 'Title',
            explanation: 'Explanation',
            input: const SizedBox(key: Key('input'), height: 56),
            primaryAction: const SizedBox(height: 48),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }

    // Anchored: actions pinned under the scrolling blocks
    await pump(const Size(375, 667));
    final input = tester.element(find.byKey(const Key('input')));

    // Landscape: too short to anchor, the actions scroll with the input
    await pump(const Size(667, 200));
    expect(tester.element(find.byKey(const Key('input'))), same(input));

    // And back
    await pump(const Size(375, 667));
    expect(tester.element(find.byKey(const Key('input'))), same(input));
  });

  testWidgets('on a very short screen, the whole step scrolls without overflow',
      (tester) async {
    // Landscape phone with the keyboard open: 200 px left for the step.
    // Portrait is locked on Android only, iOS rotates.
    tester.view
      ..physicalSize = const Size(640, 360)
      ..devicePixelRatio = 1
      ..viewInsets = const FakeViewPadding(bottom: 160);
    addTearDown(tester.view.reset);

    final userService = MockUserService();

    for (final screen in [
      const PseudoScreen(),
      const BirthdayStepScreen(),
    ]) {
      await tester.pumpRouterApp(
        '/',
        overrides: [
          ...pseudoScreenOverrides(),
          userServiceProvider.overrideWithValue(userService),
        ],
        routes: [GoRoute(path: '/', builder: (_, __) => screen)],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The actions are part of the scrolled content: reachable by scrolling
      await tester.scrollUntilVisible(
        find.byType(PrimaryButton),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final button = tester.getRect(find.byType(PrimaryButton));
      expect(button.top, greaterThanOrEqualTo(0));
      expect(button.bottom, lessThanOrEqualTo(360 - 160));

      final input = find.byType(
        screen is PseudoScreen ? TextFormField : BirthdayPicker,
      );
      await tester.scrollUntilVisible(
        input,
        -100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(input).top, greaterThanOrEqualTo(0));
    }
  });
}
