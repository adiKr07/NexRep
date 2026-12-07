import 'package:flutter/material.dart';
import 'timer_session.dart';
import 'stopwatch_session.dart';
import '../providers/workout_session.dart';
import 'timer_screen.dart';
import 'stopwatch_screen.dart';
import 'workout_screen.dart';
import '../theme/app_colors.dart';

class MiniSessionBar extends StatelessWidget {
  const MiniSessionBar({super.key});

  String _formatTimer(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatStopwatch(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatWorkout(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        timerSession,
        stopwatchSession,
        workoutSession,
      ]),
      builder: (context, child) {
        Widget? content;

        if (workoutSession.isActive) {
          content = _BarContent(
            icon: Icons.fitness_center,
            label: _formatWorkout(workoutSession.elapsed),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WorkoutScreen()),
            ),
          );
        } else if (timerSession.isActive) {
          content = _BarContent(
            icon: Icons.hourglass_bottom,
            label: _formatTimer(timerSession.remaining),
            isRunning: timerSession.isRunning,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TimerScreen()),
            ),
            onPlayPause: () {
              if (timerSession.isRunning) {
                timerSession.pause();
              } else {
                timerSession.start();
              }
            },
          );
        } else if (stopwatchSession.isActive) {
          content = _BarContent(
            icon: Icons.timer_outlined,
            label: _formatStopwatch(stopwatchSession.elapsed),
            isRunning: stopwatchSession.isRunning,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StopwatchScreen()),
            ),
            onPlayPause: () {
              if (stopwatchSession.isRunning) {
                stopwatchSession.pause();
              } else {
                stopwatchSession.start();
              }
            },
          );
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: content == null
              ? const SizedBox.shrink()
              : Container(
                  key: const ValueKey('mini_bar'),
                  margin: const EdgeInsets.fromLTRB(8, 1, 8, 0),
                  child: IntrinsicWidth(
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(28),
                      child: content,
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _BarContent extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool? isRunning;
  final VoidCallback? onPlayPause;

  const _BarContent({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isRunning,
    this.onPlayPause,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 0, 0, 0),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                fontFeatures: const [FontFeature.tabularFigures()],
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 16),
            if (onPlayPause != null)
              IconButton(
                icon: Icon(
                  isRunning == true ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                ),
                onPressed: onPlayPause,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }
}
