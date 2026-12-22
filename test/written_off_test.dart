import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  FixedAsset asset(String code, DateTime acquired, int months,
          {double cost = 12000, double salvage = 0, String branch = 'Head office'}) =>
      FixedAsset(
        code: code,
        name: 'Asset $code',
        cost: cost,
        acquired: acquired,
        usefulLifeMonths: months,
        salvageValue: salvage,
        branch: branch,
      );

  test('an asset whose life ended before the month is listed', () {
    final result = writtenOffAt(
        [asset('A1', DateTime(2025, 1, 1), 12)], DateTime(2026, 6, 15));
    expect(result.count, 1);
    expect(result.items.single.code, 'A1');
    expect(result.items.single.lastMonth, DateTime(2025, 12, 1));
    expect(result.items.single.netBookValue, 0);
    expect(result.cost, 12000);
  });

  test('an asset still carrying a charge is left out', () {
    final result = writtenOffAt(
        [asset('A1', DateTime(2025, 1, 1), 24)], DateTime(2026, 6, 1));
    expect(result.count, 0);
    expect(result.cost, 0);
    expect(result.netBookValue, 0);
  });

  test('an asset whose last month is this month is left out', () {
    final result = writtenOffAt(
        [asset('A1', DateTime(2025, 7, 1), 12)], DateTime(2026, 6, 30));
    expect(result.count, 0);
  });

  test('the month after the last charge is when it counts', () {
    final result = writtenOffAt(
        [asset('A1', DateTime(2025, 7, 1), 12)], DateTime(2026, 7, 1));
    expect(result.count, 1);
  });

  test('a written off asset is worth its salvage value', () {
    final result = writtenOffAt(
        [asset('A1', DateTime(2025, 1, 1), 12, cost: 12000, salvage: 2000)],
        DateTime(2026, 3, 1));
    expect(result.items.single.netBookValue, 2000);
    expect(result.netBookValue, 2000);
  });

  test('the soonest finished comes first and the totals add up', () {
    final result = writtenOffAt([
      asset('A1', DateTime(2025, 1, 1), 18, cost: 18000),
      asset('A2', DateTime(2024, 1, 1), 12, cost: 6000),
    ], DateTime(2026, 8, 1));
    expect(result.items.map((item) => item.code).toList(), ['A2', 'A1']);
    expect(result.cost, 24000);
  });
}
