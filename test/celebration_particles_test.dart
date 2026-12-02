import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/theme/app_colors.dart';
import 'package:JRun/views/celebration/celebration_motion.dart';
import 'package:JRun/views/celebration/celebration_particles.dart';

void main() {
  group('timeline', () {
    test('is 2.6 s long', () {
      expect(celebrationDuration, const Duration(milliseconds: 2600));
      expect(celebrationSeconds, 2.6);
    });

    test('starts empty and ends with everything in place', () {
      final start = CelebrationFrame(0);
      expect(start.scrimOpacity, 0);
      expect(start.badgeOpacity, 0);
      expect(start.textOpacity, 0);
      expect(start.buttonOpacity, 0);
      expect(start.buttonActive, isFalse);

      final end = CelebrationFrame(1);
      expect(end.scrimOpacity, 1);
      expect(end.badgeOpacity, 1);
      expect(end.badgeScale, closeTo(1, 1e-9));
      expect(end.badgeAngle, closeTo(0, 1e-9));
      expect(end.textOpacity, 1);
      expect(end.textOffset, closeTo(0, 1e-9));
      expect(end.buttonOpacity, 1);
      expect(end.buttonActive, isTrue);
      expect(end.ring1Opacity, 0);
      expect(end.ring2Opacity, 0);
    });

    test('the badge overshoots and starts turned', () {
      var peak = 0.0;
      for (var t = 0.07; t <= 0.32; t += 0.005) {
        final s = CelebrationFrame(t).badgeScale;
        if (s > peak) peak = s;
      }
      expect(peak, greaterThan(1.05));
      expect(CelebrationFrame(0.08).badgeAngle, lessThan(0));
    });

    test('"Continue" cannot be tapped before it starts to appear', () {
      expect(CelebrationFrame(0.49).buttonActive, isFalse);
      expect(CelebrationFrame(0.51).buttonActive, isTrue);
    });

    test('the reduced variant has no overshoot, turn, rings or shine', () {
      for (var t = 0.0; t <= 1.0; t += 0.01) {
        final f = CelebrationFrame(t, reduced: true);
        expect(f.badgeScale, lessThanOrEqualTo(1 + 1e-9));
        expect(f.badgeAngle, 0);
        expect(f.ring1Opacity, 0);
        expect(f.ring2Opacity, 0);
        expect(f.shineVisible, isFalse);
      }
    });

    test('easings hit their end points', () {
      expect(easeOutBack(0), closeTo(0, 1e-9));
      expect(easeOutBack(1), closeTo(1, 1e-9));
      expect(easeOutCubic(0), 0);
      expect(easeOutCubic(1), 1);
      expect(segment(0.5, 0.4, 0.6), closeTo(0.5, 1e-9));
      expect(segment(0.1, 0.4, 0.6), 0);
      expect(segment(0.9, 0.4, 0.6), 1);
    });
  });

  group('particles', () {
    test('44 confetti pieces, 10 burst and 6 corner streamers', () {
      final p = CelebrationParticles.seeded();
      expect(p.confetti, hasLength(confettiCount));
      expect(confettiCount, 44);
      final burst =
          p.streamers.where((s) => s.anchor == StreamerAnchor.badge);
      final corners =
          p.streamers.where((s) => s.anchor != StreamerAnchor.badge);
      expect(burst, hasLength(10));
      expect(corners, hasLength(6));
      expect(corners.where((s) => s.anchor == StreamerAnchor.topLeft),
          hasLength(3));
      expect(corners.where((s) => s.anchor == StreamerAnchor.topRight),
          hasLength(3));
    });

    test('the same seed gives the same burst; another seed does not', () {
      final a = CelebrationParticles.seeded(7);
      final b = CelebrationParticles.seeded(7);
      final c = CelebrationParticles.seeded(8);
      for (var i = 0; i < confettiCount; i++) {
        expect(a.confetti[i].vx, b.confetti[i].vx);
        expect(a.confetti[i].vy, b.confetti[i].vy);
        expect(a.confetti[i].delay, b.confetti[i].delay);
      }
      expect(a.confetti.first.vx, isNot(c.confetti.first.vx));
    });

    test('burst streamers fly upwards and corner ones start late and fall',
        () {
      final p = CelebrationParticles.seeded();
      for (final s in p.streamers) {
        if (s.anchor == StreamerAnchor.badge) {
          expect(s.vy, lessThan(0), reason: 'upward fan');
          expect(s.segments, 16);
        } else {
          expect(s.vy, greaterThan(0));
          expect(s.delay, greaterThanOrEqualTo(0.12));
          expect(s.vx > 0, s.anchor == StreamerAnchor.topLeft,
              reason: 'left corner moves right, right corner moves left');
        }
      }
    });

    test('mixed palette: app colours and accent colours, about half each', () {
      final p = CelebrationParticles.seeded();
      final colours = [
        for (final c in p.confetti) c.color,
        for (final s in p.streamers) s.color,
      ];
      final theme =
          colours.where(AppColors.confettiTheme.contains).length;
      final accent =
          colours.where(AppColors.confettiAccent.contains).length;
      expect(theme + accent, colours.length);
      expect(theme / colours.length, inInclusiveRange(0.4, 0.6));
      expect(accent / colours.length, inInclusiveRange(0.4, 0.6));
      // Streamers on their own are mixed too.
      final streamerAccents = p.streamers
          .where((s) => AppColors.confettiAccent.contains(s.color))
          .length;
      expect(streamerAccents, inInclusiveRange(6, 10));
    });

    test('nothing before the burst and nothing left at the end', () {
      final p = CelebrationParticles.seeded();
      expect(p.maxAlphaAt(0), 0);
      expect(p.maxAlphaAt(burstStartSeconds / celebrationSeconds), 0);
      expect(p.maxAlphaAt(0.3), greaterThan(0.9));
      expect(p.maxAlphaAt(1), 0,
          reason: 'no piece may stay frozen when the controller stops');
    });

    test('a streamer body tapers from head to tail', () {
      final s = CelebrationParticles.seeded().streamers.first;
      final head = s.width * (1 - 1 / (s.segments * 1.4));
      final tail = s.width * (1 - s.segments / (s.segments * 1.4));
      expect(tail, greaterThan(0));
      expect(tail, lessThan(head));
    });
  });
}
