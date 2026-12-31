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
  ], DateTime(2026, 6, 30));

  test('the CSV has a header, a line per asset and the total', () {
    final lines = chargeLeftCsv(report).trim().split('\n');
    expect(lines.first, 'code,name,branch,still_to_charge');
    expect(lines[1], 'A1,"Delivery van","Head office",6000.00');
    expect(lines.last, 'total,,,6000.00');
  });

  test('a name with a comma stays one field', () {
    final named = registerReport([
      FixedAsset(
        code: 'A2',
        name: 'Safe, branch',
        cost: 1200,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 12,
      ),
    ], DateTime(2026, 6, 30));
    expect(chargeLeftCsv(named), contains('"Safe, branch"'));
  });
}
