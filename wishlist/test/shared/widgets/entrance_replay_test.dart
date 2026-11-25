import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/navigation/home_tab_visibility.dart';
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
  late StateSetter setVisible;
  var visible = true;

  Future<void> pump(WidgetTester tester, {required bool startVisible}) async {
    visible = startVisible;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setVisible = setState;
            return HomeTabVisibility(
              isVisible: visible,
              child: Scaffold(
                body: AnimatedListView<int>(
                  items: List.generate(30, (i) => i),
                  itemEquality: (a, b) => a == b,
                  itemBuilder: (context, item, index) => SizedBox(
                    height: 100,
                    child: index == 0 ? const _Counter() : Text('item $item'),
                  ),
                  // Shares the scroll position with the test
                  key: const ValueKey('list'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// The opacity the user sees on the item with [text].
  double opacityOf(WidgetTester tester, Finder item) {
    var opacity = 1.0;
    for (final fade in tester.widgetList<FadeTransition>(
      find.ancestor(of: item, matching: find.byType(FadeTransition)),
    )) {
      opacity *= fade.opacity.value;
    }
    return opacity;
  }

  testWidgets('the first build is left to the staggered animation',
      (tester) async {
    await pump(tester, startVisible: true);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, find.text('item 1')), 1);
    expect(find.text('item 1'), findsOneWidget);
  });

  testWidgets('a tab built hidden and shown for the first time does not replay',
      (tester) async {
    await pump(tester, startVisible: false);
    await tester.pumpAndSettle();

    setVisible(() => visible = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(opacityOf(tester, find.text('item 1')), 1);
  });

  testWidgets('coming back to a tab plays the entrance again, in place',
      (tester) async {
    await pump(tester, startVisible: true);
    await tester.pumpAndSettle();

    await tester.tap(find.text('taps:0'));
    await tester.pump();
    final listFinder = find.byType(Scrollable).first;
    await tester.drag(listFinder, const Offset(0, -350));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(listFinder).position.pixels;
    expect(offset, greaterThan(0));
    final before = tester.element(find.text('item 5'));

    setVisible(() => visible = false);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, find.text('item 5')), 1);

    setVisible(() => visible = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    // Running again: the first of the screen is on its way in
    expect(opacityOf(tester, find.text('item 5')), lessThan(1));
    // Further down, it has not started yet
    expect(opacityOf(tester, find.text('item 8')), 0);

    await tester.pumpAndSettle();

    expect(opacityOf(tester, find.text('item 5')), 1);
    expect(opacityOf(tester, find.text('item 8')), 1);
    // Nothing was rebuilt from scratch or scrolled back
    expect(
      tester.state<ScrollableState>(listFinder).position.pixels,
      offset,
    );
    expect(tester.element(find.text('item 5')), same(before));
  });

  testWidgets('keeps the state of an item across the replay', (tester) async {
    await pump(tester, startVisible: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('taps:0'));
    await tester.pump();
    expect(find.text('taps:1'), findsOneWidget);

    setVisible(() => visible = false);
    await tester.pump();
    setVisible(() => visible = true);
    await tester.pumpAndSettle();

    expect(find.text('taps:1'), findsOneWidget);
  });
}
