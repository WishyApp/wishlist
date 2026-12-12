import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Neige qui tombe sur toute la surface du parent pendant [duration], sans
/// capter les touchers, puis s'arrête.
///
/// Les flocons déjà en l'air finissent leur chute ; plus aucun ne repart du
/// haut. Une fois le dernier sorti, le [Ticker] s'arrête : plus rien n'est
/// repeint. La position de chaque flocon se calcule à partir du temps écoulé :
/// rien n'est reconstruit, seule la couche de neige se repeint, isolée par un
/// [RepaintBoundary]. Avec « réduire les animations », il ne neige pas.
class Snowfall extends StatefulWidget {
  const Snowfall({
    super.key,
    this.flakeCount = 24,
    this.seed = 0,
    this.duration = const Duration(seconds: 3),
  });

  final int flakeCount;

  /// Graine des positions de départ des flocons
  final int seed;

  /// Durée pendant laquelle de nouveaux flocons tombent
  final Duration duration;

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final List<_Flake> _flakes;

  /// Hauteur de la zone de neige, connue au premier layout
  double? _height;

  bool _disabled = false;

  double get _snowSeconds => widget.duration.inMicroseconds / 1e6;

  @override
  void initState() {
    super.initState();
    _flakes = _Flake.generate(widget.flakeCount, widget.seed);
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disabled = MediaQuery.disableAnimationsOf(context);
    if (_disabled) {
      _ticker.stop();
    } else if (!_ticker.isActive && _seconds.value == 0) {
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final seconds = elapsed.inMicroseconds / 1e6;
    _seconds.value = seconds;
    final height = _height;
    if (height != null && seconds > _endTime(height)) {
      _ticker.stop();
    }
  }

  /// Instant où le dernier flocon sort par le bas
  double _endTime(double height) {
    final travel = _SnowPainter.travel(height);
    return _flakes
        .map((flake) => flake.lastExit(travel, _snowSeconds))
        .reduce(max);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_disabled) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _height = constraints.maxHeight;
            return CustomPaint(
              size: Size.infinite,
              painter: _SnowPainter(
                flakes: _flakes,
                seconds: _seconds,
                snowSeconds: _snowSeconds,
              ),
            );
          },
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

  /// Instant où le flocon sort pour de bon : à la fin de la traversée en
  /// cours quand la neige s'arrête
  double lastExit(double travel, double snowSeconds) {
    return ((lap(travel, snowSeconds) + 1) * travel - y * travel) / speed;
  }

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
  }) : super(repaint: seconds);

  /// Un flocon sort par le bas puis revient par le haut, hors du cadre
  static const double _margin = 4;

  static double travel(double height) => height + 2 * _margin;

  final List<_Flake> flakes;
  final ValueNotifier<double> seconds;
  final double snowSeconds;

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final travel = _SnowPainter.travel(size.height);
    final paint = Paint();
    for (final flake in flakes) {
      // Après la fin de la neige, un flocon sorti ne revient plus
      if (flake.lap(travel, t) > flake.lap(travel, snowSeconds)) {
        continue;
      }
      final y = flake.distance(travel, t) % travel - _margin;
      final x = flake.x * size.width + sin(flake.phase + t * 1.4) * flake.sway;
      paint.color = Colors.white.withValues(alpha: flake.opacity);
      canvas.drawCircle(Offset(x, y), flake.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) {
    return !identical(oldDelegate.flakes, flakes) ||
        oldDelegate.seconds != seconds ||
        oldDelegate.snowSeconds != snowSeconds;
  }
}
