import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  final report = registerReport([
    FixedAsset(
      code: 'A1',
      name: 'Delivery van',
      cost: 12000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 12,
      branch: 'Head office',
    ),
    FixedAsset(
      code: 'A2',
      name: 'Safe',
      cost: 6000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 12,
      branch: 'Port Sudan',
    ),
  ], DateTime(2026, 6, 30));

  test('the charge left report has a header, a line per asset and a total', () {
    final lines = formatChargeLeftReport(report).trim().split('\n');
    expect(lines.length, 3 + report.lines.length + 2);
    expect(lines.first, contains('Depreciation still to charge at'));
    expect(lines[3], startsWith('A1'));
    expect(lines[4], startsWith('A2'));
    expect(lines[lines.length - 2], startsWith('Total'));
  });

  test('the total line carries what the whole register still has to charge', () {
    final lines = formatChargeLeftReport(report).trim().split('\n');
    final total = lines[lines.length - 2];
    // Six months to the end of June: half of 18,000.
    expect(total, contains('9000.00'));
  });

  test('the footer says how many assets have nothing left to charge', () {
    final finished = registerReport([
      FixedAsset(
        code: 'A1',
        name: 'Old van',
        cost: 1200,
        acquired: DateTime(2025, 1, 1),
        usefulLifeMonths: 12,
      ),
    ], DateTime(2026, 6, 30));
    final lines = formatChargeLeftReport(finished).trim().split('\n');
    expect(lines.last, '1 of 1 assets have nothing left to charge');
  });
}
