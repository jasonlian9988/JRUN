import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import '../../theme/app_colors.dart';
import 'celebration_motion.dart';

/// Confetti pieces per celebration.
const int confettiCount = 44;

/// Streamers that burst from the badge centre in a wide upward fan.
/// If the realme C55 drops frames, lower this to 6.
const int burstStreamerCount = 10;

/// Streamers that fall from the top-left and top-right corners, a little
/// later. If the realme C55 drops frames, lower this to 4.
const int cornerStreamerCount = 6;

/// Seconds into the timeline when the burst starts (the badge has landed).
const double burstStartSeconds = 0.28;

/// From this point of the timeline (0..1) everything left in the air fades
/// out, so no piece stays frozen on screen when the controller stops. (The
/// HTML preview simply stops on its last frame.)
const double particlesFadeFrom = 0.92;

/// Park-Miller "minimal standard" generator, the same as the preview, so a
/// seed always gives the same burst.
class _SeededRandom {
  _SeededRandom(int seed) : _s = seed <= 0 ? 7 : seed;
  int _s;

  double next() {
    _s = (_s * 16807) % 2147483647;
    return _s / 2147483647;
  }
}

/// The confetti and streamer colours: half app colours, half accents.
const List<Color> celebrationPalette = [
  ...AppColors.confettiTheme,
  ...AppColors.confettiAccent,
];

class ConfettiPiece {
  ConfettiPiece._({
    required this.vx,
    required this.vy,
    required double width,
    required double height,
    required this.color,
    required this.rotation,
    required this.spin,
    required this.delay,
  }) : rect = Rect.fromCenter(center: Offset.zero, width: width, height: height);

  final double vx;
  final double vy;

  /// The piece around its own centre (built once).
  final Rect rect;
  final Color color;
  final double rotation;
  final double spin;
  final double delay;

  /// Opacity [seconds] after the burst started (0 = not drawn).
  double alphaAt(double seconds) {
    final u = seconds - delay;
    if (u <= 0) return 0;
    return 1 - segment(u, 1.2, 1.9);
  }

  /// Position [u] seconds after its own start, from [origin].
  Offset positionAt(Offset origin, double u) => Offset(
        origin.dx + vx * u * (1 - 0.35 * u),
        origin.dy + vy * u + 520 * u * u,
      );
}

enum StreamerAnchor { badge, topLeft, topRight }

class Streamer {
  Streamer._({
    required this.anchor,
    required this.vx,
    required this.vy,
    required this.segments,
    required this.width,
    required this.color,
    required this.phase,
    required this.amplitude,
    required this.frequency,
    required this.gravity,
    required this.delay,
    required this.life,
  });

  final StreamerAnchor anchor;
  final double vx;
  final double vy;

  /// Body segments trailing behind the head.
  final int segments;

  /// Line width at the head; it tapers towards the tail.
  final double width;
  final Color color;
  final double phase;

  /// Flutter amplitude in px, reached from the 6th segment on.
  final double amplitude;
  final double frequency;
  final double gravity;
  final double delay;

  /// Seconds until it has faded out.
  final double life;

  /// Opacity [seconds] after the burst started (0 = not drawn).
  double alphaAt(double seconds) {
    final u = seconds - delay;
    if (u <= 0) return 0;
    return 1 - segment(u, life - 0.5, life);
  }

  /// Where the streamer starts in a canvas of [size]: the badge centre or
  /// just above a top corner.
  Offset originIn(Size size, Offset badge) => switch (anchor) {
        StreamerAnchor.badge => badge,
        StreamerAnchor.topLeft => const Offset(8, -12),
        StreamerAnchor.topRight => Offset(size.width - 8, -12),
      };

  /// Head position [u] seconds after its start: exponential drag plus
  /// gravity.
  double xAt(double ox, double u) => ox + vx * (1 - math.exp(-2.2 * u)) / 2.2;
  double yAt(double oy, double u) =>
      oy + vy * (1 - math.exp(-2.2 * u)) / 2.2 + 0.5 * gravity * u * u;
}

/// Every piece of one celebration, computed once from a seed (the same
/// order of random numbers as the preview's `seed()`).
class CelebrationParticles {
  CelebrationParticles._(this.confetti, this.streamers);

