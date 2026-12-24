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

  /// The branch the register is being read for, or null for every branch.
  String? branchFilter;

  RegisterReport get report =>
      registerReport(_assets, asOf, branch: branchFilter);

  /// The assets the register is being read for: every asset, or the ones the
  /// branch filter selects. The monthly journal follows the same list, so the
  /// charge on the screen is the charge for what the register shows.
  List<FixedAsset> get assetsInReport => branchFilter == null
      ? List.unmodifiable(_assets)
      : List.unmodifiable(
          _assets.where((asset) => asset.branch == branchFilter));

  /// What is typed into the search box on the assets list.
  String assetQuery = '';

  /// The assets the list shows: the ones matching the search, or all of them.
  List<FixedAsset> get assetsMatchingQuery =>
      assetsMatching(_assets, assetQuery);

  void setAssetQuery(String query) {
    assetQuery = query;
    notifyListeners();
  }

  /// The branches that hold at least one asset, in name order, for the filter.
  List<String> get branches =>
      _assets.map((asset) => asset.branch).toSet().toList()..sort();

  void setBranchFilter(String? branch) {
    branchFilter = branch;
    notifyListeners();
  }

  /// Book value on the date the register is shown at, so a sale today
  /// matches the figure on the row.
  double netBookValueOf(FixedAsset asset) => bookValueOnDate(asset, asOf);

  /// Adds an asset to the register. The code identifies the asset on every
  /// report and on the journal, so a second asset with the same code is
  /// refused rather than left to make the register ambiguous.
  void addAsset(FixedAsset asset) {
    if (_codeTaken(asset.code, null)) {
      throw ArgumentError('Asset ${asset.code} is already in the register');
    }
    _assets.add(asset);
    notifyListeners();
  }

  bool _codeTaken(String code, int? exceptIndex) {
    final wanted = code.trim().toLowerCase();
    for (var i = 0; i < _assets.length; i++) {
      if (i == exceptIndex) continue;
      if (_assets[i].code.trim().toLowerCase() == wanted) return true;
    }
    return false;
  }

  /// Replaces the asset at [index], which is how an edit is saved. The code
  /// may stay as it is, but it may not become another asset's code.
  void replaceAsset(int index, FixedAsset asset) {
    if (_codeTaken(asset.code, index)) {
      throw ArgumentError('Asset ${asset.code} is already in the register');
    }
    _assets[index] = asset;
    notifyListeners();
  }

  void removeAsset(int index) {
    _assets.removeAt(index);
    notifyListeners();
  }

  final List<TransferRecord> _transfers = [];

  /// Assets moved between branches, newest last.
  List<TransferRecord> get transfers => List.unmodifiable(_transfers);

  /// Moves the asset at [index] to [branch] on [on]. The cost, the life and
  /// the depreciation carry on unchanged, because nothing was bought or sold;
  /// only the branch that holds it changes, and the movement is recorded.
  TransferRecord transferAsset(int index, String branch, DateTime on) {
    final asset = _assets[index];
    final to = branch.trim();
    if (to.isEmpty) throw ArgumentError('A branch is needed');
    if (to == asset.branch) {
      throw ArgumentError('${asset.code} is already at $to');
    }
    final record = TransferRecord(
      code: asset.code,
      name: asset.name,
      from: asset.branch,
      to: to,
      movedOn: DateTime(on.year, on.month, on.day),
    );
    _transfers.add(record);
    _assets[index] = asset.withBranch(to);
    notifyListeners();
    return record;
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

/// An asset moved from one branch to another, with the day it moved.
class TransferRecord {
  const TransferRecord({
    required this.code,
    required this.name,
    required this.from,
    required this.to,
    required this.movedOn,
  });

  final String code;
  final String name;
  final String from;
  final String to;
  final DateTime movedOn;

  String get label => '$from to $to';
}

/// The branch transfers as CSV: the asset code, the name, where it moved from
/// and to, and the day it moved.
///
/// The list on the screen is read one move at a time. The same trail in a file
/// is what an audit asks for: which branch held an asset, and when it left.
String transfersCsv(List<TransferRecord> records) {
  final buffer = StringBuffer('code,name,from_branch,to_branch,moved_on\n');
  for (final record in records) {
    buffer.writeln('"${record.code.replaceAll('"', '""')}",'
        '"${record.name.replaceAll('"', '""')}",'
        '"${record.from.replaceAll('"', '""')}",'
        '"${record.to.replaceAll('"', '""')}",'
        '${_csvDay(record.movedOn)}');
  }
  return buffer.toString();
}

String _csvDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
