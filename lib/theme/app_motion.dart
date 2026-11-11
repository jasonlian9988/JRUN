import 'package:flutter/material.dart';

/// Motion rules for the whole app, in one place.
///
/// Animations are transitions only: they never delay data and nothing loops.
/// Read durations through [of] so that Android's "Remove animations" setting
/// turns every one of them into an instant change.
class AppMotion {
  AppMotion._();

  /// Press feedback, small state changes.
  static const Duration short = Duration(milliseconds: 150);

  /// Cross-fades.
  static const Duration medium = Duration(milliseconds: 250);

  /// Values that move: progress bars, counting numbers.
  static const Duration long = Duration(milliseconds: 400);

  static const Curve curve = Curves.easeOutCubic;

  /// [duration], or [Duration.zero] when the system asks for no animations.
  ///
  /// `MediaQuery.disableAnimationsOf` is the flag the SDK documents as
  /// Android's "Remove animations" accessibility setting
  /// (flutter/lib/src/widgets/media_query.dart, `MediaQueryData.disableAnimations`).
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
