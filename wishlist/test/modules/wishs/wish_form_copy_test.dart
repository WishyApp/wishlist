import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/wishs/view/wish_form_screen.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';
import 'package:wishlist/shared/infra/link_preview_provider.dart';
import 'package:wishlist/shared/models/wish_prefill_data/wish_prefill_data.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';
import '../../pump_app.dart';

void main() {
  const copiedLink = 'https://shop.example/item';
  const otherLink = 'https://shop.example/other';

  /// The links whose preview the form asked for.
  late List<String> previewed;

  setUp(() => previewed = []);

  Future<void> pumpForm(WidgetTester tester, {required bool isCopy}) async {
    LinkPreviewData preview(String url) {
      previewed.add(url);
      return const LinkPreviewData(title: 'Page', price: 9, currency: 'USD');
    }

    await tester.pumpPushedScreen(
      WishFormScreen(
        wishlistId: 1,
        prefill: const WishPrefillData(name: 'Lamp', linkUrl: copiedLink),
        isCopy: isCopy,
      ),
      overrides: [
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        linkPreviewDataProvider(copiedLink)
            .overrideWith((ref) => Stream.value(preview(copiedLink))),
        linkPreviewDataProvider(otherLink)
            .overrideWith((ref) => Stream.value(preview(otherLink))),
      ],
    );
  }

  Finder linkField() => find.byWidgetPredicate(
        (widget) =>
            widget is TextFormField &&
            (widget.controller?.text.startsWith('https://') ?? false),
      );

  /// Focuses the link field, optionally types [text], then leaves it: the
  /// form previews the link when its field is left.
  Future<void> editLink(WidgetTester tester, {String? text}) async {
    await tester.tap(linkField());
    await tester.pumpAndSettle();
    if (text != null) {
      await tester.enterText(linkField(), text);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  testWidgets('previews the prefilled link of a new wish', (tester) async {
    await pumpForm(tester, isCopy: false);

    expect(previewed, [copiedLink]);
  });

  group('a copy', () {
    testWidgets('does not preview its link, even when its field is left',
        (tester) async {
      await pumpForm(tester, isCopy: true);
      expect(previewed, isEmpty);

      await editLink(tester);

      expect(previewed, isEmpty);
      // Neither the name nor the price of the page fill the form
      expect(find.text('9'), findsNothing);
    });

    testWidgets('previews another link the user enters', (tester) async {
      await pumpForm(tester, isCopy: true);

      await editLink(tester, text: otherLink);

      expect(previewed, [otherLink]);
    });
  });
}
