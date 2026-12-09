import 'package:flutter/material.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/providers/workout_session.dart';
import '../theme/app_colors.dart';
import '../widgets/featured_panel.dart';
import 'pill_nav_bar.dart';
import 'workout_screen.dart';
import 'workout_detail_screen.dart';
import 'workout_summary_card.dart';
import '../services/export_service.dart';
import '../services/import_service.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([workoutSession, workoutManager]),
      builder: (context, _) {
        final todayWorkouts = workoutManager.getWorkoutsForDate(DateTime.now());
        final todaysExercises = todayWorkouts
            .expand((workout) => workout.exercises)
            .toList();

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            title: Text(
              _greeting(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w400,
              ),
            ),
            centerTitle: true,
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                tooltip: 'More',
                onSelected: (value) async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    if (value == 'export') {
                      await exportWorkoutsCsv();
                    } else {
                      final result = await importWorkoutsCsv();
                      if (result == null) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            result.addedSets == 0
                                ? 'Nothing new to import.'
                                : 'Imported ${result.addedSets} sets'
                                      '${result.skippedRows > 0 ? ' (${result.skippedRows} rows skipped)' : ''}.',
                          ),
                        ),
                      );
                    }
                  } on FormatException catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text(e.message)));
                  } catch (_) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Something went wrong.')),
                    );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'export',
                    child: Text('Export data (CSV)'),
                  ),
                  PopupMenuItem(
                    value: 'import',
                    child: Text('Import data (CSV)'),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              PillNavBar.contentBottomPadding(context),
            ),
            children: [
              // ---- Today's snapshot ----
              FeaturedPanel(
                padding: const EdgeInsets.all(18),
                borderRadius: 18,
                child: Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'Today',
                        value: '${todaysExercises.length}',
                        unit: todaysExercises.length == 1
                            ? 'exercise'
                            : 'exercises',
                      ),
                    ),
                    Container(width: 1, height: 36, color: AppColors.divider),
                    Expanded(
                      child: _MiniStat(
                        label: 'All Time',
                        value: '${workoutManager.totalWorkouts}',
                        unit: 'workouts',
                      ),
                    ),
                    Container(width: 1, height: 36, color: AppColors.divider),
                    Expanded(
                      child: _MiniStat(
                        label: 'Volume',
                        value: workoutManager.totalVolume >= 1000
                            ? '${(workoutManager.totalVolume / 1000).toStringAsFixed(1)}k'
                            : workoutManager.totalVolume.toStringAsFixed(0),
                        unit: 'kg',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Material(
                color: workoutSession.isActive
                    ? AppColors.surface
                    : AppColors.neonYellow,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: workoutSession.isActive
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const WorkoutScreen(),
                            ),
                          );
                        },
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add,
                          color: workoutSession.isActive
                              ? AppColors.textMuted
                              : Colors.black,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          workoutSession.isActive
                              ? 'Workout in progress'
                              : 'Log New Workout',
                          style: TextStyle(
                            color: workoutSession.isActive
                                ? AppColors.textMuted
                                : Colors.black,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              if (todayWorkouts.isNotEmpty) ...[
                const Text(
                  "Today's sessions",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const SizedBox(height: 10),
                ...todayWorkouts.reversed.map(
                  (workout) => WorkoutSummaryCard(
                    workout: workout,
                    onDelete: () => workoutManager.deleteWorkout(workout),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutDetailScreen(workout: workout),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              const SizedBox(height: 24),
              Center(
                child: Text(
                  'More features coming soon!',
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.neonYellow,
            fontSize: 20,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 2),
        Text(unit, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }
}
