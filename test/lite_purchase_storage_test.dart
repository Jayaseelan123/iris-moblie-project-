import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/purchase_storage/lite_purchase_screens.dart';
import 'package:fudho_app/features/lite/purchase_storage/lite_purchase_storage_service.dart';
import 'package:fudho_app/features/lite/purchase_storage/lite_storage_screens.dart';
import 'package:provider/provider.dart';

class _FakePurchaseStorageService extends LitePurchaseStorageService {
  _FakePurchaseStorageService({
    this.purchases = const [],
    this.storageSnapshot,
  });

  final List<LitePurchaseRecord> purchases;
  final LiteStorageSnapshot? storageSnapshot;

  @override
  Future<({List<LitePurchaseRecord> records, bool purchaseOrdersDisabled})>
  loadPurchases(List<Zone> Zones) async {
    return (records: purchases, purchaseOrdersDisabled: true);
  }

  @override
  Future<LiteStorageSnapshot> loadStorageSnapshot({
    required String? organizationId,
    required List<Zone> Zones,
    required List<SiteItem> sites,
  }) async {
    return storageSnapshot ??
        const LiteStorageSnapshot(
          capacityBytes: 10 * 1024 * 1024 * 1024,
          usedBytes: 0,
          files: [],
          materialStocks: [],
          byCategoryBytes: {},
          byCategoryCount: {},
          byZoneBytes: {},
          byZoneCount: {},
        );
  }
}

