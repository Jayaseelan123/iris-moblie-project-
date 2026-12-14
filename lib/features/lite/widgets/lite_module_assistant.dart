import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/lite/lite_plan.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../overview/all_modules_overview_catalog.dart';
import '../screens/lite_manual_check_screen.dart';

/// Compact step-by-step progress header for mobile multi-step workflows.
class LiteGuidedStepBar extends StatelessWidget {
  const LiteGuidedStepBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTitle,
    required this.nextHint,
  });

  final int currentStep;
  final int totalSteps;
  final String stepTitle;
  final String nextHint;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalSteps <= 0 ? 1 : totalSteps;
    final clamped = currentStep.clamp(1, safeTotal);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Step $clamped of $safeTotal · $stepTitle',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: clamped / safeTotal,
            minHeight: 5,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 6),
          Text(nextHint, style: AppTokens.caption),
        ],
      ),
    );
  }
}

/// AppBar / header icon button opening the entitlement-aware Module Assistant
/// & Manual Verification checklist for a module.
class LiteModuleAssistantButton extends StatelessWidget {
  const LiteModuleAssistantButton({
    super.key,
    required this.persona,
    required this.specId,
  });

  final LitePersona persona;
  final String specId;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Module Guide & Verification',
      icon: const Icon(Icons.fact_check_outlined),
      onPressed: () => showLiteModuleAssistantSheet(
        context,
        persona: persona,
        specId: specId,
      ),
    );
  }
}

Future<void> showLiteModuleAssistantSheet(
  BuildContext context, {
  required LitePersona persona,
  required String specId,
}) async {
  final spec = AllModulesOverviewCatalog.specs.firstWhere(
    (s) => s.id == specId,
    orElse: () => AllModulesOverviewCatalog.specs.first,
  );
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _LiteModuleAssistantSheet(persona: persona, spec: spec),
  );
}

class _LiteModuleAssistantSheet extends StatefulWidget {
  const _LiteModuleAssistantSheet({required this.persona, required this.spec});

  final LitePersona persona;
  final LiteModuleOverviewSpec spec;

  @override
  State<_LiteModuleAssistantSheet> createState() =>
      _LiteModuleAssistantSheetState();
}

class _LiteModuleAssistantSheetState extends State<_LiteModuleAssistantSheet> {
  bool _loadingAi = false;
  String? _aiResponse;
  String? _aiError;

  Future<void> _askAssistant() async {
    final state = context.read<AppState>();
    final disabled =
        !widget.persona.showAi ||
        LitePlan.isAiDisabledOnPlan(
          planCode: LitePlan.planId,
          aiCreditsRemaining: LitePlan.aiCredits,
          aiFeaturesEnabled: LitePlan.aiEnabled,
        );
    if (disabled) {
      setState(() {
        _aiError =
            'AI Assistant is disabled on ${LitePlan.planId} (0 AI credits · 403 AI_DISABLED_ON_PLAN). Use Manual Check below.';
      });
      return;
    }
    setState(() {
      _loadingAi = true;
      _aiError = null;
    });
    try {
      final projectId =
          state.selectedProject?.id ??
          (state.projects.isNotEmpty ? state.projects.first.id : null);
      final res = await ApiService().queryIrisAi(
        message:
            'Guide me on completing ${widget.spec.name}: required fields, missing checks, and next step.',
        projectId: projectId,
      );
      if (!mounted) return;
      setState(() {
        _aiResponse = res.answer.isNotEmpty ? res.answer : null;
        _aiError = res.error;
        _loadingAi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingAi = false;
        _aiError = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final aiDisabled =
        !widget.persona.showAi ||
        LitePlan.isAiDisabledOnPlan(
          planCode: LitePlan.planId,
          aiCreditsRemaining: LitePlan.aiCredits,
          aiFeaturesEnabled: LitePlan.aiEnabled,
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${spec.name} — Guide & Check',
                      style: AppTokens.h2,
                    ),
                  ),
                  Chip(
                    label: Text(
                      spec.defaultStatus.label,
                      style: TextStyle(
                        color: spec.defaultStatus.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(spec.description, style: AppTokens.caption),
              const SizedBox(height: 12),
              const Text(
                'Guided Workflow',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                spec.processSteps.join(' → '),
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              const Text(
                'Verification Checklist',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              for (final item in spec.checklistItems)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(item, style: const TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      aiDisabled
                          ? 'AI Assistant: Disabled on ${LitePlan.planId} (0 AI credits · 403 AI_DISABLED_ON_PLAN)'
                          : 'AI Assistant: Available',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    if (_aiError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _aiError!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                    if (_aiResponse != null) ...[
                      const SizedBox(height: 6),
                      Text(_aiResponse!, style: const TextStyle(fontSize: 12)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!aiDisabled)
                    OutlinedButton.icon(
                      onPressed: _loadingAi ? null : _askAssistant,
                      icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                      label: Text(_loadingAi ? 'Checking…' : 'Ask AI Guide'),
                    ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ManualCheckScreen(
                            persona: widget.persona,
                            initialCategory: spec.manualCheckCategory,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.fact_check_outlined, size: 16),
                    label: const Text('Open Manual Check'),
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
