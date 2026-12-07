import 'package:flutter/material.dart';
import 'home_tab.dart';
import 'workout_tab.dart';
import 'analytics_tab.dart';
import 'pill_nav_bar.dart';
import 'mini_session_bar.dart';
import '../providers/workout_session.dart';
import 'workout_status_banner.dart';
import 'workout_screen.dart';
import 'stopwatch_screen.dart';
import 'timer_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _selectedIndex = 0;

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: workoutSession,
          builder: (context, _) {
            final activeWorkout = workoutSession.activeWorkout;

            return Column(
              children: [
                if (activeWorkout != null)
                  WorkoutStatusBanner(
                    workout: activeWorkout,
                    elapsed: workoutSession.elapsed,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WorkoutScreen()),
                    ),
                    onTimerTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TimerScreen()),
                    ),
                    onStopwatchTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StopwatchScreen(),
                      ),
                    ),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      IndexedStack(
                        index: _selectedIndex,
                        children: const [
                          HomeTab(),
                          WorkoutTab(),
                          AnalyticsScreen(),
                        ],
                      ),
                      if (activeWorkout == null)
                        const Align(
                          alignment: Alignment.topCenter,
                          child: MiniSessionBar(),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: PillNavBar(
        currentIndex: _selectedIndex,
        onTabSelected: _onTabSelected,
      ),
    );
  }
}
