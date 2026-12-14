import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/services/api_service.dart';

void main() {
  group('Site module API contract mappers', () {
    test('attendance status maps to API enum', () {
      expect(ApiService.mapAttendanceStatus('Present'), 'present');
      expect(ApiService.mapAttendanceStatus('half-day'), 'half_day');
      expect(ApiService.mapAttendanceStatus('on leave'), 'leave');
      expect(ApiService.mapAttendanceStatus('overtime'), 'present');
    });

    test('material transaction types match backend enum', () {
      expect(ApiService.mapMaterialTransactionType('received'), 'receive');
      expect(ApiService.mapMaterialTransactionType('issued'), 'consume');
      expect(ApiService.mapMaterialTransactionType('wasted'), 'adjust');
      expect(ApiService.mapMaterialTransactionType('returned'), 'return');
      expect(ApiService.mapMaterialTransactionType('consume'), 'consume');
    });

    test('expense categories match backend validCategories', () {
      expect(ApiService.mapExpenseCategory('labour'), 'materials');
      expect(ApiService.mapExpenseCategory('food'), 'miscellaneous');
      expect(ApiService.mapExpenseCategory('misc'), 'miscellaneous');
      expect(ApiService.mapExpenseCategory('fuel'), 'fuel');
      expect(ApiService.mapExpenseCategory('transport'), 'transport');
      expect(ApiService.mapExpenseCategory('tools'), 'tools');
    });

    test('inspection results match backend enum', () {
      expect(ApiService.mapInspectionResult('pass'), 'passed');
      expect(ApiService.mapInspectionResult('fail'), 'failed');
      expect(ApiService.mapInspectionResult('na'), 'conditional');
      expect(ApiService.mapInspectionResult('passed'), 'passed');
    });
  });
}
