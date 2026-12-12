import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/navigation/floating_nav_bar_navigator.dart';
import 'package:wishlist/shared/widgets/floating_nav_bar.dart';

import '../../fixtures/fake_providers.dart';
import '../../fixtures/override_utils.dart';
import '../../pump_app.dart';

void main() {
  testWidgets('calls onTabChanged once per tap, even after rebuilds',
      (tester) async {
    final calls = <FloatingNavBarTab>[];
    final tabController = TabController(
      length: FloatingNavBarTab.values.length,
      vsync: const TestVSync(),
    );
    addTearDown(tabController.dispose);
    late StateSetter rebuild;

    await tester.pumpWidget(
      ProviderScope(
        retry: noRetry,
        overrides: lastOverrideWins([friendshipsRealtimeOverride()]),
        child: MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return FloatingNavBar(
                  onTabChanged: calls.add,
                  currentTab: FloatingNavBarTab.home,
                  tabController: tabController,
                );
              },
            ),
          ),
        ),
      ),
    );

    for (var i = 0; i < 3; i++) {
      rebuild(() {});
      await tester.pump();
    }

    await tester.tap(find.byIcon(Icons.group));
    await tester.pumpAndSettle();

    expect(calls, [FloatingNavBarTab.friends]);
  });

  testWidgets('the tabs have no tap splash but keep focus and hover overlays',
      (tester) async {
    final tabController = TabController(
      length: FloatingNavBarTab.values.length,
      vsync: const TestVSync(),
    );
    addTearDown(tabController.dispose);

    await tester.pumpApp(
      FloatingNavBar(
        onTabChanged: (_) {},
        currentTab: FloatingNavBarTab.home,
        tabController: tabController,
      ),
      overrides: [friendshipsRealtimeOverride()],
    );

    final tabBarTheme = TabBarTheme.of(tester.element(find.byType(TabBar)));
    final overlayColor = tabBarTheme.overlayColor!;

    expect(tabBarTheme.splashFactory, NoSplash.splashFactory);
    expect(overlayColor.resolve({WidgetState.pressed}), Colors.transparent);
    expect(overlayColor.resolve({WidgetState.focused}), isNull);
    expect(overlayColor.resolve({WidgetState.hovered}), isNull);
  });

  testWidgets('keeps the icons centred on their tab on a 360 dp wide screen',
      (tester) async {
    final tabController = TabController(
      length: FloatingNavBarTab.values.length,
      vsync: const TestVSync(),
    );
    addTearDown(tabController.dispose);

    // 360 dp screen minus the scaffold margins, gap and add button
    await tester.pumpApp(
      Center(
        child: SizedBox(
          width: 360 - 150,
          child: FloatingNavBar(
            onTabChanged: (_) {},
            currentTab: FloatingNavBarTab.home,
            tabController: tabController,
          ),
        ),
      ),
      overrides: [friendshipsRealtimeOverride()],
    );

    final tabBar = tester.getRect(find.byType(TabBar));
    final slotWidth = tabBar.width / FloatingNavBarTab.values.length;
    final icons = [Icons.home, Icons.group, Icons.bookmark];

    for (var i = 0; i < icons.length; i++) {
      final icon = tester.getRect(find.byIcon(icons[i]));
      expect(icon.width, 36, reason: 'icon $i is squeezed');
      expect(icon.center.dx, tabBar.left + slotWidth * (i + 0.5));
    }
  });
}
