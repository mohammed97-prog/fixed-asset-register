import 'asset.dart';

/// One month of depreciation for one asset.
class DepreciationRow {
  const DepreciationRow({
    required this.month,
    required this.period,
    required this.charge,
    required this.accumulated,
    required this.netBookValue,
  });

  /// Month of the life, 1 for the month the asset was acquired.
  final int month;

  /// First day of the month the charge belongs to.
  final DateTime period;

  final double charge;
  final double accumulated;
  final double netBookValue;
}

/// Monthly depreciation for [asset], one row per month from the month of
/// acquisition until the life ends or the asset reaches its salvage value.
///
/// The first month is charged for the days the asset was held, so an asset
/// bought on the 16th carries roughly half a month. Straight line spreads the
/// depreciable amount evenly and clears the last of it in the final month, so
/// the net book value lands on the salvage value. Reducing balance charges a
/// monthly share of the net book value and stops at the salvage value.
List<DepreciationRow> depreciationSchedule(FixedAsset asset) {
  final rows = <DepreciationRow>[];
  final start = DateTime(asset.acquired.year, asset.acquired.month, 1);
  final monthly = asset.depreciableAmount / asset.usefulLifeMonths;
  var netBookValue = asset.cost;
  var accumulated = 0.0;

  for (var month = 1; month <= asset.usefulLifeMonths; month++) {
    final period = DateTime(start.year, start.month + month - 1, 1);
    final room = netBookValue - asset.salvageValue;
    if (room <= 0) break;

    double charge;
    switch (asset.method) {
      case DepreciationMethod.straightLine:
        charge = month == 1
            ? monthly * _daysHeld(asset.acquired, period) / _daysInMonth(period)
            : monthly;
        if (month == asset.usefulLifeMonths) charge = room;
        break;
      case DepreciationMethod.reducingBalance:
        charge = netBookValue * asset.annualRatePercent / 100 / 12;
        if (month == 1) {
          charge =
              charge * _daysHeld(asset.acquired, period) / _daysInMonth(period);
        }
        break;
    }

    if (charge > room) charge = room;
    charge = _round2(charge);
    netBookValue = _round2(netBookValue - charge);
    accumulated = _round2(accumulated + charge);
    rows.add(DepreciationRow(
      month: month,
      period: period,
      charge: charge,
      accumulated: accumulated,
      netBookValue: netBookValue,
    ));
  }
  return rows;
}

/// Net book value of [asset] at the end of [asOf], before any depreciation
/// for a later month.
double netBookValueAt(FixedAsset asset, DateTime asOf) {
  var value = asset.cost;
  for (final row in depreciationSchedule(asset)) {
    if (row.period.isAfter(DateTime(asOf.year, asOf.month, 1))) break;
    value = row.netBookValue;
  }
  return value;
}

/// Result of selling an asset: the book value on the sale date, the money
/// received and the gain (positive) or loss (negative) on the sale.
class Disposal {
  const Disposal({
    required this.bookValue,
    required this.proceeds,
    required this.gain,
  });

  final double bookValue;
  final double proceeds;
  final double gain;
}

Disposal disposalOf(FixedAsset asset, double proceeds, DateTime soldOn) {
  final bookValue = netBookValueAt(asset, soldOn);
  return Disposal(
    bookValue: bookValue,
    proceeds: proceeds,
    gain: _round2(proceeds - bookValue),
  );
}

int _daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

int _daysHeld(DateTime acquired, DateTime period) {
  final days = _daysInMonth(period) - acquired.day + 1;
  return days < 1 ? 1 : days;
}

double _round2(double value) => (value * 100).roundToDouble() / 100;

/// An asset that has left the register, with what it sold for and the gain or
/// loss against its book value on the sale date.
class DisposalRecord {
  const DisposalRecord({
    required this.code,
    required this.name,
    required this.bookValue,
    required this.proceeds,
    required this.gain,
    required this.soldOn,
  });

  final String code;
  final String name;

  /// Net book value on the sale date.
  final double bookValue;
  final double proceeds;

  /// Proceeds minus book value: positive is a gain, negative a loss.
  final double gain;
  final DateTime soldOn;

  bool get isLoss => gain < 0;
}

/// Works out the disposal of [asset] sold for [proceeds] on [soldOn], the way
/// the register records it before the asset is taken out.
DisposalRecord disposalRecord(
        FixedAsset asset, double proceeds, DateTime soldOn) {
  if (proceeds < 0) throw ArgumentError('Proceeds cannot be negative');
  final disposal = disposalOf(asset, proceeds, soldOn);
  return DisposalRecord(
    code: asset.code,
    name: asset.name,
    bookValue: disposal.bookValue,
    proceeds: proceeds,
    gain: disposal.gain,
    soldOn: DateTime(soldOn.year, soldOn.month, soldOn.day),
  );
}
