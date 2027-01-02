import 'asset.dart';
import 'depreciation.dart';

/// One line of the register report at a date.
class RegisterLine {
  const RegisterLine({
    required this.code,
    required this.name,
    required this.branch,
    required this.cost,
    required this.accumulated,
    required this.netBookValue,
    required this.stillToCharge,
    required this.salvage,
  });

  final String code;
  final String name;

  /// The branch holding the asset at the report date. Moving an asset between
  /// branches changes this and nothing else: cost, depreciation and book value
  /// stay where they were.
  final String branch;
  final double cost;
  final double accumulated;
  final double netBookValue;

  /// Depreciation this asset still carries from the report date to the end of
  /// its life: the book value on the date less the salvage value.
  final double stillToCharge;

  /// The value the asset is not depreciated below.
  final double salvage;
}

/// What one branch holds at the report date: how many assets, what they cost
/// and what they are worth now.
class BranchTotal {
  const BranchTotal({
    required this.branch,
    required this.assets,
    required this.cost,
    required this.netBookValue,
    required this.stillToCharge,
  });

  final String branch;
  final int assets;
  final double cost;
  final double netBookValue;

  /// The remaining depreciation of the assets this branch holds.
  final double stillToCharge;
}

/// The register as the finance team reads it: cost, depreciation to date and
/// net book value per asset, with totals.
class RegisterReport {
  const RegisterReport({required this.asOf, required this.lines});

  final DateTime asOf;
  final List<RegisterLine> lines;

  double get totalCost => lines.fold(0.0, (sum, l) => sum + l.cost);
  double get totalAccumulated =>
      lines.fold(0.0, (sum, l) => sum + l.accumulated);
  double get totalNetBookValue =>
      lines.fold(0.0, (sum, l) => sum + l.netBookValue);

  /// The salvage values of the register added up, the floor the book value
  /// stops at and the figure "still to charge" is measured against.
  double get totalSalvage => _round2(lines.fold(0.0, (sum, l) => sum + l.salvage));

  /// The remaining depreciation of every asset in the report added up.
  double get totalStillToCharge =>
      _round2(lines.fold(0.0, (sum, l) => sum + l.stillToCharge));
}

/// Depreciation the register still has to charge after [asOf]: the remaining
/// months of every asset added up, which is the charge the register commits
/// the branch to over the rest of each asset's life.
double chargeLeftInRegister(List<FixedAsset> assets, DateTime asOf) =>
    assets.fold(0.0, (sum, asset) => sum + chargeLeftToDate(asset, asOf));

/// The assets whose code or name contains [query], ignoring case. An empty
/// query returns every asset, so the search narrows the list without changing
/// what the register holds or what it totals.
List<FixedAsset> assetsMatching(List<FixedAsset> assets, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return List.of(assets);
  return [
    for (final asset in assets)
      if (asset.code.toLowerCase().contains(needle) ||
          asset.name.toLowerCase().contains(needle))
        asset,
  ];
}

/// The register at a date. Pass [branch] to take the report for one branch
/// only, which is what a branch manager reads: the same figures as the full
/// register, narrowed to the assets that branch holds.
RegisterReport registerReport(List<FixedAsset> assets, DateTime asOf,
    {String? branch}) {
  final lines = <RegisterLine>[];
  for (final asset in assets) {
    if (branch != null && asset.branch != branch) continue;
    final netBookValue = bookValueOnDate(asset, asOf);
    lines.add(RegisterLine(
      code: asset.code,
      name: asset.name,
      branch: asset.branch,
      cost: asset.cost,
      accumulated: _round2(asset.cost - netBookValue),
      netBookValue: netBookValue,
      stillToCharge: chargeLeftToDate(asset, asOf),
      salvage: asset.salvageValue,
    ));
  }
  lines.sort((a, b) => a.code.compareTo(b.code));
  return RegisterReport(asOf: asOf, lines: lines);
}

