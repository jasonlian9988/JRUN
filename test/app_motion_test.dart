import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/theme/app_motion.dart';

void main() {
  test('durations and curve are the app rules', () {
    expect(AppMotion.short, const Duration(milliseconds: 150));
    expect(AppMotion.medium, const Duration(milliseconds: 250));
    expect(AppMotion.long, const Duration(milliseconds: 400));
    expect(AppMotion.curve, Curves.easeOutCubic);
  });

  Future<Duration> resolve(
    WidgetTester tester,
    Duration duration, {
    required bool disableAnimations,
  }) async {
    late Duration result;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Builder(
          builder: (context) {
            result = AppMotion.of(context, duration);
            return const SizedBox();
          },
        ),
      ),
    );
    return result;
  }

  testWidgets('the duration is unchanged when animations are on', (
    tester,
  ) async {
    for (final d in [AppMotion.short, AppMotion.medium, AppMotion.long]) {
      expect(await resolve(tester, d, disableAnimations: false), d);
    }
  });

  testWidgets('the duration is zero when "Remove animations" is on', (
    tester,
  ) async {
    for (final d in [AppMotion.short, AppMotion.medium, AppMotion.long]) {
      expect(await resolve(tester, d, disableAnimations: true), Duration.zero);
    }
  });
}
