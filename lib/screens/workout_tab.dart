import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import '../exerciselist.dart';
import '../models/workout_mod.dart';
import '../theme/app_colors.dart';
import 'workout_detail_screen.dart';
import 'workout_edit_screen.dart';
import 'pill_nav_bar.dart';
import 'workout_summary_card.dart';
import '../widgets/meme_overlay.dart';

const String _futureDateTrollImage = 'assets/images/dogclap.gif';
bool _isFutureDate(DateTime date) =>
    DateUtils.dateOnly(date).isAfter(DateUtils.dateOnly(DateTime.now()));

const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const List<String> _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const Map<MuscleGrps, Color> _muscleColors = {
  MuscleGrps.chest: AppColors.neonPink,
  MuscleGrps.back: AppColors.neonCyan,
  MuscleGrps.shoulders: AppColors.neonPurple,
  MuscleGrps.legs: AppColors.neonGreen,
  MuscleGrps.biceps: AppColors.neonOrange,
  MuscleGrps.triceps: AppColors.neonYellow,
  MuscleGrps.forearms: AppColors.neonYellowDim,
};
const Map<MuscleGrps, Color> _selectedDayMuscleColors = {
  MuscleGrps.chest: Color(0xFF7F1D69),
  MuscleGrps.back: Color(0xFF005E73),
  MuscleGrps.shoulders: Color(0xFF512DA8),
  MuscleGrps.legs: Color(0xFF006B35),
  MuscleGrps.biceps: Color(0xFF7A3F00),
  MuscleGrps.triceps: Color(0xFF374500),
  MuscleGrps.forearms: Color(0xFF5C5500),
};
final Map<String, MuscleGrps> _exerciseMuscleGroups = {
  for (final group in eachMuscleExercises.entries)
    for (final exercise in group.value) exercise.label: group.key,
};

class WorkoutTab extends StatefulWidget {
  const WorkoutTab({super.key});

  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> {
  late DateTime selectedDate;
  late DateTime weekStart;

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
    weekStart = _mondayOf(selectedDate);
  }

  DateTime _mondayOf(DateTime date) {
    final cleanDate = DateTime(date.year, date.month, date.day);
    return cleanDate.subtract(Duration(days: cleanDate.weekday - 1));
  }

  void _previousWeek() =>
      setState(() => weekStart = weekStart.subtract(const Duration(days: 7)));
  void _nextWeek() {
    final currentWeek = _mondayOf(DateTime.now());
    if (weekStart.isBefore(currentWeek)) {
      setState(() => weekStart = weekStart.add(const Duration(days: 7)));
    }
  }

