import 'package:flutter/material.dart';

import '../models/workout_mod.dart';
import '../providers/workout_provider.dart';
import '../theme/app_colors.dart';
import 'workout_edit_screen.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final Workout workout;

  const WorkoutDetailScreen({super.key, required this.workout});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  late Workout _workout;

  @override
  void initState() {
    super.initState();
    _workout = widget.workout;
  }

  Future<void> _editWorkout() async {
    final updatedWorkout = await Navigator.push<Workout>(
      context,
      MaterialPageRoute(builder: (_) => WorkoutEditScreen(workout: _workout)),
    );
    if (updatedWorkout != null && mounted) {
      setState(() => _workout = updatedWorkout);
    }
  }

  @override
  Widget build(BuildContext context) {
    final startedAt = _workout.startedAt;
    final endedAt = _workout.endedAt;
    final duration = startedAt == null || endedAt == null
        ? null
        : endedAt.difference(startedAt);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Workout details'),
        actions: [
          TextButton.icon(
            onPressed: _editWorkout,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _WorkoutOverview(workout: _workout, duration: duration),
          const SizedBox(height: 24),
          const Text(
            'Muscle split',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          _MuscleSplit(workout: _workout),
          const SizedBox(height: 24),
          const Text(
            'Exercises and sets',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          if (_workout.exercises.isEmpty)
            const _EmptyCard(message: 'No exercises in this workout.')
          else
            ..._workout.exercises.map(
              (exercise) => _ExerciseDetailCard(exercise: exercise),
            ),
        ],
      ),
    );
  }
}

class _WorkoutOverview extends StatelessWidget {
  final Workout workout;
  final Duration? duration;

  const _WorkoutOverview({required this.workout, required this.duration});

  String _durationText(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${duration.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final startedAt = workout.startedAt;
    final endedAt = workout.endedAt;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            MaterialLocalizations.of(context).formatFullDate(workout.date),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            startedAt != null && endedAt != null
                ? '${TimeOfDay.fromDateTime(startedAt).format(context)} – '
                      '${TimeOfDay.fromDateTime(endedAt).format(context)}'
                : 'Workout session',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w400,
            ),
          ),
          if (duration != null) ...[
            const SizedBox(height: 5),
            Text(
              _durationText(duration!),
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 22,
            runSpacing: 12,
            children: [
              _OverviewMetric(
                label: 'Exercises',
                value: '${workout.exercises.length}',
              ),
              _OverviewMetric(label: 'Sets', value: '${workout.totalSets}'),
              _OverviewMetric(label: 'Reps', value: '${workout.totalReps}'),
              _OverviewMetric(
                label: 'Volume',
                value: '${workout.totalVolume.toStringAsFixed(0)} kg',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  final String label;
  final String value;

  const _OverviewMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          color: AppColors.neonYellow,
          fontWeight: FontWeight.w400,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        label,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
      ),
    ],
  );
}

class _MuscleSplit extends StatelessWidget {
  final Workout workout;

  const _MuscleSplit({required this.workout});

  @override
  Widget build(BuildContext context) {
    final volumes = workoutManager.getWorkoutMuscleVolumes(workout);
    final hasVolume = volumes.values.any((volume) => volume > 0);
    final values = hasVolume
        ? volumes
        : {
            for (final entry
                in workoutManager.getWorkoutMuscleSetCounts(workout).entries)
              entry.key: entry.value.toDouble(),
          };
    final entries = values.entries.where((entry) => entry.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<double>(0, (sum, entry) => sum + entry.value);

    if (entries.isEmpty || total == 0) {
      return const _EmptyCard(
        message: 'Add sets to see the muscle contribution for this workout.',
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasVolume ? 'Contribution by volume' : 'Contribution by sets',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ...entries.map((entry) {
            final share = entry.value / total;
            return Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _label(entry.key.name),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      Text(
                        hasVolume
                            ? '${entry.value.toStringAsFixed(0)} kg · '
                                  '${(share * 100).round()}%'
                            : '${entry.value.toStringAsFixed(0)} sets · '
                                  '${(share * 100).round()}%',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: share,
                      minHeight: 8,
                      backgroundColor: AppColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.neonYellow,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _label(String name) => '${name[0].toUpperCase()}${name.substring(1)}';
}

class _ExerciseDetailCard extends StatelessWidget {
  final ExerciseEntry exercise;

  const _ExerciseDetailCard({required this.exercise});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fitness_center, color: AppColors.neonYellow),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  exercise.exerciseName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Text(
                '${exercise.sets.length} sets',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (exercise.sets.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...List.generate(exercise.sets.length, (index) {
              final set = exercise.sets[index];
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        'Set ${index + 1}',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    Text(
                      '${set.weight.toStringAsFixed(set.weight % 1 == 0 ? 0 : 1)} kg',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${set.reps} reps',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;

  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(message, style: const TextStyle(color: AppColors.textMuted)),
  );
}
