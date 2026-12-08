import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/arb/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

Iterable<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((key) => !key.startsWith('@'));

void main() {
  test('every French message has an Armenian translation', () {
    // gen-l10n falls back to the French template for a missing key, so an
    // untranslated string would show in French to Armenian users.
    final armenian = _arb('hy').keys.toSet();
    final missing =
        _messageKeys(_arb('fr')).where((key) => !armenian.contains(key));

    expect(missing, isEmpty);
  });

  test('Armenian is a supported locale', () async {
    expect(
      AppLocalizations.supportedLocales,
      contains(const Locale('hy')),
    );

    final hy = await AppLocalizations.delegate.load(const Locale('hy'));

    expect(hy.signIn, 'Մուտք գործել');
    expect(hy.numberOfWishs(0), '0 ցանկություն');
    expect(hy.numberOfWishs(3), '3 ցանկություն');
    expect(hy.friendBirthdayBadge(1), 'վաղը');
    expect(hy.friendBirthdayBadge(4), '4 օրից');
  });
}
