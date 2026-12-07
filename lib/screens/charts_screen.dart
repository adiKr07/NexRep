import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import '../exerciselist.dart';
import '../theme/app_colors.dart';

const Color _cardColor = AppColors.surface;

enum _Period { m1, m3, m6, y1, all }

extension on _Period {
  String get label => switch (this) {
    _Period.m1 => '1m',
    _Period.m3 => '3m',
    _Period.m6 => '6m',
    _Period.y1 => '1y',
    _Period.all => 'all',
  };

  DateTime? cutoff(DateTime now) => switch (this) {
    _Period.m1 => DateTime(now.year, now.month - 1, now.day),
    _Period.m3 => DateTime(now.year, now.month - 3, now.day),
    _Period.m6 => DateTime(now.year, now.month - 6, now.day),
    _Period.y1 => DateTime(now.year - 1, now.month, now.day),
    _Period.all => null,
  };
}

const Map<MuscleGrps, Color> _groupColors = {
  MuscleGrps.chest: AppColors.neonPink,
  MuscleGrps.back: AppColors.neonCyan,
  MuscleGrps.shoulders: AppColors.neonPurple,
  MuscleGrps.legs: AppColors.neonGreen,
  MuscleGrps.biceps: AppColors.neonOrange,
  MuscleGrps.triceps: AppColors.neonYellow,
  MuscleGrps.forearms: AppColors.neonYellowDim,
};

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  _Period selectedPeriod = _Period.m6;
  MuscleGrps? highlightedGroup;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'Charts',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: AppColors.neonYellow.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.neonYellow.withValues(alpha: 0.28),
            ),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.3,
          ),
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(icon: Icon(Icons.show_chart_rounded, size: 18), text: 'Volume'),
            Tab(
              icon: Icon(Icons.donut_large_rounded, size: 18),
              text: 'Muscles',
            ),
          ],
        ),
      ),
      body: AnimatedBuilder(
        animation: workoutManager,
        builder: (context, _) => TabBarView(
          controller: _tabController,
          children: [
            _VolumeTrendTab(
              selectedPeriod: selectedPeriod,
              onPeriodChanged: (p) => setState(() => selectedPeriod = p),
            ),
            _BreakdownTab(
              highlightedGroup: highlightedGroup,
              onGroupTap: (g) => setState(() => highlightedGroup = g),
            ),
          ],
        ),
      ),
    );
  }
}

class _VolumeTrendTab extends StatelessWidget {
  final _Period selectedPeriod;
  final ValueChanged<_Period> onPeriodChanged;

