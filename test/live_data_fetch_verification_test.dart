import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Live Data Fetch & Database Connectivity Verification Test Suite', () {
    late ApiService api;

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await Supabase.initialize(
        url: ApiConfig.supabaseUrl,
        publishableKey: ApiConfig.supabaseAnonKey,
      );
      api = ApiService();
      await api.init();
    });

    test('1. Database Health Check Verification', () async {
      final health = await api.checkDatabaseHealth();
      print('\n======================================================');
      print('=== 1. DATABASE HEALTH STATUS REPORT ===');
      print('======================================================');
      print('Connected: ${health['connected']}');
      print('Database Engine: ${health['database']}');
      print('Storage Engine: ${health['storage']}');
      print('Target Database URL: ${ApiConfig.supabaseUrl}');
      print('Next.js Backend URL: ${ApiConfig.baseUrl}');
      expect(health['database'], isIn(['healthy', 'degraded']));
    });

    test('2. Live Zones Fetch Verification', () async {
      final Zones = await api.fetchLiveZones();
      print('\n=== 2. ZoneS DATA FETCH REPORT ===');
      print('Zones Fetched: ${Zones?.length ?? 0}');
      if (Zones != null && Zones.isNotEmpty) {
        for (var i = 0; i < Zones.length; i++) {
          final p = Zones[i];
          print('  [$i] ID: ${p.id} | Name: ${p.name} | Status: ${p.status} | Value: ${p.value}');
        }
      } else {
        print('  (No Zones records found or empty table)');
      }
      expect(Zones, isNotNull);
    });

    test('3. Live Sites Fetch Verification', () async {
      final sites = await api.fetchLiveSites();
      print('\n=== 3. SITES DATA FETCH REPORT ===');
      print('Sites Fetched: ${sites?.length ?? 0}');
      if (sites != null && sites.isNotEmpty) {
        for (var i = 0; i < sites.length; i++) {
          final s = sites[i];
          print('  [$i] Site ID: ${s['id']} | Name: ${s['name'] ?? s['site_name']} | Location: ${s['location']}');
        }
      } else {
        print('  (No sites records found or empty table)');
      }
      expect(sites, isNotNull);
    });

    test('4. Live Audit Logs Fetch Verification', () async {
      final auditLogs = await api.fetchLiveAuditLogs();
      print('\n=== 4. AUDIT LEDGER DATA FETCH REPORT ===');
      print('Audit Logs Fetched: ${auditLogs?.length ?? 0}');
      if (auditLogs != null && auditLogs.isNotEmpty) {
        for (var i = 0; i < auditLogs.length && i < 5; i++) {
          final a = auditLogs[i];
          print('  [$i] Action: ${a.action} | User: ${a.userName} | RecordType: ${a.recordType} | ID: ${a.recordId}');
        }
      } else {
        print('  (No audit log records found or empty table)');
      }
      expect(auditLogs, isNotNull);
    });

    test('5. Live Team Invitations Fetch Verification', () async {
      final invitations = await api.fetchLiveInvitations();
      print('\n=== 5. TEAM INVITATIONS DATA FETCH REPORT ===');
      print('Invitations Fetched: ${invitations?.length ?? 0}');
      if (invitations != null && invitations.isNotEmpty) {
        for (var i = 0; i < invitations.length; i++) {
          final inv = invitations[i];
          print('  [$i] Email: ${inv.email} | Role: ${inv.targetRole} | Status: ${inv.status}');
        }
      } else {
        print('  (No pending invitations in database)');
      }
      expect(invitations, isNotNull);
    });

    test('6. Live Financial & Procurement Data Fetch Verification', () async {
      final invoices = await api.fetchLiveClientInvoices();
      final pos = await api.fetchLivePurchaseOrders();
      final vendors = await api.fetchLiveVendors();
      final payables = await api.fetchLiveWagePayables();
      final claims = await api.fetchLiveClaims();

      print('\n=== 6. FINANCIAL & OPERATIONS DATA SUMMARY ===');
      print('  • Client Invoices: ${invoices?.length ?? 0}');
      print('  • Purchase Orders: ${pos?.length ?? 0}');
      print('  • Registered Vendors: ${vendors?.length ?? 0}');
      print('  • Wage Payables: ${payables?.length ?? 0}');
      print('  • Subcontractor Claims: ${claims?.length ?? 0}');
      print('======================================================\n');

      expect(vendors, isNotNull);
      expect(payables, isNotNull);
      expect(claims, isNotNull);
    });
  });
}
