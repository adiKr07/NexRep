import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/body_weight_entry.dart';
import '../providers/body_weight_tracker.dart';
import '../theme/app_colors.dart';
import '../widgets/body_weight_entry_dialog.dart';
import '../widgets/featured_panel.dart';

class BodyWeightScreen extends StatefulWidget {
  const BodyWeightScreen({super.key});

  @override
  State<BodyWeightScreen> createState() => _BodyWeightScreenState();
}

class _BodyWeightScreenState extends State<BodyWeightScreen> {
  Future<void> _recordBodyWeight() async {
    final weightKg = await showBodyWeightEntryDialog(
      context,
      initialWeight: bodyWeightTracker.latestEntry?.weightKg,
    );
    if (weightKg == null || !mounted) return;

    try {
      await bodyWeightTracker.addEntry(weightKg: weightKg);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'body weight screen',
          context: ErrorDescription('while saving a body-weight entry'),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your weight. Try again.')),
        );
      }
    }
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';

  Widget _buildChart(List<BodyWeightEntry> entries) {
    final weights = entries.map((entry) => entry.weightKg).toList();
    final minWeight = weights.reduce((a, b) => a < b ? a : b);
    final maxWeight = weights.reduce((a, b) => a > b ? a : b);
    final weightPadding = (maxWeight - minWeight) * 0.15;
    final padding = weightPadding < 1 ? 1.0 : weightPadding;
    final minY = minWeight - padding < 0 ? 0.0 : minWeight - padding;
    final maxY = maxWeight + padding;
    final yInterval = (maxY - minY) / 4;
    final maxX = entries.length > 1 ? (entries.length - 1).toDouble() : 1.0;
    final xInterval = (entries.length / 4).ceil().clamp(1, entries.length);

    return Container(
      height: 330,
      padding: const EdgeInsets.fromLTRB(8, 18, 18, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.neonCyan.withValues(alpha: 0.22)),
      ),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: yInterval,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Colors.white.withValues(alpha: 0.07),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: yInterval,
                getTitlesWidget: (value, meta) => Text(
                  value.toStringAsFixed(1),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: xInterval.toDouble(),
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= entries.length) {
                    return const SizedBox.shrink();
                  }
                  final date = entries[index].recordedAt;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${date.day}/${date.month}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots.map((spot) {
                final index = spot.x.toInt().clamp(0, entries.length - 1);
                final entry = entries[index];
                return LineTooltipItem(
                  '${_dateLabel(entry.recordedAt)}\n'
                  '${entry.weightKg.toStringAsFixed(1)} kg',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var index = 0; index < entries.length; index++)
                  FlSpot(index.toDouble(), entries[index].weightKg),
              ],
              isCurved: true,
              color: AppColors.neonCyan,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.neonCyan.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Body weight'),
        actions: [
          IconButton(
            tooltip: 'Log body weight',
            onPressed: _recordBodyWeight,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: bodyWeightTracker,
        builder: (context, _) {
          final entries = bodyWeightTracker.entries;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _BodyWeightSummary(entries: entries),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Weight trend',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Text(
                    'kg',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (entries.isEmpty)
                _EmptyBodyWeightChart(onRecord: _recordBodyWeight)
              else
                _buildChart(entries),
              if (entries.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'Recent weigh-ins',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in entries.reversed.take(8))
                  _WeighInRow(entry: entry),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _BodyWeightSummary extends StatelessWidget {
  final List<BodyWeightEntry> entries;

  const _BodyWeightSummary({required this.entries});

  @override
  Widget build(BuildContext context) {
    final latest = entries.isEmpty ? null : entries.last;
    final change = entries.length < 2
        ? null
        : latest!.weightKg - entries.first.weightKg;
    final changeLabel = change == null
        ? 'Add another weigh-in to see your change'
        : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} kg since first';

    return FeaturedPanel(
      padding: const EdgeInsets.all(20),
      borderRadius: 24,
      accent: AppColors.neonCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BODY WEIGHT',
            style: TextStyle(
              color: AppColors.neonCyan,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            latest == null ? '--.- kg' : '${latest.weightKg.toStringAsFixed(1)} kg',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 32,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            latest == null
                ? 'Record your first weigh-in to start a trend.'
                : 'Latest · ${latest.recordedAt.day}/${latest.recordedAt.month}/${latest.recordedAt.year}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _WeightInfoPill(
                icon: Icons.event_note_rounded,
                label: '${entries.length} weigh-ins',
              ),
              _WeightInfoPill(
                icon: Icons.compare_arrows_rounded,
                label: changeLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _WeightInfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.neonCyan),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBodyWeightChart extends StatelessWidget {
  final VoidCallback onRecord;

  const _EmptyBodyWeightChart({required this.onRecord});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 230),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.show_chart_rounded,
            size: 34,
            color: AppColors.neonCyan,
          ),
          const SizedBox(height: 10),
          const Text(
            'Your trend starts here',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Log your body weight to see it plotted over time.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRecord,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Record weight'),
          ),
        ],
      ),
    );
  }
}

class _WeighInRow extends StatelessWidget {
  final BodyWeightEntry entry;

  const _WeighInRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(entry.recordedAt).format(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.monitor_weight_outlined,
            color: AppColors.neonCyan,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${entry.recordedAt.day}/${entry.recordedAt.month}/${entry.recordedAt.year} · $time',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          Text(
            '${entry.weightKg.toStringAsFixed(1)} kg',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
