import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_widgets.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'LiteModuleGrid renders without RenderFlex overflow across all 5 personas, screen widths, and text scaling',
    (WidgetTester tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);

      LiteModule? tappedModule;

      Future<void> pumpGrid({
        required LitePersona persona,
        required double width,
        required double textScale,
      }) async {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 640),
                  textScaler: TextScaler.linear(textScale),
                ),
                child: Scaffold(
                  body: SizedBox(
                    width: width,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        LiteModuleGrid(
                          persona: persona,
                          exclude: const {LiteModule.overview},
                          onOpen: (m) => tappedModule = m,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // 1. Exact narrow-screen constraint (~108px inner card width at 316-320px screen)
      //    and elevated text scale across all 5 Lite personas.
      for (final persona in LitePersona.values) {
        for (final width in [316.0, 320.0, 360.0, 412.0, 600.0]) {
          for (final scale in [1.0, 1.3]) {
            await pumpGrid(persona: persona, width: width, textScale: scale);
          }
        }
      }

      // 2. Verify card tap callback still fires cleanly.
      await pumpGrid(
        persona: LitePersona.siteEngineer,
        width: 320.0,
        textScale: 1.0,
      );
      await tester.tap(find.text(LiteModule.cementRegister.label));
      await tester.pump();
      expect(tappedModule, LiteModule.cementRegister);
    },
  );
}
