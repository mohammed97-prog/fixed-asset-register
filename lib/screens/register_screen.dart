import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../format.dart';
import '../src/asset.dart';
import '../src/report.dart';

/// The register as the finance team reads it: cost, depreciation to date and
/// net book value per asset, with totals.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.state});

  final AppState state;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  /// The branch filter lives on the app state, so the screen rebuilds when it
  /// changes rather than showing the register from before the choice.
  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final report = state.report;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Register at ${shortDate(report.asOf)}',
                style: theme.textTheme.titleMedium,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(context),
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(shortDate(report.asOf)),
            ),
            const SizedBox(width: 12),
            DropdownButton<String?>(
              value: state.branchFilter,
              hint: const Text('All branches'),
              onChanged: state.setBranchFilter,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All branches'),
                ),
                for (final branch in state.branches)
                  DropdownMenuItem<String?>(
                    value: branch,
                    child: Text(branch),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        _WrittenOffCard(state: state, asOf: report.asOf),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 28,
                columns: const [
                  DataColumn(label: Text('Code')),
                  DataColumn(label: Text('Asset')),
                  DataColumn(label: Text('Cost'), numeric: true),
                  DataColumn(label: Text('Depreciation'), numeric: true),
                  DataColumn(label: Text('Net book value'), numeric: true),
                ],
                rows: [
                  for (final line in report.lines)
                    DataRow(cells: [
                      DataCell(Text(line.code)),
                      DataCell(Text(line.name)),
                      DataCell(Text(money(line.cost))),
                      DataCell(Text(money(line.accumulated))),
                      DataCell(Text(money(line.netBookValue))),
                    ]),
                  DataRow(
                    cells: [
                      const DataCell(Text('Total',
                          style: TextStyle(fontWeight: FontWeight.w600))),
                      const DataCell(Text('')),
                      DataCell(Text(money(report.totalCost),
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                      DataCell(Text(money(report.totalAccumulated),
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                      DataCell(Text(money(report.totalNetBookValue),
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _BranchCard(report: report),
        const SizedBox(height: 16),
        _TextReport(report: report),
        const SizedBox(height: 16),
        _RegisterCsvCard(report: report),
        const SizedBox(height: 16),
        _YearJournalCard(assets: state.assetsInReport, year: report.asOf.year),
        const SizedBox(height: 16),
        _JournalCard(
          journal: depreciationJournal(
            state.assetsInReport,
            report.asOf.year,
            report.asOf.month,
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.asOf,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) state.setAsOf(picked);
  }
}

/// What each branch holds at the report date. A transfer changes which branch
/// an asset sits under, not what it is worth, so the branch totals add up to
/// the register total.
class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.report});

  final RegisterReport report;

  @override
  Widget build(BuildContext context) {
    final totals = branchTotals(report);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Book value by branch',
                      style: theme.textTheme.titleMedium),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                        ClipboardData(text: branchCsv(totals, report.asOf)));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Branch CSV copied')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy CSV'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (totals.isEmpty)
              const Text('No assets in the register at this date')
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 28,
                  columns: const [
                    DataColumn(label: Text('Branch')),
                    DataColumn(label: Text('Assets'), numeric: true),
                    DataColumn(label: Text('Cost'), numeric: true),
                    DataColumn(label: Text('Net book value'), numeric: true),
                  ],
                  rows: [
                    for (final total in totals)
                      DataRow(cells: [
                        DataCell(Text(total.branch)),
                        DataCell(Text('${total.assets}')),
                        DataCell(Text(money(total.cost))),
                        DataCell(Text(money(total.netBookValue))),
                      ]),
                    DataRow(
                      cells: [
                        const DataCell(Text('Total',
                            style: TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(Text('${report.lines.length}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(Text(money(report.totalCost),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600))),
                        DataCell(Text(money(report.totalNetBookValue),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TextReport extends StatelessWidget {
  const _TextReport({required this.report});

  final RegisterReport report;

  @override
  Widget build(BuildContext context) {
    final text = formatRegisterReport(report);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Report text',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'The register in the fixed width layout used on the monthly '
              'report, ready to paste into a document.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  text,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report copied')),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The whole year's depreciation as CSV, month by month.
class _YearJournalCard extends StatelessWidget {
  const _YearJournalCard({required this.assets, required this.year});

  final List<FixedAsset> assets;
  final int year;

  @override
  Widget build(BuildContext context) {
    final csv = yearJournalCsv(assets, year);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Depreciation for $year',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Every month of the year, one line per asset that carries a '
              'charge and a total line for the month, so the year can be read '
              'or imported in one file.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              height: 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  csv,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: csv));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$year journal copied')),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The register as CSV with the branch column, for a spreadsheet.
class _RegisterCsvCard extends StatelessWidget {
  const _RegisterCsvCard({required this.report});

  final RegisterReport report;

  @override
  Widget build(BuildContext context) {
    final csv = registerCsv(report);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Register CSV',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'One line per asset with its branch, cost, depreciation to date '
              'and net book value, then a total line, for a spreadsheet.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  csv,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: csv));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Register CSV copied')),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The depreciation journal for the month the register is shown at: what each
/// asset carries that month, and the total to post.
class _JournalCard extends StatelessWidget {
  const _JournalCard({required this.journal});

  final DepreciationJournal journal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final csv = journalCsv(journal);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(journal.label, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'The charge every asset carries in that month and the total that '
              'goes to the depreciation expense account. Assets that had '
              'already reached their salvage value carry nothing and are left '
              'out.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  csv,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Total ${money(journal.total)}',
                    style: theme.textTheme.titleSmall),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: csv));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Journal copied')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What is still on the register with nothing left to depreciate, which is a
/// disposal decision waiting to be taken rather than a figure in the charge.
class _WrittenOffCard extends StatelessWidget {
  const _WrittenOffCard({required this.state, required this.asOf});

  final AppState state;
  final DateTime asOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = state.branchFilter;
    final assets = filter == null
        ? state.assets
        : [for (final asset in state.assets) if (asset.branch == filter) asset];
    final result = writtenOffAt(assets, asOf);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Fully depreciated, still held',
                      style: theme.textTheme.titleMedium),
                ),
                if (result.count > 0)
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                          ClipboardData(text: writtenOffCsv(result)));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Written off CSV copied')),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy CSV'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              result.count == 0
                  ? 'Every asset on the register still carries a charge.'
                  : '${result.count} ${result.count == 1 ? 'asset carries' : 'assets carry'} '
                      'no charge: cost ${money(result.cost)}, worth '
                      '${money(result.netBookValue)} now.',
              style: theme.textTheme.bodySmall,
            ),
            if (result.count > 0) ...[
              const SizedBox(height: 8),
              Text(
                result.items.take(5).map((item) => item.code).join(', ') +
                    (result.count > 5 ? ' and ${result.count - 5} more' : ''),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
