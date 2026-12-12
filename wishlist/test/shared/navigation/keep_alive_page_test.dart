import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/navigation/floating_nav_bar_navigator.dart';

class _Counter extends StatefulWidget {
  const _Counter({required this.label});

  final String label;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => setState(() => taps++),
        child: Text('${widget.label}:$taps'),
      );
}

void main() {
  Widget pager({required bool keepAlive}) {
    Widget page(String label) => keepAlive
        ? KeepAlivePage(child: _Counter(label: label))
        : _Counter(label: label);
    return MaterialApp(
      home: PageView(children: [page('a'), page('b'), page('c')]),
    );
  }

  testWidgets('a page keeps its state when swiping away and back',
      (tester) async {
    await tester.pumpWidget(pager(keepAlive: true));
    await tester.tap(find.text('a:0'));
    await tester.pump();
    expect(find.text('a:1'), findsOneWidget);

    // Two pages away: the first one is far outside the cache extent
    await tester.drag(find.byType(PageView), const Offset(-800, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-800, 0));
    await tester.pumpAndSettle();
    expect(find.text('c:0'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(800, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(800, 0));
    await tester.pumpAndSettle();
    expect(find.text('a:1'), findsOneWidget);
  });

  testWidgets('without it the state is lost (control)', (tester) async {
    await tester.pumpWidget(pager(keepAlive: false));
    await tester.tap(find.text('a:0'));
    await tester.pump();

    await tester.drag(find.byType(PageView), const Offset(-800, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-800, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(800, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(800, 0));
    await tester.pumpAndSettle();
    expect(find.text('a:0'), findsOneWidget);
  });
}
