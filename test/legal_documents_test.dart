import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/auth/login_screen.dart';
import 'package:fudho_app/features/auth/register_screen.dart';
import 'package:fudho_app/features/legal/legal_document_screen.dart';
import 'package:fudho_app/features/legal/legal_documents.dart';
import 'package:provider/provider.dart';

void main() {
  test('Terms & Conditions and Privacy Policy contain all required sections', () {
    expect(irisTermsAndConditions.sections.length, 30);
    for (var i = 0; i < 30; i++) {
      expect(irisTermsAndConditions.sections[i].number, i + 1);
      expect(irisTermsAndConditions.sections[i].paragraphs, isNotEmpty);
    }
    expect(irisTermsAndConditions.contactEmail, 'info@infrys.com');

    expect(irisPrivacyPolicy.sections.length, 26);
    for (var i = 0; i < 26; i++) {
      expect(irisPrivacyPolicy.sections[i].number, i + 1);
      expect(irisPrivacyPolicy.sections[i].paragraphs, isNotEmpty);
    }
    expect(irisPrivacyPolicy.contactEmail, 'info@infrys.com');
  });

  testWidgets('TermsConditionsScreen and PrivacyPolicyScreen render on mobile without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: TermsConditionsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Terms & Conditions'), findsWidgets);
    expect(find.text('1. Introduction'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: PrivacyPolicyScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Privacy Policy'), findsWidgets);
    expect(find.text('1. Introduction'), findsOneWidget);
  });

  testWidgets('LoginScreen opens Terms & Conditions and Privacy Policy screens', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Terms & Conditions'));
    await tester.tap(find.text('Terms & Conditions'));
    await tester.pumpAndSettle();
    expect(find.text('1. Introduction'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('1. Introduction'), findsOneWidget);
  });

  testWidgets('RegisterScreen blocks registration when consent checkbox is unchecked',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Register Organization button without checking consent
    final submitBtn = find.widgetWithText(ElevatedButton, 'Register Organization');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(
      find.text('Please accept the Terms of Service and Privacy Policy.'),
      findsOneWidget,
    );
  });
}
