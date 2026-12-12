import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/widgets/language_picker_sheet.dart';

import '../../pump_app.dart';

void main() {
  Future<void> pumpSheet(WidgetTester tester) => tester.pumpApp(
        LanguagePickerSheet(selected: null, onPicked: (_) {}),
      );

  testWidgets('writes each language with its own locale', (tester) async {
    await pumpSheet(tester);

    expect(
      tester.widget<Text>(find.text('English')).locale,
      const Locale('en'),
    );
    expect(
      tester.widget<Text>(find.text('Français')).locale,
      const Locale('fr'),
    );
    expect(
      tester.widget<Text>(find.text('Հայերեն')).locale,
      const Locale('hy'),
    );
    // "Phone language" is in the app's language: no locale of its own
    expect(
      tester.widget<Text>(find.text('Langue du téléphone')).locale,
      isNull,
    );
  });

  testWidgets('tells screen readers the language of each name', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpSheet(tester);

    for (final entry in {
      'English': 'en',
      'Français': 'fr',
      'Հայերեն': 'hy',
    }.entries) {
      final node = tester.getSemantics(find.text(entry.key));
      final label = node.attributedLabel;
      expect(label.string, entry.key);
      expect(label.attributes, hasLength(1));
      final attribute = label.attributes.single;
      expect(attribute, isA<LocaleStringAttribute>());
      expect((attribute as LocaleStringAttribute).locale, Locale(entry.value));
      expect(attribute.range, TextRange(start: 0, end: entry.key.length));
    }

    final phone = tester.getSemantics(find.text('Langue du téléphone'));
    expect(phone.attributedLabel.attributes, isEmpty);
    handle.dispose();
  });
}