void main() {
  group('Purchase & Storage pure domain logic', () {
    test('Purchase weekly & monthly summaries exclude draft/rejected from totals and respect month/week boundaries', () {
      final records = [
        LitePurchaseRecord.fromTradeBillJson(
          {
            'id': 'b1',
            'partyName': 'Sri Murugan Steel',
            'title': 'TMT Bars',
            'tradeCategory': 'steel',
            'baseAmount': 10000,
            'totalAmount': 11800,
            'status': 'paid',
            'billDate': '2026-12-01',
          },
          ZoneId: 'p1',
          ZoneName: 'Chennai Zone',
        ),
        LitePurchaseRecord.fromTradeBillJson(
          {
            'id': 'b2',
            'partyName': 'Kaveri Cement',
            'title': 'OPC 53 Grade',
            'tradeCategory': 'materials',
            'baseAmount': 5000,
            'totalAmount': 5000,
            'status': 'submitted',
            'billDate': '2026-12-02',
          },
          ZoneId: 'p1',
          ZoneName: 'Chennai Zone',
        ),
        LitePurchaseRecord.fromTradeBillJson(
          {
            'id': 'b3',
            'partyName': 'Cancelled Vendor',
            'title': 'Rejected Item',
            'tradeCategory': 'materials',
            'baseAmount': 9999,
            'totalAmount': 9999,
            'status': 'rejected',
            'billDate': '2026-12-02',
          },
          ZoneId: 'p1',
          ZoneName: 'Chennai Zone',
        ),
        LitePurchaseRecord.fromTradeBillJson(
          {
            'id': 'b4',
            'partyName': 'November Vendor',
            'title': 'Prior Month',
            'tradeCategory': 'masonry',
            'baseAmount': 3000,
            'totalAmount': 3000,
            'status': 'approved',
            'billDate': '2026-11-30',
          },
          ZoneId: 'p1',
          ZoneName: 'Chennai Zone',
        ),
      ];

      // Week crossing month boundary: Mon 2026-11-30 .. Sun 2026-12-06
      final weekStart = LitePurchaseStorageService.startOfWeek(
        DateTime(2026, 12, 2),
      );
      final weekEnd = LitePurchaseStorageService.endOfWeek(
        DateTime(2026, 12, 2),
      );
      expect(weekStart, DateTime(2026, 11, 30));
      expect(weekEnd.day, 6);

      final weekStats = LitePurchaseStorageService.summarizePurchases(
        records,
        from: weekStart,
        to: weekEnd,
      );
      expect(weekStats.totalCount, 4);
      expect(weekStats.completedCount, 1);
      expect(weekStats.pendingCount, 1);
      expect(weekStats.approvedCount, 1);
      expect(weekStats.rejectedCount, 1);
      expect(weekStats.totalAuthorizedAmount, closeTo(19800, 1e-6));

      // December 2026 only excludes b4 (Nov 30)
      final decStats = LitePurchaseStorageService.summarizePurchases(
        records,
        from: LitePurchaseStorageService.startOfMonth(2026, 12),
        to: LitePurchaseStorageService.endOfMonth(2026, 12),
      );
      expect(decStats.totalCount, 3);
      expect(decStats.totalAuthorizedAmount, closeTo(16800, 1e-6));
    });

    test('Storage period summary counts real uploads and never fabricates historical snapshots', () {
      final files = [
        LiteDigitalFileRecord(
          id: 'f1',
          title: 'Slab Plan',
          fileName: 'slab.pdf',
          category: 'Drawings',
          sizeBytes: 2048,
          ZoneId: 'p1',
          ZoneName: 'Chennai Zone',
          createdAt: DateTime(2026, 12, 3, 10),
          uploadedBy: 'Admin',
          url: '',
        ),
        LiteDigitalFileRecord(
          id: 'f2',
          title: 'Old Invoice',
          fileName: 'inv.pdf',
          category: 'Invoices',
          sizeBytes: 4096,
          ZoneId: 'p1',
          ZoneName: 'Chennai Zone',
          createdAt: DateTime(2026, 11, 15, 10),
          uploadedBy: 'Admin',
          url: '',
        ),
      ];

      final decReport = LitePurchaseStorageService.summarizeStorageForPeriod(
        files,
        start: LitePurchaseStorageService.startOfMonth(2026, 12),
        end: LitePurchaseStorageService.endOfMonth(2026, 12),
      );
      expect(decReport.filesUploadedCount, 1);
      expect(decReport.storageAddedBytes, 2048);
      expect(decReport.historicalSnapshotsAvailable, isFalse);
      expect(decReport.byCategoryBytes['Drawings'], 2048);
    });

    test('Role access enforces Organization Admin restrictions for Purchase & Storage modules', () {
      expect(
        LiteModuleCatalog.allows(
          LitePersona.organizationAdmin,
          LiteModule.purchaseManagement,
        ),
        isTrue,
      );
      expect(
        LiteModuleCatalog.allows(
          LitePersona.organizationAdmin,
          LiteModule.storageManagement,
        ),
        isTrue,
      );
      expect(
        LiteModuleCatalog.allows(
          LitePersona.siteEngineer,
          LiteModule.purchaseManagement,
        ),
        isFalse,
      );
      expect(
        LiteModuleCatalog.allows(
          LitePersona.designTeam,
          LiteModule.purchaseWeeklyReports,
        ),
        isFalse,
      );
    });
  });

  testWidgets(
    'Purchase & Storage screens render cleanly without overflow and separate digital vs material storage',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);

      final fake = _FakePurchaseStorageService(
        purchases: [
          LitePurchaseRecord.fromTradeBillJson(
            {
              'id': 'b1',
              'partyName': 'Sri Murugan Steel',
              'title': 'TMT Bars',
              'tradeCategory': 'steel',
              'baseAmount': 10000,
              'totalAmount': 11800,
              'status': 'submitted',
              'billDate': DateTime.now().toIso8601String().split('T').first,
            },
            ZoneId: 'p1',
            ZoneName: 'Chennai Zone',
          ),
        ],
        storageSnapshot: LiteStorageSnapshot(
          capacityBytes: 10 * 1024 * 1024 * 1024,
          usedBytes: 5 * 1024 * 1024,
          files: [
            LiteDigitalFileRecord(
              id: 'f1',
              title: 'Structural Drawing',
              fileName: 'struct.pdf',
              category: 'Drawings',
              sizeBytes: 5 * 1024 * 1024,
              ZoneId: 'p1',
              ZoneName: 'Chennai Zone',
              createdAt: DateTime.now(),
              uploadedBy: 'Admin',
              url: '',
            ),
          ],
          materialStocks: const [
            LiteMaterialStockRecord(
              siteId: 's1',
              siteName: 'Block A',
              ZoneName: 'Chennai Zone',
              openingBags: 100,
              receivedBags: 50,
              issuedBags: 30,
              closingBags: 120,
            ),
          ],
          byCategoryBytes: const {'Drawings': 5 * 1024 * 1024},
          byCategoryCount: const {'Drawings': 1},
          byZoneBytes: const {'Chennai Zone': 5 * 1024 * 1024},
          byZoneCount: const {'Chennai Zone': 1},
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LitePurchaseScreen(
              persona: LitePersona.organizationAdmin,
              service: fake,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Purchase Management'), findsOneWidget);
      expect(find.text('TMT Bars'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteStorageScreen(
              persona: LitePersona.organizationAdmin,
              service: fake,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('A. Digital File Storage'), findsOneWidget);
      expect(find.text('B. Material Inventory'), findsOneWidget);
      expect(find.text('Structural Drawing'), findsOneWidget);

      await tester.tap(find.text('B. Material Inventory'));
      await tester.pumpAndSettle();
      expect(find.text('120.0 bags'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteStorageWeeklyReportScreen(
              persona: LitePersona.organizationAdmin,
              service: fake,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Unavailable (no snapshots)'), findsOneWidget);
    },
  );
}
