import '../domain/run_review.dart';

/// The line shown on the review page for a [ReviewHint].
String reviewHintText(ReviewHint hint) => switch (hint) {
      ReviewHint.unusuallyFast =>
        'This pace looks unusually fast. GPS may have been inaccurate.',
      ReviewHint.slowForRunning =>
        "This pace is very slow for running. It won't count towards race predictions.",
      ReviewHint.shortForPrediction =>
        "Runs under 1 km aren't used for race predictions.",
    };
