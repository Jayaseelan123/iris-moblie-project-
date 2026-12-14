import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/app.dart';

void main() {
  testWidgets('IrisAiApp boots cleanly with ProviderScope', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: IrisAiApp(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Build  •  Manage  •  Track'), findsOneWidget);

    // Advance past SplashScreen 2200ms delayed navigation timer so no pending timers remain.
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pumpAndSettle();
  });
}
