import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
import 'package:fixed_asset_register/src/report.dart';

void main() {
  final assets = [
    FixedAsset(
      code: 'FA-001',
      name: 'Delivery van',
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
      salvageValue: 12000,
    ),
    FixedAsset(
      code: 'FA-002',
      name: 'Office equipment',
      cost: 60000,
      acquired: DateTime(2026, 2, 16),
      usefulLifeMonths: 48,
      method: DepreciationMethod.reducingBalance,
      annualRatePercent: 25,
      salvageValue: 3000,
    ),
  ];

  print(formatRegisterReport(registerReport(assets, DateTime(2026, 12, 31))));
  print('');
  final van = assets.first;
  print('Depreciation of ${van.name}:');
  for (final row in depreciationSchedule(van).take(3)) {
    print('  ${row.period.year}-${row.period.month.toString().padLeft(2, '0')}  '
        'charge ${row.charge.toStringAsFixed(2)}  '
        'book value ${row.netBookValue.toStringAsFixed(2)}');
  }
  final sold = disposalOf(van, 100000, DateTime(2026, 12, 20));
  print('');
  print('Selling the van for 100000 leaves a gain of '
      '${sold.gain.toStringAsFixed(2)} against a book value of '
      '${sold.bookValue.toStringAsFixed(2)}');
}
