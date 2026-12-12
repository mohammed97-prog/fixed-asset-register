import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

FixedAsset van() => FixedAsset(
      code: 'FA-001',
      name: 'Delivery van',
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
    );

FixedAsset boughtLater() => FixedAsset(
      code: 'FA-002',
      name: 'Forklift',
      cost: 36000,
      acquired: DateTime(2026, 4, 1),
      usefulLifeMonths: 36,
    );

FixedAsset finished() => FixedAsset(
      code: 'FA-003',
      name: 'Old printer',
      cost: 1200,
      acquired: DateTime(2025, 1, 1),
      usefulLifeMonths: 12,
    );

void main() {
  test('the journal lists the month each asset carries a charge in', () {
    final journal =
        depreciationJournal([van(), boughtLater(), finished()], 2026, 3);
    expect(journal.lines.map((l) => l.code), ['FA-001']);
    expect(journal.lines.single.charge, 2000);
    expect(journal.total, 2000);
    expect(journal.label, 'Depreciation for 2026-03');
  });

  test('an asset bought later in the year is left out before its month', () {
    final journal = depreciationJournal([van(), boughtLater()], 2026, 3);
    expect(journal.lines.map((l) => l.code), ['FA-001']);
  });

  test('the month an asset is bought carries its part month charge', () {
    final journal = depreciationJournal([boughtLater()], 2026, 4);
    expect(journal.lines.single.charge, 1000);
  });

  test('an asset that has reached its salvage value carries nothing', () {
    final journal = depreciationJournal([finished()], 2026, 3);
    expect(journal.lines, isEmpty);
    expect(journal.total, 0);
  });

  test('the CSV ends with the total line', () {
    final csv = journalCsv(depreciationJournal([van(), boughtLater()], 2026, 4));
    final lines = csv.trim().split('\n');
    expect(lines.first, 'code,asset,charge');
    expect(lines[1], 'FA-001,Delivery van,2000.00');
    expect(lines[2], 'FA-002,Forklift,1000.00');
    expect(lines.last, ',total,3000.00');
  });
}
