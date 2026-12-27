import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  FixedAsset asset(String code, double cost, int months) => FixedAsset(
        code: code,
        name: code,
        cost: cost,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: months,
      );

  test('the register adds up what it still has to charge', () {
    final assets = [
      asset('A1', 12000, 12),
      asset('A2', 6000, 6),
    ];
    // By the end of June the van has 6000 left and the desk has run out.
    expect(chargeLeftInRegister(assets, DateTime(2026, 6, 30)), 6000);
  });

  test('it is the book value on the day less the salvage value', () {
    final a = asset('A1', 12000, 12);
    // Half of June still to charge on the 15th.
    expect(chargeLeftToDate(a, DateTime(2026, 6, 15)), 6500);
  });

  test('an empty register has nothing left to charge', () {
    expect(chargeLeftInRegister(const [], DateTime(2026, 6, 15)), 0);
  });
}
