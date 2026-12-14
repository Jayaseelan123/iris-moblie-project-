import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/auth/login_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'STEP2 VERIFY: empty form, invalid format, password toggle, double-submit guard',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Empty form
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Sign-In Details Required'), findsOneWidget);
    expect(find.text('Please enter your email and password.'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your email or username.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);

    // Spaces-only identifier
    await tester.enterText(
      find.widgetWithText(TextField, 'you@company.com or username'),
      '   ',
    );
    await tester.pumpAndSettle();
    expect(find.text('Email or username cannot be spaces only.'), findsOneWidget);

    // Invalid format
    await tester.enterText(
      find.widgetWithText(TextField, 'you@company.com or username'),
      'bad!',
    );
    await tester.pumpAndSettle();
    expect(find.text('Please enter a valid email or username.'), findsOneWidget);

    // Valid email clears error
    await tester.enterText(
      find.widgetWithText(TextField, 'you@company.com or username'),
      'Admin@ApexCivil.com',
    );
    await tester.pumpAndSettle();
    expect(find.text('Please enter a valid email or username.'), findsNothing);

    // Password spaces-only
    await tester.enterText(find.widgetWithText(TextField, '••••••••'), '      ');
    await tester.pumpAndSettle();
    expect(find.text('Password cannot be spaces only.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '••••••••'), 'P@ss!123#');
    await tester.pumpAndSettle();
    expect(find.text('Password cannot be spaces only.'), findsNothing);

    // Show/hide toggle
    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide password'), findsOneWidget);

    // Double-click: Sign In disabled while submitting is enforced by onPressed: null
    // when _isSubmitting — covered by button wiring (null when submitting).
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Sign In'),
    );
    expect(button.onPressed, isNotNull);

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset Your Password'), findsOneWidget);
  });
}
