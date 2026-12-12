import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/widgets/app_back_button.dart';

import '../../pump_app.dart';

class _Screen extends StatelessWidget {
  const _Screen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: AppBackButton.implied(context)),
      body: const Text('screen'),
    );
  }
}

void main() {
  String backLabel(WidgetTester tester) =>
      MaterialLocalizations.of(tester.element(find.byType(_Screen)))
          .backButtonTooltip;

  testWidgets('shows no tooltip on a long press but keeps its label',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpPushedScreen(const _Screen());

    final label = backLabel(tester);
    final data =
        tester.getSemantics(find.byType(BackButton)).getSemanticsData();
    // Announced once: the hidden tooltip must not add "Back" a second time.
    expect(data.label, label);
    expect(data.tooltip, isEmpty);
    expect(
      tester.getSemantics(find.byType(BackButton)),
      isSemantics(label: label, isButton: true),
    );

    final press = await tester.startGesture(
      tester.getCenter(find.byType(BackButton)),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(label), findsNothing);
    await press.up();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('goes back to the previous route', (tester) async {
    await tester.pumpPushedScreen(const _Screen());

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('screen'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('runs onPressed instead of popping when given', (tester) async {
    var pressed = 0;
    await tester.pumpApp(
      Scaffold(
        appBar: AppBar(leading: AppBackButton(onPressed: () => pressed++)),
      ),
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(pressed, 1);
  });

  testWidgets('is absent when there is no route to go back to', (tester) async {
    await tester.pumpApp(const _Screen());

    expect(find.byType(BackButton), findsNothing);
  });
}
