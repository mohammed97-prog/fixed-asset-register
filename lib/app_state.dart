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
  final List<DisposalRecord> _disposals = [];

  List<FixedAsset> get assets => List.unmodifiable(_assets);

  DateTime asOf = _today();

  RegisterReport get report => registerReport(_assets, asOf);

  /// Book value on the date the register is shown at, so a sale today
  /// matches the figure on the row.
  double netBookValueOf(FixedAsset asset) => bookValueOnDate(asset, asOf);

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

  /// Assets sold, newest last, kept so the register shows what has left it.
  List<DisposalRecord> get disposals => List.unmodifiable(_disposals);

  /// Records the sale of the asset at [index] and takes it out of the
  /// register. The book value is the one on [soldOn], so the gain or loss is
  /// the figure for that day.
  DisposalRecord disposeAsset(int index, double proceeds, DateTime soldOn) {
    final record = disposalRecord(_assets[index], proceeds, soldOn);
    _disposals.add(record);
    _assets.removeAt(index);
    notifyListeners();
    return record;
  }

  void setAsOf(DateTime date) {
    asOf = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }
}
