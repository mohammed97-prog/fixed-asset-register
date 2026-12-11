import 'asset.dart';
import 'depreciation.dart';

/// One line of the register report at a date.
class RegisterLine {
  const RegisterLine({
    required this.code,
    required this.name,
    required this.cost,
    required this.accumulated,
    required this.netBookValue,
  });

  final String code;
  final String name;
  final double cost;
  final double accumulated;
  final double netBookValue;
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
}

RegisterReport registerReport(List<FixedAsset> assets, DateTime asOf) {
  final lines = <RegisterLine>[];
  for (final asset in assets) {
    final netBookValue = bookValueOnDate(asset, asOf);
    lines.add(RegisterLine(
      code: asset.code,
      name: asset.name,
      cost: asset.cost,
      accumulated: _round2(asset.cost - netBookValue),
      netBookValue: netBookValue,
    ));
  }
  lines.sort((a, b) => a.code.compareTo(b.code));
  return RegisterReport(asOf: asOf, lines: lines);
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
  buffer.writeln('Total'.padRight(6) + '  ' + ' '.padRight(18) + '  '
      '${_money(report.totalCost)}  '
      '${_money(report.totalAccumulated)}  '
      '${_money(report.totalNetBookValue)}');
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
