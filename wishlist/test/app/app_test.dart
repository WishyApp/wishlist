import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wishlist/app/app.dart';
import 'package:wishlist/app/version_gate/app_version_gate.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/app_update_service.dart';

void main() {
  testWidgets('MyApp shows the language picked in the settings', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Text(context.l10n.settingsScreenTitle),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        initialAppLanguageProvider.overrideWithValue('fr'),
        // No store policy to read: the version gate stays out of the way
        appUpdatePlatformProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MyApp(routerOverride: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppVersionGate), findsOneWidget);
    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);

    await container.read(appLanguageProvider.notifier).set('en');
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Paramètres'), findsNothing);
  });
}