/// The register grouped by the branch that holds each asset, so a branch's
/// cost and book value can be read without adding the register up by hand.
/// Branches come out in name order, and every asset belongs to one branch.
List<BranchTotal> branchTotals(RegisterReport report) {
  final assets = <String, int>{};
  final cost = <String, double>{};
  final bookValue = <String, double>{};
  final stillToCharge = <String, double>{};
  for (final line in report.lines) {
    assets[line.branch] = (assets[line.branch] ?? 0) + 1;
    cost[line.branch] = (cost[line.branch] ?? 0) + line.cost;
    bookValue[line.branch] = (bookValue[line.branch] ?? 0) + line.netBookValue;
    stillToCharge[line.branch] =
        (stillToCharge[line.branch] ?? 0) + line.stillToCharge;
  }
  final branches = assets.keys.toList()..sort();
  return [
    for (final branch in branches)
      BranchTotal(
        branch: branch,
        assets: assets[branch]!,
        cost: _round2(cost[branch]!),
        netBookValue: _round2(bookValue[branch]!),
        stillToCharge: _round2(stillToCharge[branch]!),
      ),
  ];
}

/// What each asset still has to charge as CSV, with the branch and the total,
/// so the budget file can be built without retyping the register.
String chargeLeftCsv(RegisterReport report) {
  final buffer = StringBuffer('code,name,branch,still_to_charge\n');
  for (final line in report.lines) {
    buffer.writeln('${line.code},'
        '"${line.name.replaceAll('"', '""')}",'
        '"${line.branch.replaceAll('"', '""')}",'
        '${line.stillToCharge.toStringAsFixed(2)}');
  }
  buffer.writeln('total,,,'
      '${report.totalStillToCharge.toStringAsFixed(2)}');
  return buffer.toString();
}

/// The remaining depreciation as a fixed width text table, one line per asset
/// with what it still has to charge, then the total: the sheet the finance team
/// keeps beside the register when it budgets the next year's charge.
String formatChargeLeftReport(RegisterReport report) {
  final buffer = StringBuffer()
    ..writeln('Depreciation still to charge at ${_date(report.asOf)}')
    ..writeln('Code    Asset                 Branch            Still to charge')
    ..writeln('------  ------------------  ----------------  ----------------');
  for (final line in report.lines) {
    buffer.writeln('${line.code.padRight(6)}  '
        '${_clip(line.name, 18).padRight(18)}  '
        '${_clip(line.branch, 16).padRight(16)}  '
        '${_money(line.stillToCharge)}');
  }
  buffer.writeln('Total'.padRight(6) + '  ' + ' '.padRight(18) + '  ' +
      ' '.padRight(16) + '  ' + _money(report.totalStillToCharge));
  final done = report.lines.where((l) => l.stillToCharge == 0).length;
  buffer.writeln('$done of ${report.lines.length} assets have nothing left '
      'to charge');
  return buffer.toString();
}

/// The register report as a fixed width text table.
String formatRegisterReport(RegisterReport report) {
  final buffer = StringBuffer()
    ..writeln('Fixed asset register at ${_date(report.asOf)}')
    ..writeln('Code    Asset                    Cost   Depreciation        NBV')
    ..writeln('------  ------------------  ----------  -------------  ---------');
  for (final line in report.lines) {
    buffer.writeln('${line.code.padRight(6)}  '
        '${_clip(line.name, 18).padRight(18)}  '
        '${_money(line.cost)}  '
        '${_money(line.accumulated)}  '
        '${_money(line.netBookValue)}');
  }
  buffer.writeln('Salvage'.padRight(6) + '  ' + ' '.padRight(18) + '  ' +
      ' '.padRight(10) + '  ' + ' '.padRight(13) + '  ' +
      '${_money(report.totalSalvage)}');
  buffer.writeln('Total'.padRight(6) + '  ' + ' '.padRight(18) + '  '
      '${_money(report.totalCost)}  '
      '${_money(report.totalAccumulated)}  '
      '${_money(report.totalNetBookValue)}');
  final branches = branchTotals(report);
  if (branches.length > 1) {
    buffer
      ..writeln()
      ..writeln('By branch')
      ..writeln('Branch                   Assets        Cost          NBV')
      ..writeln('-----------------------  ------  ----------  -----------');
    for (final total in branches) {
      buffer.writeln('${_clip(total.branch, 23).padRight(23)}  '
          '${total.assets.toString().padLeft(6)}  '
          '${_money(total.cost)}  '
          '${_money(total.netBookValue)}');
    }
  }
  return buffer.toString();
}

