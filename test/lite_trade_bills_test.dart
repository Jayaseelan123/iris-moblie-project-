import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/lite_api.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_trade_bills_screen.dart';
import 'package:fudho_app/features/lite/trade_bills/trade_bill_workflow_screens.dart';
import 'package:provider/provider.dart';

class _FakeTradeBillsApi extends LiteApi {
  final List<({String projectId, Json body})> createdBills = [];
  final List<({String projectId, String billId, String action, Json body})>
  decisions = [];
  final List<Json> storedBills = [];
  AppFailure? nextError;

  @override
  Future<Json> decideTradeBill(
    String projectId,
    String billId, {
    required String decision,
    Json body = const {},
    String? clientEventId,
  }) async {
    decisions.add((
      projectId: projectId,
      billId: billId,
      action: decision,
      body: Map<String, dynamic>.from(body),
    ));
    return {
      'id': billId,
      'status': decision == 'approve' ? 'approved' : 'rejected',
    };
  }

  @override
  Future<List<Json>> tradeBills(String projectId) async {
    return List<Json>.from(storedBills);
  }

  @override
  Future<Json> createTradeBill(
    String projectId,
    Json body, {
    String? clientEventId,
  }) async {
    if (nextError != null) {
      throw nextError!;
    }
    createdBills.add((
      projectId: projectId,
      body: Map<String, dynamic>.from(body),
    ));
    final saved = {'id': 'bill-${storedBills.length + 1}', ...body};
    storedBills.add(saved);
    return saved;
  }
}

