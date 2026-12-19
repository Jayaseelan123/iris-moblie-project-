import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/api_register.dart';
import 'package:fudho_app/core/api/lite_api.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/lite_widgets.dart';
import 'package:fudho_app/features/lite/purchase_storage/lite_purchase_screens.dart';
import 'package:fudho_app/features/lite/purchase_storage/lite_purchase_storage_service.dart';
import 'package:provider/provider.dart';

class _FakePurchaseService extends LitePurchaseStorageService {
  @override
  Future<({List<LitePurchaseRecord> records, bool purchaseOrdersDisabled})> loadPurchases(
    List<Project> projects,
  ) async {
    return (
      records: const <LitePurchaseRecord>[],
      purchaseOrdersDisabled: false,
    );
  }
}

class _FakeLiteApi extends LiteApi {
  final List<Map<String, dynamic>> payloads = [];
  Completer<Map<String, dynamic>>? pendingCompleter;
  Object? errorToThrow;

  @override
  Future<Map<String, dynamic>> createTradeBill(
    String projectId,
    Map<String, dynamic> body, {
    String? clientEventId,
  }) async {
    payloads.add(Map<String, dynamic>.from(body));
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return {'id': 'bill-1', ...body};
  }
}

void main() {
  test('Registration payment status route constant matches /api/v1/auth/registration-payment/status', () {
    expect(
      ApiRegister.registrationPaymentStatus,
      '/api/v1/auth/registration-payment/status',
    );
  });

  testWidgets(
    'LiteScaffold avoids duplicate GlobalKey when hidden in IndexedStack and pushed on Navigator',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Builder(
              builder: (context) => IndexedStack(
                index: 0,
                children: [
                  Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const LiteScaffold(
                                persona: LitePersona.organizationAdmin,
                                title: 'Weekly Reports',
                                activeModule: LiteModule.weeklyReports,
                                body: Text('Pushed Weekly Reports'),
                              ),
                            ),
                          );
                        },
                        child: const Text('Open Weekly Reports'),
                      ),
                    ),
                  ),
                  const LiteScaffold(
                    persona: LitePersona.organizationAdmin,
                    title: 'Weekly Reports',
                    activeModule: LiteModule.weeklyReports,
                    body: Text('Tab Weekly Reports'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Open Weekly Reports'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Pushed Weekly Reports'), findsOneWidget);
    },
  );

  testWidgets(
    'LitePurchaseScreen sends all 6 backend-approved tradeCategory values, preserves form on error, and prevents duplicate submit',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'Zone Alpha',
            location: 'Chennai',
            progress: 10,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: '1000',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      final fakeApi = _FakeLiteApi();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LitePurchaseScreen(
              persona: LitePersona.organizationAdmin,
              service: _FakePurchaseService(),
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const expectedCategories = [
        (id: 'procurement', label: 'Procurement / Materials'),
        (id: 'shuttering', label: 'Shuttering / Formwork'),
        (id: 'ceiling_plastering', label: 'Ceiling Plastering'),
        (id: 'wall_plastering', label: 'Wall Plastering'),
        (id: 'waterproofing', label: 'Waterproofing'),
        (id: 'tile_laying', label: 'Tile Laying'),
      ];

      for (final cat in expectedCategories) {
        await tester.tap(find.text('+ Create Draft PO'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Vendor / Party Name *'),
          'Sri Traders',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Material / Purchase Title *'),
          'Cement Bag',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Amount (₹) *'),
          '1500',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Material Description *'),
          '50 bags OPC',
        );

        final catDropdown = find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(DropdownButtonFormField<String>),
            )
            .last;
        await tester.ensureVisible(catDropdown);
        await tester.tap(catDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text(cat.label).last);
        await tester.pumpAndSettle();

        final saveBtn = find.text('Save Draft');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(fakeApi.payloads.last['tradeCategory'], cat.id);
      }

      // Error preserves inputs; dismissing during in-flight request does not
      // throw controller disposal or deactivated ancestor errors.
      fakeApi.errorToThrow = const ValidationFailure(
        'tradeCategory must be one of: shuttering, procurement',
      );
      await tester.tap(find.text('+ Create Draft PO'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Vendor / Party Name *'),
        'Apex Vendor',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Material / Purchase Title *'),
        'Steel Rod',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (₹) *'),
        '2500',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Material Description *'),
        'TMT 12mm',
      );
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();

      expect(
        find.text('tradeCategory must be one of: shuttering, procurement'),
        findsOneWidget,
      );
      expect(find.text('Apex Vendor'), findsOneWidget);

      // Simulate in-flight request and cancel/dismiss dialog while pending
      fakeApi.errorToThrow = null;
      fakeApi.pendingCompleter = Completer<Map<String, dynamic>>();
      await tester.tap(find.text('Save Draft'));
      await tester.pump();
      // Duplicate tap while submitting must not trigger another call
      final countBefore = fakeApi.payloads.length;
      await tester.tap(find.text('Saving…'));
      await tester.pump();
      expect(fakeApi.payloads.length, countBefore);

      // Dismiss dialog route before async completes
      Navigator.of(tester.element(find.byType(AlertDialog))).pop(false);
      await tester.pumpAndSettle();
      fakeApi.pendingCompleter!.complete({'id': 'bill-late'});
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
