import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/navigation/floating_nav_bar_navigator.dart';
import 'package:wishlist/shared/navigation/home_tab_visibility.dart';
import 'package:wishlist/shared/navigation/page_entrance_tracker.dart';
import 'package:wishlist/shared/widgets/animated_list_view.dart';

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => setState(() => taps++),
        child: Text('taps:$taps'),
      );
}

void main() {
  const pageWidth = 800.0; // The width of the test view
  late PageController controller;
  late PageEntranceTracker tracker;

  Future<void> pump(WidgetTester tester) async {
    controller = PageController();
    tracker = PageEntranceTracker(
      controller: controller,
      pageCount: 2,
      initialPage: 0,
    );
    addTearDown(() {
      tracker.dispose();
      controller.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PageView(
            // `jumpTo` would otherwise snap to a page: the fractions are wanted
            // as they are
            pageSnapping: false,
            controller: controller,
            children: [
              for (var page = 0; page < 2; page++)
                HomeTabVisibility(
                  isVisible: true,
                  entrance: tracker.entrance(page),
                  child: KeepAlivePage(
                    child: AnimatedListView<int>(
                      items: List.generate(30, (i) => i),
                      itemEquality: (a, b) => a == b,
                      itemBuilder: (context, item, index) => SizedBox(
                        height: 100,
                        child: index == 0
                            ? const _Counter()
                            : Text('page $page item $item'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The opacity of an item of the first page, as the user would see it.
  double opacityOf(WidgetTester tester, String text) {
    var opacity = 1.0;
    final item = find.text(text, skipOffstage: false);
    for (final fade in tester.widgetList<FadeTransition>(
      find.ancestor(
        of: item,
        matching: find.byType(FadeTransition, skipOffstage: false),
      ),
    )) {
      opacity *= fade.opacity.value;
    }
    return opacity;
  }

  /// Leaves the first page for good: fully off-screen, so armed again.
  Future<void> goToSecondPage(WidgetTester tester) async {
    controller.jumpTo(pageWidth);
    await tester.pumpAndSettle();
  }

  Future<void> jumpToPixels(WidgetTester tester, double pixels) async {
    controller.jumpTo(pixels);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }

  testWidgets('the first build is left to the staggered animation',
      (tester) async {
    await pump(tester);

    expect(opacityOf(tester, 'page 0 item 1'), 1);
  });

  testWidgets('plays again as the page starts coming in, not before',
      (tester) async {
    await pump(tester);
    await goToSecondPage(tester);

    // Fully off-screen, and just a little more: nothing yet
    await jumpToPixels(tester, pageWidth);
    expect(opacityOf(tester, 'page 0 item 1'), 1);

    // Its edge enters the viewport
    await jumpToPixels(tester, pageWidth - 40);
    expect(opacityOf(tester, 'page 0 item 1'), lessThan(1));
    // Further down the cascade has not started
    expect(opacityOf(tester, 'page 0 item 5'), 0);

    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'page 0 item 1'), 1);
    expect(opacityOf(tester, 'page 0 item 5'), 1);
  });

  testWidgets('does not restart while it stays partly in the viewport',
      (tester) async {
    await pump(tester);
    await goToSecondPage(tester);
    await jumpToPixels(tester, pageWidth - 40);
    await tester.pumpAndSettle();

    // Hovering near the edge, and going back and forth inside the viewport
    await jumpToPixels(tester, pageWidth - 20);
    expect(opacityOf(tester, 'page 0 item 1'), 1);
    await jumpToPixels(tester, pageWidth - 400);
    expect(opacityOf(tester, 'page 0 item 1'), 1);
    await jumpToPixels(tester, pageWidth - 5);
    expect(opacityOf(tester, 'page 0 item 1'), 1);

    // Fully off-screen again: it is armed for the next time
    await jumpToPixels(tester, pageWidth);
    await jumpToPixels(tester, pageWidth - 40);
    expect(opacityOf(tester, 'page 0 item 1'), lessThan(1));
  });

  testWidgets('keeps the scroll position and the state of the items',
      (tester) async {
    await pump(tester);
    await tester.tap(find.text('taps:0'));
    await tester.pump();
    final list = find.byType(Scrollable).at(1);
    await tester.drag(list, const Offset(0, -350));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(list).position.pixels;
    expect(offset, greaterThan(0));
    final before = tester.element(find.text('page 0 item 5'));

    await goToSecondPage(tester);
    controller.jumpTo(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(opacityOf(tester, 'page 0 item 5'), lessThan(1));
    await tester.pumpAndSettle();

    expect(tester.state<ScrollableState>(list).position.pixels, offset);
    expect(tester.element(find.text('page 0 item 5')), same(before));
    await tester.drag(list, const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(find.text('taps:1'), findsOneWidget);
  });
}