  void _selectDate(DateTime date) {
    if (_isFutureDate(date)) {
      _showFutureDateMeme();
      return;
    }
    setState(() => selectedDate = date);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dateKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

  void _showFutureDateMeme() {
    unawaited(
      showMemeOverlay(context, imageAsset: _futureDateTrollImage),
    );
  }

  Future<void> _openFullCalendar() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.9,
        child: _WorkoutCalendarPicker(initialDate: selectedDate),
      ),
    );
    if (picked != null) {
      if (_isFutureDate(picked)) {
        _showFutureDateMeme();
        return;
      }
      setState(() {
        selectedDate = picked;
        weekStart = _mondayOf(picked);
      });
    }
  }

  Future<void> _logWorkout() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutEditScreen(
          workout: Workout(date: selectedDate, exercises: []),
          isNewWorkout: true,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

    @override
    Widget build(BuildContext context) {
        return AnimatedBuilder(
        animation: workoutManager,
        builder: (context, _) => _buildContent(context),
        );
    }

    Widget _buildContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isCurrentWeek = !_mondayOf(DateTime.now()).isAfter(weekStart);

    final workoutsForSelectedDate = workoutManager
        .getWorkoutsForDate(selectedDate)
        .reversed
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout'),
        centerTitle: false,
        actions: [
          Tooltip(
            message: 'Log workout',
            child: TextButton.icon(
              onPressed: _logWorkout,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Log workout'),
            ),
          ),
          IconButton(
            tooltip: 'Open workout calendar',
            icon: const Icon(Icons.calendar_month),
            onPressed: _openFullCalendar,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: PillNavBar.contentBottomPadding(context),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Workout history',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Previous week',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _previousWeek,
                ),
                IconButton(
                  tooltip: 'Next week',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: isCurrentWeek ? null : _nextWeek,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${_monthNames[weekStart.month - 1]} ${weekStart.year}',
              style: textTheme.titleSmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: List.generate(7, (index) {
                  final date = weekStart.add(Duration(days: index));
                  final isSelected = _isSameDay(date, selectedDate);
                  final hasWorkout = workoutManager.workouts.any(
                    (workout) => _isSameDay(workout.date, date),
                  );

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: GestureDetector(
                        key: ValueKey('week-day-${_dateKey(date)}'),
                        onTap: () => _selectDate(date),
                        behavior: HitTestBehavior.opaque,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final desiredWidth = isSelected ? 48.0 : 40.0;
                            final chipWidth =
                                constraints.maxWidth < desiredWidth
                                ? constraints.maxWidth
                                : desiredWidth;
                            return Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeInOut,
                                width: chipWidth,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? colorScheme.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.3,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ]
                                      : [],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedDefaultTextStyle(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      style: TextStyle(
                                        color: isSelected
                                            ? colorScheme.onPrimary
                                            : colorScheme.onSurface.withValues(
                                                alpha: 0.6,
                                              ),
                                        fontSize: 12,
                                      ),
                                      child: Text(_dayLetters[index]),
                                    ),
                                    const SizedBox(height: 4),
                                    AnimatedDefaultTextStyle(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      style: TextStyle(
                                        color: isSelected
                                            ? colorScheme.onPrimary
                                            : colorScheme.onSurface,
                                        fontWeight: FontWeight.w400,
                                        fontSize: isSelected ? 16 : 15,
                                      ),
                                      child: Text('${date.day}'),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: hasWorkout
                                            ? (isSelected
                                                  ? colorScheme.onPrimary
                                                  : colorScheme.primary)
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (workoutsForSelectedDate.isEmpty)
            SizedBox(
              height: 200,
              child: Center(
                child: Text(
                  'No workouts logged on this day',
                  style: textTheme.titleMedium,
                ),
              ),
            )
          else
            ...workoutsForSelectedDate.map(
              (workout) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: WorkoutSummaryCard(
                  key: ValueKey(workout),
                  workout: workout,
                  onDelete: () async {
                    await workoutManager.deleteWorkout(workout);
                    if (mounted) setState(() {});
                  },
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutDetailScreen(workout: workout),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkoutCalendarPicker extends StatefulWidget {
  final DateTime initialDate;

  const _WorkoutCalendarPicker({required this.initialDate});

  @override
  State<_WorkoutCalendarPicker> createState() => _WorkoutCalendarPickerState();
}

class _WorkoutCalendarPickerState extends State<_WorkoutCalendarPicker> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _displayedMonth = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
    );
    _selectedDate = DateUtils.dateOnly(widget.initialDate);
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + offset,
      );
    });
  }

  List<MuscleGrps> _musclesForDate(DateTime date) {
    final groups = <MuscleGrps>{};
    for (final workout in workoutManager.getWorkoutsForDate(date)) {
      for (final exercise in workout.exercises) {
        if (exercise.sets.isEmpty) continue;
        final group = _exerciseMuscleGroups[exercise.exerciseName];
        if (group != null) groups.add(group);
      }
    }
    return groups.toList();
  }

  String _groupLabel(MuscleGrps group) {
    final name = group.name;
    return '${name[0].toUpperCase()}${name.substring(1)}';
  }

  String _dateKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

  void _selectDate(DateTime date) {
    if (_isFutureDate(date)) {
      unawaited(
        showMemeOverlay(context, imageAsset: _futureDateTrollImage),
      );
      return;
    }
    Navigator.pop(context, date);
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final leadingDays = _displayedMonth.weekday - DateTime.monday;
    final calendarCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textMuted,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Workout calendar',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400),
                ),
              ),
              IconButton(
                tooltip: 'Close calendar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      '${_monthNames[_displayedMonth.month - 1]} '
                      '${_displayedMonth.year}',
                      key: ValueKey(_displayedMonth),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final letter in _dayLetters)
                Expanded(
                  child: Center(
                    child: Text(
                      letter,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: calendarCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 48,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (context, index) {
              final day = index - leadingDays + 1;
              if (day < 1 || day > daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(
                _displayedMonth.year,
                _displayedMonth.month,
                day,
              );
              final groups = _musclesForDate(date);
              final hasWorkout = workoutManager
                  .getWorkoutsForDate(date)
                  .isNotEmpty;
              final isSelected = DateUtils.isSameDay(date, _selectedDate);
              final isToday = DateUtils.isSameDay(date, DateTime.now());
              final groupLabels = groups.map(_groupLabel).join(' · ');
              final semanticsLabel = groupLabels.isEmpty
                  ? 'Day $day${hasWorkout ? ', workout logged' : ''}'
                  : 'Day $day, $groupLabels';

              return Tooltip(
                message: groupLabels.isEmpty
                    ? (hasWorkout ? 'Workout logged' : '')
                    : groupLabels,
                child: Semantics(
                  label: semanticsLabel,
                  button: true,
                  selected: isSelected,
                  child: InkWell(
                    key: ValueKey('calendar-day-${_dateKey(date)}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _selectDate(date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.neonYellow
                            : hasWorkout
                            ? (groups.isEmpty
                                  ? AppColors.neonYellowDim.withValues(
                                      alpha: 0.12,
                                    )
                                  : _muscleColors[groups.first]!.withValues(
                                      alpha: 0.13,
                                    ))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.neonYellow
                              : isToday
                              ? AppColors.neonYellow.withValues(alpha: 0.6)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.black
                                  : AppColors.textPrimary,
                              fontWeight: isSelected || isToday
                                  ? FontWeight.w400
                                  : FontWeight.w300,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 14,
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 2,
                              runSpacing: 1,
                              children: [
                                for (final group in groups)
                                  Container(
                                    key: ValueKey('calendar-dot-${group.name}'),
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _selectedDayMuscleColors[group]
                                          : _muscleColors[group],
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (hasWorkout && groups.isEmpty)
                                  Container(
                                    key: const ValueKey('calendar-dot-workout'),
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.surface
                                          : AppColors.neonYellowDim,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
