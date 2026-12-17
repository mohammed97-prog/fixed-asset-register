import 'package:fixed_asset_register/src/asset.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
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

  test('the CSV has a header, a line per disposal and a total line', () {
    final csv = disposalsCsv([
      disposalRecord(van, 100000, DateTime(2026, 7, 31)),
      disposalRecord(safe, 9000, DateTime(2026, 7, 31)),
    ]);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'code,name,sold_on,book_value,proceeds,gain_or_loss');
    expect(lines.length, 4);
    expect(lines[1], startsWith('FA-001,'));
    expect(lines[1], contains('2026-07-31'));
  });

  test('the total line sums the book value, the proceeds and the gain', () {
    final records = [
      disposalRecord(van, 100000, DateTime(2026, 7, 31)),
      disposalRecord(safe, 9000, DateTime(2026, 7, 31)),
    ];
    final total = disposalsCsv(records).trim().split('\n').last;
    final fields = total.split(',');
    final book = records.fold(0.0, (sum, r) => sum + r.bookValue);
    final proceeds = records.fold(0.0, (sum, r) => sum + r.proceeds);
    final gain = records.fold(0.0, (sum, r) => sum + r.gain);
    expect(fields[0], 'total');
    expect(fields[3], book.toStringAsFixed(2));
    expect(fields[4], proceeds.toStringAsFixed(2));
    expect(fields[5], gain.toStringAsFixed(2));
  });

  test('a loss carries its sign', () {
    final record = disposalRecord(safe, 100, DateTime(2026, 7, 31));
    expect(record.gain, lessThan(0));
    expect(disposalsCsv([record]), contains(',-'));
  });

  test('a name with a comma is quoted', () {
    final csv = disposalsCsv([disposalRecord(safe, 9000, DateTime(2026, 7, 31))]);
    expect(csv, contains('"Safe, branch"'));
  });

  test('no disposals is just the header and a zero total', () {
    final lines = disposalsCsv([]).trim().split('\n');
    expect(lines.length, 2);
    expect(lines.last, 'total,,,0.00,0.00,0.00');
  });
}
