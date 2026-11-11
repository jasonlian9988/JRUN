import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Thin rounded progress bar: [fraction] (0..1) of the track is filled with
/// [color].
///
/// The fill grows from 0 the first time the bar is built and moves from the
/// old to the new value when [fraction] changes; it never loops. The bar is
/// decoration (the number next to it says the same), so it is hidden from
/// screen readers.
class AnimatedFillBar extends StatelessWidget {
  const AnimatedFillBar({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 4,
    this.trackColor = AppColors.hairline,
  });

  final double fraction;
  final Color color;
  final double height;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final target = fraction.isFinite ? fraction.clamp(0.0, 1.0).toDouble() : 0.0;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: trackColor)),
              Align(
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: target),
                  duration: AppMotion.of(context, AppMotion.long),
                  curve: AppMotion.curve,
                  builder: (context, value, _) => FractionallySizedBox(
                    widthFactor: value.clamp(0.0, 1.0).toDouble(),
                    heightFactor: 1,
                    child: ColoredBox(color: color),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
