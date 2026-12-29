import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/report.dart';
import 'package:test/test.dart';

void main() {
  FixedAsset asset(String code, String branch, double cost) => FixedAsset(
        code: code,
        name: 'Asset $code',
        cost: cost,
        acquired: DateTime(2026, 1, 1),
        usefulLifeMonths: 12,
        branch: branch,
      );

  final report = registerReport([
    asset('A1', 'Head office', 12000),
    asset('A2', 'Head office', 6000),
    asset('A3', 'Port Sudan', 24000),
  ], DateTime(2026, 7, 1));

  test('one line per branch and a total line', () {
    final csv = branchCsv(branchTotals(report), report.asOf);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'branch,assets,cost,net_book_value,still_to_charge');
    expect(lines.length, 4);
    expect(lines[1].startsWith('"Head office",2,'), isTrue);
    expect(lines[3].startsWith('total,3,'), isTrue);
  });

  test('each branch line carries what it still has to charge', () {
    // Six months to the end of June: half of every cost is still to come.
    final june = registerReport([
      asset('A1', 'Head office', 12000),
      asset('A2', 'Head office', 6000),
      asset('A3', 'Port Sudan', 24000),
    ], DateTime(2026, 6, 30));
    final lines = branchCsv(branchTotals(june), june.asOf).trim().split('\n');
    expect(lines[1].endsWith(',9000.00'), isTrue);
    expect(lines[2].endsWith(',12000.00'), isTrue);
  });

  test('the total line adds the branches up', () {
    final csv = branchCsv(branchTotals(report), report.asOf);
    final total = csv.trim().split('\n').last.split(',');
    expect(total[1], '3');
    expect(total[2], '42000.00');
  });

  test('a branch name with a comma stays one field', () {
    final withComma = registerReport(
        [asset('A1', 'Port Sudan, north', 1200)], DateTime(2026, 7, 1));
    final csv = branchCsv(branchTotals(withComma), withComma.asOf);
    expect(csv.contains('"Port Sudan, north",1,'), isTrue);
  });

  test('an empty register is just the header and a zero total', () {
    final empty = registerReport([], DateTime(2026, 7, 1));
    final csv = branchCsv(branchTotals(empty), empty.asOf);
    expect(csv.trim().split('\n').last, 'total,0,0.00,0.00,0.00');
  });
}
