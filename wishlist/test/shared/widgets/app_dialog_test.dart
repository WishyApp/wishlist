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

  double scaleOf(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find
            .ancestor(
              of: find.text('Body'),
              matching: find.byType(ScaleTransition),
            )
            .first,
      )
      .scale
      .value;

  double opacityOf(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('Body'),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  testWidgets('dialog fades in and scales up from 0.92', (tester) async {
    await openDialog(tester);
    await tester.pump();

    expect(scaleOf(tester), closeTo(0.92, 0.001));
    expect(opacityOf(tester), closeTo(0, 0.001));

    await tester.pumpAndSettle();

    expect(scaleOf(tester), 1);
    expect(opacityOf(tester), 1);
  });
}
