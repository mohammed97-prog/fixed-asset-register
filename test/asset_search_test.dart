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
    ),
    FixedAsset(
      code: 'FA-002',
      name: 'Office furniture',
      cost: 24000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 24,
    ),
    FixedAsset(
      code: 'FA-003',
      name: 'Branch safe',
      cost: 12000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 120,
    ),
  ];

  test('an empty search returns every asset', () {
    expect(assetsMatching(assets, '').length, 3);
    expect(assetsMatching(assets, '   ').length, 3);
  });

  test('a name match ignores case', () {
    expect(assetsMatching(assets, 'VAN').map((a) => a.code), ['FA-001']);
  });

  test('a code match finds the asset', () {
    expect(assetsMatching(assets, 'fa-00').map((a) => a.code),
        ['FA-001', 'FA-002', 'FA-003']);
    expect(assetsMatching(assets, '002').map((a) => a.code), ['FA-002']);
  });

  test('a word in the middle of a name matches', () {
    expect(assetsMatching(assets, 'furn').map((a) => a.name),
        ['Office furniture']);
  });

  test('nothing matching gives an empty list', () {
    expect(assetsMatching(assets, 'vehicle'), isEmpty);
  });

  test('the search does not change the register totals', () {
    final full = registerReport(assets, DateTime(2026, 7, 31));
    final found = assetsMatching(assets, 'van');
    expect(found.length, 1);
    expect(full.totalCost, 156000);
  });
}
