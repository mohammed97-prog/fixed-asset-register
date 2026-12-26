import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../format.dart';
import '../src/asset.dart';
import '../src/depreciation.dart';
import '../src/report.dart';

/// The month by month depreciation of one asset, its CSV, and what selling it
/// would leave against the book value.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int selected = 0;
  final TextEditingController proceeds = TextEditingController(text: '100000');
  DateTime soldOn = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final assets = widget.state.assets;
    if (assets.isEmpty) {
      return const Center(child: Text('Add an asset first.'));
    }
    final index = selected < assets.length ? selected : 0;
    final asset = assets[index];
    final rows = depreciationSchedule(asset);
    final disposal = disposalOf(
      asset,
      double.tryParse(proceeds.text.replaceAll(',', '').trim()) ?? 0,
      soldOn,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < assets.length; i++)
              ChoiceChip(
                label: Text(assets[i].code),
                selected: i == index,
                onSelected: (_) => setState(() => selected = i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text('${asset.code}  ${asset.name}', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Cost ${money(asset.cost)} · salvage ${money(asset.salvageValue)} · '
          '${asset.usefulLifeMonths} months from ${shortDate(asset.acquired)}'
          '${monthsOfChargeLeft(asset, DateTime.now()) == 0 ? ' · fully depreciated' : ' · ${monthsOfChargeLeft(asset, DateTime.now())} months of charge left, ${money(chargeLeft(asset, DateTime.now()))}'}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        _LifeEndCard(assets: assets),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              height: 340,
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 24,
                    columns: const [
                      DataColumn(label: Text('Month'), numeric: true),
                      DataColumn(label: Text('Period')),
                      DataColumn(label: Text('Charge'), numeric: true),
                      DataColumn(label: Text('Accumulated'), numeric: true),
                      DataColumn(label: Text('Net book value'), numeric: true),
                    ],
                    rows: [
                      for (final row in rows)
                        DataRow(cells: [
                          DataCell(Text(row.month.toString())),
                          DataCell(Text(monthLabel(row.period))),
                          DataCell(Text(money(row.charge))),
                          DataCell(Text(money(row.accumulated))),
                          DataCell(Text(money(row.netBookValue))),
                        ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _CsvCard(asset: asset),
        const SizedBox(height: 16),
        _DisposalCard(
          asset: asset,
          proceeds: proceeds,
          soldOn: soldOn,
          disposal: disposal,
          onProceedsChanged: (_) => setState(() {}),
          onPickDate: _pickDate,
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: soldOn,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => soldOn = picked);
  }
}

class _CsvCard extends StatelessWidget {
  const _CsvCard({required this.asset});

  final FixedAsset asset;

  @override
  Widget build(BuildContext context) {
    final csv = scheduleCsv(asset);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Schedule CSV',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'One line per month, for the depreciation journal.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              height: 160,
              width: double.infinity,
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
                    const SnackBar(content: Text('CSV copied')),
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

class _DisposalCard extends StatelessWidget {
  const _DisposalCard({
    required this.asset,
    required this.proceeds,
    required this.soldOn,
    required this.disposal,
    required this.onProceedsChanged,
    required this.onPickDate,
  });

  final FixedAsset asset;
  final TextEditingController proceeds;
  final DateTime soldOn;
  final Disposal disposal;
  final ValueChanged<String> onProceedsChanged;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gain = disposal.gain;
    final color = gain >= 0 ? Colors.green.shade700 : theme.colorScheme.error;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Disposal', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'What selling the asset leaves against its book value.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: proceeds,
                    decoration: const InputDecoration(
                      labelText: 'Sale proceeds',
                      isDense: true,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    onChanged: onProceedsChanged,
                  ),
                ),
                const SizedBox(width: 24),
                Text('Sold on ${shortDate(soldOn)}'),
                const SizedBox(width: 8),
                TextButton(onPressed: onPickDate, child: const Text('Change')),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _figure(theme, 'Book value on sale date',
                      money(disposal.bookValue)),
                ),
                Expanded(
                  child: _figure(theme, 'Proceeds', money(disposal.proceeds)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(gain >= 0 ? 'Gain on sale' : 'Loss on sale',
                          style: theme.textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        money(gain),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _figure(ThemeData theme, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        Text(value,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// What runs out of life over the next twelve months, which is the charge the
/// year still has to carry.
class _LifeEndCard extends StatelessWidget {
  const _LifeEndCard({required this.assets});

  final List<FixedAsset> assets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ends = lifeEndsWithin(assets, DateTime.now(), 12);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Finishing in the next 12 months',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              ends.count == 0
                  ? 'No asset runs out of life by ${monthLabel(ends.by)}.'
                  : '${ends.count} ${ends.count == 1 ? 'asset runs' : 'assets run'} '
                      'out of life by ${monthLabel(ends.by)}, with '
                      '${money(ends.remainingCharge)} still to write off.',
              style: theme.textTheme.bodySmall,
            ),
            if (ends.count > 0) ...[
              const SizedBox(height: 12),
              for (final item in ends.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SizedBox(width: 90, child: Text(item.code)),
                      Expanded(
                        child: Text(item.name,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall),
                      ),
                      SizedBox(
                        width: 120,
                        child: Text(monthLabel(item.lastMonth),
                            style: theme.textTheme.bodySmall),
                      ),
                      SizedBox(
                        width: 120,
                        child: Text(money(item.remainingCharge),
                            textAlign: TextAlign.right,
                            style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
