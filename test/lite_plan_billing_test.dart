import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/lite_api.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_plan_billing_screen.dart';
import 'package:provider/provider.dart';

class _FakePlanOverviewApi extends LiteApi {
  _FakePlanOverviewApi({this.error});

  Map<String, dynamic>? response;
  AppFailure? error;

  @override
  Future<Json> overview({String? organizationId}) async {
    if (error != null) throw error!;
    return Map<String, dynamic>.from(response ?? const {});
  }
}

void main() {
  testWidgets(
    'Organization Admin Plan & Billing renders Lite plan, Unlimited limits, accurate usage/storage, and no Not set or undefined',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        projects: [
          Project(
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

      final overviewData = <String, dynamic>{
        'planCode': 'lite_500',
        'subscriptionStatus': 'Active Non-AI Plan',
        'ZonesUsed': 2,
        'ZonesLimit': null,
        'sitesUsed': 2,
        'sitesLimit': 'undefined',
        'activeUsers': 4,
        'usersLimit': null,
        'storageUsedBytes': 536870912, // 512 MB = 5% of 10 GB
        'paidThrough': 'Not set',
        'aiCredits': 0,
        'aiFeaturesEnabled': false,
      };

      for (final size in const [
        Size(320, 640),
        Size(360, 800),
        Size(412, 915),
        Size(1024, 768),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: ValueKey('plan_${size.width}'),
              home: LitePlanBillingScreen(
                persona: LitePersona.organizationAdmin,
                initialOverview: overviewData,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('IRIS Lite Plan & Billing'), findsWidgets);
      expect(find.text('IRIS Lite (Non-AI)'), findsOneWidget);
      expect(find.text('Active Non-AI Plan'), findsOneWidget);
      expect(find.text('₹500/month'), findsOneWidget);
      expect(find.text('₹5,000/year'), findsOneWidget);
      expect(find.text('Payment method not recorded'), findsOneWidget);
      expect(find.text('Renewal date unavailable'), findsOneWidget);
      expect(find.text('0 (AI Disabled on Lite)'), findsOneWidget);

      // Never show raw undefined or Not set
      expect(find.textContaining('undefined'), findsNothing);
      expect(find.textContaining('Not set'), findsNothing);

      expect(find.text('Zones Used'), findsOneWidget);
      expect(find.text('Sites Used'), findsOneWidget);
      expect(find.text('Active Users'), findsOneWidget);
      expect(find.text('Unlimited'), findsNWidgets(3));

      await tester.scrollUntilVisible(
        find.text('UPI Invoices & Renewal'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('512.0 MB used'), findsOneWidget);
      expect(find.text('5% of 10 GB included'), findsOneWidget);
      expect(find.text('UPI Invoices & Renewal'), findsOneWidget);
    },
  );

  testWidgets(
    'Plan & Billing handles missing storage, API error retry, and blocks non-admin roles',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      addTearDown(state.dispose);

      final fakeApi = _FakePlanOverviewApi(
        error: AppFailure.fromStatusCode(500, message: 'Server unavailable'),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LitePlanBillingScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shows error and Retry button
      expect(find.text('Retry'), findsOneWidget);

      // Retry succeeds with partial response (no storage field -> explicit unavailable state)
      fakeApi.error = null;
      fakeApi.response = {'planCode': 'lite_500'};
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(
          'Storage usage unavailable from current API · 10 GB included',
        ),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          'Storage usage unavailable from current API · 10 GB included',
        ),
        findsOneWidget,
      );

      // Non-admin personas are blocked
      for (final blocked in const [
        LitePersona.designTeam,
        LitePersona.projectManager,
        LitePersona.accountsManager,
        LitePersona.siteEngineer,
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              home: LitePlanBillingScreen(
                key: ValueKey('blocked_${blocked.name}'),
                persona: blocked,
                initialOverview: const {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Access denied. Plan & Billing is restricted to Organization Admin.',
          ),
          findsOneWidget,
        );
      }
    },
  );
}
