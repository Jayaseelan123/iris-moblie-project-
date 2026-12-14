/// IRIS Lite subscription constants (display-only; payment logic unchanged).
class LitePlan {
  LitePlan._();

  static const String planId = 'lite_500';
  static const String monthlyLabel = '₹500';
  static const String annualLabel = '₹5,000';
  static const int aiCredits = 0;
  static const bool aiEnabled = false;

  static const String privacyPolicyUrl =
      'https://hire-iris-ai.vercel.app/privacy-policy';
  static const String deleteAccountUrl =
      'https://hire-iris-ai.vercel.app/delete-account';
  static const String termsUrl = 'https://hire-iris-ai.vercel.app/terms';

  /// True when membership/plan payload indicates Lite AI is disabled.
  static bool isAiDisabledOnPlan({
    String? planCode,
    int? aiCreditsRemaining,
    bool? aiFeaturesEnabled,
  }) {
    if (aiFeaturesEnabled == false) return true;
    if (aiCreditsRemaining != null && aiCreditsRemaining <= 0) {
      final code = (planCode ?? '').toLowerCase();
      if (code.contains('lite') || code == planId || code.isEmpty) {
        return true;
      }
    }
    final code = (planCode ?? '').toLowerCase();
    return code == planId || code == 'lite' || code.startsWith('lite_');
  }
}
