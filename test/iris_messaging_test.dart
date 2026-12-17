import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/messaging/iris_messages.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';

void main() {
  test('fromFailure maps WEB_ACCESS_BLOCKED safely', () {
    const failure = WebAccessBlockedFailure(
      IrisMessages.webAccessBlocked,
      statusCode: 403,
      code: 'WEB_ACCESS_BLOCKED',
    );
    expect(IrisMessages.fromFailure(failure), IrisMessages.webAccessBlocked);
  });

  test('fromFailure maps financial and AI plan denials', () {
    expect(
      IrisMessages.fromFailure(
        const ForbiddenFinancialAccessFailure(
          'x',
          statusCode: 403,
          code: 'FORBIDDEN_FINANCIAL_ACCESS',
        ),
      ),
      IrisMessages.financialBlocked,
    );
    expect(
      IrisMessages.fromFailure(
        const AiDisabledOnPlanFailure(
          'x',
          statusCode: 403,
          code: 'AI_DISABLED_ON_PLAN',
        ),
      ),
      IrisMessages.aiDisabledOnPlan,
    );
  });

  test('role-specific ready and success copy', () {
    expect(
      IrisMessages.roleReady(LitePersona.siteEngineer),
      contains('assigned site'),
    );
    expect(
      IrisMessages.roleSuccess(LitePersona.siteEngineer, 'headcount'),
      contains('headcount'),
    );
    expect(
      IrisMessages.roleSuccess(LitePersona.accountsManager, 'bill_review'),
      IrisMessages.billReviewSubmitted,
    );
  });
}
