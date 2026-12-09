import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../src/asset.dart';
import '../src/depreciation.dart';

/// The assets in the register, with the totals the finance team looks at.
class AssetsScreen extends StatelessWidget {
  const AssetsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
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
        for (var i = 0; i < state.assets.length; i++)
          _AssetTile(
            asset: state.assets[i],
            asOf: state.asOf,
            netBookValue: state.netBookValueOf(state.assets[i]),
            onEdit: () => _openDialog(context, index: i),
            onDelete: () => state.removeAsset(i),
          ),
        if (state.assets.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('No assets in the register yet.')),
          ),
      ],
    );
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
    if (index == null) {
      state.addAsset(asset);
    } else {
      state.replaceAsset(index, asset);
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
  });

  final FixedAsset asset;
  final DateTime asOf;
  final double netBookValue;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
          '$method · $progress · bought ${shortDate(asset.acquired)}',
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
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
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
      );
      Navigator.of(context).pop(asset);
    } on ArgumentError catch (e) {
      setState(() => error = e.message.toString());
    }
  }
}
