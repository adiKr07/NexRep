import 'package:flutter/material.dart';

import '../models/workout_mod.dart';
import '../theme/app_colors.dart';

class WorkoutSummaryCard extends StatelessWidget {
  final Workout workout;
  final VoidCallback onTap;

  const WorkoutSummaryCard({
    super.key,
    required this.workout,
    required this.onTap,
  });

  String _timeLabel(DateTime dateTime, BuildContext context) =>
      TimeOfDay.fromDateTime(dateTime).format(context);

  String _durationLabel(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${duration.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final startedAt = workout.startedAt;
    final endedAt = workout.endedAt;
    final duration = startedAt == null || endedAt == null
        ? null
        : endedAt.difference(startedAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.neonYellow,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        startedAt != null && endedAt != null
                            ? '${_timeLabel(startedAt, context)} – '
                                  '${_timeLabel(endedAt, context)}'
                            : 'Workout session',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    if (duration != null)
                      Text(
                        _durationLabel(duration),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _SummaryMetric(
                      label: 'Exercises',
                      value: '${workout.exercises.length}',
                    ),
                    _SummaryMetric(
                      label: 'Sets',
                      value: '${workout.totalSets}',
                    ),
                    _SummaryMetric(
                      label: 'Reps',
                      value: '${workout.totalReps}',
                    ),
                    _SummaryMetric(
                      label: 'Volume',
                      value: '${workout.totalVolume.toStringAsFixed(0)} kg',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.neonYellow,
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
      ],
    );
  }
}
