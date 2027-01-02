import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  final assets = [
    FixedAsset(
      code: 'FA-002',
      name: 'Office furniture',
      cost: 24000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 24,
    ),
    FixedAsset(
      code: 'FA-001',
      name: 'Delivery van',
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
    ),
  ];

  test('the register report totals cost, depreciation and book value', () {
    final report = registerReport(assets, DateTime(2026, 7, 31));
    expect(report.lines.map((l) => l.code), ['FA-001', 'FA-002']);
    expect(report.totalCost, 144000);
    expect(report.lines.first.accumulated, 14000);
    expect(report.totalAccumulated, 21000);
    expect(report.totalNetBookValue, 123000);
  });

  test('the text report prints a line per asset and a total', () {
    final text = formatRegisterReport(registerReport(assets, DateTime(2026, 7, 31)));
    final lines = text.trim().split('\n');
    expect(lines.first, 'Fixed asset register at 2026-07-31');
    expect(lines.length, 7);
    // The salvage line sits above the total, the floor the book value stops at.
    expect(lines[lines.length - 2].trim().startsWith('Salvage'), isTrue);
    expect(lines.last.trim().startsWith('Total'), isTrue);
    expect(lines.last.contains('123000.00'), isTrue);
  });

  test('the schedule CSV has a header and one line per month', () {
    final van = assets.firstWhere((a) => a.code == 'FA-001');
    final csv = scheduleCsv(van);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'month,period,charge,accumulated,net_book_value');
    expect(lines.length, 61);
    expect(lines[1], '1,2026-01-01,2000.00,2000.00,118000.00');
  });
}
