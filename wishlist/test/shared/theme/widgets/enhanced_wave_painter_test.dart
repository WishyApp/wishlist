import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/enhanced_wave_painter.dart';

void main() {
  group('EnhancedWavePainter.sampleXs', () {
    test('starts at 0 and ends exactly at the width', () {
      for (final width in [0.0, 3.0, 4.0, 100.0, 375.5, 562.25]) {
        final xs = EnhancedWavePainter.sampleXs(width);
        expect(xs.first, 0);
        expect(xs.last, width);
      }
    });

    test('is strictly increasing with steps of at most sampleStep', () {
      final xs = EnhancedWavePainter.sampleXs(375.5);
      for (var i = 1; i < xs.length; i++) {
        expect(xs[i] - xs[i - 1], greaterThan(0));
        expect(
          xs[i] - xs[i - 1],
          lessThanOrEqualTo(EnhancedWavePainter.sampleStep),
        );
      }
    });
  });

  group('EnhancedWavePainter.shouldRepaint', () {
    final base = EnhancedWavePainter(thickness: 12, gap: 42);

    test('false for identical parameters', () {
      expect(
        EnhancedWavePainter(thickness: 12, gap: 42).shouldRepaint(base),
        isFalse,
      );
    });

    test('true when thickness or gap change', () {
      expect(
        EnhancedWavePainter(thickness: 16, gap: 42).shouldRepaint(base),
        isTrue,
      );
      expect(
        EnhancedWavePainter(thickness: 12, gap: 48).shouldRepaint(base),
        isTrue,
      );
    });
  });

  testWidgets('AppWavePattern isolates the pattern in a RepaintBoundary',
      (tester) async {
    for (final onTap in [null, () {}]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: AppWavePattern(
              backgroundColor: Colors.blue,
              height: 100,
              width: 200,
              onTap: onTap,
              child: const Text('hi'),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(AppWavePattern)), const Size(200, 100));
      expect(
        find.descendant(
          of: find.byType(AppWavePattern),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
      expect(find.text('hi'), findsOneWidget);
    }
  });
}
