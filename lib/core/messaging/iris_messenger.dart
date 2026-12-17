import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'iris_messages.dart';

/// Reusable IRIS feedback surfaces — snackbars, confirm dialogs, inline errors.
/// Prefer this over scattered ScaffoldMessenger / showDialog calls.
class IrisMessenger {
  IrisMessenger._();

  static void success(BuildContext context, String message) {
    _snack(context, message, background: AppColors.primary);
  }

  static void error(BuildContext context, Object error) {
    _snack(
      context,
      IrisMessages.fromFailure(error),
      background: AppColors.danger,
    );
  }

  static void info(BuildContext context, String message) {
    _snack(context, message, background: AppColors.info);
  }

  static void warning(BuildContext context, String message) {
    _snack(context, message, background: const Color(0xFFB45309));
  }

  static void _snack(
    BuildContext context,
    String message, {
    required Color background,
  }) {
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: background,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  /// Confirmation dialog. Returns true only when the user confirms.
  static Future<bool> confirm(
    BuildContext context, {
    required String message,
    String title = 'Confirm',
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }

  /// Full-page empty / error placeholder used by Lite screens.
  static Widget stateView({
    required String message,
    IconData icon = Icons.inbox_outlined,
    VoidCallback? onRetry,
    String? actionLabel,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: Text(actionLabel ?? 'Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
