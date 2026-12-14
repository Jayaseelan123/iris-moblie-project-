import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/lite/lite_plan.dart';
import 'package:fudho_app/core/offline/lite_offline_models.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';

void main() {
  test('AppFailure maps financial and AI plan codes', () {
    final finance = AppFailure.fromStatusCode(
      403,
      code: 'FORBIDDEN_FINANCIAL_ACCESS',
      message: 'denied',
    );
    expect(finance, isA<ForbiddenFinancialAccessFailure>());
    expect(finance.userMessage, contains('Financial'));

    final ai = AppFailure.fromStatusCode(
      403,
      code: 'AI_DISABLED_ON_PLAN',
      message: 'ai off',
    );
    expect(ai, isA<AiDisabledOnPlanFailure>());
    expect(ai.userMessage, contains('Lite'));

    final rate = AppFailure.fromStatusCode(429, retryAfterSeconds: 12);
    expect(rate, isA<RateLimitFailure>());
    expect(rate.userMessage, contains('12'));

    final conflict = AppFailure.fromStatusCode(409, message: 'Conflict');
    expect(conflict, isA<ValidationFailure>());
  });

  test('Lite plan constants and AI off for all personas', () {
    expect(LitePlan.planId, 'lite_500');
    expect(LitePlan.aiCredits, 0);
    expect(LitePlan.aiEnabled, isFalse);
    expect(LitePlan.privacyPolicyUrl, contains('privacy-policy'));
    expect(LitePlan.deleteAccountUrl, contains('delete-account'));
    expect(LitePlan.termsUrl, contains('/terms'));
    for (final p in LitePersona.values) {
      expect(p.showAi, isFalse);
    }
  });

  test('outbox encode/decode preserves clientEventId', () {
    final entry = LiteOutboxEntry(
      id: '1',
      kind: LiteOutboxKind.headcount,
      clientEventId: '11111111-2222-4333-8444-555555555555',
      endpoint: '/sites/x/daily-headcount',
      method: 'PUT',
      body: const {'trades': {}},
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final encoded = LiteOutboxEntry.encodeList([entry]);
    final decoded = LiteOutboxEntry.decodeList(encoded);
    expect(decoded, hasLength(1));
    expect(decoded.first.clientEventId, entry.clientEventId);
    expect(decoded.first.kind, LiteOutboxKind.headcount);
  });

  test('design and site engineer never get trade bills', () {
    expect(
      LiteModuleCatalog.allows(LitePersona.designTeam, LiteModule.tradeBills),
      isFalse,
    );
    expect(
      LiteModuleCatalog.allows(LitePersona.siteEngineer, LiteModule.tradeBills),
      isFalse,
    );
    expect(LiteHeadcountTrades.trades.length, 14);
  });
}
