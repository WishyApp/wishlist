import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/push/view/push_explanation_sheet.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../pump_app.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    PushAskReason reason, {
    String? pseudo,
  }) async {
    await tester.pumpApp(
      Scaffold(
        body: PushExplanationSheet(
          reason: reason,
          pseudo: pseudo,
          onChoice: ({required activate}) {},
        ),
      ),
    );
  }

  testWidgets('names the person when the screen has the pseudo',
      (tester) async {
    await pump(tester, PushAskReason.friendRequestSent, pseudo: 'Léa');
    expect(
      find.text('Wishy te préviendra quand Léa acceptera ta demande.'),
      findsOneWidget,
    );
  });

  testWidgets('falls back to a generic text without pseudo', (tester) async {
    await pump(tester, PushAskReason.receiptRequested);
    expect(
      find.text(
        'Wishy te préviendra quand le propriétaire de la liste confirmera '
        'la réception.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('every reason has a text', (tester) async {
    for (final reason in PushAskReason.values) {
      await pump(tester, reason, pseudo: 'Léa');
      expect(find.textContaining('Wishy te préviendra'), findsOneWidget);
    }
  });

  for (final (button, expected) in [
    (find.byType(PrimaryButton), true),
    (find.byType(SecondaryButton), false),
  ]) {
    testWidgets('the button reports $expected', (tester) async {
      final choices = <bool>[];
      await tester.pumpApp(
        Scaffold(
          body: PushExplanationSheet(
            reason: PushAskReason.wishBooked,
            onChoice: ({required activate}) => choices.add(activate),
          ),
        ),
      );
      await tester.tap(button);
      expect(choices, [expected]);
    });
  }
}
