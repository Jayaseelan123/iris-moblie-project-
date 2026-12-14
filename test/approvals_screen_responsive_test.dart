import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/approvals/approvals_screen.dart';
import 'package:provider/provider.dart';

void main() {
  const testWidths = [320.0, 360.0, 375.0, 425.0, 768.0, 1024.0, 1440.0];

  group('ApprovalsScreen Responsive & Overflow Zero-Defect Tests', () {
    for (final width in testWidths) {
      testWidgets('ApprovalsScreen renders without any overflow at ${width}px', (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final appState = AppState()..switchRole(UserRole.organizationAdmin);

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: const MaterialApp(
              home: ApprovalsScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'No RenderFlex overflow on ${width}px');
        expect(find.byType(ApprovalsScreen), findsOneWidget);
        expect(find.text('Approvals'), findsOneWidget);
      });
    }
  });
}
