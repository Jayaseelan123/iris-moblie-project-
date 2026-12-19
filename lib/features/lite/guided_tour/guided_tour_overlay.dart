import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import 'guided_tour_models.dart';

/// Dimmed overlay with a hole around a real target widget + tooltip card.
class GuidedTourOverlay extends StatelessWidget {
  const GuidedTourOverlay({
    super.key,
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.targetRect,
    required this.onNext,
    required this.onPrevious,
    required this.onSkip,
    required this.onFinish,
  });

  final GuidedTourStep step;
  final int stepIndex;
  final int totalSteps;
  final Rect? targetRect;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onSkip;
  final VoidCallback onFinish;

  bool get _isLast => stepIndex >= totalSteps - 1;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final hole = targetRect?.inflate(8);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Block taps outside the hole.
          Positioned.fill(
            child: CustomPaint(
              painter: _SpotlightPainter(hole: hole),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {}, // absorb
              ),
            ),
          ),
          if (hole != null)
            Positioned(
              left: hole.left,
              top: hole.top,
              width: hole.width,
              height: hole.height,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          _TooltipCard(
            step: step,
            stepIndex: stepIndex,
            totalSteps: totalSteps,
            targetRect: hole,
            screenSize: size,
            safePadding: pad,
            isLast: _isLast,
            onNext: onNext,
            onPrevious: onPrevious,
            onSkip: onSkip,
            onFinish: onFinish,
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.hole});

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final cut = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (hole != null) {
      cut.addRRect(
        RRect.fromRectAndRadius(hole!, const Radius.circular(12)),
      );
    }
    canvas.drawPath(
      cut,
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.hole != hole;
}

class _TooltipCard extends StatelessWidget {
  const _TooltipCard({
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.targetRect,
    required this.screenSize,
    required this.safePadding,
    required this.isLast,
    required this.onNext,
    required this.onPrevious,
    required this.onSkip,
    required this.onFinish,
  });

  final GuidedTourStep step;
  final int stepIndex;
  final int totalSteps;
  final Rect? targetRect;
  final Size screenSize;
  final EdgeInsets safePadding;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onSkip;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = math.min(
      320.0,
      math.max(160.0, screenSize.width - 24),
    );
    final progress = totalSteps == 0 ? 0.0 : (stepIndex + 1) / totalSteps;

    double top;
    if (targetRect == null) {
      top = screenSize.height * 0.35;
    } else {
      final below = targetRect!.bottom + 12;
      final above = targetRect!.top - 200;
      top = below + 180 < screenSize.height - safePadding.bottom
          ? below
          : math.max(safePadding.top + 12, above);
    }
    final minTop = safePadding.top + 8;
    final maxTop = math.max(
      minTop,
      screenSize.height - safePadding.bottom - 220,
    );
    top = top.clamp(minTop, maxTop);

    final maxLeft = math.max(12.0, screenSize.width - effectiveWidth - 12);
    final left = ((screenSize.width - effectiveWidth) / 2).clamp(12.0, maxLeft);

    return Positioned(
      left: left,
      top: top,
      width: effectiveWidth,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(16),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Step ${stepIndex + 1} of $totalSteps — ${step.section}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onSkip,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: const Color(0xFF64748B),
                    ),
                    child: const Text('Skip'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: const Color(0xFFE2E8F0),
                color: AppColors.primary,
              ),
              const SizedBox(height: 10),
              Text(
                step.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                step.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: stepIndex == 0 ? null : onPrevious,
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: isLast ? onFinish : onNext,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      child: Text(isLast ? 'Finish' : 'Next'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
