import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/dashboards/lite_org_admin_dashboard.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'LiteOrgAdminDashboard renders exact Overview sections, empty states, and dynamic API counts without overflow',
    (tester) async {
      final emptyState = AppState();
      addTearDown(emptyState.dispose);

      // 1. Empty state across 320x640, 360x800, 412x915
      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: emptyState,
            child: const MaterialApp(
              home: LiteOrgAdminDashboard(
                persona: LitePersona.organizationAdmin,
                initialOverview: {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('IRIS Lite'), findsOneWidget);
      expect(find.text('Organization Admin'), findsOneWidget);
      expect(find.text('Sign out'), findsNothing);
      expect(
        find.text('IRIS Lite · ₹500/mo · Non-AI Workspace'),
        findsOneWidget,
      );
      expect(find.text('Drawing Vault ↗'), findsOneWidget);
      expect(find.text('Civil Calculators ↗'), findsOneWidget);
      expect(find.text('Active Zones'), findsOneWidget);
      expect(find.text('Current Drawings'), findsOneWidget);
      expect(find.text("Today's Headcount"), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Pending Trade Bills'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pending Trade Bills'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Site Schedule Progress'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No sites added yet.'), findsOneWidget);
      expect(find.text('Open Zones & Sites'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Recent Working Drawings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No drawings uploaded yet.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Quick Actions'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Weekly Site Reports (0 pending) ↗'), findsOneWidget);
      expect(find.text('Trade Bills (0 pending · ₹0) ↗'), findsOneWidget);
      expect(
        find.text('IS-Code Reference Tables & Site Videos ↗'),
        findsOneWidget,
      );

      // 2. Populated state with superseded drawing excluded from working drawings
      final populated = AppState();
      populated.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'Metro Phase 1',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
        sites: [
          SiteItem(
            id: 's1',
            name: 'Central Depot',
            projectId: 'p1',
            projectName: 'Metro Phase 1',
            location: 'Chennai',
            supervisor: '',
            progress: 40,
            activeWorkers: 18,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: 'Today',
          ),
        ],
        documents: const [
          ProjectArtifact(
            id: 'd1',
            projectId: 'p1',
            title: 'Foundation Plan',
            status: 'current',
            revision: 'Rev 2',
          ),
          ProjectArtifact(
            id: 'd2',
            projectId: 'p1',
            title: 'Old Foundation Plan',
            status: 'superseded',
            revision: 'Rev 1',
          ),
        ],
      );
      addTearDown(populated.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: populated,
          child: const MaterialApp(
            home: LiteOrgAdminDashboard(
              key: ValueKey('populated'),
              persona: LitePersona.organizationAdmin,
              initialOverview: {
                'today_headcount': 24,
                'sites_logged_today': 1,
                'cement_stock_bags': 120,
                'pending_trade_bills': 2,
                'pending_trade_bills_amount': 45000,
                'pending_weekly_reports': 1,
                'open_indents': 5,
                'urgent_indents': 2,
                'draft_pos': 3,
                'pending_pos': 4,
                'awaiting_delivery': 6,
                'low_stock_alerts': 1,
                'approved_vendors': 8,
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('1 active sites · Unlimited plan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('1 site(s) logged · Cement stock 120 bags'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('1 site(s) logged · Cement stock 120 bags'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('₹45,000 awaiting Accounts'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('₹45,000 awaiting Accounts'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Central Depot'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Central Depot'), findsOneWidget);
      expect(find.text('2026-01-01 to 2026-12-31'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Foundation Plan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Foundation Plan'), findsOneWidget);
      expect(find.text('Old Foundation Plan'), findsNothing);

      // Confirm Purchase & Storage Operations sections are removed from Org Admin dashboard
      expect(find.text('Purchase & Storage Operations'), findsNothing);
      expect(find.text('Open Indents'), findsNothing);
      expect(find.text('Draft & Pending POs'), findsNothing);
      expect(find.text('Awaiting Delivery'), findsNothing);
      expect(find.text('Low-Stock Alerts'), findsNothing);
    },
  );
}
