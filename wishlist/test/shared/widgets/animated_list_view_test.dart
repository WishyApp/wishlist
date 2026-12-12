import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/widgets/animated_list_view.dart';

Widget _app(List<int> items) {
  return MaterialApp(
    home: Scaffold(
      body: AnimatedListView<int>(
        items: items,
        itemEquality: (a, b) => a == b,
        itemSpacing: 8,
        itemBuilder: (context, item, index) => SizedBox(
          height: 80,
          child: Text('item $item', key: ValueKey('item-$item')),
        ),
      ),
    ),
  );
}

double _offset(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

double _opacityOf(WidgetTester tester, int item) {
  final opacities = find.ancestor(
    of: find.byKey(ValueKey('item-$item')),
    matching: find.byType(Opacity),
  );
  return opacities.evaluate().fold<double>(
        1,
        (acc, e) => acc * (e.widget as Opacity).opacity,
      );
}

void main() {
  testWidgets('keeps the scroll position after the entry animation',
      (tester) async {
    await tester.pumpWidget(_app(List.generate(100, (i) => i)));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.drag(find.byType(Scrollable), const Offset(0, -1500));
    await tester.pump();
    final scrolled = _offset(tester);
    expect(scrolled, greaterThan(1000));

    // Well past the delay after which the old implementation swapped lists
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(_offset(tester), scrolled);
  });

  testWidgets('items scrolled into view later are fully visible',
      (tester) async {
    await tester.pumpWidget(_app(List.generate(100, (i) => i)));
    await tester.pump(const Duration(seconds: 1));

    await tester.drag(find.byType(Scrollable), const Offset(0, -1500));
    await tester.pumpAndSettle();

    final visible = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('item-'),
    );
    expect(visible, findsWidgets);
    final firstVisible = int.parse(
      (visible.first.evaluate().single.widget.key! as ValueKey<String>)
          .value
          .substring(5),
    );
    expect(firstVisible, greaterThan(5));
    expect(_opacityOf(tester, firstVisible), 1);
  });

  testWidgets('animates inserted and removed items', (tester) async {
    await tester.pumpWidget(_app([1, 2, 3]));
    await tester.pumpAndSettle();
    expect(find.text('item 2'), findsOneWidget);

    await tester.pumpWidget(_app([1, 4, 2, 3]));
    await tester.pumpAndSettle();
    expect(find.text('item 4'), findsOneWidget);
    expect(find.text('item 2'), findsOneWidget);

    await tester.pumpWidget(_app([1, 3]));
    await tester.pumpAndSettle();
    expect(find.text('item 2'), findsNothing);
    expect(find.text('item 4'), findsNothing);
    expect(find.text('item 3'), findsOneWidget);
  });
}
