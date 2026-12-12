import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/enhanced_wave_painter.dart';

void main() {
  group('EnhancedWavePainter.sampleXs', () {
    test('starts at 0 and ends exactly at the width', () {
      for (final width in [0.0, 3.0, 4.0, 100.0, 375.5, 562.25]) {
        final xs = EnhancedWavePainter.sampleXs(width, 4);
        expect(xs.first, 0);
        expect(xs.last, width);
      }
    });

    test('is strictly increasing with steps of at most the given step', () {
      for (final step in [1.0, 2.5, 4.0]) {
        final xs = EnhancedWavePainter.sampleXs(375.5, step);
        for (var i = 1; i < xs.length; i++) {
          expect(xs[i] - xs[i - 1], greaterThan(0));
          expect(xs[i] - xs[i - 1], lessThanOrEqualTo(step));
        }
      }
    });
  });

  group('EnhancedWavePainter.sampleStepFor', () {
    // Écart maximal entre la vraie courbe et les segments de pas [step].
    double maxError(EnhancedWavePainter painter, double width, double step) {
      double y(double x) =>
          sin(x / width * painter.frequency * 2 * pi) * painter.amplitude;
      final xs = EnhancedWavePainter.sampleXs(width, step);
      var worst = 0.0;
      for (var i = 1; i < xs.length; i++) {
        final a = xs[i - 1];
        final b = xs[i];
        for (var t = 0.0; t <= 1; t += 0.05) {
          final x = a + (b - a) * t;
          final chord = y(a) + (y(b) - y(a)) * t;
          worst = max(worst, (y(x) - chord).abs());
        }
      }
      return worst;
    }

    test('keeps the max step for the app presets', () {
      // Presets réels (carte, app bar, pill) sur des largeurs courantes,
      // élargies de 1,5× en rotation déterministe.
      final presets = [
        EnhancedWavePainter(frequency: 0.8, amplitude: 20),
        EnhancedWavePainter(frequency: 1, amplitude: 40),
        EnhancedWavePainter(frequency: 0.8, amplitude: 80),
      ];
      for (final painter in presets) {
        for (final width in [300.0, 390.0, 585.0]) {
          expect(
            painter.sampleStepFor(width),
            EnhancedWavePainter.maxSampleStep,
          );
        }
      }
    });

    test('shrinks the step for tight curves to stay under the max error', () {
      // Valeurs par défaut du constructeur sur une petite boîte.
      final painter = EnhancedWavePainter();
      final step = painter.sampleStepFor(50);
      expect(step, lessThan(EnhancedWavePainter.maxSampleStep));
      expect(step, greaterThanOrEqualTo(EnhancedWavePainter.minSampleStep));
      expect(
        maxError(painter, 50, step),
        lessThanOrEqualTo(EnhancedWavePainter.maxSampleError),
      );
      // Avec le pas maximal, les segments seraient visibles.
      expect(
        maxError(painter, 50, EnhancedWavePainter.maxSampleStep),
        greaterThan(1),
      );
    });

    test('falls back to the max step for a flat wave', () {
      expect(
        EnhancedWavePainter(amplitude: 0).sampleStepFor(100),
        EnhancedWavePainter.maxSampleStep,
      );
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

  group('EnhancedWavePainter guards', () {
    test('asserts that gap is positive', () {
      expect(() => EnhancedWavePainter(gap: 0), throwsAssertionError);
      expect(() => EnhancedWavePainter(gap: -4), throwsAssertionError);
    });

    test('paints nothing for an empty size', () {
      for (final size in [Size.zero, const Size(0, 40), const Size(40, 0)]) {
        for (final painter in [
          EnhancedWavePainter(angleVariation: 0.2),
          EnhancedWavePainter(
            angleVariation: 0.2,
            rotationAngleDegrees: 90,
            useExpansion: true,
          ),
        ]) {
          final canvas = _RecordingCanvas();
          painter.paint(canvas, size);
          expect(canvas.calls, isEmpty);
        }
      }
    });
  });

  group('AppWavePattern', () {
    Future<void> pump(WidgetTester tester, VoidCallback? onTap) {
      return tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: AppWavePattern(
              backgroundColor: Colors.blue,
              height: 100,
              width: 200,
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: const Text('hi'),
            ),
          ),
        ),
      );
    }

    final wavePaint = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is EnhancedWavePainter,
    );

    for (final (label, onTap) in [
      ('without onTap', null),
      ('with onTap', () {}),
    ]) {
      testWidgets(
          '$label isolates the pattern, not the child, in a '
          'RepaintBoundary', (tester) async {
        await pump(tester, onTap);

        expect(
          tester.getSize(find.byType(AppWavePattern)),
          const Size(200, 100),
        );
        expect(wavePaint, findsOneWidget);
        expect(find.text('hi'), findsOneWidget);
        expect(tester.getSize(wavePaint), const Size(200, 100));

        // Le RepaintBoundary le plus proche du motif, dans AppWavePattern.
        final boundary = find
            .ancestor(of: wavePaint, matching: find.byType(RepaintBoundary))
            .first;
        expect(
          find.descendant(
            of: find.byType(AppWavePattern),
            matching: boundary,
          ),
          findsOneWidget,
        );
        // L'enfant n'est pas dans ce RepaintBoundary.
        expect(
          find.descendant(of: boundary, matching: find.text('hi')),
          findsNothing,
        );

        // Un seul ClipRRect découpe fond, motif et enfant.
        final clip = find.descendant(
          of: find.byType(AppWavePattern),
          matching: find.byType(ClipRRect),
        );
        expect(clip, findsOneWidget);
        expect(
          find.descendant(of: clip, matching: wavePaint),
          findsOneWidget,
        );
        expect(
          find.descendant(of: clip, matching: find.text('hi')),
          findsOneWidget,
        );
      });
    }
  });
}

/// Canvas qui note chaque appel (dessin, transformation, save).
class _RecordingCanvas implements Canvas {
  final List<Symbol> calls = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation.memberName);
    return null;
  }
}
