import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/money.dart';

void main() {
  group('formatBaht', () {
    test('whole baht has no decimals', () {
      expect(formatBaht(4500), '฿45');
      expect(formatBaht(0), '฿0');
    });

    test('satang show two decimals', () {
      expect(formatBaht(4550), '฿45.50');
      expect(formatBaht(4505), '฿45.05');
    });

    test('thousands are grouped', () {
      expect(formatBaht(125000), '฿1,250');
      expect(formatBaht(123456789), '฿1,234,567.89');
    });

    test('negative amounts keep the sign in front', () {
      expect(formatBaht(-1500), '-฿15');
    });
  });
}
