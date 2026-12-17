import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/components/iris_brand_logo.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';

enum GuidedTourWelcomeChoice { start, explore }

Future<GuidedTourWelcomeChoice> showGuidedTourWelcome(
  BuildContext context, {
  required LitePersona persona,
}) async {
  final result = await showDialog<GuidedTourWelcomeChoice>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IrisBrandLogo(size: 52, showSubtitle: false),
          const SizedBox(height: 14),
          const Text(
            'Welcome to IRIS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your Intelligent Construction Management workspace.\n\n'
            'Learn how to manage your projects, sites, teams, daily activities, '
            'and reports through a simple guided mobile experience.\n\n'
            'Role: ${persona.title}',
            textAlign: TextAlign.center,
            style: AppTokens.body,
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, GuidedTourWelcomeChoice.start),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Start Guided Tour'),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () =>
                Navigator.pop(ctx, GuidedTourWelcomeChoice.explore),
            child: const Text('Explore App Myself'),
          ),
        ),
      ],
    ),
  );
  return result ?? GuidedTourWelcomeChoice.explore;
}
