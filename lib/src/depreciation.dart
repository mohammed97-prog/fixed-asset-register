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
/// acquisition until the life ends.
///
/// The useful life is a cap, so the schedule always ends with the net book
/// value equal to the salvage value: the last month of the life absorbs
/// whatever is still above the salvage value. That matters for reducing
/// balance, where a rate that is too low for the life would otherwise leave
/// part of the cost on the books for ever.
///
/// The first month is charged for the days the asset was held, so an asset
/// bought on the 16th carries roughly half a month. Straight line spreads the
/// depreciable amount evenly; reducing balance charges a monthly share of the
/// net book value.
List<DepreciationRow> depreciationSchedule(FixedAsset asset) {
  final rows = <DepreciationRow>[];
  final start = DateTime(asset.acquired.year, asset.acquired.month, 1);
  var netBookValue = asset.cost;
  var accumulated = 0.0;

  for (var month = 1; month <= asset.usefulLifeMonths; month++) {
    final period = DateTime(start.year, start.month + month - 1, 1);
    final room = netBookValue - asset.salvageValue;
    if (room <= 0) break;

    var charge = _fullMonthCharge(asset, netBookValue);
    if (month == 1) {
      charge = charge * _daysHeld(asset.acquired, period) / _daysInMonth(period);
    }
    if (month == asset.usefulLifeMonths) charge = room;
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

/// Charge for a whole month before any part month adjustment.
double _fullMonthCharge(FixedAsset asset, double netBookValue) {
  switch (asset.method) {
    case DepreciationMethod.straightLine:
      return asset.depreciableAmount / asset.usefulLifeMonths;
    case DepreciationMethod.reducingBalance:
      return netBookValue * asset.annualRatePercent / 100 / 12;
  }
}

/// Net book value of [asset] at the end of the month of [asOf], which is the
/// figure the register and the reports carry for that month.
double netBookValueAt(FixedAsset asset, DateTime asOf) {
  var value = asset.cost;
  for (final row in depreciationSchedule(asset)) {
    if (row.period.isAfter(DateTime(asOf.year, asOf.month, 1))) break;
    value = row.netBookValue;
  }
  return value;
}

/// Net book value of [asset] on the day [on], with the month of [on] charged
/// only for the days held. A sale on the 2nd of a month carries two days of
/// that month, the same way the month of acquisition carries the days from
/// the purchase date. On the last day of a month this equals
/// [netBookValueAt] for that month.
double bookValueOnDate(FixedAsset asset, DateTime on) {
  final rows = depreciationSchedule(asset);
  final start = DateTime(asset.acquired.year, asset.acquired.month, 1);
  if (on.isBefore(asset.acquired)) return asset.cost;
  if (rows.isEmpty) return asset.cost;
  final monthsIn = (on.year - start.year) * 12 + (on.month - start.month) + 1;
  if (monthsIn > rows.length) return rows.last.netBookValue;
  if (monthsIn < 1) return asset.cost;

  final previous = monthsIn == 1 ? asset.cost : rows[monthsIn - 2].netBookValue;
  final room = previous - asset.salvageValue;
  if (room <= 0) return previous;

  final period = rows[monthsIn - 1].period;
  final fromDay = monthsIn == 1 ? asset.acquired.day : 1;
  final days = on.day - fromDay + 1;
  var charge = _fullMonthCharge(asset, previous) * days / _daysInMonth(period);
  if (monthsIn == asset.usefulLifeMonths) charge = room;
  if (charge > room) charge = room;
  return _round2(previous - _round2(charge));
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
  final bookValue = bookValueOnDate(asset, soldOn);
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

  /// Net book value on the sale date, with the sale month charged for the
  /// days the asset was held.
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

/// Depreciation still to be written off after the month of [asOf] to the end of
/// the life, so it agrees with the net book value the register shows for that
/// month.
///
/// The net book value says what is left on the books; this says how much of the
/// charge the remaining months still carry, which is the figure a budget for
/// next year is built from.
double chargeLeft(FixedAsset asset, DateTime asOf) {
  final month = DateTime(asOf.year, asOf.month, 1);
  var left = 0.0;
  for (final row in depreciationSchedule(asset)) {
    if (!row.period.isAfter(month)) continue;
    left += row.charge;
  }
  return _round2(left);
}

/// Depreciation the asset still carries from the day [asOf] to the end of its
/// life: the book value on that day less the salvage value, which is what the
/// remaining months will write off. The register's own figures reconcile with
/// it, since the book value and the salvage value are both on the same screen.
double chargeLeftToDate(FixedAsset asset, DateTime asOf) {
  final left = bookValueOnDate(asset, asOf) - asset.salvageValue;
  return _round2(left > 0 ? left : 0);
}

/// How many months of charge the asset still carries after the month of [asOf],
/// zero once the life has run out.
int monthsOfChargeLeft(FixedAsset asset, DateTime asOf) {
  final month = DateTime(asOf.year, asOf.month, 1);
  var months = 0;
  for (final row in depreciationSchedule(asset)) {
    if (!row.period.isAfter(month)) continue;
    months++;
  }
  return months;
}