  const _VolumeTrendTab({
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  String _formatDate(DateTime d) => '${d.day}/${d.month}';

  @override
  Widget build(BuildContext context) {
    final trend = workoutManager.getVolumeTrend();
    final now = DateTime.now();
    final cutoff = selectedPeriod.cutoff(now);
    final filteredTrend = cutoff == null
        ? trend
        : trend
              .where(
                (point) => !DateUtils.dateOnly(
                  point.date,
                ).isBefore(DateUtils.dateOnly(cutoff)),
              )
              .toList();
    final periodVolume = filteredTrend.fold<double>(
      0,
      (sum, point) => sum + point.volume,
    );
    final averageVolume = filteredTrend.isEmpty
        ? 0.0
        : periodVolume / filteredTrend.length;
    final peakVolume = filteredTrend.isEmpty
        ? 0.0
        : filteredTrend
              .map((point) => point.volume)
              .reduce((a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _ChartsHeading(
          title: 'Volume momentum',
          subtitle: 'Track how much you lift across your workouts',
        ),
        const SizedBox(height: 14),
        _VolumeSummaryCard(
          total: periodVolume,
          sessions: filteredTrend.length,
          average: averageVolume,
          peak: peakVolume,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Volume trend',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            Text(
              'kg per workout',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.56)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _Period.values.map((p) {
              final selected = p == selectedPeriod;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(p.label),
                  selected: selected,
                  onSelected: (_) => onPeriodChanged(p),
                  backgroundColor: _cardColor,
                  selectedColor: AppColors.neonYellow.withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                    color: selected ? AppColors.neonYellow : Colors.white70,
                    fontWeight: selected ? FontWeight.w400 : FontWeight.w300,
                  ),
                  side: BorderSide(
                    color: selected
                        ? AppColors.neonYellow.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (filteredTrend.length < 2)
          const _EmptyChartCard(
            title: 'Your trend is warming up',
            message: 'Log at least two workouts in this period to see a chart.',
          )
        else
          Container(
            height: 340,
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.surfaceHigh, AppColors.surface],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.neonYellow.withValues(alpha: 0.2),
              ),
            ),
            child: Builder(
              builder: (context) {
                final values = filteredTrend.map((p) => p.volume).toList();
                final minVal = values.reduce((a, b) => a < b ? a : b);
                final maxVal = values.reduce((a, b) => a > b ? a : b);
                final padding = (maxVal - minVal) == 0
                    ? (maxVal == 0 ? 1.0 : maxVal * 0.1)
                    : (maxVal - minVal) * 0.1;
                final yMin = (minVal - padding) < 0 ? 0.0 : minVal - padding;
                final yMax = maxVal + padding;
                final yInterval = (yMax - yMin) <= 0 ? 1.0 : (yMax - yMin) / 4;

                return LineChart(
                  LineChartData(
                    minY: yMin,
                    maxY: yMax,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Colors.white.withValues(alpha: 0.06),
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
                            value.toStringAsFixed(0),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          interval: (filteredTrend.length / 4)
                              .clamp(1, filteredTrend.length)
                              .ceilToDouble(),
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            if (i < 0 || i >= filteredTrend.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _formatDate(filteredTrend[i].date),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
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
                        getTooltipItems: (spots) => spots.map((s) {
                          final pt = filteredTrend[s.x.toInt()];
                          return LineTooltipItem(
                            '${_formatDate(pt.date)}\n${s.y.toStringAsFixed(0)} kg',
                            const TextStyle(
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (int i = 0; i < filteredTrend.length; i++)
                            FlSpot(i.toDouble(), filteredTrend[i].volume),
                        ],
                        isCurved: true,
                        color: AppColors.neonYellow,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: AppColors.neonYellow.withValues(alpha: 0.18),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _ChartsHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ChartsHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.white60, fontSize: 13),
        ),
      ],
    );
  }
}

class _VolumeSummaryCard extends StatelessWidget {
  final double total;
  final int sessions;
  final double average;
  final double peak;

  const _VolumeSummaryCard({
    required this.total,
    required this.sessions,
    required this.average,
    required this.peak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceHigh, AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.neonYellow.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Total lifted',
                  value: '${total.toStringAsFixed(0)} kg',
                  icon: Icons.fitness_center_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryMetric(
                  label: 'Workouts',
                  value: '$sessions',
                  icon: Icons.event_available_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Average / workout',
                  value: '${average.toStringAsFixed(0)} kg',
                  icon: Icons.speed_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryMetric(
                  label: 'Best workout',
                  value: '${peak.toStringAsFixed(0)} kg',
                  icon: Icons.emoji_events_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.neonYellow),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChartCard extends StatelessWidget {
  final String title;
  final String message;

  const _EmptyChartCard({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.insights_rounded,
            color: AppColors.neonYellow,
            size: 34,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _BreakdownTab extends StatelessWidget {
  final MuscleGrps? highlightedGroup;
  final ValueChanged<MuscleGrps> onGroupTap;

  const _BreakdownTab({
    required this.highlightedGroup,
    required this.onGroupTap,
  });

  String _formatGrpName(MuscleGrps group) {
    final name = group.name;
    return name[0].toUpperCase() + name.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final groupSets = workoutManager.getSetsByMuscleGroup();
    final totalGroupSets = groupSets.values.fold(0, (a, b) => a + b);
    final sortedGroupSets = groupSets.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (totalGroupSets == 0) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _ChartsHeading(
            title: 'Muscle-group split',
            subtitle: 'See where your training volume is going',
          ),
          SizedBox(height: 18),
          _EmptyChartCard(
            title: 'Your muscle map is waiting',
            message: 'Log a workout with exercises to build your split.',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _ChartsHeading(
          title: 'Muscle-group split',
          subtitle: 'A quick look at how your sets are distributed',
        ),
        const SizedBox(height: 14),
        Container(
          height: 276,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surfaceHigh, AppColors.surface],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.neonYellow.withValues(alpha: 0.2),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 4,
                  centerSpaceRadius: 66,
                  sections: sortedGroupSets.map((entry) {
                    final isHighlighted = highlightedGroup == entry.key;
                    return PieChartSectionData(
                      value: entry.value.toDouble(),
                      color: _groupColors[entry.key] ?? Colors.grey,
                      radius: isHighlighted ? 52 : 44,
                      showTitle: false,
                    );
                  }).toList(),
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (response?.touchedSection == null) return;
                      final index =
                          response!.touchedSection!.touchedSectionIndex;
                      if (index < 0 || index >= sortedGroupSets.length) return;
                      onGroupTap(sortedGroupSets[index].key);
                    },
                  ),
                ),
              ),
              IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$totalGroupSets',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Text(
                      'SETS LOGGED',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 9,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Sets by muscle',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 10),
        ...sortedGroupSets.map((entry) {
          final pct = entry.value / totalGroupSets;
          final selected = highlightedGroup == entry.key;
          return GestureDetector(
            onTap: () => onGroupTap(entry.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? (_groupColors[entry.key] ?? Colors.grey).withValues(
                        alpha: 0.11,
                      )
                    : _cardColor,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: selected
                      ? (_groupColors[entry.key] ?? Colors.grey).withValues(
                          alpha: 0.55,
                        )
                      : Colors.white.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: _groupColors[entry.key] ?? Colors.grey,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_groupColors[entry.key] ?? Colors.grey)
                                  .withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formatGrpName(entry.key),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      Text(
                        '${entry.value} sets',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${(pct * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: _groupColors[entry.key] ?? Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation(
                        _groupColors[entry.key] ?? Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.neonYellow.withValues(alpha: 0.16),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${workoutManager.totalWorkouts}',
                      style: const TextStyle(
                        color: AppColors.neonYellow,
                        fontSize: 22,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const Text(
                      'Total Workouts',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$totalGroupSets',
                      style: const TextStyle(
                        color: AppColors.neonCyan,
                        fontSize: 22,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const Text(
                      'Total Sets',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
