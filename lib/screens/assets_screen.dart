import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../src/report.dart';
import '../format.dart';
import '../src/asset.dart';
import '../src/depreciation.dart';

/// The assets in the register, with the totals the finance team looks at.
class AssetsScreen extends StatelessWidget {
  const AssetsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    // Adding, editing or selling an asset changes the register, so the screen
    // listens to the state instead of waiting for the shell to rebuild.
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) => _list(context),
    );
  }

  Widget _list(BuildContext context) {
    final report = state.report;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _Stat(label: 'Cost', value: money(report.totalCost)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                label: 'Depreciation to date',
                value: money(report.totalAccumulated),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                label: 'Net book value',
                value: money(report.totalNetBookValue),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Stat(
                label: 'Still to charge',
                value: money(chargeLeftInRegister(state.assets, state.asOf)),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Assets at ${shortDate(state.asOf)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            FilledButton.icon(
              onPressed: () => _openDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add asset'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          decoration: const InputDecoration(
            labelText: 'Find an asset by code or name',
            isDense: true,
          ),
          onChanged: state.setAssetQuery,
        ),
        if (state.assetQuery.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${state.assetsMatchingQuery.length} of '
              '${state.assets.length} assets match',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 8),
        for (final asset in state.assetsMatchingQuery)
          _AssetTile(
            asset: asset,
            asOf: state.asOf,
            netBookValue: state.netBookValueOf(asset),
            onEdit: () =>
                _openDialog(context, index: state.assets.indexOf(asset)),
            onDelete: () => state.removeAsset(state.assets.indexOf(asset)),
            onDispose: () => _disposeDialog(context,
                index: state.assets.indexOf(asset)),
            onTransfer: () => _transferDialog(context,
                index: state.assets.indexOf(asset)),
          ),
        if (state.assets.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('No assets in the register yet.')),
          ),
        if (state.transfers.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Moved between branches',
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(
                              text: transfersCsv(state.transfers)));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Transfers CSV copied')),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy CSV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Where an asset went and when. The book value carries on '
                    'unchanged, because nothing was bought or sold.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  for (final record in state.transfers)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${record.code}  ${record.name}'),
                      subtitle: Text(
                          'Moved ${shortDate(record.movedOn)} · ${record.label}'),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (state.disposals.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sold from the register',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'The book value on the sale date, what it sold for and the '
                    'gain or loss, the way the disposal is recorded.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  for (final record in state.disposals)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${record.code}  ${record.name}'),
                      subtitle: Text(
                        'Sold ${shortDate(record.soldOn)} · book value '
                        '${money(record.bookValue)} · proceeds '
                        '${money(record.proceeds)}',
                      ),
                      trailing: Text(
                        '${record.isLoss ? 'Loss' : 'Gain'} '
                        '${money(record.gain.abs())}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: record.isLoss
                              ? Theme.of(context).colorScheme.error
                              : null,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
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
                        disposalsCsv(state.disposals),
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(
                            text: disposalsCsv(state.disposals)));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Disposals CSV copied')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy CSV'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _transferDialog(BuildContext context,
      {required int index}) async {
    final asset = state.assets[index];
    final messenger = ScaffoldMessenger.of(context);
    final to = TextEditingController();
    var movedOn = state.asOf;
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Move ${asset.code}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Now at ${asset.branch}'),
              const SizedBox(height: 12),
              TextField(
                controller: to,
                decoration: const InputDecoration(
                  labelText: 'Move to branch',
                  isDense: true,
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Moved on ${shortDate(movedOn)}'),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: movedOn,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => movedOn = picked);
                      }
                    },
                    child: const Text('Change'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Move asset'),
            ),
          ],
        ),
      ),
    );
    if (done != true) return;
    try {
      final record = state.transferAsset(index, to.text, movedOn);
      messenger.showSnackBar(SnackBar(
          content: Text('${record.code} moved ${record.label}')));
    } on ArgumentError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message.toString())));
    }
  }

  Future<void> _disposeDialog(BuildContext context, {required int index}) async {
    final asset = state.assets[index];
    final messenger = ScaffoldMessenger.of(context);
    final proceeds = TextEditingController();
    var soldOn = state.asOf;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Sell ${asset.code}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Book value at ${shortDate(soldOn)}: '
                '${money(bookValueOnDate(asset, soldOn))}',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: proceeds,
                decoration: const InputDecoration(
                  labelText: 'Proceeds',
                  isDense: true,
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setDialogState(() {}),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Sold on ${shortDate(soldOn)}'),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: soldOn,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => soldOn = picked);
                      }
                    },
                    child: const Text('Change date'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sell asset'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    final value = double.tryParse(proceeds.text.replaceAll(',', '').trim());
    if (value == null || value < 0) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Enter the amount it sold for')));
      return;
    }
    final record = state.disposeAsset(index, value, soldOn);
    messenger.showSnackBar(SnackBar(
      content: Text('${record.code} sold: '
          '${record.isLoss ? 'loss' : 'gain'} ${money(record.gain.abs())}'),
    ));
  }

  Future<void> _openDialog(BuildContext context, {int? index}) async {
    final existing = index == null ? null : state.assets[index];
    final asset = await showDialog<FixedAsset>(
      context: context,
      builder: (context) => _AssetDialog(
        asset: existing,
        nextCode: 'FA-${(state.assets.length + 1).toString().padLeft(3, '0')}',
      ),
    );
    if (asset == null) return;
    try {
      if (index == null) {
        state.addAsset(asset);
      } else {
        state.replaceAsset(index, asset);
      }
    } on ArgumentError catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message.toString())),
      );
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssetTile extends StatelessWidget {
  const _AssetTile({
    required this.asset,
    required this.asOf,
    required this.netBookValue,
    required this.onEdit,
    required this.onDelete,
    required this.onDispose,
    required this.onTransfer,
  });

  final FixedAsset asset;
  final DateTime asOf;
  final double netBookValue;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDispose;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final method = asset.method == DepreciationMethod.straightLine
        ? 'Straight line'
        : 'Reducing balance at ${asset.annualRatePercent.toStringAsFixed(1)}%';
    final firstOfMonth = DateTime(asOf.year, asOf.month, 1);
    final charged = depreciationSchedule(asset)
        .where((row) => !row.period.isAfter(firstOfMonth))
        .length;
    final fullyCharged = netBookValue <= asset.salvageValue + 0.005;
    final progress = fullyCharged
        ? 'fully depreciated'
        : '$charged of ${asset.usefulLifeMonths} months charged';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onEdit,
        title: Text('${asset.code}  ${asset.name}'),
        subtitle: Text(
          '$method · $progress · ${asset.branch} · bought '
          '${shortDate(asset.acquired)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  money(netBookValue),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text('of ${money(asset.cost)}',
                    style: theme.textTheme.bodySmall),
              ],
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'dispose') onDispose();
                if (value == 'transfer') onTransfer();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'transfer', child: Text('Move to branch')),
                PopupMenuItem(value: 'dispose', child: Text('Sell')),
                PopupMenuItem(value: 'delete', child: Text('Remove')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AssetDialog extends StatefulWidget {
  const _AssetDialog({this.asset, required this.nextCode});

  final FixedAsset? asset;
  final String nextCode;

  @override
  State<_AssetDialog> createState() => _AssetDialogState();
}

class _AssetDialogState extends State<_AssetDialog> {
  late final TextEditingController code =
      TextEditingController(text: widget.asset?.code ?? widget.nextCode);
  late final TextEditingController name =
      TextEditingController(text: widget.asset?.name ?? '');
  late final TextEditingController cost = TextEditingController(
      text: widget.asset == null ? '' : widget.asset!.cost.toStringAsFixed(0));
  late final TextEditingController salvage = TextEditingController(
      text: widget.asset == null
          ? '0'
          : widget.asset!.salvageValue.toStringAsFixed(0));
  late final TextEditingController life = TextEditingController(
      text: widget.asset?.usefulLifeMonths.toString() ?? '60');
  late final TextEditingController rate = TextEditingController(
      text: widget.asset == null
          ? '25'
          : widget.asset!.annualRatePercent == 0
              ? '25'
              : widget.asset!.annualRatePercent.toStringAsFixed(0));
  late final TextEditingController branch =
      TextEditingController(text: widget.asset?.branch ?? 'Head office');
  late DateTime acquired = widget.asset?.acquired ?? DateTime.now();
  late DepreciationMethod method =
      widget.asset?.method ?? DepreciationMethod.straightLine;
  String? error;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.asset == null ? 'New asset' : 'Edit asset'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(width: 130, child: _field(code, 'Code')),
                  const SizedBox(width: 12),
                  Expanded(child: _field(name, 'Asset name')),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _field(cost, 'Cost')),
                  const SizedBox(width: 12),
                  Expanded(child: _field(salvage, 'Salvage value')),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _field(life, 'Useful life in months')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bought on ${shortDate(acquired)}',
                            style: Theme.of(context).textTheme.bodySmall),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _pickDate,
                            child: const Text('Change'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<DepreciationMethod>(
                segments: const [
                  ButtonSegment(
                    value: DepreciationMethod.straightLine,
                    label: Text('Straight line'),
                  ),
                  ButtonSegment(
                    value: DepreciationMethod.reducingBalance,
                    label: Text('Reducing balance'),
                  ),
                ],
                selected: {method},
                onSelectionChanged: (value) =>
                    setState(() => method = value.first),
              ),
              if (method == DepreciationMethod.reducingBalance) ...[
                const SizedBox(height: 12),
                SizedBox(width: 200, child: _field(rate, 'Rate % a year')),
              ],
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }

  Widget _field(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label, isDense: true),
      keyboardType: TextInputType.number,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: acquired,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => acquired = picked);
  }

  void _save() {
    final parsedCost = double.tryParse(cost.text.replaceAll(',', '').trim());
    final parsedSalvage =
        double.tryParse(salvage.text.replaceAll(',', '').trim()) ?? 0;
    final parsedLife = int.tryParse(life.text.trim());
    final parsedRate =
        double.tryParse(rate.text.replaceAll(',', '').trim()) ?? 0;
    if (name.text.trim().isEmpty) {
      setState(() => error = 'Give the asset a name.');
      return;
    }
    if (parsedCost == null || parsedCost <= 0) {
      setState(() => error = 'Cost has to be a number above zero.');
      return;
    }
    if (parsedLife == null || parsedLife <= 0) {
      setState(() => error = 'Useful life has to be a whole number of months.');
      return;
    }
    try {
      final asset = FixedAsset(
        code: code.text.trim(),
        name: name.text.trim(),
        cost: parsedCost,
        acquired: acquired,
        usefulLifeMonths: parsedLife,
        method: method,
        salvageValue: parsedSalvage,
        annualRatePercent:
            method == DepreciationMethod.reducingBalance ? parsedRate : 0,
        branch: branch.text.trim().isEmpty
            ? 'Head office'
            : branch.text.trim(),
      );
      Navigator.of(context).pop(asset);
    } on ArgumentError catch (e) {
      setState(() => error = e.message.toString());
    }
  }
}
