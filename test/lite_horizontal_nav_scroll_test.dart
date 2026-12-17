import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/constants/app_colors.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/dashboards/lite_org_admin_dashboard.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_sidebar_drawer.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Horizontal navigation is removed and replaced by vertical left sidebar drawer on mobile and persistent sidebar on tablet/desktop',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      addTearDown(state.dispose);

      // 1. Mobile widths (< 900px): drawer opens via menu icon, no horizontal nav bar
      for (final size in const [
        Size(320, 640),
        Size(360, 800),
        Size(375, 812),
        Size(390, 844),
        Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: ValueKey('mobile_sidebar_${size.width}'),
              home: const LiteOrgAdminDashboard(
                persona: LitePersona.organizationAdmin,
                initialOverview: {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey('lite_org_admin_horizontal_nav')),
          findsNothing,
        );

        final menuBtn = find.byTooltip('Open navigation menu');
        expect(menuBtn, findsOneWidget);
        await tester.tap(menuBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(LiteSidebarDrawer), findsOneWidget);
      }

      // 2. Tablet/desktop width (>= 900px): persistent left sidebar visible without drawer
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            key: ValueKey('persistent_sidebar_1024'),
            home: LiteOrgAdminDashboard(
              persona: LitePersona.organizationAdmin,
              initialOverview: {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Open navigation menu'), findsNothing);
      expect(find.byType(LiteSidebarDrawer), findsOneWidget);

      // Verify Overview is selected with primary dark green background and white text
      final overviewMat = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Overview'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(overviewMat.color, AppColors.primary);
      final overviewText = tester.widget<Text>(find.text('Overview'));
      expect(overviewText.style?.color, Colors.white);

      // Verify authorized catalog modules are mounted in the sidebar
      final sidebarFinder = find.byType(LiteSidebarDrawer);
      for (final label in const [
        'Overview',
        'Operations',
        'Notifications',
        'Zones',
        'Sites',
        'Drawings',
        'Daily Logs',
        'Weekly Reports',
        'Trade Bills',
        'Tools',
        'Learning',
        'Team',
        'Settings',
      ]) {
        expect(
          find.descendant(
            of: sidebarFinder,
            matching: find.text(label, skipOffstage: false),
          ),
          findsWidgets,
          reason: 'Expected drawer label "$label"',
        );
      }

      final sidebarScroll = find
          .descendant(
            of: sidebarFinder,
            matching: find.byType(Scrollable),
          )
          .first;
      final toolsTarget = find.descendant(
        of: sidebarFinder,
        matching: find.text('Tools', skipOffstage: false),
      );
      await tester.scrollUntilVisible(
        toolsTarget,
        200,
        scrollable: sidebarScroll,
      );
      await tester.tap(toolsTarget);
      await tester.pumpAndSettle();
      expect(find.text('Civil Engineering Calculators'), findsOneWidget);

      await tester.binding.setSurfaceSize(null);
    },
  );
}
