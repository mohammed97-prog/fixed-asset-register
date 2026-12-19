import 'package:fixed_asset_register/app_state.dart';
import 'package:fixed_asset_register/src/asset.dart';
import 'package:flutter_test/flutter_test.dart';

FixedAsset asset(String code, {String name = 'Delivery van'}) => FixedAsset(
      code: code,
      name: name,
      cost: 120000,
      acquired: DateTime(2026, 1, 1),
      usefulLifeMonths: 60,
    );

void main() {
  test('a code already in the register is refused', () {
    final state = AppState();
    state.addAsset(asset('FA-900'));
    expect(() => state.addAsset(asset('FA-900')), throwsArgumentError);
    expect(state.assets.where((a) => a.code == 'FA-900').length, 1);
  });

  test('the code check ignores case and surrounding spaces', () {
    final state = AppState();
    state.addAsset(asset('FA-910'));
    expect(() => state.addAsset(asset(' fa-910 ')), throwsArgumentError);
  });

  test('an edit may keep its own code', () {
    final state = AppState();
    state.addAsset(asset('FA-920'));
    final index = state.assets.indexWhere((a) => a.code == 'FA-920');
    state.replaceAsset(index, asset('FA-920', name: 'Renamed'));
    expect(state.assets[index].name, 'Renamed');
  });

  test('an edit may not take another asset code', () {
    final state = AppState();
    state.addAsset(asset('FA-930'));
    state.addAsset(asset('FA-931'));
    final index = state.assets.indexWhere((a) => a.code == 'FA-931');
    expect(() => state.replaceAsset(index, asset('FA-930')), throwsArgumentError);
    expect(state.assets[index].code, 'FA-931');
  });

  test('a different code is accepted', () {
    final state = AppState();
    final before = state.assets.length;
    state.addAsset(asset('FA-940'));
    expect(state.assets.length, before + 1);
  });
}
