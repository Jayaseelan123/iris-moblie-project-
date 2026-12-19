// The app's reads and writes against a fake backend that answers in the shapes
// of the Next.js route handlers. Nothing reaches the real backend, so a pass
// here is not proof that a record was saved.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/core/api/api_client.dart';
import 'package:fudho_app/core/api/iris_api.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:fudho_app/core/storage/secure_token_storage.dart';

class _Storage extends SecureTokenStorage {
  @override
  Future<String?> readAccessToken() async => 'test-access-token';
  @override
  Future<void> clearAll() async {}
}

typedef Reply = (int, Object) Function(RequestOptions request);

class _Backend implements HttpClientAdapter {
  _Backend(this.reply);

  final Reply reply;
  final requests = <RequestOptions>[];

  /// `GET /api/v1/...` of every request, without the query.
  List<String> get calls =>
      [for (final r in requests) '${r.method} ${r.uri.path}'];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final (status, body) = reply(options);
    if (status == 0) {
      throw DioException(
          requestOptions: options, type: DioExceptionType.connectionError);
    }
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

(int, Object) ok(Object data) => (200, {'data': data, 'request_id': 'r'});
(int, Object) refused(int status, String code, String message) => (
      status,
      {'error': {'code': code, 'message': message, 'request_id': 'r'}}
    );

(ApiService, _Backend) connect(Reply reply) {
  final backend = _Backend(reply);
  final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'))
    ..httpClientAdapter = backend;
  final api = ApiService()
    ..debugOrganizationId = 'org-1'
    ..readErrors.clear()
    ..iris = IrisApi(
      client: ApiClient(
        config: AppConfig.fromEnvironment(),
        tokenStorage: _Storage(),
        dio: dio,
      ),
    );
  return (api, backend);
}

Map<String, Object?> Zone(String id) => {
      'id': id,
      'organizationId': 'org-1',
      'name': 'Zone $id',
      'clientName': 'Client',
      'contractValue': '2500000',
      'status': 'active',
      'startDate': '2026-11-01T00:00:00.000Z',
    };

Map<String, Object?> site(String id, [String ZoneId = 'p1']) =>
    {'id': id, 'ZoneId': ZoneId, 'name': 'Site $id', 'status': 'active', 'timezone': 'Asia/Kolkata'};

/// Loads Zones and sites, then answers [rest] for everything else.
Reply withSites(List<String> ids, Reply rest) => (r) {
      if (r.uri.path == '/api/v1/Zones') {
        return ok({'Zones': [Zone('p1')]});
      }
      if (r.uri.path == '/api/v1/sites') {
        return ok({'sites': [for (final id in ids) site(id)]});
      }
      return rest(r);
    };

void main() {
  tearDownAll(() => ApiService().debugOrganizationId = null);

  group('Reads', () {
    test('Zones and sites come from the API, scoped to the organization',
        () async {
      final (api, backend) = connect(withSites(['s1'], (_) => ok({})));
      final Zones = await api.fetchLiveZones();
      final sites = await api.fetchLiveSites();

      expect(Zones!.single.name, 'Zone p1');
      expect(Zones.single.clientName, 'Client');
      expect(Zones.single.contractValue, 2500000);
      expect(Zones.single.startDate, '2026-11-01');
      final item = SiteItem.fromJson(sites!.single);
      expect(item.ZoneId, 'p1');
      expect(item.ZoneName, 'Zone p1');
      expect(backend.calls, ['GET /api/v1/Zones', 'GET /api/v1/sites']);
      expect(backend.requests.every((r) => r.uri.queryParameters['organizationId'] == 'org-1'), isTrue);
      expect(backend.requests.first.headers['Authorization'], 'Bearer test-access-token');
    });

    test('paged finance lists are read to the end and mapped', () async {
      final (api, backend) = connect((r) {
        final second = r.uri.queryParameters['cursor'] == 'c2';
        return ok({
          'purchaseOrders': [
            {
              'id': second ? 'b' : 'a',
              'poNumber': 'PO-${second ? 2 : 1}',
              'ZoneId': 'p1',
              'ZoneName': 'Tower',
              'vendor': {'id': 'v', 'name': 'Acme'},
              'totalAmount': '1500.50',
              'status': 'submitted',
            }
          ],
          'pagination': {'nextCursor': second ? null : 'c2', 'hasMore': !second},
        });
      });
      final orders = await api.fetchLivePurchaseOrders();
      expect(orders!.map((o) => o.id), ['a', 'b']);
      expect(orders.first.vendor, 'Acme');
      expect(orders.first.ZoneName, 'Tower');
      expect(orders.first.amount, 1500.50);
      expect(backend.requests, hasLength(2));
      expect(backend.calls.first, 'GET /api/v1/organizations/org-1/purchase-orders');
    });

    test('members, invitations and audit entries', () async {
      final (api, _) = connect((r) {
        if (r.uri.path.endsWith('/members')) {
          return ok({'members': [
            {'userId': 'u', 'role': 'Site Engineer', 'status': 'active',
             'user': {'id': 'u', 'name': 'Asha', 'email': 'a@b.test', 'status': 'active'}}
          ]});
        }
        if (r.uri.path.endsWith('/invitations')) {
          return ok({'invitations': [
            {'id': 'i', 'email': 'n@b.test', 'role': 'Site Supervisor', 'status': 'pending',
             'deliveryStatus': 'failed', 'expiresAt': '2026-12-01T00:00:00.000Z'}
          ]});
        }
        return ok({'entries': [
          {'id': 'l', 'action': 'Zone.create', 'resourceType': 'Zone', 'actorName': 'Asha',
           'createdAt': '2026-11-25T05:00:00.000Z', 'after': {'name': 'Tower'}}
        ]});
      });
      final member = (await api.fetchLiveMembers())!.single;
      expect((member.id, member.name, member.email), ('u', 'Asha', 'a@b.test'));
      final invite = (await api.fetchLiveInvitations())!.single;
      expect((invite.targetRole, invite.delivery), ('Site Supervisor', 'failed'));
      final log = (await api.fetchLiveAuditLogs())!.single;
      expect(log.userName, 'Asha');
      expect(log.module, 'Zones');
      expect(await api.fetchAuditLogCount(), 1);
    });

    test('site lists: one request per site, names added, shared replies', () async {
      final (api, backend) = connect(withSites(['s1', 's2'], (r) {
        if (r.uri.path.endsWith('/expenses')) {
          return ok([{'id': 'e${r.uri.pathSegments[3]}', 'amount': 100, 'status': 'approved'}]);
        }
        return ok({
          'activities': [{'id': 'a', 'name': 'Slab', 'status': 'in_progress', 'plannedQuantity': 10}],
          'progressUpdates': [{'id': 'u', 'activityId': 'a', 'percentComplete': 40}],
        });
      }));
      await api.fetchLiveZones();
      await api.fetchLiveSites();
      final expenses = await api.fetchLiveSiteExpenses();
      expect(expenses!.map((e) => e.siteName), ['Site s1', 'Site s2']);
      expect(expenses.first.ZoneName, 'Zone p1');
      expect(expenses.first.siteId, 's1');

      backend.requests.clear();
      final both = await Future.wait([api.fetchLiveActivities(), api.fetchLiveProgressUpdates()]);
      expect(both[0], hasLength(2));
      expect(both[1], hasLength(2));
      expect(backend.requests, hasLength(2), reason: 'one /progress call per site');
    });

    test('a site the user may not read is left out; all refused is a failure', () async {
      final (api, _) = connect(withSites(['s1', 's2'], (r) =>
          r.uri.path.contains('/s1/') ? ok({'issues': [{'id': 'i', 'title': 'Crack'}]})
              : refused(403, 'FORBIDDEN', 'No access')));
      await api.fetchLiveSites();
      expect(await api.fetchLiveIssues(), hasLength(1));

      final (denied, _) = connect(withSites(['s1'], (_) => refused(403, 'FORBIDDEN', 'No access')));
      await denied.fetchLiveSites();
      expect(await denied.fetchLiveRfis(), isNull);
      expect(denied.readErrors['RFIs'], 'No access');
    });

    test('a server error or too many sites never gives a partial list', () async {
      final (api, _) = connect(withSites(['s1', 's2'], (r) =>
          r.uri.path.contains('/s1/') ? ok({'issues': []}) : refused(500, 'X', 'boom')));
      await api.fetchLiveSites();
      expect(await api.fetchLiveIssues(), isNull);

      final many = List.generate(ApiService.maxScopes + 1, (i) => 's$i');
      final (big, backend) = connect(withSites(many, (_) => ok({'issues': []})));
      await big.fetchLiveSites();
      backend.requests.clear();
      expect(await big.fetchLiveIssues(), isNull);
      expect(backend.requests, isEmpty);
    });

    test('a disabled module returns empty list, clears readErrors, and caches per org', () async {
      final (api, backend) = connect((_) => refused(403, 'MODULE_DISABLED', 'Finance is disabled.'));
      expect(await api.fetchLiveClientInvoices(), isEmpty);
      expect(api.readErrors['Client invoices'], isNull);
      expect(backend.calls.length, 1);

      // Cached as disabled for this org: second read does not re-hit the backend.
      expect(await api.fetchLiveClientInvoices(), isEmpty);
      expect(backend.calls.length, 1);
    });

    test('reads that would write data are never requested', () async {
      final (api, backend) = connect(withSites(['s1'], (_) => ok({})));
      expect(await api.fetchLiveDailyReports(), isNull);
      expect(await api.fetchLiveBudgets(), isNull);
      expect(backend.requests, isEmpty);
    });

    test('health uses the backend check', () async {
      final (api, backend) = connect((_) => (200, {'status': 'healthy', 'checks': {'database': 'healthy'}}));
      final health = await api.checkDatabaseHealth();
      expect(health['connected'], isTrue);
      expect(backend.calls, ['GET /api/v1/health']);
    });
  });

  group('Writes', () {
    final vendor = VendorItem(
        id: 'x', name: 'Acme', category: 'Services', contactPerson: '', email: '', phone: '', gstin: '');

    test('create, edit, archive and invite use the existing routes', () async {
      final (api, backend) = connect((_) => ok({'invitation': {'deliveryStatus': 'sent'}}));
      final p = Zone.fromJson({...Zone('p 1'), 'location': 'Chennai'});
      expect(await api.createLiveZone(p), isTrue);
      expect(await api.updateLiveZone(p), isTrue);
      expect(await api.deleteLiveZone('p1'), isTrue);
      expect(await api.createLiveSite(SiteItem.fromJson({'name': 'S', 'ZoneId': 'p1', 'status': 'active'})), isTrue);
      expect(await api.updateLiveSite('s1', {'status': 'completed'}), isTrue);
      expect(await api.createLiveVendor(vendor), isTrue);
      expect(await api.updateLivePurchaseOrderStatus('o1', 'Submitted'), isTrue);
      final invite = await api.createLiveInvitation(email: ' N@B.test ', targetRole: 'Site Engineer');
      expect(invite['success'], isTrue);
      expect((await api.resendLiveInvitation('i1'))['success'], isTrue);
      expect(await api.revokeLiveInvitation('i1'), isTrue);

      expect(backend.calls, [
        'POST /api/v1/Zones',
        'PATCH /api/v1/Zones/p%201',
        'DELETE /api/v1/Zones/p1',
        'POST /api/v1/Zones/p1/sites',
        'PATCH /api/v1/sites/s1',
        'POST /api/v1/organizations/org-1/vendors',
        'POST /api/v1/organizations/org-1/purchase-orders/o1/submit',
        'POST /api/v1/organizations/org-1/invitations',
        'POST /api/v1/organizations/org-1/invitations/i1/resend',
        'DELETE /api/v1/organizations/org-1/invitations/i1',
      ]);
      expect((backend.requests.first.data as Map)['organizationId'], 'org-1');
      expect(backend.requests[7].data, {'email': 'n@b.test', 'role': 'Site Engineer'});
    });

    test('a refusal is shown and is not "unconfirmed"', () async {
      final (api, _) = connect((_) => refused(403, 'FORBIDDEN', 'Only an Organization Admin or Management can create Zones.'));
      expect(await api.createLiveZone(Zone.fromJson(Zone('p'))), isFalse);
      expect(api.lastMutationError, contains('Only an Organization Admin'));
      expect(api.lastMutationUnconfirmed, isFalse);
    });

    test('a lost reply or server error is unconfirmed, sent once', () async {
      for (final failure in <(int, Object)>[(0, {}), refused(500, 'X', 'relation "x"')]) {
        final (api, backend) = connect((_) => failure);
        expect(await api.createLiveVendor(vendor), isFalse);
        expect(api.lastMutationUnconfirmed, isTrue);
        expect(api.lastMutationError, isNot(contains('relation')));
        expect(backend.requests, hasLength(1));
      }
    });

    test('a double tap sends one request', () async {
      final (api, backend) = connect((_) => ok({}));
      await Future.wait([api.createLiveVendor(vendor), api.createLiveVendor(vendor)]);
      expect(backend.requests, hasLength(1));
    });
run the # IRIS LITE — SIDEBAR SUBTOPICS REMOVAL
## Flutter Mobile Application ONLY | All Five Roles | UI ONLY

### OBJECTIVE

Inspect the existing IRIS Lite Flutter Mobile Application and remove only the nested subtopics/submenu items displayed underneath the main sidebar modules.

**Keep the main sidebar module items exactly as they are. Remove only their child submenu entries.**

### 1. ROLES TO CHECK

Apply this sidebar UI change to all five existing IRIS Lite roles:

1. Organisation Admin — `organization_owner`, `organization_admin`
2. Design Team — `architect_design_engineer`
3. Project Manager — `project_manager`, `main_engineer_project_manager`
4. Accounts Manager — `finance_manager`
5. Site Engineer — `civil_site_engineer`

Inspect each role's actual sidebar separately. Display only the main modules authorized for that role.

### 2. REMOVE ONLY SIDEBAR SUBTOPICS

Identify and remove:

- Nested sidebar items.
- Child menu entries.
- Expandable submenu lists.
- Secondary navigation topics displayed underneath parent modules.
- Unnecessary submenu separators, indentation and expansion indicators.

Do not remove the parent module itself.

### 3. KEEP ALL MAIN SIDEBAR MODULES

Preserve all existing authorized main sidebar modules, their names, icons, order and primary navigation destinations.

For example, when a parent module has child topics:

**Before:**
- Projects
  - Project Overview
  - Project Details
  - Project Reports
- Drawings
  - Drawing List
  - Drawing Revisions
- Daily Logs
  - Daily Log List
  - Create Daily Log

**After:**
- Projects
- Drawings
- Daily Logs

The example is illustrative. Inspect the actual sidebar and apply the same rule to its existing items.

### 4. PRESERVE ALL PAGES AND FUNCTIONALITIES

This is a sidebar presentation change only.

Do NOT:

- Delete any module.
- Delete any subpage or screen.
- Delete any route.
- Delete any navigation destination.
- Delete any API integration.
- Remove any form or action.
- Remove any permissions.
- Change role access.
- Modify dashboard content.
- Modify bottom navigation.
- Modify backend or database.
- Change business logic.

All existing child pages must continue to work through their existing parent-module screens, buttons, tabs or other authorized navigation paths.

If a child page currently has no other way to access it, document that finding. Do not silently break its accessibility or invent a new navigation flow.

### 5. SIDEBAR UI AFTER THE CHANGE

Ensure the sidebar displays:

- Main module icon.
- Main module name.
- Clear selected/active state.
- Consistent spacing.
- Proper alignment.
- Clean vertical layout.
- Scroll behavior when required.

Remove unused submenu spacing and expansion indicators.

Do not leave empty submenu containers or blank spaces.

### 6. ROLE-BASED PERMISSION PRESERVATION

For each role:

- Keep only its existing authorized main modules.
- Preserve current role-based visibility.
- Preserve existing route guards.
- Preserve direct route authorization.
- Do not grant additional permissions.
- Do not expose another role's modules.

The same sidebar design rule must apply consistently, but the actual module list must remain role-specific.

### 7. IMPLEMENTATION PROCESS

Follow this order:

1. Inspect existing sidebar widgets and components.
2. Identify parent modules and nested child items.
3. Inspect sidebar implementation for all five roles.
4. Record the current main module list.
5. Remove only the nested submenu presentation.
6. Preserve parent module click/navigation behavior.
7. Preserve all existing page routes and permissions.
8. Remove unused submenu-only UI spacing and indicators.
9. Verify every role's sidebar.
10. Test main module navigation and existing child-page access.

### 8. TESTING

Verify separately for all five roles:

- Main sidebar modules are still displayed.
- Only authorized modules are displayed.
- No nested subtopics appear.
- Parent module navigation still works.
- Existing module pages still open.
- Existing child pages remain accessible through supported navigation.
- Active module highlighting works.
- Sidebar scrolling works.
- No blank spaces or layout overflow appear.
- No permission or route behavior has changed.

Run:

`flutter analyze`

Run the relevant sidebar, role-permission and navigation tests.

### 9. FINAL REPORT

Create:

`docs/IRIS_LITE_SIDEBAR_SUBTOPICS_REMOVAL_REPORT.md`

Include:
- Sidebar files inspected.
- Five role-wise sidebar results.
- Main modules preserved.
- Subtopics removed.
- Existing routes preserved.
- Child-page accessibility verification.
- Tests executed and results.
- Any remaining issues.

### FINAL STRICT REQUIREMENTS

**REMOVE ONLY SIDEBAR SUBTOPICS.**

- Keep all main sidebar modules.
- Keep all existing pages and subpages.
- Keep every existing functionality.
- Keep existing role permissions.
- Keep existing navigation destinations.
- Keep the change limited to Flutter Mobile sidebar UI.

Do not redesign the dashboard or other screens.

Do not delete actual module functionality simply because its submenu item is removed.

**EXPECTED RESULT:**

`SIDEBAR → MAIN MODULES ONLY → NO NESTED SUBTOPICS`

**IRIS LITE MOBILE ONLY. ALL FIVE ROLES. SIDEBAR UI ONLY. NO UNRELATED CHANGES.**
    test('invalid input and actions without a route send nothing', () async {
      final (api, backend) = connect((_) => ok({}));
      expect(await api.updateLiveZone(Zone.fromJson({'id': 'x', 'name': 'N', 'status': 'Almost done'})), isFalse);
      expect(await api.deleteLiveSite('s'), isFalse);
      expect(await api.deleteLiveVendor('v'), isFalse);
      expect(await api.updateLiveClientInvoiceStatus('i', 'paid'), isFalse);
      expect(await api.updateLivePurchaseOrderStatus('o', 'Approved'), isFalse);
      expect(await api.updateLiveMemberStatus('u', 'deactivated'), isFalse);
      expect(api.lastMutationError, isNotNull);
      expect(backend.requests, isEmpty);
    });
  });
}