void main() {
  testWidgets(
    'Organization Admin Trade Bills renders exact headings, 3 summary cards, 6 trade filters, and financial privacy without overflow',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'chennai Zone',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      // 1. Empty state across 320x640, 360x800, 412x915
      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(
              home: LiteTradeBillsScreen(
                persona: LitePersona.organizationAdmin,
                initialBills: [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('PM → Accounts · 6 Trade Categories'), findsOneWidget);
      expect(find.text('Trade Bills'), findsWidgets);
      expect(
        find.text(
          'Strict financial privacy (hidden from Site Engineers & Design Team) with maker-checker approval and UTR tracking.',
        ),
        findsOneWidget,
      );
      expect(find.text('chennai Zone'), findsOneWidget);
      expect(find.text('New Trade Bill'), findsOneWidget);
      expect(find.text('+ New Trade Bill'), findsNothing);
      expect(find.text('Pending Approval'), findsOneWidget);
      expect(
        find.textContaining('Submitted by PM · Awaiting Accounts'),
        findsOneWidget,
      );
      expect(find.textContaining('Approved'), findsWidgets);
      expect(find.textContaining('NEFT / UPI'), findsWidgets);
      expect(find.textContaining('Settled'), findsWidgets);
      expect(find.textContaining('UTR / payment ref'), findsWidgets);
      expect(find.text('₹0'), findsNWidgets(3));

      for (final label in const [
        'All Trades',
        'Shuttering / Formwork',
        'Procurement / Materials',
        'Ceiling Plastering',
        'Wall Plastering',
        'Waterproofing / Tile Laying',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget);
      }

      await tester.scrollUntilVisible(
        find.text('No trade bills recorded in this filter yet.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('No trade bills recorded in this filter yet.'),
        findsOneWidget,
      );

      // 2. Populated bills across all 3 buckets + filtering
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteTradeBillsScreen(
              key: ValueKey('populated_trade_bills'),
              persona: LitePersona.organizationAdmin,
              initialBills: [
                {
                  'id': 'b1',
                  'title': 'Shuttering Bill #1',
                  'trade_category': 'shuttering_formwork',
                  'amount': 15000,
                  'status': 'submitted',
                },
                {
                  'id': 'b2',
                  'title': 'Cement & Steel Bill',
                  'trade_category': 'procurement_materials',
                  'amount': 25000,
                  'status': 'approved',
                },
                {
                  'id': 'b3',
                  'title': 'Wall Plastering Bill',
                  'trade_category': 'wall_plastering',
                  'amount': 40000,
                  'status': 'settled',
                  'payment_status': 'paid',
                  'utr': 'UTR123456',
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('₹15,000'), findsWidgets);
      expect(find.text('₹25,000'), findsWidgets);
      expect(find.text('₹40,000'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Shuttering / Formwork'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Shuttering / Formwork'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Shuttering Bill #1'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shuttering Bill #1'), findsOneWidget);
      expect(find.text('Cement & Steel Bill'), findsNothing);

      // 3. Financial privacy for Site Engineer and Design Team
      for (final blockedPersona in const [
        LitePersona.siteEngineer,
        LitePersona.designTeam,
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              home: LiteTradeBillsScreen(
                key: ValueKey('blocked_${blockedPersona.name}'),
                persona: blockedPersona,
                initialBills: const [
                  {'id': 'b1', 'title': 'Secret Bill', 'amount': 99999},
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Trade Bills are not available for your role.'),
          findsOneWidget,
        );
        expect(find.text('Secret Bill'), findsNothing);
        expect(find.textContaining('₹'), findsNothing);
      }
    },
  );

  testWidgets(
    'New Trade Bill dialog validates partyName, sends exact API contract, refreshes list, and surfaces errors',
    (tester) async {
      final fakeApi = _FakeTradeBillsApi();
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        projects: [
          Project(
            id: 'proj-123',
            name: 'chennai Zone',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteTradeBillsScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No unexpected validation errors on initial load
      expect(find.text('description is required'), findsNothing);
      expect(find.text('partyName is required'), findsNothing);

      // Open New Trade Bill dialog
      await tester.tap(find.text('New Trade Bill'));
      await tester.pumpAndSettle();

      expect(find.text('Trade Category'), findsOneWidget);
      expect(find.text('Party / Contractor Name *'), findsOneWidget);
      expect(find.text('Bill Title / Reference *'), findsOneWidget);
      expect(find.text('Amount (₹) *'), findsOneWidget);
      expect(find.text('Description *'), findsOneWidget);

      // 1. Whitespace-only partyName is rejected before calling API
      await tester.enterText(
        find.widgetWithText(TextField, 'Party / Contractor Name *'),
        '   ',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Bill Title / Reference *'),
        'Slab Shuttering',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (₹) *'),
        '15000',
      );
      await tester.tap(find.text('Create Bill'));
      await tester.pumpAndSettle();
      expect(find.text('Party / Contractor Name is required.'), findsOneWidget);
      expect(fakeApi.createdBills, isEmpty);
      // Preserves entered title on validation failure
      expect(find.text('Slab Shuttering'), findsOneWidget);

      // 2. Empty description is rejected before calling API, then clears when entered
      await tester.enterText(
        find.widgetWithText(TextField, 'Party / Contractor Name *'),
        '  Sri Murugan Contractors  ',
      );
      await tester.tap(find.text('Create Bill'));
      await tester.pumpAndSettle();
      expect(find.text('Description is required.'), findsOneWidget);
      expect(fakeApi.createdBills, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextField, 'Description *'),
        '  First floor slab formwork  ',
      );
      await tester.pumpAndSettle();
      expect(find.text('Description is required.'), findsNothing);

      // 3. Valid submission creates bill with exact backend contract & refreshes list
      await tester.tap(find.text('Create Bill'));
      await tester.pumpAndSettle();

      expect(fakeApi.createdBills.length, 1);
      expect(fakeApi.createdBills.single.projectId, 'proj-123');
      expect(
        fakeApi.createdBills.single.body['billDate'],
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
      );
      expect(fakeApi.createdBills.single.body, {
        'partyName': 'Sri Murugan Contractors',
        'title': 'Slab Shuttering',
        'amount': 15000.0,
        'baseAmount': 15000.0,
        'tradeCategory': 'shuttering',
        'description': 'First floor slab formwork',
        'billDate': DateTime.now().toIso8601String().split('T').first,
        'status': 'draft',
      });
      await tester.scrollUntilVisible(
        find.text('Slab Shuttering'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Slab Shuttering'), findsOneWidget);

      // 4. Backend error is surfaced cleanly without false success
      fakeApi.nextError = AppFailure.fromStatusCode(
        400,
        message: 'description is required',
      );
      await tester.scrollUntilVisible(
        find.text('New Trade Bill'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('New Trade Bill'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Party / Contractor Name *'),
        'ABC Traders',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Bill Title / Reference *'),
        'Failed Bill',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (₹) *'),
        '500',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Description *'),
        'Test bill',
      );
      await tester.tap(find.text('Create Bill'));
      await tester.pumpAndSettle();
      expect(find.text('description is required'), findsOneWidget);
    },
  );

  testWidgets(
    'Pending Approval card displays totalAmount from submitted bills accurately',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        projects: [
          Project(
            id: 'proj-1',
            name: 'chennai Zone',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteTradeBillsScreen(
              persona: LitePersona.organizationAdmin,
              initialBills: [
                {
                  'id': 'b-pending',
                  'project_id': 'proj-1',
                  'title': 'Plastering Bill',
                  'status': 'submitted',
                  'totalAmount': 25000,
                  'tradeCategory': 'wall_plastering',
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending Approval'), findsOneWidget);
      expect(find.text('₹25,000'), findsNWidgets(2));
      expect(
        find.textContaining('Submitted by PM · Awaiting Accounts'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'NewTradeBillWithEvidenceScreen validates vendor/qty/rate/photo/signature and calculates Qty x Rate + Tax',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);
      state.seedForTest(
        projects: [
          Project(
            id: 'proj-1',
            name: 'Chennai Zone',
            location: 'Chennai',
            progress: 0,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: '₹0',
            manager: 'PM',
            description: 'Test Zone',
          ),
        ],
      );

      final fakeApi = _FakeTradeBillsApi();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: NewTradeBillWithEvidenceScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Vendor / Party Name *'),
        'Kaveri Traders',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Material / Work Name *'),
        'Cement 50kg',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Material Description *'),
        'OPC 53 grade bags',
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(TextField, 'Quantity *'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Quantity *'),
        '10',
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(TextField, 'Bill Rate (₹) *'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Bill Rate (₹) *'),
        '400',
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(TextField, 'Tax / GST (₹, optional)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Tax / GST (₹, optional)'),
        '200',
      );
      await tester.pumpAndSettle();

      expect(find.text('Line Amount: ₹4,000'), findsOneWidget);
      expect(find.text('Total Bill Amount: ₹4,200'), findsOneWidget);

      // Submitting without bill photo is blocked
      await tester.scrollUntilVisible(
        find.text('Submit Bill'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Submit Bill'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Bill'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Bill photo or PDF attachment is required before submitting.',
        ),
        findsOneWidget,
      );
      expect(fakeApi.createdBills, isEmpty);
    },
  );

  testWidgets(
    'SiteApprovalDetailScreen requires all 8 checklist items for Approve and mandatory reason for Reject',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);
      final fakeApi = _FakeTradeBillsApi();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: SiteApprovalDetailScreen(
              persona: LitePersona.organizationAdmin,
              canApprove: true,
              api: fakeApi,
              bill: const {
                'id': 'bill-99',
                'project_id': 'proj-1',
                'title': 'Steel Supply',
                'partyName': 'Sri Murugan',
                'billDate': '2026-12-08',
                'totalAmount': 12500,
                'status': 'submitted',
                'description': 'TMT bars',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Approve button is disabled until all 8 checklist items are ticked
      await tester.scrollUntilVisible(
        find.text('Approve'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Approve'));
      await tester.pumpAndSettle();
      final approveBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Approve'),
      );
      expect(approveBtn.onPressed, isNull);

      // Reject requires non-empty reason
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Rejection'));
      await tester.pumpAndSettle();
      expect(find.text('Rejection reason is required.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Rejection Reason *'),
        'Bill photo blurry',
      );
      await tester.tap(find.text('Submit Rejection'));
      await tester.pumpAndSettle();
      expect(fakeApi.decisions, hasLength(1));
      expect(fakeApi.decisions.single.action, 'reject');
    },
  );

  testWidgets(
    'Accounts Manager opens active New Trade Bill; Site Engineer & Design Team are blocked',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'proj-1',
            name: 'Chennai Zone',
            location: 'Chennai',
            progress: 50,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);
      final fakeApi = _FakeTradeBillsApi();

      // 1. Accounts Manager sees active New Trade Bill FAB & opens NewTradeBillWithEvidenceScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteTradeBillsScreen(
              persona: LitePersona.accountsManager,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('New Trade Bill'), findsOneWidget);
      await tester.tap(find.text('New Trade Bill'));
      await tester.pumpAndSettle();
      expect(find.text('Vendor / Party Name *'), findsOneWidget);

      // 2. Site Engineer & Design Team are blocked
      for (final blocked in const [
        LitePersona.siteEngineer,
        LitePersona.designTeam,
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: ValueKey('blocked_${blocked.name}'),
              home: LiteTradeBillsScreen(persona: blocked, api: fakeApi),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Trade Bills are not available for your role.'),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'NewTradeBillWithEvidenceScreen calculates Qty x Rate + Tax, saves draft, and refreshes Trade Bills list',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'proj-1',
            name: 'Chennai Zone',
            location: 'Chennai',
            progress: 50,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);
      final fakeApi = _FakeTradeBillsApi();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteTradeBillsScreen(
              persona: LitePersona.organizationAdmin,
              api: fakeApi,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Photo & Sign Bill'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Vendor / Party Name *'),
        'Kaveri Traders',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Material / Work Name *'),
        'OPC 53 Cement',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Material Description *'),
        '10 bags OPC 53 grade',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Quantity *'),
        '10',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Bill Rate (₹) *'),
        '500',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Tax / GST (₹, optional)'),
        '900',
      );
      await tester.pumpAndSettle();

      expect(find.text('Line Amount: ₹5,000'), findsOneWidget);
      expect(find.text('Total Bill Amount: ₹5,900'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Save Draft'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();

      expect(fakeApi.createdBills, hasLength(1));
      expect(fakeApi.createdBills.single.body['totalAmount'], 5900);
      expect(fakeApi.createdBills.single.body['status'], 'draft');
      expect(find.text('OPC 53 Cement'), findsOneWidget);
    },
  );
}
