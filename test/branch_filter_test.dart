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
      name: 'Office furniture',
      cost: 24000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 24,
      branch: 'Alexandria',
    ),
    FixedAsset(
      code: 'FA-003',
      name: 'Branch safe',
      cost: 12000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 120,
      branch: 'Alexandria',
    ),
  ];

  test('a branch report holds only that branch', () {
    final report = registerReport(assets, DateTime(2026, 7, 31),
        branch: 'Alexandria');
    expect(report.lines.map((l) => l.code), ['FA-002', 'FA-003']);
    expect(report.totalCost, 36000);
  });

  test('the branch report agrees with that branch line of the full register',
      () {
    final full = registerReport(assets, DateTime(2026, 7, 31));
    final alexandria = registerReport(assets, DateTime(2026, 7, 31),
        branch: 'Alexandria');
    final line = branchTotals(full).firstWhere((t) => t.branch == 'Alexandria');
    expect(alexandria.lines.length, line.assets);
    expect(alexandria.totalCost, line.cost);
    expect(alexandria.totalNetBookValue, closeTo(line.netBookValue, 0.01));
  });

  test('no branch means the whole register', () {
    final full = registerReport(assets, DateTime(2026, 7, 31));
    expect(full.lines.length, 3);
    expect(full.totalCost, 156000);
  });

  test('a branch with no assets gives an empty report', () {
    final report =
        registerReport(assets, DateTime(2026, 7, 31), branch: 'Cairo');
    expect(report.lines, isEmpty);
    expect(report.totalCost, 0);
  });
}