/// The depreciation of the whole register for every month of [year], as CSV:
/// one line per asset per month it carries a charge, so the year's posting can
/// be read or imported without opening twelve monthly journals. Assets that
/// carry nothing in a month are left out, the same rule the monthly journal
/// uses.
String yearJournalCsv(List<FixedAsset> assets, int year) {
  final buffer = StringBuffer('month,code,asset,charge\n');
  for (var month = 1; month <= 12; month++) {
    final journal = depreciationJournal(assets, year, month);
    final label = '$year-${month.toString().padLeft(2, '0')}';
    for (final line in journal.lines) {
      buffer.writeln('$label,${line.code},'
          '"${line.name.replaceAll('"', '""')}",'
          '${line.charge.toStringAsFixed(2)}');
    }
    buffer.writeln('$label,total,,${journal.total.toStringAsFixed(2)}');
  }
  return buffer.toString();
}

/// The disposals as CSV, one line per asset sold, with the book value on the
/// sale date, what it sold for and the gain or loss, then a total gain line so
/// the year's figure is on the file. A negative gain is a loss.
String disposalsCsv(List<DisposalRecord> records) {
  final buffer = StringBuffer(
      'code,name,sold_on,book_value,proceeds,gain_or_loss\n');
  var total = 0.0;
  for (final record in records) {
    buffer.writeln('${record.code},'
        '"${record.name.replaceAll('"', '""')}",'
        '${_date(record.soldOn)},'
        '${record.bookValue.toStringAsFixed(2)},'
        '${record.proceeds.toStringAsFixed(2)},'
        '${record.gain.toStringAsFixed(2)}');
    total += record.gain;
  }
  buffer.writeln('total,,,'
      '${records.fold(0.0, (sum, r) => sum + r.bookValue).toStringAsFixed(2)},'
      '${records.fold(0.0, (sum, r) => sum + r.proceeds).toStringAsFixed(2)},'
      '${total.toStringAsFixed(2)}');
  return buffer.toString();
}

/// The register as CSV, one line per asset with the branch that holds it, then
/// a total line, so the file a spreadsheet gets carries the same figures the
/// report shows. Names and branches are quoted because either can hold a comma.
String registerCsv(RegisterReport report) {
  final buffer = StringBuffer(
      'code,name,branch,cost,accumulated,net_book_value,still_to_charge\n');
  for (final line in report.lines) {
    buffer.writeln('${line.code},'
        '"${line.name.replaceAll('"', '""')}",'
        '"${line.branch.replaceAll('"', '""')}",'
        '${line.cost.toStringAsFixed(2)},'
        '${line.accumulated.toStringAsFixed(2)},'
        '${line.netBookValue.toStringAsFixed(2)},'
        '${line.stillToCharge.toStringAsFixed(2)}');
  }
  buffer.writeln('total,,,'
      '${report.totalCost.toStringAsFixed(2)},'
      '${report.totalAccumulated.toStringAsFixed(2)},'
      '${report.totalNetBookValue.toStringAsFixed(2)},'
      '${report.totalStillToCharge.toStringAsFixed(2)}');
  return buffer.toString();
}

/// Depreciation schedule of one asset as CSV, one line per month.
String scheduleCsv(FixedAsset asset) {
  final buffer = StringBuffer('month,period,charge,accumulated,net_book_value\n');
  for (final row in depreciationSchedule(asset)) {
    buffer.writeln('${row.month},${_date(row.period)},'
        '${row.charge.toStringAsFixed(2)},'
        '${row.accumulated.toStringAsFixed(2)},'
        '${row.netBookValue.toStringAsFixed(2)}');
  }
  return buffer.toString();
}

