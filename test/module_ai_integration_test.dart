import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/shared/components/module_ai_sheet.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('IrisModuleAiAction opens contextual read-only AI sheet with suggested questions',
      (tester) async {
    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest(
      Zones: [
        Zone(
          id: 'proj-1',
          name: 'Alpha Towers',
          location: 'Chennai',
          status: 'Active',
          progress: 0.4,
          value: '₹10L',
          startDate: '2026-01-01',
          endDate: '2026-12-31',
          manager: 'Arun',
          description: 'Tower A',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(56),
              child: SizedBox(),
            ),
            body: Center(
              child: IrisModuleAiAction(
                moduleName: 'Finance',
                suggestedQuestions: [
                  'What is the current Zone cost variance?',
                  'Summarize receivables, payables, and cash flow.',
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ask IRIS AI (Finance)'));
    await tester.pumpAndSettle();

    expect(find.text('IRIS AI • Finance'), findsOneWidget);
    expect(
      find.text('Read-only intelligence grounded in your authorized organization records.'),
      findsOneWidget,
    );
    expect(find.text('What is the current Zone cost variance?'), findsOneWidget);
    expect(find.text('Summarize receivables, payables, and cash flow.'), findsOneWidget);
  });
}
