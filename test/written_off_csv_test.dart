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

  test('one line per asset with the month it stopped, then a total', () {
    final written = writtenOffAt(
        [asset('A1', DateTime(2025, 1, 1), 12, cost: 12000)], DateTime(2026, 6, 1));
    final lines = writtenOffCsv(written).trim().split('\n');
    expect(lines.first, 'code,name,branch,last_charged,cost,net_book_value');
    expect(lines[1], '"A1","Asset A1","Head office",2025-12,12000.00,0.00');
    expect(lines.last, 'total,,,12000.00,0.00');
  });

  test('the total carries the salvage value of what is left', () {
    final written = writtenOffAt([
      asset('A1', DateTime(2025, 1, 1), 12, cost: 12000, salvage: 2000),
      asset('A2', DateTime(2024, 1, 1), 12, cost: 6000),
    ], DateTime(2026, 6, 1));
    expect(writtenOffCsv(written).trim().split('\n').last,
        'total,,,18000.00,2000.00');
  });

  test('a name with a comma stays one field', () {
    final written = writtenOffAt([
      FixedAsset(
        code: 'A3',
        name: 'Van, small',
        cost: 12000,
        acquired: DateTime(2025, 1, 1),
        usefulLifeMonths: 12,
      ),
    ], DateTime(2026, 6, 1));
    expect(writtenOffCsv(written).contains('"Van, small"'), isTrue);
  });

  test('nothing written off is the header and a zero total', () {
    final written = writtenOffAt([], DateTime(2026, 6, 1));
    expect(writtenOffCsv(written).trim().split('\n').last, 'total,,,0.00,0.00');
  });
}
