import 'package:fixed_asset_register/app_state.dart';
import 'package:fixed_asset_register/src/depreciation.dart';
import 'package:test/test.dart';

void main() {
  test('a new asset starts at head office', () {
    final state = AppState();
    expect(state.assets.first.branch, 'Head office');
  });

  test('a transfer moves the asset and records where it went', () {
    final state = AppState();
    final before = state.assets.first;
    final bookValueBefore = state.netBookValueOf(before);

    final record = state.transferAsset(0, 'Alexandria', DateTime(2026, 12, 13));

    expect(state.assets.first.branch, 'Alexandria');
    expect(record.from, 'Head office');
    expect(record.to, 'Alexandria');
    expect(record.movedOn, DateTime(2026, 12, 13));
    expect(record.label, 'Head office to Alexandria');
    expect(state.transfers, hasLength(1));
    expect(state.assets.first.cost, before.cost);
    expect(state.assets.first.usefulLifeMonths, before.usefulLifeMonths);
    expect(state.netBookValueOf(state.assets.first), bookValueBefore);
  });

  test('the book value does not change because the branch did', () {
    final state = AppState();
    final asset = state.assets[1];
    final schedule = depreciationSchedule(asset).length;
    state.transferAsset(1, 'Giza', DateTime(2026, 12, 13));
    final moved = state.assets[1];
    expect(depreciationSchedule(moved).length, schedule);
    expect(netBookValueAt(moved, state.asOf), netBookValueAt(asset, state.asOf));
  });

  test('a transfer to the same branch is refused', () {
    final state = AppState();
    expect(() => state.transferAsset(0, 'Head office', DateTime(2026, 12, 13)),
        throwsArgumentError);
  });

  test('an empty branch is refused', () {
    final state = AppState();
    expect(() => state.transferAsset(0, '   ', DateTime(2026, 12, 13)),
        throwsArgumentError);
    expect(state.transfers, isEmpty);
  });
}
