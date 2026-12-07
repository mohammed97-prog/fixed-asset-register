import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../format.dart';
import '../src/report.dart';

/// The register as the finance team reads it: cost, depreciation to date and
/// net book value per asset, with totals.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key, required this.state});

  final AppState state;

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
          ],
        ),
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
        _TextReport(report: report),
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
