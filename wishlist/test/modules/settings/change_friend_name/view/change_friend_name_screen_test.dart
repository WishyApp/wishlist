import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/profile/view/edit_profile_screen.dart';
import 'package:wishlist/modules/settings/change_friend_name/view/change_friend_name_screen.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/navigation/routes.dart';

import '../../../../fixtures/fake_providers.dart';
import '../../../../fixtures/mock_supabase.dart';
import '../../../../pump_app.dart';

void main() {
  late MockUserService userService;
  final l10n = AppLocalizationsFr();

  setUp(() {
    userService = MockUserService();
    when(() => userService.saveCurrentUserFriendName(any()))
        .thenAnswer((_) async {});
  });

  /// Opens the screen from the edit profile page, like in the app, so that it
  /// can pop back to it.
  Future<void> pumpScreen(WidgetTester tester, {String? friendName}) async {
    await tester.pumpRouterApp(
      EditProfileRoute().location,
      overrides: [
        ...settingsScreenOverrides(currentUserFriendName: friendName),
        userServiceProvider.overrideWithValue(userService),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.editProfileFriendName));
    await tester.pumpAndSettle();
  }

  /// Lets the call and the pop through, without running the snackbar (which
  /// only lives 4 seconds) to its end.
  Future<void> pumpAction(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Runs the snackbar to its end so that no timer is left.
  Future<void> flushSnackBar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Finder field() => find.byType(TextFormField);

  testWidgets('saves the typed name and goes back to the profile',
      (tester) async {
    await pumpScreen(tester);

    await tester.enterText(field(), '  Marie Dupont ');
    await tester.tap(find.text(l10n.changeFriendNameConfirm).first);
    await pumpAction(tester);

    // The service trims it
    verify(() => userService.saveCurrentUserFriendName('  Marie Dupont '))
        .called(1);
    expect(find.byType(ChangeFriendNameScreen), findsNothing);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text(l10n.changeFriendNameSuccess), findsOneWidget);
    await flushSnackBar(tester);
  });

  testWidgets('starts from the current name', (tester) async {
    await pumpScreen(tester, friendName: 'Marie Dupont');

    expect(
      tester.widget<TextFormField>(field()).controller!.text,
      'Marie Dupont',
    );
  });

  testWidgets('asks for a name instead of saving a blank one', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(field(), '   ');
    await tester.tap(find.text(l10n.changeFriendNameConfirm).first);
    await pumpAction(tester);

    verifyNever(() => userService.saveCurrentUserFriendName(any()));
    expect(find.text(l10n.friendNameRequired), findsOneWidget);
    expect(find.byType(ChangeFriendNameScreen), findsOneWidget);
  });

  testWidgets('shows what friends and the others will see, while typing',
      (tester) async {
    await pumpScreen(tester);

    // Nothing typed yet: everyone sees the pseudo
    expect(
      find.text(l10n.changeFriendNamePreviewFriends('MonPseudo')),
      findsOneWidget,
    );
    expect(
      find.text(l10n.changeFriendNamePreviewOthers('MonPseudo')),
      findsOneWidget,
    );

    await tester.enterText(field(), 'Marie');
    await tester.pump();

    expect(
      find.text(l10n.changeFriendNamePreviewFriends('Marie')),
      findsOneWidget,
    );
    expect(
      find.text(l10n.changeFriendNamePreviewOthers('MonPseudo')),
      findsOneWidget,
    );
  });

  testWidgets('limits the name to 50 characters', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(field(), 'a' * 60);
    await tester.pump();

    expect(
      tester.widget<TextFormField>(field()).controller!.text,
      'a' * friendNameMaxLength,
    );
  });

  testWidgets('hides the remove button when no name is set', (tester) async {
    await pumpScreen(tester);

    expect(find.text(l10n.changeFriendNameRemove), findsNothing);
  });

  testWidgets('removes the name', (tester) async {
    await pumpScreen(tester, friendName: 'Marie Dupont');

    await tester.tap(find.text(l10n.changeFriendNameRemove).first);
    await pumpAction(tester);

    verify(() => userService.saveCurrentUserFriendName('')).called(1);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text(l10n.changeFriendNameRemoved), findsOneWidget);
    await flushSnackBar(tester);
  });

  testWidgets('stays on the screen with an error when the save fails',
      (tester) async {
    when(() => userService.saveCurrentUserFriendName(any()))
        .thenThrow(AppException(statusCode: 500, message: 'boom'));
    await pumpScreen(tester);

    await tester.enterText(field(), 'Marie');
    await tester.tap(find.text(l10n.changeFriendNameConfirm).first);
    await pumpAction(tester);

    expect(find.byType(ChangeFriendNameScreen), findsOneWidget);
    // The buttons are back
    expect(
      tester.widget<TextFormField>(field()).enabled,
      isTrue,
    );
    await flushSnackBar(tester);
  });
}
