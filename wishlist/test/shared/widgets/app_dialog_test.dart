import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/widgets/dialogs/app_dialog.dart';

import '../../pump_app.dart';

void main() {
  Future<void> openDialog(WidgetTester tester) async {
    await tester.pumpApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAppDialog(
            context,
            title: 'Title',
            content: const Text('Body'),
            confirmButtonLabel: 'OK',
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
  }

  // Our transition: a ScaleTransition wrapping a FadeTransition, above the
  // dialog content.
  ScaleTransition? findScale(WidgetTester tester) => tester
      .widgetList<ScaleTransition>(
        find.ancestor(
          of: find.byType(AlertDialog),
          matching: find.byWidgetPredicate(
            (w) => w is ScaleTransition && w.child is FadeTransition,
          ),
        ),
      )
      .firstOrNull;

  double opacityOf(WidgetTester tester) =>
      (findScale(tester)!.child! as FadeTransition).opacity.value;

  testWidgets('dialog fades in and scales up from 0.92', (tester) async {
    await openDialog(tester);
    await tester.pump();

    expect(findScale(tester)!.scale.value, closeTo(0.92, 0.001));
    expect(opacityOf(tester), closeTo(0, 0.001));

    await tester.pumpAndSettle();

    expect(findScale(tester)!.scale.value, 1);
    expect(opacityOf(tester), 1);
  });

  testWidgets('reduced motion: fade only, no scale', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await openDialog(tester);
    await tester.pump();

    expect(
      find.ancestor(
        of: find.byType(AlertDialog),
        matching: find.byWidgetPredicate(
          (w) => w is ScaleTransition && w.child is FadeTransition,
        ),
      ),
      findsNothing,
    );
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(AlertDialog),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, closeTo(0, 0.001));
  });
}
