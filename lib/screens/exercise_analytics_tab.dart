import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/models/workout_mod.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_sheet.dart';
import '../exerciselist.dart';
import '../models/exercise_type.dart';

final Map<String, String> _exerciseAnalyticsImagePaths = {
  for (final exercises in eachMuscleExercises.values)
    for (final exercise in exercises) exercise.label: exercise.imagePath,
};

enum _GraphType {
  est1rm, maxWeight, minAssist, maxReps, volume, totalReps, maxTime, totalTime,
}

extension on _GraphType {
  String get label => switch (this) {
    _GraphType.est1rm => 'Estimated 1RM',
    _GraphType.maxWeight => 'Max Weight',
    _GraphType.minAssist => 'Lowest Assistance',
    _GraphType.maxReps => 'Max Reps',
    _GraphType.volume => 'Workout Volume',
    _GraphType.totalReps => 'Workout Reps',
    _GraphType.maxTime => 'Longest Hold',
    _GraphType.totalTime => 'Total Time',
  };
}

List<_GraphType> _graphsFor(ExerciseKind kind) => switch (kind) {
  ExerciseKind.weighted => [_GraphType.est1rm, _GraphType.maxWeight,
      _GraphType.maxReps, _GraphType.volume, _GraphType.totalReps],
  ExerciseKind.assisted => [_GraphType.minAssist, _GraphType.maxReps,
      _GraphType.totalReps],
  ExerciseKind.repsOnly => [_GraphType.maxReps, _GraphType.totalReps],
  ExerciseKind.timed => [_GraphType.maxTime, _GraphType.totalTime],
};

class _SessionStat {
  final DateTime date;
  final double maxWeight, minWeight, volume, est1rm;
  final int maxReps, totalReps, maxSeconds, totalSeconds;

  _SessionStat({
    required this.date, required this.maxWeight, required this.minWeight,
    required this.maxReps, required this.volume, required this.totalReps,
    required this.est1rm, required this.maxSeconds, required this.totalSeconds,
  });
}

class ExerciseAnalyticsScreen extends StatefulWidget {
  final String initialExercise;
  const ExerciseAnalyticsScreen({super.key, required this.initialExercise});

  @override
  State<ExerciseAnalyticsScreen> createState() =>
      _ExerciseAnalyticsScreenState();
}

class _ExerciseAnalyticsScreenState extends State<ExerciseAnalyticsScreen> {
  late String selectedExercise;
  late final ExerciseKind _kind = kindOf(widget.initialExercise);
  late _GraphType selectedGraph = _graphsFor(_kind).first;

  @override
  void initState() {
    super.initState();
    selectedExercise = widget.initialExercise;
  }

  double _epley(WorkoutSet s) =>
      s.reps == 1 ? s.weight : s.weight * (1 + s.reps / 30.0);

