import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/navigation/floating_nav_bar_navigator.dart';
import 'package:wishlist/shared/navigation/home_tab_visibility.dart';
import 'package:wishlist/shared/navigation/page_entrance_tracker.dart';
import 'package:wishlist/shared/widgets/animated_list_view.dart';
import 'package:wishlist/shared/widgets/entrance_replay.dart';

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

  Future<void> pump(
    WidgetTester tester, {
    bool reduceMotion = false,
    int itemCount = 30,
    bool pageSnapping = false,
    double? width,
    double obscuredTop = 0,
  }) async {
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
        builder: (context, child) => MediaQuery(
          data:
              MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: PageView(
                // Off by default: `jumpTo` would otherwise snap to a page, the
                // fractions are wanted as they are
                pageSnapping: pageSnapping,
                controller: controller,
                children: [
                  for (var page = 0; page < 2; page++)
                    HomeTabVisibility(
                      isVisible: true,
                      entrance: tracker.entrance(page),
                      child: KeepAlivePage(
                        child: AnimatedListView<int>(
                          items: List.generate(itemCount, (i) => i),
                          obscuredTop: obscuredTop,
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

  testWidgets('is armed again when a swipe stops a fraction of a pixel short',
      (tester) async {
    await pump(tester);
    // A snap animation ends within its tolerance, not exactly on the page
    await jumpToPixels(tester, pageWidth - 0.0005);
    await tester.pumpAndSettle();

    await jumpToPixels(tester, pageWidth - 40);
    expect(opacityOf(tester, 'page 0 item 1'), lessThan(1));
  });

  testWidgets('plays again after real swipes on a fractional width',
      (tester) async {
    await pump(tester, pageSnapping: true, width: 411.43);
    final pages = find.byType(PageView);

    await tester.fling(pages, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(controller.page, closeTo(1, 0.01));

    // Back: the first page comes in again
    await tester.drag(pages, const Offset(300, 0));
    await tester.pump(const Duration(milliseconds: 20));
    expect(opacityOf(tester, 'page 0 item 1'), lessThan(1));
    await tester.pumpAndSettle();
    expect(controller.page, closeTo(0, 0.01));
    expect(opacityOf(tester, 'page 0 item 1'), 1);

    // And once more, the first page having been left by a real swipe
    await tester.fling(pages, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    await tester.drag(pages, const Offset(100, 0));
    await tester.pump(const Duration(milliseconds: 20));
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

  testWidgets('staggers from the first item on the screen', (tester) async {
    await pump(tester, itemCount: 100);
    final list = find.byType(Scrollable).at(1);
    await tester.drag(list, const Offset(0, -3000));
    await tester.pumpAndSettle();
    // The first of the screen is far from the first of the list
    final first = tester.widgetList<Text>(find.textContaining('page 0 item'));
    final firstOnScreen = first
        .map((t) => t.data!)
        .map((d) => int.parse(d.split(' ').last))
        .reduce((a, b) => a < b ? a : b);
    expect(firstOnScreen, greaterThan(20));

    await goToSecondPage(tester);
    await jumpToPixels(tester, pageWidth - 40);

    await tester.pump(const Duration(milliseconds: 20));

    // It is on its way in at once, not after the delay of its position
    final opacity = opacityOf(tester, 'page 0 item $firstOnScreen');
    expect(opacity, greaterThan(0));
    expect(opacity, lessThan(1));
    // The next one follows, the ones off the screen are left alone
    expect(opacityOf(tester, 'page 0 item ${firstOnScreen + 1}'), 0);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'page 0 item $firstOnScreen'), 1);
  });

  testWidgets('does not count the items under a header over the list',
      (tester) async {
    await pump(tester, obscuredTop: 200);
    final list = find.byType(Scrollable).at(1);
    // Items 3 and 4 under the header, 5 the first one the user sees
    await tester.drag(list, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('page 0 item 3'), findsOneWidget);

    await goToSecondPage(tester);
    await jumpToPixels(tester, pageWidth - 40);
    await tester.pump(const Duration(milliseconds: 20));

    final opacity = opacityOf(tester, 'page 0 item 5');
    expect(opacity, greaterThan(0));
    expect(opacity, lessThan(1));
    expect(opacityOf(tester, 'page 0 item 6'), 0);
  });

  testWidgets('does nothing with reduced motion', (tester) async {
    await pump(tester, reduceMotion: true);
    await goToSecondPage(tester);
    await jumpToPixels(tester, pageWidth - 40);

    expect(opacityOf(tester, 'page 0 item 1'), 1);
  });

  testWidgets('is inert outside of the home tabs', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: EntranceReplay(position: 3, child: Text('alone')),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(EntranceReplay),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
    expect(find.text('alone'), findsOneWidget);
  });

  testWidgets('leaving while a replay is pending does not fail',
      (tester) async {
    await pump(tester);
    await goToSecondPage(tester);
    await jumpToPixels(tester, pageWidth - 40);
    // Items further down wait for their turn
    expect(opacityOf(tester, 'page 0 item 5'), 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
  });
}
