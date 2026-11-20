import 'package:flutter/material.dart';
import '../../domain/run_review.dart';
import '../../models/running_activity.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/run_review_text.dart';
import '../../widgets/auth_widgets.dart';

/// Bottom bar of the run review page: the hints (if any), "Save run" and
/// "Discard". Pure data in and two callbacks out, so it can be tested without
/// a ViewModel.
///
/// [error] is the save error of the last attempt; while it is set the primary
/// button reads "Retry save". [saving] shows the loading button and disables
/// both buttons.
class RunReviewBar extends StatelessWidget {
  const RunReviewBar({
    super.key,
    required this.activity,
    required this.saving,
    required this.error,
    required this.onSave,
    required this.onDiscard,
  });

  final RunningActivity activity;
  final bool saving;
  final String? error;
  final VoidCallback onSave;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final hints = reviewHints(
      distanceKm: activity.distanceKm,
      durationSeconds: activity.durationSeconds,
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            // Not stretched across a tablet.
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final hint in hints)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(reviewHintText(hint), style: AppText.bodySm),
                    ),
                  AuthErrorText(error),
                  const SizedBox(height: 10),
                  PillButton(
                    label: error != null ? 'Retry save' : 'Save run',
                    loading: saving,
                    onPressed: saving ? null : onSave,
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: saving ? null : onDiscard,
                    child: Text(
                      'Discard',
                      style: AppText.link.copyWith(
                        color: saving ? AppColors.muted : AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