  List<_SessionStat> _buildSessionStats() {
    final byDay = <DateTime, List<WorkoutSet>>{};
    for (final row in workoutManager.getHistoryForExercise(selectedExercise)) {
      final day = DateTime(row.date.year, row.date.month, row.date.day);
      byDay.putIfAbsent(day, () => []).add(row.set);
    }

    final stats = byDay.entries.map((e) {
    double maxWeight = 0, volume = 0, bestEst1rm = 0;
    double minWeight = double.infinity;
    int maxReps = 0, totalReps = 0, maxSeconds = 0, totalSeconds = 0;
    for (final s in e.value) {
      if (s.weight > maxWeight) maxWeight = s.weight;
      if (s.reps > 0 && s.weight < minWeight) minWeight = s.weight;
      if (s.reps > maxReps) maxReps = s.reps;
      if (s.seconds > maxSeconds) maxSeconds = s.seconds;
      volume += s.reps * s.weight;
      totalReps += s.reps;
      totalSeconds += s.seconds;
      final est = _epley(s);
      if (est > bestEst1rm) bestEst1rm = est;
    }
    return _SessionStat(
      date: e.key,
      maxWeight: maxWeight,
      minWeight: minWeight.isInfinite ? 0 : minWeight,
      maxReps: maxReps,
      volume: volume,
      totalReps: totalReps,
      est1rm: bestEst1rm,
      maxSeconds: maxSeconds,
      totalSeconds: totalSeconds,
    );
  }).toList();

    stats.sort((a, b) => a.date.compareTo(b.date));
    return stats;
  }
  Widget _recordsCard(TextTheme textTheme) {
    if (_kind != ExerciseKind.weighted && _kind != ExerciseKind.assisted) {
      return const SizedBox.shrink();
    }
    final records = workoutManager.getMaxRepsPerWeight(selectedExercise);
    if (records.isEmpty) return const SizedBox.shrink();
    final weights = records.keys.toList()
      ..sort((a, b) =>
          _kind == ExerciseKind.assisted ? a.compareTo(b) : b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text('Records by weight', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: AppColors.neonYellow.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              for (final w in weights)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded,
                          color: Color(0xFFFFD700), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${w.toStringAsFixed(w % 1 == 0 ? 0 : 1)} kg'
                          '${_kind == ExerciseKind.assisted ? ' assist' : ''}',
                        ),
                      ),
                      Text('${records[w]} reps',
                          style: const TextStyle(color: AppColors.neonYellow)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  double _valueFor(_SessionStat s, _GraphType type) => switch (type) {
    _GraphType.est1rm => s.est1rm,
    _GraphType.maxWeight => s.maxWeight,
    _GraphType.maxReps => s.maxReps.toDouble(),
    _GraphType.volume => s.volume,
    _GraphType.totalReps => s.totalReps.toDouble(),
    _GraphType.minAssist => s.minWeight,
    _GraphType.maxTime => s.maxSeconds.toDouble(),
    _GraphType.totalTime => s.totalSeconds.toDouble(),
  };

  String _formatDate(DateTime d) => '${d.day}/${d.month}';

  Widget _buildGraphSelector(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openGraphPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.neonYellow.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.show_chart_rounded,
              color: colorScheme.primary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(selectedGraph.label, style: textTheme.titleSmall),
            ),
            Icon(
              Icons.unfold_more_rounded,
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGraphPicker(BuildContext context) async {
    final picked = await AppBottomSheet.singleSelect<_GraphType>(
      context,
      title: 'Select graph',
      selectedValue: selectedGraph,
      options: [
        for (final type in _graphsFor(_kind))
          AppSheetOption<_GraphType>(
            icon: Icons.show_chart_rounded,
            label: type.label,
            value: type,
          ),
      ],
    );
    if (picked != null) setState(() => selectedGraph = picked);
  }

  String _unitFor(_GraphType type) => switch (type) {
    _GraphType.est1rm => 'kg',
    _GraphType.maxWeight => 'kg',
    _GraphType.maxReps => 'reps',
    _GraphType.volume => 'kg lifted',
    _GraphType.totalReps => 'reps',
    _GraphType.minAssist => 'kg',
    _GraphType.maxTime => 's',
    _GraphType.totalTime => 's',
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final stats = _buildSessionStats();

    final history = workoutManager.getHistoryForExercise(selectedExercise);
    final allTimeMaxWeight = workoutManager.getMaxWeightForExercise(
      selectedExercise,
    );
    final allTimeTotalVolume = history.fold<double>(
      0,
      (sum, r) => sum + r.set.reps * r.set.weight,
    );
    final allTimeTotalSets = history.length;
    final allTimeBestEst1rm = history.isEmpty
        ? 0.0
        : history.map((r) => _epley(r.set)).reduce((a, b) => a > b ? a : b);
    final totalReps = history.fold<int>(0, (a, r) => a + r.set.reps);
    final bestReps =
        history.fold<int>(0, (a, r) => r.set.reps > a ? r.set.reps : a);
    final longest =
        history.fold<int>(0, (a, r) => r.set.seconds > a ? r.set.seconds : a);
    final totalSeconds = history.fold<int>(0, (a, r) => a + r.set.seconds);
    final assistWeights =
        history.where((r) => r.set.reps > 0).map((r) => r.set.weight);
    final lowestAssist = assistWeights.isEmpty
        ? 0.0
        : assistWeights.reduce((a, b) => a < b ? a : b);

    _StatTile t(String l, String v, String u, IconData i, Color c) =>
        _StatTile(label: l, value: v, unit: u, icon: i, accent: c);

    final tiles = switch (_kind) {
      ExerciseKind.weighted => [
        t('Best Est. 1RM', allTimeBestEst1rm.toStringAsFixed(1), 'kg',
            Icons.trending_up_rounded, AppColors.neonYellow),
        t('Max Weight', allTimeMaxWeight.toStringAsFixed(1), 'kg',
            Icons.fitness_center_rounded, AppColors.statAccent2),
        t('Total Volume', allTimeTotalVolume.toStringAsFixed(0), 'kg',
            Icons.stacked_bar_chart_rounded, AppColors.statAccent3),
        t('Total Sets', '$allTimeTotalSets', '',
            Icons.format_list_numbered_rounded, AppColors.statAccent4),
        t('Sessions', '${stats.length}', '', Icons.event_repeat_rounded,
            AppColors.neonYellowDim),
      ],
      ExerciseKind.assisted => [
        t('Lowest Assist', lowestAssist.toStringAsFixed(1), 'kg',
            Icons.trending_down_rounded, AppColors.neonYellow),
        t('Max Reps', '$bestReps', '', Icons.repeat_rounded,
            AppColors.statAccent2),
        t('Total Reps', '$totalReps', '', Icons.stacked_bar_chart_rounded,
            AppColors.statAccent3),
        t('Total Sets', '$allTimeTotalSets', '',
            Icons.format_list_numbered_rounded, AppColors.statAccent4),
        t('Sessions', '${stats.length}', '', Icons.event_repeat_rounded,
            AppColors.neonYellowDim),
      ],
      ExerciseKind.repsOnly => [
        t('Max Reps', '$bestReps', '', Icons.repeat_rounded,
            AppColors.neonYellow),
        t('Total Reps', '$totalReps', '', Icons.stacked_bar_chart_rounded,
            AppColors.statAccent3),
        t('Total Sets', '$allTimeTotalSets', '',
            Icons.format_list_numbered_rounded, AppColors.statAccent4),
        t('Sessions', '${stats.length}', '', Icons.event_repeat_rounded,
            AppColors.neonYellowDim),
      ],
      ExerciseKind.timed => [
        t('Longest Hold', formatSeconds(longest), '', Icons.timer_outlined,
            AppColors.neonYellow),
        t('Total Time', formatSeconds(totalSeconds), '',
            Icons.stacked_bar_chart_rounded, AppColors.statAccent3),
        t('Avg / Set',
            formatSeconds(allTimeTotalSets == 0 ? 0 : totalSeconds ~/ allTimeTotalSets),
            '', Icons.speed_rounded, AppColors.statAccent2),
        t('Total Sets', '$allTimeTotalSets', '',
            Icons.format_list_numbered_rounded, AppColors.statAccent4),
        t('Sessions', '${stats.length}', '', Icons.event_repeat_rounded,
            AppColors.neonYellowDim),
      ],
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Exercise progress'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ExercisePreview(
            name: selectedExercise,
            imagePath: _exerciseAnalyticsImagePaths[selectedExercise],
          ),
          const SizedBox(height: 18),
          _buildGraphSelector(context),
          const SizedBox(height: 20),

          if (stats.length < 2)
            Container(
              height: 240,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Not enough data yet — log at least 2 sessions to see a trend.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            )
          else
            Container(
              height: 280,
              padding: const EdgeInsets.fromLTRB(8, 30, 20, 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.neonYellow.withValues(alpha: 0.22),
                ),
              ),
              child: Builder(
                builder: (context) {
                  final values = [
                    for (final s in stats) _valueFor(s, selectedGraph),
                  ];
                  final minVal = values.reduce((a, b) => a < b ? a : b);
                  final maxVal = values.reduce((a, b) => a > b ? a : b);
                  final padding = (maxVal - minVal) == 0
                      ? (maxVal == 0 ? 1.0 : maxVal * 0.1)
                      : (maxVal - minVal) * 0.1;
                  final yMin = (minVal - padding) < 0 ? 0.0 : minVal - padding;
                  final yMax = maxVal + padding;
                  final yInterval = (yMax - yMin) <= 0
                      ? 1.0
                      : (yMax - yMin) / 4;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 8, bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedGraph.label,
                              style: textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              _unitFor(selectedGraph),
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: LineChart(
                          LineChartData(
                            minY: yMin,
                            maxY: yMax,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: yInterval,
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
                                  reservedSize: 48,
                                  interval: yInterval,
                                  getTitlesWidget: (value, meta) {
                                    return Text(
                                      value.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 11),
                                      maxLines: 1,
                                      overflow: TextOverflow.visible,
                                    );
                                  },
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  interval: (stats.length / 4)
                                      .clamp(1, stats.length)
                                      .ceilToDouble(),
                                  getTitlesWidget: (value, meta) {
                                    final i = value.toInt();
                                    if (i < 0 || i >= stats.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        _formatDate(stats[i].date),
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                getTooltipItems: (spots) => spots.map((s) {
                                  final stat = stats[s.x.toInt()];
                                  return LineTooltipItem(
                                    '${_formatDate(stat.date)}\n${s.y.toStringAsFixed(1)}',
                                    const TextStyle(
                                      fontWeight: FontWeight.w400,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: [
                                  for (int i = 0; i < stats.length; i++)
                                    FlSpot(
                                      i.toDouble(),
                                      _valueFor(stats[i], selectedGraph),
                                    ),
                                ],
                                isCurved: true,
                                color: colorScheme.primary,
                                barWidth: 3,
                                dotData: const FlDotData(show: true),
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

          const SizedBox(height: 24),
          Text('Stats', style: textTheme.titleMedium),
          const SizedBox(height: 8),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: tiles,
          ),
          _recordsCard(textTheme),
        ],
      ),
    );
  }
}

class _ExercisePreview extends StatelessWidget {
  final String name;
  final String? imagePath;

  const _ExercisePreview({required this.name, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(
              color: AppColors.neonYellow.withValues(alpha: 0.3),
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (imagePath != null)
                Image.asset(
                  imagePath!,
                  fit: BoxFit.contain, // shows the whole image, no cropping
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(Icons.fitness_center_rounded,
                        color: AppColors.neonYellow, size: 52),
                  ),
                )
              else
                const Center(
                  child: Icon(Icons.fitness_center_rounded,
                      color: AppColors.neonYellow, size: 52),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                    stops: [0.7, 1],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color accent;

  const _StatTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.neonYellow.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(color: accent),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            unit.isEmpty ? value : '$value $unit',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}
