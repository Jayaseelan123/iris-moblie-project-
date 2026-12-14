import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/overview/overview_metrics.dart';

void main() {
  final day = DateTime(2026, 3, 15, 10);

  test('presentOnDay sums workerCount for headcount rows', () {
    final records = [
      AttendanceRecord(
        id: '1',
        siteId: 's1',
        date: day,
        status: 'present',
        trade: 'Mason',
        contractor: 'ABC',
        workerCount: 8,
      ),
      AttendanceRecord(
        id: '2',
        siteId: 's1',
        date: day,
        status: 'present',
        trade: 'Helper',
        contractor: 'ABC',
        workerCount: 4,
      ),
      AttendanceRecord(
        id: '3',
        siteId: 's1',
        date: DateTime(2026, 3, 14),
        status: 'present',
        trade: 'Mason',
        contractor: 'ABC',
        workerCount: 99,
      ),
    ];

    expect(presentOnDay(records, day), 12);
    expect(headcountByTrade(records, day), {'Mason': 8, 'Helper': 4});
  });

  test('expense day/month totals and category rollups', () {
    final expenses = [
      SiteExpense(
        id: 'e1',
        amount: 100.5,
        status: 'approved',
        category: 'labour',
        expenseDate: DateTime(2026, 3, 15),
      ),
      SiteExpense(
        id: 'e2',
        amount: 50,
        status: 'approved',
        category: 'food',
        expenseDate: DateTime(2026, 3, 15),
      ),
      SiteExpense(
        id: 'e3',
        amount: 200,
        status: 'approved',
        category: 'labour',
        expenseDate: DateTime(2026, 3, 1),
      ),
    ];

    final dayTotal = expenses
        .where((e) => e.expenseDate?.day == 15)
        .fold<double>(0, (s, e) => s + e.amount);
    final monthTotal = expenses.fold<double>(0, (s, e) => s + e.amount);
    final byCategory = <String, double>{};
    for (final e in expenses) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }

    expect(dayTotal, 150.5);
    expect(monthTotal, 350.5);
    expect(byCategory['labour'], 300.5);
    expect(byCategory['food'], 50);
  });
}
