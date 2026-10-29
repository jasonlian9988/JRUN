import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../repositories/pending_sync_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/sync_text.dart';
import '../../viewmodels/auth_viewmodel.dart';

/// Asks for confirmation before logging out. If runs are still waiting to
/// sync, the dialog says so and the destructive button reads "Log out anyway".
Future<void> confirmLogout(
  BuildContext context, {
  required String uid,
  PendingSyncRepository? pending,
}) async {
  final auth = context.read<AuthViewModel>();

  var pendingCount = 0;
  try {
    pendingCount =
        await (pending ?? PendingSyncRepository()).pendingRunCount(uid);
  } catch (_) {
    pendingCount = 0; // cannot tell: fall back to the normal dialog
  }
  if (!context.mounted) return;

  final warning = pendingRunsMessage(pendingCount);
  final hasPending = warning.isNotEmpty;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(hasPending ? 'Unsynced runs' : 'Log out?',
          style: AppText.headlineSm),
      content: Text(
        hasPending ? warning : 'You will need to log in again to use JRun.',
        style: AppText.bodyMuted,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(hasPending ? 'Stay logged in' : 'Cancel',
              style: AppText.link),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(hasPending ? 'Log out anyway' : 'Log out',
              style: AppText.link.copyWith(color: AppColors.error)),
        ),
      ],
    ),
  );
  if (ok == true) auth.logout();
}
