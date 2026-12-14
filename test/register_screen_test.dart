import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/auth/register_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'RegisterScreen renders concise sections, validates required fields, and shows warning popups',
      (tester) async {
    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(key: ValueKey(size), home: const RegisterScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Organization & Administrator'), findsOneWidget);
      expect(find.text('Account Security'), findsOneWidget);
      expect(find.text('Organization / Company Name *', findRichText: true), findsOneWidget);
      expect(find.text('Administrator Full Name *', findRichText: true), findsOneWidget);

      final submitBtn = find.widgetWithText(ElevatedButton, 'Register Organization');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Review Registration Details'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your organization or company name.'), findsOneWidget);
      expect(find.text('Please enter the administrator full name.'), findsOneWidget);
      expect(find.text('Please enter a valid email address.'), findsOneWidget);
      expect(find.text('Please enter a password.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'e.g. Apex Civil Engineering'), 'Apex Civil');
      await tester.enterText(find.widgetWithText(TextField, 'Enter full name'), 'Arun Kumar');
      await tester.enterText(find.widgetWithText(TextField, 'you@company.com'), 'admin@apexcivil.com');
      await tester.enterText(find.widgetWithText(TextField, '8+ chars, upper, lower & number'), 'SecurePass1');
      await tester.enterText(find.widgetWithText(TextField, 'Re-enter your password'), 'SecurePass1');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Terms and conditions are not accepted. Please accept them to continue.'),
        findsOneWidget,
      );
      expect(find.text('Please accept the Terms of Service and Privacy Policy.'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
  });
}
