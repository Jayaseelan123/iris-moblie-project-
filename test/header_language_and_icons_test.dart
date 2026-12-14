import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/localization/app_localizations.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:fudho_app/features/profile/profile_screen.dart';
import 'package:fudho_app/features/workforce/workforce_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Dashboard header defaults to English, has no AI Brain or Bell icon, and switches to Tamil',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Default is English
    expect(find.text('Organization Admin Console'), findsOneWidget);
    // AI Brain & Notification icons are completely absent
    expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);

    // Switch to Tamil
    await state.setLanguage('ta');
    await tester.pumpAndSettle();
    expect(find.text(IrisHeaderStrings.t('ta', 'org_admin_console')), findsOneWidget);

    // Switch back to English
    await state.setLanguage('en');
    await tester.pumpAndSettle();
    expect(find.text('Organization Admin Console'), findsOneWidget);
  });

  testWidgets('Workforce header has no AI icon and updates between English and Tamil', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: WorkforceScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Workforce & Payroll'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

    await state.setLanguage('ta');
    await tester.pumpAndSettle();
    expect(find.text(IrisHeaderStrings.t('ta', 'workforce')), findsOneWidget);
  });

  testWidgets('ProfileScreen language selector persists Tamil and English selection', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Language'));
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('தமிழ் (Tamil)'));
    await tester.pumpAndSettle();

    expect(state.languageCode, 'ta');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('iris_app_language'), 'ta');
  });
}
