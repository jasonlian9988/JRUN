import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/achievements.dart';
import '../../domain/celebrations.dart';
import '../../domain/personal_bests.dart';
import '../../domain/prediction.dart' show PredictionRun;
import '../../theme/app_colors.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_text.dart';
import '../../utils/achievement_format.dart';
import '../../widgets/auth_widgets.dart';
import '../profile/medal_image.dart';
import 'celebration_motion.dart';
import 'celebration_particles.dart';

/// Shows [items] one after another over the whole screen and completes when
/// the runner closes the last one ("Continue") or presses back. Does nothing
/// for an empty list.
Future<void> showCelebrations(BuildContext context, List<Celebration> items) {
  if (items.isEmpty) return Future.value();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    // The overlay draws and fades its own scrim.
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (dialogContext, _, _) => CelebrationOverlay(
      items: items,
      onDone: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

/// The medal image of a celebration.
String celebrationMedalAsset(Celebration c) => switch (c) {
      AchievementUnlocked(:final achievement) =>
        achievementMedalAssets[achievement.id]!,
      RecordBroken(:final record) => personalBestMedalAssets[record.kind]!,
    };

IconData celebrationFallbackIcon(Celebration c) => switch (c) {
      AchievementUnlocked(:final achievement) =>
        achievementFallbackIcons[achievement.id]!,
      RecordBroken(:final record) => personalBestFallbackIcons[record.kind]!,
    };

/// "Achievement unlocked" / "New personal best" after a save: scrim, medal
/// with overshoot and a slight turn, glow, two rings, a shine across the
/// medal, the text sliding up, "Continue" last, and a burst of confetti and
/// streamers. Several items play one after another ("1 OF 3").
///
/// One AnimationController (0..1, [celebrationDuration]) drives everything;
/// with "Remove animations" its duration is zero (AppMotion.of), so the end
/// state is shown at once without confetti or streamers.
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({
    super.key,
    required this.items,
    required this.onDone,
    this.seed = 7,
  });

  final List<Celebration> items;

  /// Called once, when "Continue" is tapped on the last item.
  final VoidCallback onDone;

  /// Seed of the first item's burst; the next items use seed + 1, + 2 ...
  final int seed;

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: celebrationDuration)
        ..addListener(_onTick);
  final _stageKey = GlobalKey();
  final _paintKey = GlobalKey();
  late CelebrationPainter _painter = _painterFor(0);
  int _index = 0;
  bool _started = false;
  bool _hapticGiven = false;
  bool _done = false;

  CelebrationPainter _painterFor(int index) => CelebrationPainter(
        progress: _controller,
        particles: CelebrationParticles.seeded(widget.seed + index),
        badgeCentre: _badgeCentre,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = AppMotion.of(context, celebrationDuration);
    if (!_started) {
      _started = true;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// One haptic tick per badge, when it appears.
  void _onTick() {
    if (!_hapticGiven &&
        _controller.value >= CelebrationFrame.badgeAppearsAt) {
      _hapticGiven = true;
      HapticFeedback.mediumImpact();
    }
  }

  void _continue() {
    if (_done) return;
    if (_index < widget.items.length - 1) {
      setState(() {
        _index++;
        _hapticGiven = false;
        _painter = _painterFor(_index);
      });
      _controller.forward(from: 0);
    } else {
      _done = true;
      widget.onDone();
    }
  }

  /// The badge centre in the confetti layer's coordinates, read while
  /// painting (layout is done by then); null before the first layout.
  Offset? _badgeCentre() {
    final stage = _stageKey.currentContext?.findRenderObject();
    final layer = _paintKey.currentContext?.findRenderObject();
    if (stage is! RenderBox ||
        layer is! RenderBox ||
        !stage.attached ||
        !layer.attached ||
        !stage.hasSize) {
      return null;
    }
    return layer.globalToLocal(
        stage.localToGlobal(stage.size.center(Offset.zero)));
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final item = widget.items[_index];
    final count = widget.items.length;

    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, box) {
          // 220 px on a phone in portrait (as in the preview), smaller when
          // the screen is short (phone in landscape).
          final stageSize = (box.maxHeight * 0.3).clamp(100.0, 220.0);
          final medalSize = stageSize * 150 / 220;
          // Built once per item; only their wrappers change per frame.
          final medal = MedalImage(
            key: ValueKey('medal-$_index'),
            asset: celebrationMedalAsset(item),
            fallbackIcon: celebrationFallbackIcon(item),
            size: medalSize,
          );
          final text = _CelebrationText(item: item);
          final button = SizedBox(
            width: 220,
            child: PillButton(label: 'Continue', onPressed: _continue),
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final f = CelebrationFrame(_controller.value, reduced: reduced);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: AppColors.celebrationScrim.withValues(
                            alpha: AppColors.celebrationScrim.a *
                                f.scrimOpacity),
                      ),
                      SafeArea(
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 28, vertical: 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (count > 1)
                                  Opacity(
                                    opacity: f.counterOpacity,
                                    child: Text(
                                      celebrationCounter(_index, count),
                                      style: AppText.labelCaption.copyWith(
                                        color: AppColors.tint,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                  ),
                                _Stage(
                                  key: _stageKey,
                                  frame: f,
                                  size: stageSize,
                                  medalSize: medalSize,
                                  medal: medal,
                                ),
                                const SizedBox(height: 6),
                                Opacity(
                                  opacity: f.textOpacity,
                                  child: Transform.translate(
                                    offset: Offset(0, f.textOffset),
                                    child: text,
                                  ),
                                ),
                                const SizedBox(height: 26),
                                IgnorePointer(
                                  ignoring: !f.buttonActive,
                                  child: Opacity(
                                    opacity: f.buttonOpacity,
                                    child: Transform.translate(
                                      offset: Offset(0, f.buttonOffset),
                                      child: button,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              // Above the text, as in the preview; taps go through.
              if (!reduced)
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(key: _paintKey, painter: _painter),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The medal with its glow, rings and shine.
class _Stage extends StatelessWidget {
  const _Stage({
    super.key,
    required this.frame,
    required this.size,
    required this.medalSize,
    required this.medal,
  });

  final CelebrationFrame frame;
  final double size;
  final double medalSize;
  final Widget medal;

  @override
  Widget build(BuildContext context) {
    final f = frame;
    Widget ring(double opacity, double scale) => Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: medalSize,
              height: medalSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 3),
              ),
            ),
          ),
        );

    final shined = f.shineVisible
        ? ShaderMask(
            // srcATop: the band only shows where the medal itself is drawn.
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment(-1, -0.35),
              end: Alignment(1, 0.35),
              colors: [
                AppColors.celebrationShineEdge,
                AppColors.celebrationShine,
                AppColors.celebrationShineEdge,
              ],
            ).createShader(Rect.fromLTWH(
              bounds.left + bounds.width * f.shineLeft,
              bounds.top,
              bounds.width * 0.4,
              bounds.height,
            )),
            child: medal,
          )
        : medal;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.scale(
            scale: f.glowScale,
            child: Opacity(
              opacity: f.glowOpacity,
              child: Container(
                width: size * 210 / 220,
                height: size * 210 / 220,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.celebrationGlow,
                      AppColors.celebrationGlowEdge,
                    ],
                    stops: [0, 0.7],
                  ),
                ),
              ),
            ),
          ),
          if (f.ring1Opacity > 0) ring(f.ring1Opacity, f.ring1Scale),
          if (f.ring2Opacity > 0) ring(f.ring2Opacity, f.ring2Scale),
          Opacity(
            opacity: f.badgeOpacity,
            child: Transform.rotate(
              angle: f.badgeAngle,
              child: Transform.scale(scale: f.badgeScale, child: shined),
            ),
          ),
        ],
      ),
    );
  }
}

