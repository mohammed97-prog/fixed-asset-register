import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  final van = FixedAsset(
    code: 'FA-001',
    name: 'Delivery van',
    cost: 120000,
    acquired: DateTime(2026, 1, 1),
    usefulLifeMonths: 60,
  );
  final safe = FixedAsset(
    code: 'FA-002',
    name: 'Safe, branch',
    cost: 12000,
    acquired: DateTime(2026, 1, 1),
    usefulLifeMonths: 120,
  );

  test('the CSV has a header, twelve months and a total for each', () {
    final csv = yearJournalCsv([van, safe], 2026);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'month,code,asset,charge');
    final totals = lines.where((l) => l.contains(',total,')).toList();
    expect(totals.length, 12);
    expect(totals.first, '2026-01,total,,2100.00');
  });

  test('every month carries both assets at full charge', () {
    final csv = yearJournalCsv([van, safe], 2026);
    expect(csv, contains('2026-06,FA-001,"Delivery van",2000.00'));
    expect(csv, contains('2026-06,FA-002,"Safe, branch",100.00'));
  });

  test('an asset bought mid-year starts in its own month', () {
    final bought = FixedAsset(
      code: 'FA-003',
      name: 'Laptop',
      cost: 1200,
      acquired: DateTime(2026, 7, 1),
      usefulLifeMonths: 12,
    );
    final csv = yearJournalCsv([bought], 2026);
    expect(csv, contains('2026-06,total,,0.00'));
    expect(csv, contains('2026-07,FA-003,"Laptop",100.00'));
  });

  test('an asset past its life carries nothing and is left out', () {
    final short = FixedAsset(
      code: 'FA-004',
      name: 'Printer',
      cost: 600,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 2,
    );
    final csv = yearJournalCsv([short], 2026);
    expect(csv, contains('2026-12,total,,0.00'));
    expect(csv.contains('2026-03,FA-004'), isFalse);
  });

  test('a name with a comma is quoted', () {
    expect(yearJournalCsv([safe], 2026), contains('"Safe, branch"'));
  });
}
