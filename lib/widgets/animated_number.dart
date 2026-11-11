import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

/// Builds [builder] with [value] and counts from the previous value to a new
/// one when [value] changes.
///
/// The first build shows [value] at once (no count from zero), and a rebuild
/// with the same value does nothing, so it is safe under a widget that
/// rebuilds on every Firestore snapshot. The animation lives in
/// [TweenAnimationBuilder]; no controller is created here.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({super.key, required this.value, required this.builder});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // No `begin`: the tween starts at its end, so nothing animates until
      // the end changes.
      tween: Tween<double>(end: value),
      duration: AppMotion.of(context, AppMotion.long),
      curve: AppMotion.curve,
      builder: (context, animated, _) => builder(context, animated),
    );
  }
}
