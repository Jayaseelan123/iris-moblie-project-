import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_sidebar_drawer.dart';
import 'package:fudho_app/features/lite/lite_widgets.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Premium IRIS Lite sidebar renders authorized catalog modules, header, footer, active route highlighting, and role visibility without overflow',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      addTearDown(state.dispose);

      // 1. Drawer opens from LiteScaffold menu button and renders without overflow
      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: ValueKey('app_${size.width}'),
              home: const LiteScaffold(
                persona: LitePersona.organizationAdmin,
                title: 'Drawing Vault',
                activeModule: LiteModule.drawings,
                body: SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final menuBtn = find.byTooltip('Open navigation menu');
        expect(menuBtn, findsOneWidget);
        await tester.tap(menuBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('IRIS Lite'), findsNothing);
      expect(find.text('Organization Admin'), findsWidgets);
      expect(find.text('Sign out'), findsOneWidget);

      // Core + previously hidden modules must be discoverable (ISSUE-NAV-01).
      const expectedLabels = [
        'Overview',
        'Operations',
        'Notifications',
        'Zones',
        'Sites',
        'Team',
        'Drawings',
        'Daily Logs',
        'Weekly Reports',
        'Trade Bills',
        'Purchase Management',
        'Storage Management',
        'Tools',
        'Learning',
        'Settings',
      ];
      for (final label in expectedLabels) {
        expect(
          find.text(label, skipOffstage: false),
          findsWidgets,
          reason: 'Expected drawer label "$label"',
        );
      }

      // 2. Sites highlights its own drawer item (no longer remapped to Zones)
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: Scaffold(
              body: LiteSidebarDrawer(
                persona: LitePersona.organizationAdmin,
                activeModule: LiteModule.sites,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final sitesMaterial = tester.widget<Material>(
        find.ancestor(
          of: find.text('Sites'),
          matching: find.byType(Material),
        ).first,
      );
      expect(sitesMaterial.color, isNot(Colors.transparent));

      // 3. Site Engineer & Design Team do not see Trade Bills
      for (final persona in const [
        LitePersona.siteEngineer,
        LitePersona.designTeam,
      ]) {
        final roleState = AppState()
          ..switchRole(
            persona == LitePersona.siteEngineer
                ? UserRole.siteManager
                : UserRole.teamMember,
          );
        addTearDown(roleState.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: roleState,
            child: MaterialApp(
              home: Scaffold(
                body: LiteSidebarDrawer(
                  persona: persona,
                  activeModule: LiteModule.overview,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Trade Bills'), findsNothing);
      }
    },
  );
}
