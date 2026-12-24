import 'package:fixed_asset_register/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TransferRecord record(String code, String from, String to, DateTime on) =>
      TransferRecord(
          code: code, name: 'Asset $code', from: from, to: to, movedOn: on);

  test('one line per move with its day', () {
    final csv = transfersCsv([
      record('FA-001', 'Head office', 'Port Sudan', DateTime(2026, 12, 3)),
    ]);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'code,name,from_branch,to_branch,moved_on');
    expect(lines[1],
        '"FA-001","Asset FA-001","Head office","Port Sudan",2026-12-03');
  });

  test('the moves keep the order they were recorded in', () {
    final csv = transfersCsv([
      record('FA-002', 'Head office', 'Atbara', DateTime(2026, 11, 1)),
      record('FA-001', 'Atbara', 'Khartoum', DateTime(2026, 12, 3)),
    ]);
    final lines = csv.trim().split('\n');
    expect(lines[1].startsWith('"FA-002"'), isTrue);
    expect(lines[2].startsWith('"FA-001"'), isTrue);
  });

  test('a branch name with a comma stays one field', () {
    final csv = transfersCsv([
      record('FA-003', 'Port Sudan, north', 'Atbara', DateTime(2026, 12, 3)),
    ]);
    expect(csv.contains('"Port Sudan, north"'), isTrue);
  });

  test('no moves is just the header', () {
    expect(transfersCsv([]).trim(), 'code,name,from_branch,to_branch,moved_on');
  });
}
