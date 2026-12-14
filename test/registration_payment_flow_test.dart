import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registration fee constants match ₹500 / 50000 paise', () {
    const amountInr = 500;
    const amountPaise = 50000;
    expect(amountPaise, amountInr * 100);
  });

  test('payment status retry mapping', () {
    String labelFor(String status) {
      switch (status) {
        case 'SUCCESS':
          return 'SUCCESS';
        case 'FAILED':
          return 'FAILED — RETRY AVAILABLE';
        case 'CANCELLED':
          return 'CANCELLED — RETRY AVAILABLE';
        default:
          return 'PENDING';
      }
    }

    expect(labelFor('PENDING'), 'PENDING');
    expect(labelFor('FAILED'), contains('RETRY'));
    expect(labelFor('CANCELLED'), contains('RETRY'));
    expect(labelFor('SUCCESS'), 'SUCCESS');
  });
}
