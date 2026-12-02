import 'dart:math' as math;

/// The timeline of one celebration (one badge), taken from
/// tool/preview/achievement_animation_preview.html (`frame(t)`): one 0-1
/// value drives every part, so one AnimationController plays it.
const Duration celebrationDuration = Duration(milliseconds: 2600);

/// [celebrationDuration] in seconds, for the particle physics.
const double celebrationSeconds = 2.6;

double _clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

/// Progress of [t] inside the window [a]..[b], 0..1.
double segment(double t, double a, double b) => _clamp01((t - a) / (b - a));

double easeOutCubic(double t) {
  final x = 1 - t;
  return 1 - x * x * x;
}

/// Ease with an overshoot: 0 at 0, about 1.13 on the way, exactly 1 at 1.
double easeOutBack(double t) {
  const c1 = 1.9;
  const c3 = c1 + 1;
  final x = t - 1;
  return 1 + c3 * x * x * x + c1 * x * x;
}

/// Where every widget part of the celebration is at [t] (0..1). The confetti
/// and streamers are in CelebrationParticles.
///
/// [reduced] is the preview's "reduced motion" variant (no overshoot, turn,
/// rings or shine). With Android's "Remove animations" the controller has no
/// duration (AppMotion.of), so only its end state (t = 1) is ever shown.
class CelebrationFrame {
  factory CelebrationFrame(double t, {bool reduced = false}) {
    final b = segment(t, 0.07, 0.32);
    final g = segment(t, 0.12, 0.5);
    final sh = segment(t, 0.42, 0.62);
    final tx = segment(t, 0.3, 0.5);
    final bt = segment(t, buttonFromT, 0.64);
    double ring(double from) {
      final k = segment(t, from, from + 0.34);
      return k > 0 && k < 1 ? (1 - k) * 0.8 : 0;
    }

    return CelebrationFrame._(
      scrimOpacity: segment(t, 0, 0.08),
      badgeOpacity: segment(t, badgeAppearsAt, 0.12),
      badgeScale:
          reduced ? easeOutCubic(segment(t, 0.05, 0.25)) : easeOutBack(b),
      badgeAngle: reduced ? 0 : -14 * math.pi / 180 * (1 - easeOutCubic(b)),
      glowOpacity: _clamp01(reduced
          ? 0.6 * segment(t, 0.1, 0.3)
          : (g < 1 ? math.sin(g * math.pi) : 0) * 0.9 +
              0.25 * segment(t, 0.5, 1)),
      glowScale: 0.7 + 0.5 * easeOutCubic(g),
      ring1Opacity: reduced ? 0 : ring(0.16),
      ring1Scale: 1 + 0.9 * easeOutCubic(segment(t, 0.16, 0.5)),
      ring2Opacity: reduced ? 0 : ring(0.28),
      ring2Scale: 1 + 0.9 * easeOutCubic(segment(t, 0.28, 0.62)),
      shineLeft: -0.6 + 1.8 * easeOutCubic(sh),
      shineVisible: !reduced,
      textOpacity: tx,
      textOffset: (1 - easeOutCubic(tx)) * 16,
      buttonOpacity: bt,
      buttonOffset: (1 - easeOutCubic(bt)) * 10,
      counterOpacity: segment(t, 0.1, 0.3),
    );
  }

  const CelebrationFrame._({
    required this.scrimOpacity,
    required this.badgeOpacity,
    required this.badgeScale,
    required this.badgeAngle,
    required this.glowOpacity,
    required this.glowScale,
    required this.ring1Opacity,
    required this.ring1Scale,
    required this.ring2Opacity,
    required this.ring2Scale,
    required this.shineLeft,
    required this.shineVisible,
    required this.textOpacity,
    required this.textOffset,
    required this.buttonOpacity,
    required this.buttonOffset,
    required this.counterOpacity,
  });

  /// The badge starts to fade in here: the haptic tick is given at this point.
  static const double badgeAppearsAt = 0.07;

  /// "Continue" fades in from here and cannot be tapped before.
  static const double buttonFromT = 0.5;

  final double scrimOpacity;
  final double badgeOpacity;
  final double badgeScale;

  /// Radians; -14 degrees at the start, 0 when the badge has landed.
  final double badgeAngle;
  final double glowOpacity;
  final double glowScale;
  final double ring1Opacity;
  final double ring1Scale;
  final double ring2Opacity;
  final double ring2Scale;

  /// Left edge of the shine band as a fraction of the badge width (the band
  /// is 0.4 wide): -0.6 = still left of the badge, 1.2 = gone past it.
  final double shineLeft;
  final bool shineVisible;
  final double textOpacity;

  /// Pixels the text sits below its place (slides up to 0).
  final double textOffset;
  final double buttonOpacity;
  final double buttonOffset;
  final double counterOpacity;

  /// "Continue" reacts to taps only once it has started to appear.
  bool get buttonActive => buttonOpacity > 0;
}
