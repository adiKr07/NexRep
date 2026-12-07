import 'package:flutter/material.dart';

import '../providers/workout_session.dart';
import 'stopwatch.dart';
import 'workout_status_banner.dart';

class StopwatchScreen extends StatelessWidget {
  const StopwatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stopwatch'), centerTitle: true),
      body: AnimatedBuilder(
        animation: workoutSession,
        builder: (context, _) {
          final workout = workoutSession.activeWorkout;
          return Column(
            children: [
              if (workout != null)
                WorkoutStatusBanner(
                  workout: workout,
                  elapsed: workoutSession.elapsed,
                  onTap: () => Navigator.pop(context),
                ),
              const Expanded(child: Center(child: StopwatchWidget())),
            ],
          );
        },
      ),
    );
  }
}
