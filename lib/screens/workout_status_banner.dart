import 'package:flutter/material.dart';

import '../models/workout_mod.dart';
import '../theme/app_colors.dart';
import '../widgets/featured_panel.dart';
import 'stopwatch_session.dart';
import 'timer_session.dart';

class WorkoutStatusBanner extends StatelessWidget {
  final Workout workout;
  final Duration elapsed;
  final VoidCallback? onTap;
  final VoidCallback? onTimerTap;
  final VoidCallback? onStopwatchTap;

  const WorkoutStatusBanner({
    super.key,
    required this.workout,
    required this.elapsed,
    this.onTap,
    this.onTimerTap,
    this.onStopwatchTap,
  });

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  String _formatToolDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _formatVolume(double volume) {
    if (volume >= 1000) return '${(volume / 1000).toStringAsFixed(1)}k kg';
    return '${volume.toStringAsFixed(0)} kg';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([timerSession, stopwatchSession]),
      builder: (context, _) {
        final toolStatus = timerSession.isActive || timerSession.isFinished
            ? _ToolStatusLine(
                icon: Icons.hourglass_bottom_rounded,
                label: timerSession.isFinished
                    ? 'Timer · Finished'
                    : timerSession.isRunning
                    ? 'Timer · Running'
                    : 'Timer · Paused',
                value: _formatToolDuration(timerSession.remaining),
                onTap: onTimerTap,
              )
            : stopwatchSession.isActive
            ? _ToolStatusLine(
                icon: Icons.timer_outlined,
                label: stopwatchSession.isRunning
                    ? 'Stopwatch · Running'
                    : 'Stopwatch · Paused',
                value: _formatToolDuration(stopwatchSession.elapsed),
                onTap: onStopwatchTap,
              )
            : null;

        return FeaturedPanel(
          padding: EdgeInsets.zero,
          borderRadius: 0,
          accent: AppColors.neonYellow,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.fitness_center,
                            color: AppColors.neonYellow,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'WORKOUT IN PROGRESS',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          Text(
                            _formatDuration(elapsed),
                            style: const TextStyle(
                              color: AppColors.neonYellow,
                              fontSize: 19,
                              fontWeight: FontWeight.w400,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _WorkoutMetric(
                            label: 'VOLUME',
                            value: _formatVolume(workout.totalVolume),
                          ),
                          _WorkoutMetric(
                            label: 'EXERCISES',
                            value: '${workout.exercises.length}',
                          ),
                          _WorkoutMetric(
                            label: 'SETS',
                            value: '${workout.totalSets}',
                          ),
                          _WorkoutMetric(
                            label: 'REPS',
                            value: '${workout.totalReps}',
                          ),
                        ],
                      ),
                      if (toolStatus != null) ...[
                        const SizedBox(height: 10),
                        toolStatus,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToolStatusLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _ToolStatusLine({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.neonYellow),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.neonYellow,
                  fontFeatures: [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutMetric extends StatelessWidget {
  final String label;
  final String value;

  const _WorkoutMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 9,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
