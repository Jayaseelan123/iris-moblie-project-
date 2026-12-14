import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/audit_logs/audit_logs_screen.dart';
import 'package:fudho_app/features/sites/sites_screen.dart';
import 'package:fudho_app/features/workforce/workforce_screen.dart';

void main() {
  const viewports = <double>[320, 375, 425, 768, 1024, 1440, 1920];

  Widget buildTestApp(Widget child, AppState state) {
    return ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        home: child,
      ),
    );
  }

  group('Responsive UI Verification for Redesigned Pages', () {
    late AppState testState;

    setUp(() {
      testState = AppState()..switchRole(UserRole.organizationAdmin);
      if (testState.auditLogs.isEmpty) {
        testState.logAuditAction(
          action: 'Zone Initialized',
          module: 'Zones',
          recordType: 'Zone',
          recordId: '6b67b185-621d-4e4e-a120-0fcda0e303f8',
          details: 'Initialized test Zone repository',
        );
      }
    });

    for (final width in viewports) {
      testWidgets('AuditLogsScreen renders without overflow at ${width}px', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildTestApp(const AuditLogsScreen(), testState));
        await tester.pump();

        expect(tester.takeException(), isNull, reason: 'Must not throw overflow error at ${width}px');
        expect(find.text('Audit Ledger'), findsOneWidget);
        expect(find.byType(AuditLogsScreen), findsOneWidget);
      });

      testWidgets('SitesScreen renders without overflow at ${width}px', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildTestApp(const SitesScreen(), testState));
        await tester.pump();

        expect(tester.takeException(), isNull, reason: 'Must not throw overflow error at ${width}px');
        expect(find.text('Sites Directory'), findsOneWidget);
        expect(find.byType(SitesScreen), findsOneWidget);
      });

      testWidgets('WorkforceScreen renders without overflow at ${width}px', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildTestApp(const WorkforceScreen(), testState));
        await tester.pump();

        expect(tester.takeException(), isNull, reason: 'Must not throw overflow error at ${width}px');
        expect(find.text('Workforce & Payroll'), findsOneWidget);
        expect(find.byType(WorkforceScreen), findsOneWidget);
      });
    }
  });
}
