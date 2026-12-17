import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../lite_modules.dart';
import 'guided_tour_scope.dart';

/// Contextual Help control for important Lite screens.
class ContextualHelpButton extends StatelessWidget {
  const ContextualHelpButton({
    super.key,
    this.helpId,
    this.module,
    this.tooltip = 'Guide me',
  });

  /// Contextual help id (e.g. how_create_project) or null to open module tour.
  final String? helpId;
  final LiteModule? module;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: const Icon(Icons.help_outline_rounded, color: AppColors.primary),
      onPressed: () {
        final tour = GuidedTourScope.maybeOf(context);
        if (tour == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Guided tour is not available here.')),
          );
          return;
        }
        if (helpId != null) {
          tour.startContextual(helpId!);
        } else if (module != null) {
          tour.startModuleTour(module!);
        } else {
          tour.replayFullTour();
        }
      },
    );
  }
}

/// Compact text action used in empty states / headers.
class ContextualHelpLink extends StatelessWidget {
  const ContextualHelpLink({
    super.key,
    required this.label,
    this.helpId,
    this.module,
  });

  final String label;
  final String? helpId;
  final LiteModule? module;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () {
        final tour = GuidedTourScope.maybeOf(context);
        if (tour == null) return;
        if (helpId != null) {
          tour.startContextual(helpId!);
        } else if (module != null) {
          tour.startModuleTour(module!);
        }
      },
      icon: const Icon(Icons.tour_outlined, size: 18),
      label: Text(label),
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    );
  }
}
