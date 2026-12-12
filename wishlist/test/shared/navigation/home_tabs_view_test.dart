import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/navigation/floating_nav_bar_navigator.dart';
import 'package:wishlist/shared/navigation/home_tab_visibility.dart';

/// Records each visibility its page is told.
class _Probe extends StatefulWidget {
  const _Probe({required this.seen, required this.child});

  final List<bool?> seen;
  final Widget child;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.seen.add(HomeTabVisibility.isVisibleOf(context));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  late PageController controller;
  late List<bool?> first;
  late List<bool?> second;
  late List<int> pageChanges;
  late FocusNode search;

  Future<void> pump(WidgetTester tester) async {
    controller = PageController();
    search = FocusNode();
    addTearDown(() {
      controller.dispose();
      search.dispose();
    });
    first = [];
    second = [];
    pageChanges = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeTabsView(
            controller: controller,
            onPageChanged: pageChanges.add,
            children: [
              _Probe(
                seen: first,
                child: Column(
                  children: [
                    TextField(focusNode: search),
                    // A list of its own: its scroll ends are not the pages'
                    Expanded(
                      child: ListView(
                        children: [
                          for (var i = 0; i < 30; i++)
                            SizedBox(height: 100, child: Text('item $i')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _Probe(seen: second, child: const Text('second')),
            ],
          ),
        ),
      ),
    );
  }

  /// Drags the pages by [dx], then back by [back], and lets them settle.
  Future<void> swipe(WidgetTester tester, double dx, {double back = 0}) async {
    final gesture = await tester.startGesture(const Offset(400, 500));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(dx / 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(back / 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Held still before lifting: no fling
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('a page is in front once the pages rest on another one',
      (tester) async {
    await pump(tester);
    expect(first, [true]);

    await swipe(tester, -600);

    expect(controller.page, 1);
    expect(first, [true, false]);
    expect(second, [false, true]);
  });

  testWidgets('a swipe given up past the middle hides nothing', (tester) async {
    await pump(tester);

    await swipe(tester, -600, back: 500);

    // The middle was passed, both ways
    expect(pageChanges, [1, 0]);
    expect(controller.page, 0);
    expect(first, [true]);
  });

  testWidgets('scrolling a list inside a page changes nothing', (tester) async {
    await pump(tester);

    await tester.drag(find.text('item 3'), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(first, [true]);
  });

  testWidgets('the page left loses the keyboard focus', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(search.hasFocus, isTrue);

    // Given up: it stays
    await swipe(tester, -600, back: 500);
    expect(search.hasFocus, isTrue);

    await swipe(tester, -600);
    expect(search.hasFocus, isFalse);
  });
}
