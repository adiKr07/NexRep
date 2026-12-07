import 'package:flutter/material.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'exercise_library_analytics_screen.dart';
import 'charts_screen.dart';
import '../theme/app_colors.dart';
import '../providers/body_weight_tracker.dart';
import '../widgets/featured_panel.dart';
import 'pill_nav_bar.dart';
import 'body_weight_screen.dart';

const Color _cardColor = AppColors.surface;

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  // static const Color _cardColor = Color(0xFF1C1C1E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Analytics',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([workoutManager, bodyWeightTracker]),
        builder: (context, _) => ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            PillNavBar.contentBottomPadding(context),
          ),
          children: [
            _AnalyticsHero(
              workoutCount: workoutManager.totalWorkouts,
              totalVolume: workoutManager.totalVolume,
            ),
            const SizedBox(height: 22),
            const _SectionHeading(title: 'All-time stats'),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.7,
              children: [
                _StatTile(
                  label: 'Total Workouts',
                  value: workoutManager.totalWorkouts.toString(),
                  unit: '',
                  icon: Icons.event_available_rounded,
                  accent: AppColors.neonYellow,
                ),
                _StatTile(
                  label: 'Total Sets',
                  value: workoutManager.totalSets.toString(),
                  unit: '',
                  icon: Icons.format_list_numbered_rounded,
                  accent: AppColors.statAccent2,
                ),
                _StatTile(
                  label: 'Total Reps',
                  value: workoutManager.totalReps.toString(),
                  unit: '',
                  icon: Icons.repeat_rounded,
                  accent: AppColors.statAccent3,
                ),
                _StatTile(
                  label: 'Total Volume',
                  value: workoutManager.totalVolume.toStringAsFixed(0),
                  unit: 'kg',
                  icon: Icons.stacked_bar_chart_rounded,
                  accent: AppColors.statAccent4,
                ),
              ],
            ),

            const SizedBox(height: 12),
            const _SectionHeading(title: 'Explore your progress'),
            const SizedBox(height: 12),

            _NavCard(
              icon: Icons.monitor_weight_outlined,
              title: 'Body weight trend',
              subtitle: bodyWeightTracker.latestEntry == null
                  ? 'Log weigh-ins and track your trend'
                  : '${bodyWeightTracker.latestEntry!.weightKg.toStringAsFixed(1)} kg latest · '
                        '${bodyWeightTracker.entries.length} weigh-ins',
              accent: AppColors.neonCyan,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BodyWeightScreen()),
                );
              },
            ),
            const SizedBox(height: 12),
            _NavCard(
              icon: Icons.fitness_center_rounded,
              title: 'Exercise library',
              subtitle: 'GIF previews and stats for every movement',
              accent: AppColors.neonYellow,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExerciseLibraryAnalyticsScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _NavCard(
              icon: Icons.insert_chart_rounded,
              title: 'View charts',
              subtitle: 'Volume trends and muscle-group breakdown',
              accent: AppColors.statAccent2,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChartsScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsHero extends StatelessWidget {
  final int workoutCount;
  final double totalVolume;

  const _AnalyticsHero({required this.workoutCount, required this.totalVolume});

  @override
  Widget build(BuildContext context) {
    final averageVolume = workoutCount == 0 ? 0.0 : totalVolume / workoutCount;

    return FeaturedPanel(
      padding: const EdgeInsets.all(20),
      borderRadius: 26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR TRAINING, DECODED',
            style: TextStyle(
              color: AppColors.neonYellow,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total volume lifted',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${totalVolume.toStringAsFixed(0)} kg',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 32,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.neonYellow.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: AppColors.neonYellow,
                  size: 26,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(
                icon: Icons.fitness_center_rounded,
                label: '$workoutCount workouts',
              ),
              _HeroPill(
                icon: Icons.speed_rounded,
                label: '${averageVolume.toStringAsFixed(0)} kg avg/session',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.neonYellow),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w400,
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _cardColor,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent.withValues(alpha: 0.24)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accent, size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: accent, size: 20),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: accent, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            unit.isEmpty ? value : '$value $unit',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
