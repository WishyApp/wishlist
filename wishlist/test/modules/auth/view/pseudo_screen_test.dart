import 'dart:async';

import 'package:adaptive_test/adaptive_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthState;
import 'package:wishlist/app/navigation/app_redirect.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/auth/view/pseudo_screen.dart';
import 'package:wishlist/shared/infra/auth_service.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/profile.dart';
import 'package:wishlist/shared/navigation/pseudo_creation_marker.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/theme.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../../fixtures/fake_providers.dart';
import '../../../fixtures/mock_supabase.dart';
import '../../../pump_app.dart';

class _MockAuthService extends Mock implements AuthService {}

class _FakeBuildContext extends Fake implements BuildContext {}

class _FakeWidgetRef extends Fake implements WidgetRef {}

/// The pseudo step and a stub sign-in screen, to see where signing out leads.
final _signOutRoutes = <RouteBase>[
  GoRoute(
    path: PseudoRoute().location,
    builder: (_, __) => const PseudoScreen(),
  ),
  GoRoute(
    path: AuthRoute().location,
    builder: (_, __) => const Text('sign-in'),
  ),
];

void main() {
  setUpAll(() {
    registerFallbackValue(const Profile(id: 'id', pseudo: 'pseudo'));
    registerFallbackValue(_FakeBuildContext());
    registerFallbackValue(_FakeWidgetRef());
  });

  group('sign out', () {
    testWidgets(
        'signs out like the settings and leads to the sign-in, the way out '
        'of a wrong account', (tester) async {
      final authService = _MockAuthService();
      when(() => authService.signOut(any(), any())).thenAnswer((_) async {});

      await tester.pumpRouterApp(
        PseudoRoute().location,
        routes: _signOutRoutes,
        overrides: [
          ...pseudoScreenOverrides(),
          authServiceProvider.overrideWithValue(authService),
        ],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppLocalizationsFr().pseudoStepSignOut));
      await tester.pumpAndSettle();

      verify(() => authService.signOut(any(), any())).called(1);
      expect(find.byType(PseudoScreen), findsNothing);
      expect(find.text('sign-in'), findsOneWidget);
    });

    testWidgets('a failure shows an error and keeps the step', (tester) async {
      final authService = _MockAuthService();
      when(() => authService.signOut(any(), any()))
          .thenThrow(Exception('boom'));

      await tester.pumpRouterApp(
        PseudoRoute().location,
        routes: _signOutRoutes,
        overrides: [
          ...pseudoScreenOverrides(),
          authServiceProvider.overrideWithValue(authService),
        ],
      );
      await tester.pumpAndSettle();

      final signOut = find.text(AppLocalizationsFr().pseudoStepSignOut);
      await tester.tap(signOut);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(PseudoScreen), findsOneWidget);
      expect(find.text(AppLocalizationsFr().genericError), findsOneWidget);
      // Can be tried again
      final button = tester.widget<TextButton>(
        find.ancestor(of: signOut, matching: find.byType(TextButton)),
      );
      expect(button.onPressed, isNotNull);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  setUp(pseudoCreationMarker.clear);

  testAdaptiveWidgets('$PseudoScreen golden test', (tester, variant) async {
    await tester.pumpRouterApp(
      PseudoRoute().location,
      windowConfig: variant,
      overrides: pseudoScreenOverrides(),
    );

    await tester.pumpAndSettle();

    await tester.expectGolden<PseudoScreen>(variant);
  });

  testWidgets('focuses the field on arrival, to bring the keyboard up',
      (tester) async {
    await tester.pumpRouterApp(
      PseudoRoute().location,
      overrides: pseudoScreenOverrides(),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('shows the illustration, the title and the explanation',
      (tester) async {
    final l10n = AppLocalizationsFr();
    await tester.pumpRouterApp(
      PseudoRoute().location,
      overrides: pseudoScreenOverrides(),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text(l10n.pseudoStepTitle), findsOneWidget);
    expect(find.text(l10n.pseudoStepExplanation), findsOneWidget);
  });

  testWidgets('fits a small screen with the keyboard open', (tester) async {
    // iPhone SE (1st gen) height, the smallest we support, with the keyboard
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1
      ..viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.reset);

    await tester.pumpRouterApp(
      PseudoRoute().location,
      overrides: pseudoScreenOverrides(),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // The button is anchored above the keyboard, no scrolling needed
    final button = tester.getRect(find.byType(PrimaryButton));
    expect(button.bottom, lessThanOrEqualTo(568 - 260));

    // The field is fully visible, above the button, without scrolling
    final field = tester.getRect(find.byType(TextFormField));
    expect(field.top, greaterThanOrEqualTo(0));
    expect(field.bottom, lessThanOrEqualTo(button.top));

    // The illustration is not pushed out of sight by the keyboard: it shrinks
    // to leave room, and at least half of it is on screen on arrival
    final illustration = tester.getRect(find.byType(SvgPicture));
    expect(illustration.height, 100);
    final visible = illustration.intersect(Offset.zero & const Size(320, 568));
    expect(visible.height, greaterThanOrEqualTo(illustration.height / 2));
    expect(illustration.top, lessThan(field.top));
  });

  testWidgets(
      'on a small screen with the keyboard, the sign-out link scrolls above '
      'the header and can be reached', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1
      ..viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.reset);
    final authService = _MockAuthService();
    when(() => authService.signOut(any(), any())).thenAnswer((_) async {});

    await tester.pumpRouterApp(
      PseudoRoute().location,
      routes: _signOutRoutes,
      overrides: [
        ...pseudoScreenOverrides(),
        authServiceProvider.overrideWithValue(authService),
      ],
    );
    await tester.pumpAndSettle();

    final signOut = find.text(AppLocalizationsFr().pseudoStepSignOut);
    expect(signOut, findsOneWidget);
    // Above the header, not anchored with the button
    expect(
      tester.getBottomLeft(signOut).dy,
      lessThan(tester.getTopLeft(find.byType(SvgPicture)).dy),
    );

    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();

    verify(() => authService.signOut(any(), any())).called(1);
  });

  testWidgets('in landscape, the sign-out link can be reached', (tester) async {
    // Landscape phone with the keyboard open: the whole step scrolls
    tester.view
      ..physicalSize = const Size(844, 390)
      ..devicePixelRatio = 1
      ..viewInsets = const FakeViewPadding(bottom: 190);
    addTearDown(tester.view.reset);
    final authService = _MockAuthService();
    when(() => authService.signOut(any(), any())).thenAnswer((_) async {});

    await tester.pumpRouterApp(
      PseudoRoute().location,
      routes: _signOutRoutes,
      overrides: [
        ...pseudoScreenOverrides(),
        authServiceProvider.overrideWithValue(authService),
      ],
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final signOut = find.text(AppLocalizationsFr().pseudoStepSignOut);
    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();

    verify(() => authService.signOut(any(), any())).called(1);
  });

  group('sign-out link slot', () {
    final signOut = find.text(AppLocalizationsFr().pseudoStepSignOut);

    /// Pumps the step on a [size] screen with [keyboard] px of keyboard,
    /// [topPadding] px of safe area and the given [textScale].
    Future<_MockAuthService> pump(
      WidgetTester tester, {
      required Size size,
      double keyboard = 0,
      double topPadding = 0,
      double textScale = 1,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1
        ..padding = FakeViewPadding(top: topPadding)
        ..viewPadding = FakeViewPadding(top: topPadding)
        ..viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final authService = _MockAuthService();
      when(() => authService.signOut(any(), any())).thenAnswer((_) async {});

      await tester.pumpRouterApp(
        PseudoRoute().location,
        routes: _signOutRoutes,
        overrides: [
          ...pseudoScreenOverrides(),
          authServiceProvider.overrideWithValue(authService),
        ],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return authService;
    }

    bool isOnTop(WidgetTester tester) =>
        tester.getBottomLeft(signOut).dy <=
        tester.getTopLeft(find.byType(SvgPicture)).dy;

    /// Scrolls to the link, checks it is on screen and taps it.
    Future<void> reachAndTap(
      WidgetTester tester,
      _MockAuthService authService,
      Size size, {
      double keyboard = 0,
    }) async {
      await tester.ensureVisible(signOut);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(signOut);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(size.height - keyboard));
      await tester.tap(signOut);
      await tester.pumpAndSettle();
      verify(() => authService.signOut(any(), any())).called(1);
    }

    for (final (textScale, onTop) in [(1.0, false), (2.0, true)]) {
      testWidgets(
          'with text at ${textScale}x on an iPhone 8, '
          '${onTop ? 'above the header' : 'above the button'}', (tester) async {
        const size = Size(375, 667);
        final authService = await pump(
          tester,
          size: size,
          textScale: textScale,
        );

        expect(isOnTop(tester), onTop);
        if (!onTop) {
          // Anchored between the field and the button
          expect(
            tester.getBottomLeft(signOut).dy,
            lessThan(tester.getTopLeft(find.byType(PrimaryButton)).dy),
          );
          expect(
            tester.getTopLeft(signOut).dy,
            greaterThan(tester.getBottomLeft(find.byType(TextFormField)).dy),
          );
        }
        await reachAndTap(tester, authService, size);
      });
    }

    testWidgets(
        'with text at 2x on a small screen with the keyboard, above the '
        'header and reachable', (tester) async {
      const size = Size(320, 568);
      final authService = await pump(
        tester,
        size: size,
        keyboard: 260,
        textScale: 2,
      );

      expect(isOnTop(tester), isTrue);
      await reachAndTap(tester, authService, size, keyboard: 260);
    });

    testWidgets(
        'the threshold counts the safe area: on top when it leaves too '
        'little room above the keyboard', (tester) async {
      // 667 - 260 = 407 px above the keyboard, but 387 once the status bar
      // is removed: under the 400 threshold
      const size = Size(375, 667);
      final authService = await pump(
        tester,
        size: size,
        keyboard: 260,
        topPadding: 20,
      );

      expect(isOnTop(tester), isTrue);
      await reachAndTap(tester, authService, size, keyboard: 260);
    });

    testWidgets(
        'a notched iPhone with the keyboard keeps the link above the button',
        (tester) async {
      // iPhone X / 13 mini: 812 - 336 - 44 = 432 px, above the threshold
      const size = Size(375, 812);
      final authService = await pump(
        tester,
        size: size,
        keyboard: 336,
        topPadding: 44,
      );

      expect(isOnTop(tester), isFalse);
      await reachAndTap(tester, authService, size, keyboard: 336);
    });
  });

  testWidgets('a tap outside the field closes the keyboard', (tester) async {
    await tester.pumpRouterApp(
      PseudoRoute().location,
      overrides: pseudoScreenOverrides(),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);

    await tester.tapAt(tester.getCenter(find.byType(SvgPicture)));
    await tester.pumpAndSettle();

    expect(field.focusNode.hasFocus, isFalse);
  });

  testWidgets('submitting from the keyboard saves the pseudo', (tester) async {
    final userService = MockUserService();
    when(() => userService.createUserProfile(any())).thenAnswer((_) async {});

    await tester.pumpRouterApp(
      PseudoRoute().location,
      overrides: [
        ...pseudoScreenOverrides(),
        userServiceProvider.overrideWithValue(userService),
      ],
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Alice');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    verify(() => userService.createUserProfile(any())).called(1);
  });

  testWidgets('a second OK during the creation does not create twice',
      (tester) async {
    final userService = MockUserService();
    final creation = Completer<void>();
    when(() => userService.createUserProfile(any()))
        .thenAnswer((_) => creation.future);

    await tester.pumpRouterApp(
      PseudoRoute().location,
      overrides: [
        ...pseudoScreenOverrides(),
        userServiceProvider.overrideWithValue(userService),
      ],
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Alice');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    // OK closed the keyboard: touching the field again reopens it
    await tester.enterText(find.byType(TextFormField), 'Alicia');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    verify(() => userService.createUserProfile(any())).called(1);
    creation.complete();
    await tester.pumpAndSettle();
  });

  group('on success', () {
    late MockUserService userService;

    setUp(() {
      userService = MockUserService();
      when(() => userService.createUserProfile(any())).thenAnswer((_) async {});
    });

    /// Submits the pseudo and returns the location of the birthday step.
    Future<String?> submit(WidgetTester tester, {String? redirectTo}) async {
      String? reached;
      await tester.pumpRouterApp(
        PseudoRoute().location,
        overrides: [
          ...pseudoScreenOverrides(),
          userServiceProvider.overrideWithValue(userService),
        ],
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const Text('home-stub'),
            routes: [
              GoRoute(
                path: 'pseudo',
                builder: (_, __) => PseudoScreen(redirectTo: redirectTo),
              ),
              GoRoute(
                path: 'birthday',
                builder: (_, state) {
                  reached = state.uri.toString();
                  return const Text('birthday-stub');
                },
              ),
            ],
          ),
        ],
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Alice');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      return reached;
    }

    testWidgets('goes to the birthday step', (tester) async {
      expect(await submit(tester), '/birthday');
      expect(find.text('home-stub'), findsNothing);
      verify(() => userService.createUserProfile(any())).called(1);
    });

    testWidgets('keeps redirectTo for the birthday step', (tester) async {
      expect(
        await submit(tester, redirectTo: '/wishlist/1'),
        '/birthday?redirectTo=%2Fwishlist%2F1',
      );
    });

    testWidgets(
        'with the real redirect, the session gaining the pseudo lands on the '
        'step with redirectTo', (tester) async {
      var hasPseudo = false;
      final events = StreamController<AuthState>.broadcast();
      addTearDown(events.close);
      final notifier = AuthStateNotifier(events.stream);
      addTearDown(notifier.dispose);
      final session = MockSession();
      final user = MockUser();
      when(() => session.user).thenReturn(user);
      when(() => user.userMetadata)
          .thenAnswer((_) => hasPseudo ? {'pseudo': 'Alice'} : {});
      // Like createUserProfile: the session is refreshed, which emits an event
      when(() => userService.createUserProfile(any())).thenAnswer((_) async {
        hasPseudo = true;
        events.add(const AuthState(AuthChangeEvent.tokenRefreshed, null));
      });

      final router = GoRouter(
        initialLocation: '/pseudo?redirectTo=%2Fwishlist%2F1',
        refreshListenable: notifier,
        redirect: (_, state) => appRedirect(state, session: session),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const Text('home-stub')),
          GoRoute(
            path: '/pseudo',
            builder: (_, state) => PseudoScreen(
              redirectTo: state.uri.queryParameters['redirectTo'],
            ),
          ),
          GoRoute(
            path: '/birthday',
            builder: (_, __) => const Text('birthday-stub'),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...pseudoScreenOverrides(),
            userServiceProvider.overrideWithValue(userService),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: theme,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Alice');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(find.text('birthday-stub'), findsOneWidget);
      expect(find.text('home-stub'), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.toString(),
        '/birthday?redirectTo=%2Fwishlist%2F1',
      );
    });
  });
}
