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

  test('every branch total adds up to the register total', () {
    final report = registerReport(assets, DateTime(2026, 7, 31));
    final totals = branchTotals(report);
    expect(totals.map((t) => t.branch), ['Alexandria', 'Head office']);
    expect(totals.fold(0.0, (sum, t) => sum + t.cost), report.totalCost);
    expect(totals.fold(0, (sum, t) => sum + t.assets), report.lines.length);
    expect(totals.fold(0.0, (sum, t) => sum + t.netBookValue),
        closeTo(report.totalNetBookValue, 0.01));
  });

  test('a branch total counts its own assets and their book value', () {
    final report = registerReport(assets, DateTime(2026, 7, 31));
    final alexandria =
        branchTotals(report).firstWhere((t) => t.branch == 'Alexandria');
    expect(alexandria.assets, 2);
    expect(alexandria.cost, 36000);
    // Seven months of straight line to 31 July: furniture 24000 over 24
    // months loses 7000, the safe 12000 over 120 months loses 700, so 17000
    // and 11300 are left.
    expect(alexandria.netBookValue, closeTo(28300, 0.01));
  });

  test('a transferred asset moves to its new branch and the totals follow',
      () {
    final moved = [
      assets[0],
      assets[1].withBranch('Cairo'),
      assets[2],
    ];
    final before = branchTotals(registerReport(assets, DateTime(2026, 7, 31)));
    final after = branchTotals(registerReport(moved, DateTime(2026, 7, 31)));
    expect(before.map((t) => t.branch), ['Alexandria', 'Head office']);
    expect(after.map((t) => t.branch), ['Alexandria', 'Cairo', 'Head office']);
    expect(after.fold(0.0, (sum, t) => sum + t.netBookValue),
        closeTo(before.fold(0.0, (sum, t) => sum + t.netBookValue), 0.01));
  });

  test('the text report lists the branches when there is more than one', () {
    final text = formatRegisterReport(registerReport(assets, DateTime(2026, 7, 31)));
    expect(text, contains('By branch'));
    expect(text, contains('Alexandria'));
  });

  test('a single branch register keeps the plain table', () {
    final oneBranch = [
      FixedAsset(
        code: 'FA-001',
        name: 'Delivery van',
        cost: 120000,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 60,
      ),
    ];
    final text =
        formatRegisterReport(registerReport(oneBranch, DateTime(2026, 7, 31)));
    expect(text, isNot(contains('By branch')));
  });
}