/// Eyebrow, title and the line below: the description of an achievement, or
/// "old -> new" for a record.
class _CelebrationText extends StatelessWidget {
  const _CelebrationText({required this.item});

  final Celebration item;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            celebrationEyebrow(item),
            textAlign: TextAlign.center,
            style: AppText.labelCaption.copyWith(
              color: AppColors.primaryLight,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            celebrationTitle(item),
            textAlign: TextAlign.center,
            style: AppText.headlineLg.copyWith(
              color: AppColors.surface,
              fontSize: 34,
            ),
          ),
          const SizedBox(height: 4),
          switch (item) {
            AchievementUnlocked(:final achievement) => Text(
                achievementUnlockedLine(achievement.id),
                textAlign: TextAlign.center,
                style: AppText.bodyMd.copyWith(color: AppColors.tint),
              ),
            RecordBroken(:final record) => _RecordChange(record: record),
          },
        ],
      ),
    );
  }
}

class _RecordChange extends StatelessWidget {
  const _RecordChange({required this.record});

  final BrokenRecord record;

  @override
  Widget build(BuildContext context) {
    final (old, now) = recordChangeTexts(record);
    return Semantics(
      label: old == null
          ? 'New best $now'
          : 'Previous best $old, new best $now',
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        children: [
          if (old != null) ...[
            Text(old, style: AppText.number(22, color: AppColors.tint)),
            const Icon(Icons.arrow_forward,
                size: 20, color: AppColors.primaryLight),
          ],
          Text(now, style: AppText.number(30, color: AppColors.primaryLight)),
        ],
      ),
    );
  }
}

/// Two sample celebrations (an achievement and a record) for checking the
/// look and the frame rate on a device. Only reachable in debug builds
/// (kDebugMode), see AchievementsSection.
List<Celebration> debugSampleCelebrations() {
  assert(kDebugMode);
  final finisher = achievementsFor(
    runCount: 1,
    runs: const [PredictionRun(distanceKm: 5.2, durationSeconds: 1800)],
    weekKm: 0,
    weeklyGoalKm: null,
  ).firstWhere((a) => a.id == AchievementId.finisher5k);
  return [
    AchievementUnlocked(finisher),
    const RecordBroken(BrokenRecord(
      kind: PersonalBestKind.fastest1k,
      oldValue: 302,
      newValue: 288,
      activityId: 'debug',
    )),
  ];
}
