import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  final assets = [
    FixedAsset(
      code: 'FA-001',
      name: 'Delivery van',
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
      branch: 'Head office',
    ),
    FixedAsset(
      code: 'FA-002',
      name: 'Safe, branch',
      cost: 12000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 120,
      branch: 'Alexandria',
    ),
  ];

  test('the CSV has a header, one line per asset and a total line', () {
    final csv = registerCsv(registerReport(assets, DateTime(2026, 7, 31)));
    final lines = csv.trim().split('\n');
    expect(lines.first,
        'code,name,branch,cost,accumulated,net_book_value,still_to_charge');
    expect(lines.length, 4);
    // Seven months to 31 July: the van loses 2000 a month, the safe 100.
    expect(lines.last,
        'total,,,132000.00,14700.00,117300.00,117300.00');
  });

  test('each line carries what the asset still has to charge', () {
    final csv = registerCsv(registerReport(assets, DateTime(2026, 7, 31)));
    final lines = csv.trim().split('\n');
    // The van is worth 106,000 on 31 July with nothing left to salvage.
    expect(lines[1].endsWith(',106000.00'), isTrue);
    expect(lines[2].endsWith(',11300.00'), isTrue);
  });

  test('a name or branch with a comma is quoted', () {
    final csv = registerCsv(registerReport(assets, DateTime(2026, 7, 31)));
    expect(csv, contains('"Safe, branch"'));
  });

  test('a quote inside a name is doubled', () {
    final quoted = [
      FixedAsset(
        code: 'FA-003',
        name: 'Van "A"',
        cost: 10000,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 10,
      ),
    ];
    final csv = registerCsv(registerReport(quoted, DateTime(2026, 1, 31)));
    expect(csv, contains('"Van ""A"""'));
  });

  test('the total line agrees with the report totals', () {
    final report = registerReport(assets, DateTime(2026, 7, 31));
    final csv = registerCsv(report);
    expect(csv, contains(report.totalCost.toStringAsFixed(2)));
    expect(csv, contains(report.totalNetBookValue.toStringAsFixed(2)));
  });
}
