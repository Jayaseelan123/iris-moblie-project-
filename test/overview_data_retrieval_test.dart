import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Full Overview & Dashboard Data Retrieval Verification Suite', () {
    late AppState appState;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Supabase.initialize(
        url: ApiConfig.supabaseUrl,
        publishableKey: ApiConfig.supabaseAnonKey,
      );
      appState = AppState();
      await appState.fetchLiveData(silent: true, force: true);
    });

    testWidgets('1. Overview Screen retrieves all live KPI metrics, records & renders cleanly', (tester) async {
      tester.view.physicalSize = const Size(1024, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: DashboardScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      print('\n======================================================');
      print('=== OVERVIEW DATA RETRIEVAL & SCREEN AUDIT REPORT ===');
      print('======================================================');

      // 1. Connection Header
      print('• Database Status: ${appState.isDatabaseConnected ? "ONLINE" : "OFFLINE / LOCAL STORAGE"}');
      print('• Target Supabase: ${ApiConfig.supabaseUrl}');
      print('• Target Backend: ${ApiConfig.baseUrl}');
      expect(appState.Zones.isNotEmpty, isTrue);

      // 2. Overview KPI Counts
      print('\n--- RETRIEVED OVERVIEW KPI METRICS ---');
      print('• Total Zones: ${appState.totalZonesCount}');
      print('• Tracked Sites: ${appState.trackedSitesCount}');
      print('• Active Team Members: ${appState.employees.length}');
      print('• Audit Ledger Logs: ${appState.auditLogs.length}');
      print('• Pending Approvals: ${appState.pendingApprovalsCount}');
      print('• Pending Claims: ${appState.pendingClaimsCount}');

      // 3. Zone Records Retrieved
      print('\n--- RETRIEVED ZoneS IN OVERVIEW ---');
      for (var i = 0; i < appState.Zones.length; i++) {
        final p = appState.Zones[i];
        print('  [$i] ${p.name} | Progress: ${(p.progress * 100).toInt()}% | Value: ${p.value} | Status: ${p.status}');
      }

      // 4. Audit Log Records Retrieved
      print('\n--- RETRIEVED AUDIT LOGS IN OVERVIEW ---');
      for (var i = 0; i < appState.auditLogs.length; i++) {
        final a = appState.auditLogs[i];
        print('  [$i] ${a.action} | By: ${a.userName} | Record: [${a.recordType}] ${a.recordId}');
      }

      // 5. Verification on Screen Widgets
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Total Zones'), findsOneWidget);
      expect(find.text('Tracked Construction Sites'), findsOneWidget);
      expect(find.text('Team Members'), findsOneWidget);
      expect(find.text('Security & Audit Logs'), findsOneWidget);

      // Ensure zero overflow
      final exc = tester.takeException();
      if (exc != null) print('CAUGHT EXCEPTION IN TEST: $exc');
      expect(exc, isNull, reason: 'Zero RenderFlex overflow in Overview screen');
      print('\n✅ Zero RenderFlex Overflows: CONFIRMED');
      print('✅ All Overview records successfully retrieved and rendered!');
      print('======================================================\n');
    });

    testWidgets('2. Overview Screen Mobile Viewport (375px) renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(375, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: DashboardScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Zero overflow on mobile (375px)');
      expect(find.byType(DashboardScreen), findsOneWidget);
    });
  });
}
