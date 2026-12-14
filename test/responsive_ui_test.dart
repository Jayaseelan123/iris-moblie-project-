import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart' as p;
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/navigation/main_navigation_shell.dart';
import 'package:fudho_app/features/auth/login_screen.dart';
import 'package:fudho_app/features/dashboard/dashboard_screen.dart';
import 'package:fudho_app/features/operations/operations_screen.dart';
import 'package:fudho_app/features/Zones/Zones_screen.dart';
import 'package:fudho_app/features/finance/finance_screen.dart';

void main() {
  const widths = [320.0, 360.0, 375.0, 390.0, 412.0, 430.0];

  for (final width in widths) {
    testWidgets('Responsive Layout at ${width.toInt()}px width renders without overflow', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: p.ChangeNotifierProvider(
            create: (_) => AppState(),
            child: const MaterialApp(
              home: LoginScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DashboardScreen renders cleanly at ${width.toInt()}px', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: p.ChangeNotifierProvider(
            create: (_) => AppState(),
            child: const MaterialApp(
              home: Scaffold(body: DashboardScreen()),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('OperationsScreen rollup & weather renders cleanly at ${width.toInt()}px', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: p.ChangeNotifierProvider(
            create: (_) => AppState(),
            child: const MaterialApp(
              home: OperationsScreen(),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(OperationsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ZonesScreen renders cleanly at ${width.toInt()}px', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: p.ChangeNotifierProvider(
            create: (_) => AppState(),
            child: const MaterialApp(
              home: ZonesScreen(),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(ZonesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FinanceScreen renders cleanly at ${width.toInt()}px', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: p.ChangeNotifierProvider(
            create: (_) => AppState()..switchRole(UserRole.organizationAdmin),
            child: const MaterialApp(
              home: FinanceScreen(),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(FinanceScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MainNavigationShell bottom bar renders cleanly at ${width.toInt()}px', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: p.ChangeNotifierProvider(
            create: (_) => AppState(),
            child: const MaterialApp(
              home: MainNavigationShell(),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(MainNavigationShell), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

