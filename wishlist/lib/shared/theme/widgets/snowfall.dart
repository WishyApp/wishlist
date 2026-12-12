import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Neige qui tombe sur toute la surface du parent pendant [duration], sans
/// capter les touchers, puis s'efface.
///
/// Plus aucun flocon ne repart du haut après [duration] ; ceux déjà en l'air
/// continuent leur chute, puis toute la couche s'estompe en [fadeDuration],
/// [fadeDelay] après la fin de la neige : les flocons encore visibles
/// disparaissent en fondu plutôt que de traîner. À la fin du fondu le [Ticker]
/// s'arrête : plus rien n'est repeint. La position de chaque flocon se calcule
/// à partir du temps écoulé : rien n'est reconstruit, seule la couche de neige
/// se repeint, isolée par un [RepaintBoundary]. Avec « réduire les
/// animations », il ne neige pas ; si l'option est activée en cours de route,
/// la neige s'arrête net.
class Snowfall extends StatefulWidget {
  const Snowfall({
    super.key,
    this.flakeCount = 24,
    this.seed = 0,
    this.duration = const Duration(seconds: 3),
  });

  /// Délai entre la fin de la neige et le début du fondu
  static const Duration fadeDelay = Duration(milliseconds: 400);

  /// Durée du fondu
  static const Duration fadeDuration = Duration(milliseconds: 600);

  final int flakeCount;

  /// Graine des positions de départ des flocons
  final int seed;

  /// Durée pendant laquelle de nouveaux flocons tombent
  final Duration duration;

  /// Durée totale visible : la neige, puis le délai et le fondu
  Duration get totalDuration => duration + fadeDelay + fadeDuration;

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final List<_Flake> _flakes;

  /// La neige est interrompue (animations réduites) : plus rien à peindre
  bool _finished = false;

  static double _toSeconds(Duration d) => d.inMicroseconds / 1e6;

  @override
  void initState() {
    super.initState();
    _flakes = _Flake.generate(widget.flakeCount, widget.seed);
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Une neige interrompue ne reprend pas : ses flocons resteraient figés
      _finished = true;
      _ticker.stop();
    } else if (!_finished && !_ticker.isActive && _seconds.value == 0) {
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final seconds = _toSeconds(elapsed);
    // Le dernier tick peint la couche entièrement estompée, dans le même
    // frame : rien d'autre n'est planifié ensuite
    _seconds.value = seconds;
    if (seconds >= _toSeconds(widget.totalDuration)) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _SnowPainter(
            flakes: _flakes,
            seconds: _seconds,
            snowSeconds: _toSeconds(widget.duration),
            fadeStart: _toSeconds(widget.duration + Snowfall.fadeDelay),
            fadeSeconds: _toSeconds(Snowfall.fadeDuration),
          ),
        ),
      ),
    );
  }
}

class _Flake {
  const _Flake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
    required this.sway,
    required this.opacity,
  });

  /// Position de départ, en fraction de la largeur et de la hauteur
  final double x;
  final double y;
  final double radius;

  /// Vitesse de chute, en px par seconde : les gros flocons tombent plus vite
  final double speed;
  final double phase;

  /// Amplitude du balancement horizontal, en px
  final double sway;
  final double opacity;

  /// Distance parcourue depuis le haut de la zone à l'instant [t]
  double distance(double travel, double t) => y * travel + speed * t;

  /// Nombre de traversées terminées à [t] : 0 pendant la première
  int lap(double travel, double t) => distance(travel, t) ~/ travel;

  static List<_Flake> generate(int count, int seed) {
    final random = Random(seed);
    return List.generate(count, (_) {
      final radius = 1.5 + random.nextDouble() * 1.9;
      return _Flake(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: radius,
        speed: 8 + radius * 7 + random.nextDouble() * 6,
        phase: random.nextDouble() * 2 * pi,
        sway: 3 + random.nextDouble() * 5,
        opacity: 0.55 + random.nextDouble() * 0.4,
      );
    });
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter({
    required this.flakes,
    required this.seconds,
    required this.snowSeconds,
    required this.fadeStart,
    required this.fadeSeconds,
  }) : super(repaint: seconds);

  /// Un flocon sort par le bas puis revient par le haut, hors du cadre
  static const double _margin = 4;

  static double travel(double height) => height + 2 * _margin;

  final List<_Flake> flakes;
  final ValueNotifier<double> seconds;
  final double snowSeconds;

  /// Instant où la couche commence à s'estomper, et durée du fondu
  final double fadeStart;
  final double fadeSeconds;

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final travel = _SnowPainter.travel(size.height);
    // Opacité de la couche : 1 jusqu'au fondu, puis 0 à la fin
    final fade = (1 - (t - fadeStart) / fadeSeconds).clamp(0.0, 1.0);
    final paint = Paint();
    for (final flake in flakes) {
      // Après la fin de la neige, un flocon sorti ne revient plus
      if (flake.lap(travel, t) > flake.lap(travel, snowSeconds)) {
        continue;
      }
      final y = flake.distance(travel, t) % travel - _margin;
      final x = flake.x * size.width + sin(flake.phase + t * 1.4) * flake.sway;
      paint.color = Colors.white.withValues(alpha: flake.opacity * fade);
      canvas.drawCircle(Offset(x, y), flake.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) {
    return !identical(oldDelegate.flakes, flakes) ||
        oldDelegate.seconds != seconds ||
        oldDelegate.snowSeconds != snowSeconds ||
        oldDelegate.fadeStart != fadeStart ||
        oldDelegate.fadeSeconds != fadeSeconds;
  }
}
