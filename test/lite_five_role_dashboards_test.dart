import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_navigator.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_widgets.dart';
import 'package:fudho_app/features/lite/screens/lite_calculators_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('all 5 personas have distinct role-appropriate bottom navigation tabs', () {
    expect(
      LiteModuleCatalog.primaryTabs(LitePersona.organizationAdmin)
          .map((m) => m.tabLabel)
          .toList(),
      ['Home', 'Zones', 'Daily Log', 'Reports', 'Profile'],
    );
    expect(
      LiteModuleCatalog.primaryTabs(LitePersona.designTeam)
          .map((m) => m.tabLabel)
          .toList(),
      ['Home', 'Zones', 'Drawings', 'Learning', 'Profile'],
    );
    expect(
      LiteModuleCatalog.primaryTabs(LitePersona.ZoneManager)
          .map((m) => m.tabLabel)
          .toList(),
      ['Home', 'Zones', 'Daily Log', 'Reports', 'Profile'],
    );
    expect(
      LiteModuleCatalog.primaryTabs(LitePersona.accountsManager)
          .map((m) => m.tabLabel)
          .toList(),
      ['Home', 'Reports', 'Trade Bills', 'Notifications', 'Profile'],
    );
    expect(
      LiteModuleCatalog.primaryTabs(LitePersona.siteEngineer)
          .map((m) => m.tabLabel)
          .toList(),
      ['Home', 'Daily Log', 'Drawings', 'Learning', 'Profile'],
    );
  });

  testWidgets(
    '5-role NavigationBar and LiteModuleGrid render without overflow across screen sizes',
    (tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);

      for (final persona in LitePersona.values) {
        final tabs = LiteModuleCatalog.authorizedPrimaryTabs(
          persona,
          financeAuthorized: persona.canAccessFinance,
        );
        for (final size in [
          const Size(320, 640),
          const Size(360, 800),
          const Size(412, 915),
        ]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            ChangeNotifierProvider<AppState>.value(
              value: appState,
              child: MaterialApp(
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      LiteModuleGrid(
                        persona: persona,
                        exclude: const {LiteModule.overview},
                        onOpen: (_) {},
                      ),
                    ],
                  ),
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: 0,
                    onDestinationSelected: (_) {},
                    destinations: [
                      for (final m in tabs)
                        NavigationDestination(
                          icon: Icon(m.icon),
                          label: m.tabLabel,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'LiteNavigator blocks Trade Bills for Design Team and Site Engineer',
    (tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);

      for (final persona in [
        LitePersona.designTeam,
        LitePersona.siteEngineer,
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => LiteNavigator.open(
                      ctx,
                      persona: persona,
                      module: LiteModule.tradeBills,
                    ),
                    child: const Text('Open Trade Bills'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Trade Bills'));
        await tester.pump();
        expect(
          find.text('This module is not available for your role.'),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'LiteCalculatorsScreen lists all 5 calculators and computes Rebar Weight',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LiteCalculatorsScreen(persona: LitePersona.siteEngineer),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rebar Weight Calculator'), findsOneWidget);
      expect(find.text('Concrete / Mortar Mix'), findsOneWidget);
      expect(find.text('Area / Volume / Tiles'), findsOneWidget);
      expect(find.text('Right Angle / Diagonal'), findsOneWidget);
      expect(find.text('Unit Converter'), findsOneWidget);

      await tester.tap(find.text('Rebar Weight Calculator'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Calculate'));
      await tester.pumpAndSettle();

      expect(find.text('Calculated Result'), findsOneWidget);
      expect(find.textContaining('kg'), findsWidgets);
    },
  );
}
