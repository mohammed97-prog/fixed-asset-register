import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  FixedAsset asset(String code, DateTime acquired, int months,
          {double cost = 12000}) =>
      FixedAsset(
        code: code,
        name: 'Asset $code',
        cost: cost,
        acquired: acquired,
        usefulLifeMonths: months,
      );

  test('an asset that finishes inside the window is listed', () {
    final ends = lifeEndsWithin(
        [asset('A1', DateTime(2026, 1, 1), 12)], DateTime(2026, 6, 15), 12);
    expect(ends.count, 1);
    expect(ends.items.single.code, 'A1');
    expect(ends.items.single.lastMonth, DateTime(2026, 12, 1));
    // 1000 a month over twelve months, bought on the first of January so
    // January carries a whole month. From June the charge still to come is
    // June to December, seven months, 7000.
    expect(ends.items.single.remainingCharge, 7000);
    expect(ends.remainingCharge, 7000);
  });

  test('an asset that already ran out of life is left out', () {
    final ends = lifeEndsWithin(
        [asset('A1', DateTime(2025, 1, 1), 12)], DateTime(2026, 6, 1), 12);
    expect(ends.count, 0);
    expect(ends.remainingCharge, 0);
  });

  test('an asset finishing after the window is left out', () {
    final ends = lifeEndsWithin(
        [asset('A1', DateTime(2026, 1, 1), 36)], DateTime(2026, 6, 1), 12);
    expect(ends.count, 0);
  });

  test('a longer window takes the same asset in', () {
    final ends = lifeEndsWithin(
        [asset('A1', DateTime(2026, 1, 1), 36, cost: 36000)],
        DateTime(2026, 6, 1),
        30);
    expect(ends.count, 1);
    expect(ends.items.single.lastMonth, DateTime(2028, 12, 1));
    // 1000 a month, June 2026 to December 2028 inclusive is 31 months.
    expect(ends.items.single.remainingCharge, 31000);
  });

  test('the last month of the window is inside it', () {
    final ends = lifeEndsWithin(
        [asset('A1', DateTime(2026, 1, 1), 12)], DateTime(2026, 6, 1), 6);
    expect(ends.count, 1);
    expect(ends.by, DateTime(2026, 12, 1));
  });

  test('the month after the window is outside it', () {
    final ends = lifeEndsWithin(
        [asset('A1', DateTime(2026, 2, 1), 12)], DateTime(2026, 6, 1), 6);
    expect(ends.count, 0);
    expect(ends.by, DateTime(2026, 12, 1));
  });

  test('the soonest to finish comes first and the charge adds up', () {
    final ends = lifeEndsWithin([
      asset('A1', DateTime(2026, 1, 1), 24, cost: 24000),
      asset('A2', DateTime(2026, 1, 1), 12, cost: 12000),
    ], DateTime(2026, 11, 1), 13);
    expect(ends.items.map((item) => item.code).toList(), ['A2', 'A1']);
    expect(ends.items.first.lastMonth, DateTime(2026, 12, 1));
    expect(ends.items.last.lastMonth, DateTime(2027, 12, 1));
    // A2 has November and December left, 2000. A1 has fourteen months at 1000
    // from November 2026 to December 2027.
    expect(ends.items.first.remainingCharge, 2000);
    expect(ends.items.last.remainingCharge, 14000);
    expect(ends.remainingCharge, 16000);
  });

  test('a negative window is refused', () {
    expect(() => lifeEndsWithin([], DateTime(2026, 6, 1), -1),
        throwsArgumentError);
  });
}
