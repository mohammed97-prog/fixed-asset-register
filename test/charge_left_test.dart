import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
import 'package:test/test.dart';

void main() {
  FixedAsset asset(DateTime acquired, int months, {double cost = 12000}) =>
      FixedAsset(
        code: 'A1',
        name: 'Asset',
        cost: cost,
        acquired: acquired,
        usefulLifeMonths: months,
      );

  test('the charge left is the months after the report month', () {
    final a = asset(DateTime(2026, 1, 1), 12);
    // Twelve months at 1000; June is charged, six months follow it.
    expect(monthsOfChargeLeft(a, DateTime(2026, 6, 15)), 6);
    expect(chargeLeft(a, DateTime(2026, 6, 15)), 6000);
  });

  test('an asset in its first month carries the eleven months after it', () {
    final a = asset(DateTime(2026, 1, 1), 12);
    expect(monthsOfChargeLeft(a, DateTime(2026, 1, 1)), 11);
    expect(chargeLeft(a, DateTime(2026, 1, 1)), 11000);
  });

  test('a fully depreciated asset carries nothing', () {
    final a = asset(DateTime(2025, 1, 1), 12);
    expect(monthsOfChargeLeft(a, DateTime(2026, 6, 1)), 0);
    expect(chargeLeft(a, DateTime(2026, 6, 1)), 0);
  });

  test('the charge left plus what is charged agrees with the cost', () {
    final a = asset(DateTime(2026, 1, 1), 24, cost: 24000);
    // Jan 2026 to Sep 2026 is nine months at 1000, leaving fifteen.
    expect(monthsOfChargeLeft(a, DateTime(2026, 9, 1)), 15);
    expect(chargeLeft(a, DateTime(2026, 9, 1)), 15000);
  });
}
