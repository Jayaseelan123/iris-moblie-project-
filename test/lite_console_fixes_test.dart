import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/membership_resolver.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_daily_log_screen.dart';
import 'package:fudho_app/features/lite/screens/lite_drawings_screen.dart';
import 'package:fudho_app/features/lite/screens/lite_trade_bills_screen.dart';
import 'package:fudho_app/features/lite/screens/lite_weekly_reports_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('OrgMembership and MembershipResolver enforce procurement entitlement', () {
    final lookup = MembershipResolver.fromMe({
      'user': {'id': 'u1', 'authUserId': 'a1'},
      'organizations': [
        {
          'id': 'org-1',
          'name': 'Lite Org',
          'roleId': 'organization_admin',
          'status': 'active',
          'planCode': 'lite_500',
        },
      ],
    }, 'a1');

    expect(lookup, isNotNull);
    expect(lookup!.memberships, hasLength(1));
    final m = lookup.memberships.first;
    expect(m.planCode, 'lite_500');
    expect(m.isModuleEntitled('Purchase orders'), isFalse);
    expect(m.isModuleEntitled('procurement'), isFalse);
    expect(m.isModuleEntitled('Zones'), isTrue);

    final merged = MembershipResolver.mergePermissions(m, {
      'disabledModules': ['claims'],
      'permissions': ['Zone.view'],
    });
    expect(merged.isModuleEntitled('claims'), isFalse);
    expect(merged.isModuleEntitled('procurement'), isFalse);
  });

  testWidgets(
    'Lite screens in IndexedStack have unique FAB heroTags and throw no Hero exception',
    (tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: IndexedStack(
              index: 0,
              children: [
                LiteDailyLogScreen(persona: LitePersona.organizationAdmin),
                LiteDrawingsScreen(persona: LitePersona.organizationAdmin),
                LiteWeeklyReportsScreen(persona: LitePersona.organizationAdmin),
                LiteTradeBillsScreen(persona: LitePersona.organizationAdmin),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final fabs = tester.widgetList<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      final tags = fabs.map((f) => f.heroTag).toList();
      expect(tags, everyElement(isNotNull));
      expect(tags.toSet().length, tags.length);
    },
  );
}