  factory CelebrationParticles.seeded([int seed = 7]) {
    final r = _SeededRandom(seed);
    const pal = celebrationPalette;
    final confetti = <ConfettiPiece>[
      for (var i = 0; i < confettiCount; i++)
        () {
          final a = r.next() * math.pi * 2;
          final v = 150 + r.next() * 260;
          return ConfettiPiece._(
            vx: math.cos(a) * v,
            vy: math.sin(a) * v - 120,
            width: 5 + r.next() * 6,
            height: 8 + r.next() * 8,
            color: pal[i % pal.length],
            rotation: r.next() * 6,
            spin: (r.next() - 0.5) * 14,
            delay: r.next() * 0.08,
          );
        }(),
    ];
    Color streamerColour(int i) => pal[(i * 3 + 2) % pal.length];
    final streamers = <Streamer>[
      for (var i = 0; i < burstStreamerCount; i++)
        () {
          // A wide upward fan: -90 degrees +- about 75.
          final a = -math.pi / 2 + (r.next() - 0.5) * 2.6;
          final v = 300 + r.next() * 260;
          return Streamer._(
            anchor: StreamerAnchor.badge,
            vx: math.cos(a) * v,
            vy: math.sin(a) * v,
            segments: 16,
            width: 6 + r.next() * 3,
            color: streamerColour(i),
            phase: r.next() * 6,
            amplitude: 6 + r.next() * 7,
            frequency: 11 + r.next() * 6,
            gravity: 300 + r.next() * 120,
            delay: r.next() * 0.1,
            life: 1.5 + r.next() * 0.5,
          );
        }(),
      for (var i = 0; i < cornerStreamerCount; i++)
        () {
          final left = i.isEven;
          return Streamer._(
            anchor: left ? StreamerAnchor.topLeft : StreamerAnchor.topRight,
            vx: (left ? 1 : -1) * (60 + r.next() * 130),
            vy: 180 + r.next() * 140,
            segments: 18,
            width: 6 + r.next() * 3,
            color: streamerColour(i + 4),
            phase: r.next() * 6,
            amplitude: 7 + r.next() * 7,
            frequency: 9 + r.next() * 5,
            gravity: 260,
            delay: 0.12 + r.next() * 0.25,
            life: 1.8 + r.next() * 0.4,
          );
        }(),
    ];
    return CelebrationParticles._(
      List.unmodifiable(confetti),
      List.unmodifiable(streamers),
    );
  }

  final List<ConfettiPiece> confetti;
  final List<Streamer> streamers;

  /// Opacity of the most visible piece at [t] (0..1 of the timeline);
  /// 0 = nothing is drawn.
  double maxAlphaAt(double t) {
    final seconds = t * celebrationSeconds - burstStartSeconds;
    final tail = 1 - segment(t, particlesFadeFrom, 1);
    if (seconds <= 0 || tail <= 0) return 0;
    var best = 0.0;
    for (final p in confetti) {
      best = math.max(best, p.alphaAt(seconds));
    }
    for (final k in streamers) {
      best = math.max(best, k.alphaAt(seconds));
    }
    return best * tail;
  }
}

/// Draws the confetti and streamers of [particles] at [progress]. Repaints
/// on every tick of [progress] without rebuilding any widget. Two [Paint]s
/// are reused for every piece; nothing else is built per piece but the
/// small offsets and colours of the draw calls.
class CelebrationPainter extends CustomPainter {
  CelebrationPainter({
    required this.progress,
    required this.particles,
    required this.badgeCentre,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final CelebrationParticles particles;

  /// The badge centre in this painter's coordinates; null before layout
  /// (then 40 % down the middle is used).
  final Offset? Function() badgeCentre;

  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final seconds = t * celebrationSeconds - burstStartSeconds;
    final tail = 1 - segment(t, particlesFadeFrom, 1);
    if (seconds <= 0 || tail <= 0) return;
    final centre =
        badgeCentre() ?? Offset(size.width / 2, size.height * 0.4);

    for (final p in particles.confetti) {
      final alpha = p.alphaAt(seconds) * tail;
      if (alpha <= 0) continue;
      final u = seconds - p.delay;
      final at = p.positionAt(centre, u);
      _fill.color = p.color.withAlpha((alpha * 255).round());
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(p.rotation + p.spin * u)
        ..drawRect(p.rect, _fill)
        ..restore();
    }

    for (final k in particles.streamers) {
      final alpha = k.alphaAt(seconds) * tail;
      if (alpha <= 0) continue;
      final u0 = seconds - k.delay;
      final origin = k.originIn(size, centre);
      _stroke.color = k.color.withAlpha((alpha * 255).round());
      var px = 0.0, py = 0.0;
      for (var j = 0; j <= k.segments; j++) {
        // Each segment is where the head was a moment earlier.
        final u = u0 - j * 0.016;
        if (u < 0) break;
        final x = k.xAt(origin.dx, u);
        final y = k.yAt(origin.dy, u);
        final dx = k.xAt(origin.dx, u + 0.01) - x;
        final dy = k.yAt(origin.dy, u + 0.01) - y;
        final len = math.sqrt(dx * dx + dy * dy);
        final l = len == 0 ? 1.0 : len;
        // Flutter sideways to the direction, stronger towards the tail.
        final f = math.sin(u * k.frequency + j * 0.55 + k.phase) *
            k.amplitude *
            math.min(1.0, j / 6);
        final qx = x - dy / l * f;
        final qy = y + dx / l * f;
        if (j > 0) {
          _stroke.strokeWidth = k.width * (1 - j / (k.segments * 1.4));
          canvas.drawLine(Offset(px, py), Offset(qx, qy), _stroke);
        }
        px = qx;
        py = qy;
      }
    }
  }

  @override
  bool shouldRepaint(CelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.particles != particles;
}
