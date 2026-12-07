import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../models/workout_mod.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_sheet.dart';

class WorkoutSummaryCard extends StatelessWidget {
  final Workout workout;
  final VoidCallback onTap;
  final Future<void> Function() onDelete;

  const WorkoutSummaryCard({
    super.key,
    required this.workout,
    required this.onTap,
    required this.onDelete,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await AppBottomSheet.confirm(
      context,
      title: 'Delete entire workout?',
      message:
          'This will permanently delete this workout, including all its '
          'exercises and sets. This action cannot be undone.',
      confirmLabel: 'Delete workout',
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await onDelete();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'workout history',
          context: ErrorDescription('while deleting a workout'),
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this workout.')),
      );
    }
  }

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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    IconButton(
                      tooltip: 'Delete workout',
                      onPressed: () => _confirmDelete(context),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      color: AppColors.textMuted,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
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
