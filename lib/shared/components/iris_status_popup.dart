import 'package:flutter/material.dart';

enum IrisPopupTone { success, error, warning, info }

/// Shared animated enterprise popup dialog for authentication & form status
/// notifications across Login and Registration screens.
Future<void> showIrisStatusPopup(
  BuildContext context, {
  required IrisPopupTone tone,
  required String title,
  required String message,
  String primaryLabel = 'OK',
  VoidCallback? onPrimaryPressed,
  String? secondaryLabel,
  VoidCallback? onSecondaryPressed,
}) {
  final (Color accent, Color tint, IconData icon, String badgeText) = switch (tone) {
    IrisPopupTone.success => (
        const Color(0xFF0E382F),
        const Color(0xFFDCFCE7),
        Icons.check_circle_rounded,
        'SUCCESS',
      ),
    IrisPopupTone.error => (
        const Color(0xFFDC2626),
        const Color(0xFFFEE2E2),
        Icons.error_rounded,
        'ERROR',
      ),
    IrisPopupTone.warning => (
        const Color(0xFFD97706),
        const Color(0xFFFEF3C7),
        Icons.warning_amber_rounded,
        'ATTENTION',
      ),
    IrisPopupTone.info => (
        const Color(0xFF1D5CE5),
        const Color(0xFFDBEAFE),
        Icons.info_rounded,
        'NOTICE',
      ),
  };

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Material(
            color: Colors.white,
            elevation: 16,
            shadowColor: Colors.black.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 5, color: accent),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 14, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: tint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(icon, color: accent, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: tint,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    badgeText,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            icon: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF64748B)),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        message,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF475569),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (secondaryLabel != null && onSecondaryPressed != null) ...[
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                onSecondaryPressed();
                              },
                              child: Text(
                                secondaryLabel,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              onPrimaryPressed?.call();
                            },
                            child: Text(
                              primaryLabel,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}
