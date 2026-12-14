import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/shared/components/erp_module_access.dart';

void main() {
  test('ERP module enum has 11 official modules', () {
    expect(ErpModule.values.length, 11);
    expect(ErpModule.values.first, ErpModule.dashboard);
    expect(ErpModule.values.last, ErpModule.auditLogs);
  });
}
