import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/modules/wishs/view/widgets/copy_wish_button.dart';

import '../../../../pump_app.dart';

void main() {
  testWidgets('ignores taps while a copy is in progress', (tester) async {
    var copies = 0;
    var copy = Completer<void>();

    await tester.pumpApp(
      CopyWishButton(
        semanticLabel: 'Copier',
        onPressed: () {
          copies++;
          return copy.future;
        },
      ),
    );

    // A double tap opens one dialog
    await tester.tap(find.byType(CopyWishButton));
    await tester.tap(find.byType(CopyWishButton));
    await tester.pump();
    expect(copies, 1);

    // Once it is over, the button copies again
    copy.complete();
    await tester.pump();
    copy = Completer<void>();
    await tester.tap(find.byType(CopyWishButton));
    await tester.pump();
    expect(copies, 2);
    copy.complete();
  });
}
