// Checks what the app SENDS and how it reacts to replies, using a fake HTTP
// adapter and fixture input. Nothing reaches the backend or the database, so a
// pass here is not proof that a record was saved.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/api/api_client.dart';
import 'package:fudho_app/core/api/api_register.dart';
import 'package:fudho_app/core/api/backend_api.dart';
import 'package:fudho_app/core/database/db_contract.dart';
import 'package:fudho_app/core/models/json_values.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:fudho_app/core/storage/secure_token_storage.dart';

class _Storage extends SecureTokenStorage {
  @override
  Future<String?> readAccessToken() async => 'test-access-token';
  @override
  Future<void> clearAll() async {}
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body, {this.fail = false});

  final int status;
  final Object body;
  final bool fail;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (fail) {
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

(BackendApi, _Adapter) backend(int status, Object body, {bool fail = false}) {
  final adapter = _Adapter(status, body, fail: fail);
  final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'))
    ..httpClientAdapter = adapter;
  final client = ApiClient(
    config: AppConfig.fromEnvironment(),
    tokenStorage: _Storage(),
    dio: dio,
  );
  return (BackendApi(client: client), adapter);
}

Map<String, Object> error(String code, String message) => {
      'error': {'code': code, 'message': message}
    };

Future<ApiResult> register(BackendApi api) => api.register(
      fullName: ' Test Person ',
      email: ' Person@Example.TEST ',
      password: 'long-enough-1',
      organizationName: 'Fixture Org',
      termsAccepted: true,
    );

final order = ProcurementItem(
  id: 'x',
  poNumber: 'PO-1',
  title: 'Steel',
  vendor: 'Acme',
  vendorId: 'vendor-id',
  ZoneName: 'P',
  ZoneId: 'Zone-id',
  siteName: 'S',
  siteId: 'site-id',
  amount: 150000,
  status: 'Draft',
  requestDate: '',
  deliveryDate: '',
  itemsSummary: '10 tonnes',
);

void main() {
  group('Backend requests match the web application', () {
    test('register sends exactly the web fields', () async {
      final (api, adapter) = backend(200, {
        'data': {'verificationPending': true}
      });
      final result = await register(api);
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/auth/register');
      expect(request.data, {
        'fullName': 'Test Person',
        'email': 'person@example.test',
        'password': 'long-enough-1',
        'termsAccepted': true,
        'organizationName': 'Fixture Org',
      });
      expect(result.ok, isTrue);
    });

    test('resend and forgot-password send only the email', () async {
      final (api, adapter) = backend(200, {'data': {}});
      await api.resendConfirmation(' A@B.test ');
      await api.forgotPassword('A@B.test');
      expect(adapter.requests.map((r) => r.path), [
        '/api/v1/auth/resend-confirmation',
        '/api/v1/auth/forgot-password',
      ]);
      expect(adapter.requests.every((r) => r.data.toString() == '{email: a@b.test}'), isTrue);
    });

    test('forgot-password never reveals whether an account exists', () async {
      final (api, _) = backend(404, error('NOT_FOUND', 'No such user'));
      final result = await api.forgotPassword('a@b.test');
      expect(result.ok, isTrue);
      expect(result.message, isNot(contains('No such user')));
    });

    test('Zone deletion is an authorised DELETE with no body', () async {
      final (api, adapter) = backend(200, {'data': {}});
      expect((await api.deleteZone('abc')).ok, isTrue);
      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(request.path, '/api/v1/Zones/abc');
      expect(request.headers['Authorization'], 'Bearer test-access-token');
      expect(request.data, isNull);
    });
  });

  group('Backend errors are reported, never shown as success', () {
    for (final (status, text) in [
      (400, 'Full name is required'),
      (403, 'Not allowed'),
      (404, 'Missing'),
      (422, 'Email is invalid'),
      (429, 'Slow down'),
    ]) {
      test('HTTP $status', () async {
        final (api, _) = backend(status, error('E', text));
        final result = await register(api);
        expect(result.ok, isFalse);
        expect(result.statusCode, status);
        expect(result.message, text);
      });
    }

    test('HTTP 409 explains the account exists', () async {
      final (api, _) = backend(409, error('USER_EXISTS', 'dup'));
      final result = await register(api);
      expect(result.ok, isFalse);
      expect(result.message, contains('already exists'));
    });

    test('HTTP 500 hides server internals', () async {
      final (api, _) = backend(
          500, error('X', 'relation "public.users" violates constraint pk_1'));
      final result = await register(api);
      expect(result.ok, isFalse);
      expect(result.message, isNot(contains('relation')));
      expect(result.message, isNot(contains('pk_1')));
    });

    test('404 from something other than the API names the route', () async {
      final (api, _) = backend(404, 'Not Found');
      final result = await register(api);
      expect(result.ok, isFalse);
      expect(result.statusCode, 404);
      expect(result.message, contains('/api/v1/auth/register'));
      expect(result.message, contains('No account was created'));
    });

    test('a 200 web page is not a successful registration', () async {
      final (api, _) = backend(200, '<!DOCTYPE html><html></html>');
      final result = await register(api);
      expect(result.ok, isFalse);
      expect(result.code, 'UNEXPECTED_RESPONSE');
    });

    test('local web runs forward /api/ to the configured backend', () {
      // Without this, `flutter run` on the web answers API calls itself (404).
      final yaml = File('web_dev_config.yaml').readAsStringSync();
      expect(yaml, contains('target: "${ApiConfig.baseUrl}"'));
      expect(yaml, contains('prefix: "/api/"'));
      expect(ApiRegister.authRegister, startsWith('/api/'));
    });

    test('HTTP 401 on deletion is a failure', () async {
      final (api, _) = backend(401, error('UNAUTHORIZED', 'Unauthenticated'));
      final result = await api.deleteZone('abc');
      expect(result.ok, isFalse);
      expect(result.statusCode, 401);
    });

    test('lost connection leaves registration unconfirmed, with one attempt',
        () async {
      final (api, adapter) = backend(0, {}, fail: true);
      final result = await register(api);
      expect(result.ok, isFalse);
      expect(result.message, contains('unconfirmed'));
      expect(adapter.requests, hasLength(1));
    });
  });

  group('Request bodies follow the API routes', () {
    test('every status a form can send exists in the backend', () {
      void valid(List<String> labels, Set<String> allowed) {
        for (final label in labels) {
          expect(DbStatus.value(label, allowed), isNotNull, reason: label);
        }
      }

      valid(['active'], DbStatus.Zones);
      valid(['active'], DbStatus.sites);
      valid(['draft', 'sent', 'paid', 'overdue'], DbStatus.clientInvoices);
      expect(DbStatus.value('Pending Approval', DbStatus.purchaseOrders), isNull);
    });

    test('purchase order: vendor id and one lump-sum line', () {
      final body = ApiBodies.purchaseOrder(order);
      expect(body['vendorId'], 'vendor-id');
      expect(body['ZoneId'], 'Zone-id');
      expect(body['siteId'], 'site-id');
      expect(body['notes'], 'Steel — 10 tonnes');
      expect(body['items'], [
        {'description': 'Steel', 'quantity': 1, 'unit': 'ls', 'unitPrice': 150000.0}
      ]);
      // numbering and status belong to the backend
      expect(body.keys, isNot(contains('poNumber')));
      expect(body.keys, isNot(contains('status')));
    });

    WagePayable wage({String worker = 'w', String from = '2026-11-01', double rate = 800}) =>
        WagePayable(
          id: 'x',
          payableNumber: '',
          workerId: worker,
          workerOrTradeGroup: 'Name',
          siteName: '',
          ZoneName: '',
          amount: rate * 6,
          ratePerDay: rate,
          totalDays: 6,
          payPeriod: '',
          periodStart: from,
          periodEnd: '2026-11-07',
          status: 'Draft',
          createdAt: '',
        );

    test('wage payable: worker, period, days and rate', () {
      expect(ApiBodies.wagePayable(wage()), {
        'workerId': 'w',
        'periodStart': '2026-11-01',
        'periodEnd': '2026-11-07',
        'paymentBasis': 'daily',
        'unitsWorked': 6,
        'ratePerUnit': 800.0,
      });
      for (final bad in [
        wage(worker: ''),
        wage(from: 'last week'),
        wage(from: '2026-12-01'),
        wage(rate: 0),
      ]) {
        expect(() => ApiBodies.wagePayable(bad), throwsA(isA<InvalidWrite>()));
      }
    });

    test('claim, invoice, Zone, site and vendor bodies', () {
      ClaimItem claim(String vendorId) => ClaimItem(
            id: 'x',
            claimNumber: '',
            title: 'Slab work',
            submittedBy: 'Sub Co',
            vendorId: vendorId,
            role: '',
            ZoneName: '',
            ZoneId: 'p',
            amount: 10,
            status: 'Draft',
            submissionDate: '',
            category: '',
            description: 'Notes',
          );
      final c = ApiBodies.claim(claim('v'));
      expect(c['vendorId'], 'v');
      expect(c['notes'], 'Notes');
      expect((c['items'] as List).single['unitRate'], 10);
      expect(() => ApiBodies.claim(claim('')), throwsA(isA<InvalidWrite>()));

      expect(
        ApiBodies.clientInvoice(ClientInvoice(
          id: 'x',
          invoiceNumber: 'INV-1',
          clientName: 'Client',
          ZoneName: 'P',
          ZoneId: 'p',
          amount: 500,
          status: 'sent',
          issueDate: '2026-11-25',
          dueDate: '2026-12-25',
          notes: 'Milestone',
        )),
        {
          'ZoneId': 'p',
          'invoiceNumber': 'INV-1',
          'clientName': 'Client',
          'title': 'Milestone',
          'baseAmount': 500.0,
          'taxRate': 0,
          'dueDate': '2026-12-25',
          'status': 'sent',
        },
      );

      final Zone = Zone(
        id: 'x',
        name: 'N',
        location: 'Location not recorded',
        progress: 0,
        status: 'active',
        startDate: '',
        endDate: '',
        value: '',
        contractValue: 2500,
        manager: '',
        description: '',
      );
      expect(ApiBodies.Zone(Zone, organizationId: 'o'),
          {'organizationId': 'o', 'name': 'N', 'contractValue': '2500.0'});
      // the placeholder text is never saved as a location
      expect(ApiBodies.ZoneUpdate(Zone).keys, ['name', 'status']);

      expect(
        () => ApiBodies.site(SiteItem.fromJson({'id': 'x', 'name': 'S'})),
        throwsA(isA<InvalidWrite>()),
      );
      expect(() => ApiBodies.siteUpdate({'id': 'x'}), throwsA(isA<InvalidWrite>()));

      final vendor = ApiBodies.vendor(VendorItem(
        id: 'x',
        name: 'Acme',
        category: 'Materials Supplier',
        contactPerson: 'Contact',
        email: 'c@acme.test',
        phone: '123',
        gstin: 'GST1',
      ));
      expect(vendor['category'], 'materials_supplier');
      expect(vendor['contactName'], 'Contact');
      expect(vendor['taxId'], 'GST1');
    });
    test('amount input is validated, never replaced with zero', () {
      expect(parseAmount('1,50,000'), 150000);
      expect(parseAmount('₹ 2500.50'), 2500.50);
      for (final bad in ['', '0', '-5', 'abc', '5 Cr', '1.2.3', 'NaN', '1e5']) {
        expect(parseAmount(bad), isNull, reason: bad);
      }
    });
  });

  group('Duplicate submissions', () {
    test('a repeated submit while saving writes once', () async {
      final api = ApiService();
      var writes = 0;
      Future<bool> write() async {
        writes++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return true;
      }

      final results = await Future.wait(
          [api.singleFlight('k', write), api.singleFlight('k', write)]);
      expect(results, [true, true]);
      expect(writes, 1);
      await api.singleFlight('k', write); // a later, deliberate submit
      expect(writes, 2);
    });

    test('signed out: nothing is reported as saved', () async {
      final api = ApiService();
      expect(await api.createLivePurchaseOrder(order), isFalse);
      expect(api.lastMutationError, isNotNull);
      expect(await api.deleteLiveZone('abc'), isFalse);
      final invite = await api.createLiveInvitation(
          email: 'a@b.test', targetRole: 'Site Engineer');
      expect(invite['success'], isFalse);
    });
  });
}
