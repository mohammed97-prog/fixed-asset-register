import 'package:fixed_asset_register/app_state.dart';
import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
import 'package:test/test.dart';

FixedAsset van() => FixedAsset(
      code: 'FA-001',
      name: 'Delivery van',
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
      salvageValue: 12000,
    );

void main() {
  test('selling above book value is a gain', () {
    final record = disposalRecord(van(), 115000, DateTime(2026, 6, 1));
    // Five full months at 1,800 plus one day of June, 60, leaves 110,940.
    expect(record.bookValue, 110940);
    expect(record.gain, 4060);
    expect(record.isLoss, isFalse);
    expect(record.code, 'FA-001');
  });

  test('selling below book value is a loss', () {
    final record = disposalRecord(van(), 100000, DateTime(2026, 6, 1));
    expect(record.gain, -10940);
    expect(record.isLoss, isTrue);
  });

  test('the book value is the one on the sale date', () {
    final early = disposalRecord(van(), 0, DateTime(2026, 2, 1));
    final late = disposalRecord(van(), 0, DateTime(2026, 11, 1));
    // January plus one day of February.
    expect(early.bookValue, 118135.71);
    // Ten months to October plus one day of November.
    expect(late.bookValue, 101940);
    expect(late.bookValue, lessThan(early.bookValue));
  });

  test('the sale date keeps the day and drops the time', () {
    final record = disposalRecord(van(), 110000, DateTime(2026, 6, 1, 15, 30));
    expect(record.soldOn, DateTime(2026, 6, 1));
  });

  test('a negative amount is refused', () {
    expect(() => disposalRecord(van(), -1, DateTime(2026, 6, 1)),
        throwsArgumentError);
  });

  test('disposing takes the asset out of the register and records it', () {
    final state = AppState();
    final before = state.assets.length;
    final asset = state.assets.first;
    final soldOn = DateTime(2026, 12, 9);

    final record = state.disposeAsset(0, 130000, soldOn);

    expect(state.assets.length, before - 1);
    expect(state.assets.map((a) => a.code), isNot(contains(asset.code)));
    expect(state.disposals.length, 1);
    expect(state.disposals.single.code, asset.code);
    expect(record.bookValue, bookValueOnDate(asset, soldOn));
    expect(record.gain, 130000 - record.bookValue);
    expect(state.report.totalCost,
        state.assets.fold(0.0, (sum, a) => sum + a.cost));
  });
}