String _date(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String _money(double value) => value.toStringAsFixed(2).padLeft(11);

String _clip(String text, int length) =>
    text.length <= length ? text : text.substring(0, length);

double _round2(double value) => (value * 100).roundToDouble() / 100;

/// One asset's depreciation for a single month, ready to be posted to the
/// general ledger.
class JournalLine {
  const JournalLine({
    required this.code,
    required this.name,
    required this.charge,
  });

  final String code;
  final String name;
  final double charge;
}

/// The depreciation journal for one month: the charge every asset carries in
/// that month, with the total that goes to the depreciation expense account.
///
/// Assets that were not yet held, that had left the register, or that had
/// already reached their salvage value by that month carry nothing and are
/// left out, so the journal only lists the entries that have an amount.
class DepreciationJournal {
  const DepreciationJournal({
    required this.year,
    required this.month,
    required this.lines,
  });

  final int year;
  final int month;
  final List<JournalLine> lines;

  double get total => lines.fold(0.0, (sum, line) => sum + line.charge);

  String get label =>
      'Depreciation for $year-${month.toString().padLeft(2, '0')}';
}

DepreciationJournal depreciationJournal(
    List<FixedAsset> assets, int year, int month) {
  final lines = <JournalLine>[];
  for (final asset in assets) {
    for (final row in depreciationSchedule(asset)) {
      if (row.period.year == year && row.period.month == month) {
        if (row.charge > 0) {
          lines.add(JournalLine(
              code: asset.code, name: asset.name, charge: row.charge));
        }
        break;
      }
    }
  }
  lines.sort((a, b) => a.code.compareTo(b.code));
  return DepreciationJournal(year: year, month: month, lines: lines);
}

/// The journal as CSV: code,asset,charge, then a total line.
String journalCsv(DepreciationJournal journal) {
  final buffer = StringBuffer('code,asset,charge\n');
  for (final line in journal.lines) {
    buffer.writeln('${line.code},${line.name},${line.charge.toStringAsFixed(2)}');
  }
  buffer.writeln(',total,${journal.total.toStringAsFixed(2)}');
  return buffer.toString();
}

/// One asset whose depreciation runs out inside a window.
class LifeEnd {
  const LifeEnd({
    required this.code,
    required this.name,
    required this.branch,
    required this.lastMonth,
    required this.remainingCharge,
  });

  final String code;
  final String name;
  final String branch;

  /// The last month of the life: the month the net book value reaches the
  /// salvage value and the depreciation stops.
  final DateTime lastMonth;

  /// Depreciation still to be written off from the month of the report date to
  /// the end of the life.
  final double remainingCharge;
}

/// The assets whose depreciation ends inside a window, soonest first.
///
/// This is the depreciation budget question a finance team asks before a year
/// closes: what runs out of life this year, and how much charge is still to go
/// before it does. An asset that has already run out of life is left out
/// because its charge is behind us, and one whose life ends past the window is
/// left out because it does not change what the window carries.
class LifeEnds {
  const LifeEnds({required this.asOf, required this.by, required this.items});

  /// First month of the window, the month of the report date.
  final DateTime asOf;

  /// Last month of the window.
  final DateTime by;

  final List<LifeEnd> items;

  int get count => items.length;

  double get remainingCharge =>
      items.fold(0.0, (sum, item) => sum + item.remainingCharge);
}

/// The assets whose depreciation ends between the month of [asOf] and [months]
/// months after it, soonest first, with the charge still to be written off.
///
/// The window starts at the month of [asOf], so an asset that finished last
/// month is not in it and neither is one that finishes the month after the
/// window. [months] counts months, so 12 from June 2026 ends in June 2027.
LifeEnds lifeEndsWithin(List<FixedAsset> assets, DateTime asOf, int months) {
  if (months < 0) throw ArgumentError('Window cannot be negative');
  final from = DateTime(asOf.year, asOf.month, 1);
  final by = DateTime(asOf.year, asOf.month + months, 1);
  final items = <LifeEnd>[];
  for (final asset in assets) {
    final rows = depreciationSchedule(asset);
    if (rows.isEmpty) continue;
    final last = rows.last.period;
    if (last.isBefore(from) || last.isAfter(by)) continue;
    var remaining = 0.0;
    for (final row in rows) {
      if (row.period.isBefore(from)) continue;
      remaining += row.charge;
    }
    items.add(LifeEnd(
      code: asset.code,
      name: asset.name,
      branch: asset.branch,
      lastMonth: last,
      remainingCharge: (remaining * 100).roundToDouble() / 100,
    ));
  }
  items.sort((a, b) {
    final byDate = a.lastMonth.compareTo(b.lastMonth);
    return byDate != 0 ? byDate : a.code.compareTo(b.code);
  });
  return LifeEnds(asOf: from, by: by, items: items);
}

/// An asset that is still on the register with no depreciation left to charge.
class WrittenOffAsset {
  const WrittenOffAsset({
    required this.code,
    required this.name,
    required this.branch,
    required this.lastMonth,
    required this.cost,
    required this.netBookValue,
  });

  final String code;
  final String name;
  final String branch;

  /// The last month the asset carried a charge.
  final DateTime lastMonth;
  final double cost;

  /// What it is worth now, which for a written off asset is its salvage value.
  final double netBookValue;
}

/// The assets that carry no charge from the month of the report date on.
///
/// A register holds assets that are fully depreciated until someone decides to
/// sell or scrap them. They carry nothing in the monthly journal and nothing
/// in the year's charge, so the only thing keeping them in the register is the
/// decision that has not been taken. This is the list that decision is made
/// from: what is still held, what it cost and what it is worth now.
class WrittenOff {
  const WrittenOff({required this.asOf, required this.items});

  final DateTime asOf;
  final List<WrittenOffAsset> items;

  int get count => items.length;

  double get cost => items.fold(0.0, (sum, item) => sum + item.cost);

  double get netBookValue =>
      items.fold(0.0, (sum, item) => sum + item.netBookValue);
}

/// The assets whose depreciation has ended before the month of [asOf], so they
/// carry no charge in it, soonest finished first.
WrittenOff writtenOffAt(List<FixedAsset> assets, DateTime asOf) {
  final month = DateTime(asOf.year, asOf.month, 1);
  final items = <WrittenOffAsset>[];
  for (final asset in assets) {
    final rows = depreciationSchedule(asset);
    if (rows.isEmpty) continue;
    final last = rows.last.period;
    if (!last.isBefore(month)) continue;
    items.add(WrittenOffAsset(
      code: asset.code,
      name: asset.name,
      branch: asset.branch,
      lastMonth: last,
      cost: asset.cost,
      netBookValue: netBookValueAt(asset, month),
    ));
  }
  items.sort((a, b) {
    final byDate = a.lastMonth.compareTo(b.lastMonth);
    return byDate != 0 ? byDate : a.code.compareTo(b.code);
  });
  return WrittenOff(asOf: month, items: items);
}

/// The book value by branch as CSV, one line per branch with the count, the
/// cost and the net book value, then a total line that agrees with the
/// register. The branch card on the register screen is read on the page; this
/// is the same figures for a spreadsheet, which is where a branch manager
/// usually wants them.
String branchCsv(List<BranchTotal> totals, DateTime asOf) {
  final buffer = StringBuffer(
      'branch,assets,cost,net_book_value,still_to_charge\n');
  var assets = 0;
  var cost = 0.0;
  var netBookValue = 0.0;
  var stillToCharge = 0.0;
  for (final total in totals) {
    buffer.writeln('"${total.branch.replaceAll('"', '""')}",'
        '${total.assets},'
        '${total.cost.toStringAsFixed(2)},'
        '${total.netBookValue.toStringAsFixed(2)},'
        '${total.stillToCharge.toStringAsFixed(2)}');
    assets += total.assets;
    cost += total.cost;
    netBookValue += total.netBookValue;
    stillToCharge += total.stillToCharge;
  }
  buffer.writeln('total,$assets,'
      '${cost.toStringAsFixed(2)},${netBookValue.toStringAsFixed(2)},'
      '${stillToCharge.toStringAsFixed(2)}');
  return buffer.toString();
}

/// The assets carrying no charge as CSV, one line per asset with the branch,
/// the last month it carried a charge, the cost and what it is worth now, then
/// a total line.
///
/// The card on the register screen is the list a disposal decision is taken
/// from; the file is the same list to hand to whoever signs it off.
String writtenOffCsv(WrittenOff writtenOff) {
  final buffer = StringBuffer(
      'code,name,branch,last_charged,cost,net_book_value\n');
  for (final item in writtenOff.items) {
    buffer.writeln('"${item.code.replaceAll('"', '""')}",'
        '"${item.name.replaceAll('"', '""')}",'
        '"${item.branch.replaceAll('"', '""')}",'
        '${_csvMonth(item.lastMonth)},'
        '${item.cost.toStringAsFixed(2)},'
        '${item.netBookValue.toStringAsFixed(2)}');
  }
  buffer.writeln('total,,,${writtenOff.cost.toStringAsFixed(2)},'
      '${writtenOff.netBookValue.toStringAsFixed(2)}');
  return buffer.toString();
}

String _csvMonth(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}';
