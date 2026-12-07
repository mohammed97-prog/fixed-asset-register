import 'package:flutter/foundation.dart';

import 'src/asset.dart';
import 'src/depreciation.dart';
import 'src/report.dart';

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Holds the assets in the register and the date the reports are taken at.
class AppState extends ChangeNotifier {
  AppState() {
    final year = _today().year;
    _assets.addAll([
      FixedAsset(
        code: 'FA-001',
        name: 'Delivery van',
        cost: 120000,
        acquired: DateTime(year, 1, 1),
        usefulLifeMonths: 60,
        salvageValue: 12000,
      ),
      FixedAsset(
        code: 'FA-002',
        name: 'Office equipment',
        cost: 60000,
        acquired: DateTime(year, 2, 16),
        usefulLifeMonths: 48,
        method: DepreciationMethod.reducingBalance,
        annualRatePercent: 25,
        salvageValue: 3000,
      ),
      FixedAsset(
        code: 'FA-003',
        name: 'Branch fit out',
        cost: 240000,
        acquired: DateTime(year, 3, 1),
        usefulLifeMonths: 120,
      ),
    ]);
  }

  final List<FixedAsset> _assets = [];

  List<FixedAsset> get assets => List.unmodifiable(_assets);

  DateTime asOf = _today();

  RegisterReport get report => registerReport(_assets, asOf);

  double netBookValueOf(FixedAsset asset) => netBookValueAt(asset, asOf);

  void addAsset(FixedAsset asset) {
    _assets.add(asset);
    notifyListeners();
  }

  void replaceAsset(int index, FixedAsset asset) {
    _assets[index] = asset;
    notifyListeners();
  }

  void removeAsset(int index) {
    _assets.removeAt(index);
    notifyListeners();
  }

  void setAsOf(DateTime date) {
    asOf = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }
}
