import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
import 'package:test/test.dart';

void main() {
  test('straight line spreads the cost over the life', () {
    final asset = FixedAsset(
      code: 'FA-001',
      name: 'Delivery van',
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
    );
    final rows = depreciationSchedule(asset);
    expect(rows.length, 60);
    expect(rows.first.charge, 2000);
    expect(rows.last.netBookValue, 0);
    expect(rows.last.accumulated, 120000);
  });

  test('the salvage value is never depreciated', () {
    final asset = FixedAsset(
      code: 'FA-002',
      name: 'Furniture',
      cost: 50000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 24,
      salvageValue: 5000,
    );
    final rows = depreciationSchedule(asset);
    expect(rows.last.netBookValue, 5000);
    expect(rows.fold(0.0, (sum, r) => sum + r.charge), closeTo(45000, 0.01));
  });

  test('the first month is charged for the days held', () {
    final asset = FixedAsset(
      code: 'FA-003',
      name: 'Server',
      cost: 62000,
      acquired: DateTime(2026, 1, 16),
      usefulLifeMonths: 62,
    );
    final rows = depreciationSchedule(asset);
    expect(rows.first.charge, closeTo(1000 * 16 / 31, 0.01));
    expect(rows.last.netBookValue, 0);
  });

  test('reducing balance charges a share of the book value', () {
    final asset = FixedAsset(
      code: 'FA-004',
      name: 'Equipment',
      cost: 100000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
      method: DepreciationMethod.reducingBalance,
      annualRatePercent: 24,
    );
    final rows = depreciationSchedule(asset);
    expect(rows.first.charge, 2000);
    expect(rows[1].charge, closeTo((100000 - 2000) * 0.02, 0.01));
    expect(rows.last.charge, lessThan(rows.first.charge));
    expect(rows.length, lessThanOrEqualTo(60));
  });

  test('reducing balance stops at the salvage value', () {
    final asset = FixedAsset(
      code: 'FA-005',
      name: 'Laptop',
      cost: 20000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 120,
      method: DepreciationMethod.reducingBalance,
      annualRatePercent: 60,
      salvageValue: 1000,
    );
    final rows = depreciationSchedule(asset);
    expect(rows.last.netBookValue, 1000);
    expect(rows.length, lessThan(120));
  });

  test('net book value at a date reads the schedule', () {
    final asset = FixedAsset(
      code: 'FA-006',
      name: 'Vehicle',
      cost: 36000,
      acquired: DateTime(2026, 3, 1),
      usefulLifeMonths: 36,
    );
    expect(netBookValueAt(asset, DateTime(2026, 3, 31)), 35000);
    expect(netBookValueAt(asset, DateTime(2026, 12, 31)), 26000);
    expect(netBookValueAt(asset, DateTime(2027, 1, 15)), 25000);
  });

  test('disposal reports the gain or loss against book value', () {
    final asset = FixedAsset(
      code: 'FA-007',
      name: 'Vehicle',
      cost: 36000,
      acquired: DateTime(2026, 3, 1),
      usefulLifeMonths: 36,
    );
    final sold = disposalOf(asset, 27000, DateTime(2026, 12, 20));
    expect(sold.bookValue, 26000);
    expect(sold.gain, 1000);

    final scrapped = disposalOf(asset, 20000, DateTime(2026, 12, 20));
    expect(scrapped.gain, -6000);
  });

  test('bad input is rejected', () {
    expect(
      () => FixedAsset(
        code: 'X',
        name: 'Bad',
        cost: 0,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 12,
      ),
      throwsArgumentError,
    );
    expect(
      () => FixedAsset(
        code: 'X',
        name: 'Bad',
        cost: 100,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 12,
        salvageValue: 100,
      ),
      throwsArgumentError,
    );
    expect(
      () => FixedAsset(
        code: 'X',
        name: 'Bad',
        cost: 100,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 12,
        method: DepreciationMethod.reducingBalance,
      ),
      throwsArgumentError,
    );
  });
}
