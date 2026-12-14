import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/auth/login_screen.dart';
import 'package:fudho_app/shared/components/sign_out_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
  });
  testWidgets('Sign Out dialog shows Cancel & Sign Out; Cancel preserves session',
      (tester) async {
    final appState = AppState();
    appState.seedForTest(
      Zones: [
        Zone(
          id: 'p-1',
          name: 'Test Zone',
          location: 'Chennai',
          progress: 0.5,
          status: 'active',
          startDate: '2026-01-01',
          endDate: '2026-12-31',
          value: '100000',
          manager: 'Admin',
          description: 'Desc',
          organizationId: 'org-1',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => confirmAndSignOut(context),
                child: const Text('Sign Out'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign Out?'), findsOneWidget);
    expect(find.text('Are you sure you want to sign out of your account?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Sign Out?'), findsNothing);
    expect(appState.Zones.length, 1);
  });

  testWidgets('Confirming Sign Out clears AppState data and resets stack to LoginScreen',
      (tester) async {
    final appState = AppState();
    appState.seedForTest(
      Zones: [
        Zone(
          id: 'p-1',
          name: 'Test Zone',
          location: 'Chennai',
          progress: 0.5,
          status: 'active',
          startDate: '2026-01-01',
          endDate: '2026-12-31',
          value: '100000',
          manager: 'Admin',
          description: 'Desc',
          organizationId: 'org-1',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => confirmAndSignOut(context),
                child: const Text('Sign Out'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    // Tap the "Sign Out" button inside the AlertDialog
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Out').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(appState.Zones, isEmpty);
    expect(appState.user, isNull);
    expect(appState.isSignedIn, isFalse);
    expect(find.byType(LoginScreen), findsOneWidget);
    // Navigation stack was cleared: cannot pop back to previous screen
    expect(tester.state<NavigatorState>(find.byType(Navigator)).canPop(), isFalse);
  });
}
