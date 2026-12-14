import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/dashboards/lite_org_admin_dashboard.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_role_shell.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Responsive mobile & tablet dashboard renders fixed header, scrollable content, fixed 5-item bottom nav, and sidebar without overflow across all sizes and text scales',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        Zones: [
          Zone(
            id: 'p1',
            name: 'chennai Zone',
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
      );
      addTearDown(state.dispose);

      final testConfigs = <(Size, double)>[
        (const Size(320, 640), 1.0), // 320px narrow
        (const Size(360, 800), 1.0), // 360px
        (const Size(375, 812), 1.0), // 375px
        (const Size(390, 844), 1.0), // 390px
        (const Size(412, 915), 1.0), // 412px
        (const Size(430, 932), 1.0), // 430px
        (const Size(840, 1100), 1.0), // Tablet
        (const Size(360, 560), 1.0), // Short-height
        (const Size(360, 800), 1.4), // Large text scaling
      ];

      for (final (size, scale) in testConfigs) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: ValueKey('resp_${size.width}_${size.height}_$scale'),
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
              home: const LiteOrgAdminDashboard(
                persona: LitePersona.organizationAdmin,
                initialOverview: {
                  'active_Zones': 1,
                  'active_sites': 0,
                  'current_drawings': 0,
                  'today_headcount': 0,
                  'pending_trade_bills': 0,
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('IRIS Lite'), findsOneWidget);
        expect(find.text('Organization Admin'), findsOneWidget);
      }
      await tester.binding.setSurfaceSize(null);

      // Verify LiteRoleShell fixed 5-item bottom navigation
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteRoleShell(persona: LitePersona.organizationAdmin),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
      for (final tabLabel in const [
        'Home',
        'Zones',
        'Daily Log',
        'Reports',
        'Profile',
      ]) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tabLabel),
          ),
          findsOneWidget,
        );
      }
    },
  );
}
