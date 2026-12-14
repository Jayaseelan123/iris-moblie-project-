import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../app/router/app_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../../features/auth/login_screen.dart';

/// Shows the canonical "Sign Out?" confirmation dialog with a loading state,
/// double-tap guard, complete session cleanup, and full stack reset to Login.
Future<void> confirmAndSignOut(
  BuildContext context, {
  bool closeDrawerFirst = false,
}) async {
  final state = Provider.of<AppState>(context, listen: false);
  final navigator = Navigator.of(context, rootNavigator: true);
  final router = GoRouter.maybeOf(context);

  if (closeDrawerFirst && Navigator.of(context).canPop()) {
    Navigator.of(context).pop();
  }

  final signedOut = await showDialog<bool>(
    context: navigator.context,
    barrierDismissible: false,
    builder: (dialogCtx) {
      var isSigningOut = false;
      String? errorText;

      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.logout_rounded, color: AppColors.danger, size: 22),
                SizedBox(width: 8),
                Text(
                  'Sign Out?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Are you sure you want to sign out of your account?',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorText!,
                    style: const TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSigningOut ? null : () => Navigator.of(dialogCtx).pop(false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: isSigningOut
                    ? null
                    : () async {
                        setDialogState(() {
                          isSigningOut = true;
                          errorText = null;
                        });
                        try {
                          await state.logout();
                          if (dialogCtx.mounted) {
                            Navigator.of(dialogCtx).pop(true);
                          }
                        } catch (_) {
                          if (dialogCtx.mounted) {
                            setDialogState(() {
                              isSigningOut = false;
                              errorText = 'Unable to sign out cleanly. Please try again.';
                            });
                          }
                        }
                      },
                child: isSigningOut
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Sign Out',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          );
        },
      );
    },
  );

  if (signedOut != true) return;

  if (router != null) {
    router.go(AppRoutes.login);
  } else if (navigator.mounted) {
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
