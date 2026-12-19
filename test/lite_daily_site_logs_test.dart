import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/lite_api.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_daily_log_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class _DateAwareFakeDailyApi extends LiteApi {
  final List<String?> requestedLogDates = [];
  final List<String?> requestedHeadcountDates = [];
  final List<String?> requestedCementDates = [];

  @override
  Future<Json> dailyLog(String siteId, {String? date}) async {
    requestedLogDates.add(date);
    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (date == todayIso) {
      return {'summary': 'Today slab concreting'};
    }
    return {'summary': 'Yesterday footing excavation'};
  }

  @override
  Future<Json> dailyHeadcount(String siteId, {String? date}) async {
    requestedHeadcountDates.add(date);
    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (date == todayIso) {
      return {'trades': {'Mason': 7}};
    }
    return {'trades': {'Mason': 2}};
  }

  @override
  Future<Json> cementRegister(String siteId, {String? date}) async {
    requestedCementDates.add(date);
    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (date == todayIso) {
      return {'opening': 50, 'received': 10, 'used': 5};
    }
    return {'opening': 40, 'received': 0, 'used': 10};
  }
}

void main() {
  testWidgets(
    'Organization Admin Daily Site Logs renders exact headings, no-site state, 14 trades, and cement formula without overflow',
    (tester) async {
      final emptyState = AppState();
      addTearDown(emptyState.dispose);

      // 1. No-sites state across 320x640, 360x800, 412x915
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
              home: LiteDailyLogScreen(
                persona: LitePersona.organizationAdmin,
                initialLog: {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('Daily Site Verification'), findsOneWidget);
      expect(find.text('Daily Site Logs'), findsWidgets);
      expect(
        find.text(
          'Verify live-camera GPS site photos, 14-trade integer headcounts (zero worker names), and daily cement balance.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('No sites available yet. Create a site under Zones first.'),
        findsOneWidget,
      );
      expect(find.text('Go to Zones'), findsOneWidget);

      // 2. Populated site state with 14 trades + cement calculation
      final populated = AppState();
      populated.seedForTest(
        sites: [
          SiteItem(
            id: 's1',
            name: 'Central Depot',
            projectId: 'p1',
            projectName: 'chennai Zone',
            location: 'Chennai',
            supervisor: '',
            progress: 40,
            activeWorkers: 0,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: 'Today',
          ),
        ],
      );
      addTearDown(populated.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: populated,
          child: const MaterialApp(
            home: LiteDailyLogScreen(
              key: ValueKey('populated_daily_logs'),
              persona: LitePersona.organizationAdmin,
              initialLog: {'summary': 'Foundation pouring in progress'},
              initialHeadcount: {
                'trades': {'Mason': 5, 'Helper': 8},
              },
              initialCement: {'opening': 120, 'received': 30, 'used': 40},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Foundation pouring in progress'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Capture Live-Camera GPS Photo'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Capture Live-Camera GPS Photo'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Total: 13'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Total: 13'), findsOneWidget);

      for (final trade in LiteHeadcountTrades.trades) {
        await tester.scrollUntilVisible(
          find.text(trade),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(trade), findsOneWidget);
      }

      await tester.scrollUntilVisible(
        find.text('110 bags'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Closing Stock = Opening Stock + Received − Used'),
        findsOneWidget,
      );
      expect(find.text('110 bags'), findsOneWidget);

      // Verify negative closing stock cannot be saved
      await tester.enterText(
        find.widgetWithText(TextField, 'Used (bags)'),
        '200',
      );
      await tester.pumpAndSettle();
      expect(find.text('-50 bags'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Save Cement Balance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Cement Balance'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Closing Stock cannot be negative (Opening + Received − Used must be ≥ 0).',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'LiteDailyLogScreen defaults to today local date and loads distinct daily-wise data on date change',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        sites: [
          SiteItem(
            id: 's1',
            name: 'Central Depot',
            projectId: 'p1',
            projectName: 'Chennai Zone',
            location: 'Chennai',
            supervisor: '',
            progress: 40,
            activeWorkers: 0,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: 'Today',
          ),
        ],
      );
      addTearDown(state.dispose);

      final now = DateTime.now();
      final todayLocal = DateTime(now.year, now.month, now.day);
      final yesterdayLocal = todayLocal.subtract(const Duration(days: 1));
      final todayLabel = DateFormat('dd MMMM yyyy').format(todayLocal);
      final yesterdayLabel = DateFormat('dd MMMM yyyy').format(yesterdayLocal);
      final todayIso = DateFormat('yyyy-MM-dd').format(todayLocal);
      final yesterdayIso = DateFormat('yyyy-MM-dd').format(yesterdayLocal);

      final fakeApi = _DateAwareFakeDailyApi();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteDailyLogScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
              isOnlineOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Today's local date automatically shown and loaded
      expect(find.text(todayLabel), findsWidgets);
      expect(find.text('Today · Tap to change date'), findsWidgets);
      expect(find.text('Today slab concreting'), findsOneWidget);
      expect(fakeApi.requestedLogDates.last, todayIso);
      expect(fakeApi.requestedHeadcountDates.last, todayIso);
      expect(fakeApi.requestedCementDates.last, todayIso);

      // Next day button is disabled when today is selected
      final nextBtn = tester.widget<IconButton>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_right_rounded),
              matching: find.byType(IconButton),
            )
            .first,
      );
      expect(nextBtn.onPressed, isNull);

      // Switch to previous day and verify date-specific reload without stale data
      await tester.tap(find.byIcon(Icons.chevron_left_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text(yesterdayLabel), findsWidgets);
      expect(find.text('Yesterday footing excavation'), findsOneWidget);
      expect(find.text('Today slab concreting'), findsNothing);
      expect(fakeApi.requestedLogDates.last, yesterdayIso);
      expect(fakeApi.requestedHeadcountDates.last, yesterdayIso);
      expect(fakeApi.requestedCementDates.last, yesterdayIso);

      // Switch forward back to today
      await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text(todayLabel), findsWidgets);
      expect(find.text('Today slab concreting'), findsOneWidget);
    },
  );
}
