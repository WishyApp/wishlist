import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/theme/widgets/app_scaffold.dart';

void main() {
  const screenSize = Size(400, 800);
  const navBarKey = Key('nav-bar');

  Future<void> pumpAppScaffold(
    WidgetTester tester, {
    required double keyboardHeight,
    double bottomInset = 48,
  }) async {
    tester.view
      ..physicalSize = screenSize
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        retry: noRetry,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: screenSize,
              // Android à 3 boutons, en bord à bord
              viewPadding: EdgeInsets.only(bottom: bottomInset),
              systemGestureInsets: EdgeInsets.only(bottom: bottomInset),
              viewInsets: EdgeInsets.only(bottom: keyboardHeight),
            ),
            child: const AppScaffold(
              bottomNavigationBar: SizedBox(key: navBarKey, height: 56),
              floatingActionButton: SizedBox.square(dimension: 56),
              body: SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('places the nav bar above the Android 3-button navigation',
      (tester) async {
    await pumpAppScaffold(tester, keyboardHeight: 0);

    expect(tester.getRect(find.byKey(navBarKey)).bottom, 800 - 48 - 8);
  });

  testWidgets('leaves the nav bar in place under the keyboard', (tester) async {
    await pumpAppScaffold(tester, keyboardHeight: 300);

    expect(tester.getRect(find.byKey(navBarKey)).bottom, 800 - 48 - 8);
    expect(find.byKey(navBarKey).hitTestable(), findsNothing);
  });

  testWidgets('keeps a margin under the nav bar when no inset is reported',
      (tester) async {
    // ColorOS (Oppo) avec la barre de gestes masquée
    await pumpAppScaffold(tester, keyboardHeight: 0, bottomInset: 0);

    expect(tester.getRect(find.byKey(navBarKey)).bottom, 800 - 16);
  });
}
