import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../exerciselist.dart';
import '../models/workout_mod.dart';
import '../providers/workout_session.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/decimal_input_formatter.dart';
import '../widgets/meme_overlay.dart';
import 'stopwatch_screen.dart';
import 'timer_screen.dart';
import 'workout_status_banner.dart';
import '../models/exercise_type.dart';
import '../providers/workout_provider.dart';

final Set<String> _shownMemes = {};

// const double _setVolumeCelebrationThresholdKg = 1000;
const String _setVolumeCelebrationImage1 =
    'assets/images/gaymeme.jpg';
const String _setVolumeCelebrationImage2 =
    'assets/images/councilapproves.jpg';

const String _setVolumeCelebrationImage3 =
    'assets/images/cat_thumbsup.gif';

const String _setVolumeCelebrationImage4 =
    'assets/images/cat-explosion.gif';

enum _WorkoutTool { timer, stopwatch }

extension on WorkoutSetType {
  String get label => switch (this) {
    WorkoutSetType.warmUp => 'Warm Up Set',
    WorkoutSetType.normal => 'Normal Set',
    WorkoutSetType.failure => 'Failure Set',
    WorkoutSetType.drop => 'Drop Set',
  };

  String get marker => switch (this) {
    WorkoutSetType.warmUp => 'W',
    WorkoutSetType.normal => '',
    WorkoutSetType.failure => 'F',
    WorkoutSetType.drop => 'D',
  };

  Color get accent => switch (this) {
    WorkoutSetType.warmUp => AppColors.neonOrange,
    WorkoutSetType.normal => AppColors.textSecondary,
    WorkoutSetType.failure => const Color(0xFFFF5A5F),
    WorkoutSetType.drop => AppColors.neonCyan,
  };
}

final Map<String, String> _exerciseImagePaths = {
  for (final exercises in eachMuscleExercises.values)
    for (final exercise in exercises) exercise.label: exercise.imagePath,
};

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(workoutSession.startWorkout());
      }
    });
  }

  Future<void> _addExercise() async {
    final activeWorkout = workoutSession.activeWorkout;
    if (activeWorkout == null) return;

    final exercise = await AppBottomSheet.showContent<Exerciselist>(
      context,
      title: 'Choose an exercise',
      builder: (context) => _ExercisePicker(
        existingExerciseNames: activeWorkout.exercises
            .map((entry) => entry.exerciseName)
            .toSet(),
      ),
    );
    if (exercise != null) {
      await workoutSession.addExercise(exercise.label);
    }
  }

  Future<void> _finishWorkout() async {
    final workout = workoutSession.activeWorkout;
    if (workout == null) return;

    final shouldFinish = await AppBottomSheet.confirm(
      context,
      title: 'Finish workout?',
      message:
          'Save ${workout.exercises.length} exercises and '
          '${workout.totalSets} sets to your workout history?',
      cancelLabel: 'Keep working out',
      confirmLabel: 'Finish workout',
    );
    if (shouldFinish != true || !mounted) return;

    try {
      final completedWorkout = await workoutSession.finishWorkout();
      if (completedWorkout != null && mounted) {
        Navigator.pop(context);
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'workout screen',
          context: ErrorDescription('while finishing a workout'),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this workout. Try again.'),
          ),
        );
      }
    }
  }

  Future<void> _openWorkoutTools() async {
    final selectedTool = await showModalBottomSheet<_WorkoutTool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.hourglass_bottom_rounded,
                color: AppColors.neonYellow,
              ),
              title: const Text('Timer'),
              subtitle: const Text('Set a countdown for your workout'),
              onTap: () => Navigator.pop(context, _WorkoutTool.timer),
            ),
            ListTile(
              leading: const Icon(
                Icons.timer_outlined,
                color: AppColors.neonYellow,
              ),
              title: const Text('Stopwatch'),
              subtitle: const Text('Track elapsed time'),
              onTap: () => Navigator.pop(context, _WorkoutTool.stopwatch),
            ),
          ],
        ),
      ),
    );

    if (!mounted || selectedTool == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => selectedTool == _WorkoutTool.timer
            ? const TimerScreen()
            : const StopwatchScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: workoutSession,
      builder: (context, _) {
        final workout = workoutSession.activeWorkout;
        final startedAt = workoutSession.startedAt;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            title: const Text('Log Workout'),
            actions: [
              IconButton(
                tooltip: 'Timer and stopwatch',
                onPressed: () => unawaited(_openWorkoutTools()),
                icon: const Icon(Icons.schedule_rounded),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton(
                  onPressed: workout == null ? null : _finishWorkout,
                  child: const Text('Finish'),
                ),
              ),
            ],
          ),
          body: workout == null || startedAt == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    WorkoutStatusBanner(
                      workout: workout,
                      elapsed: workoutSession.elapsed,
                      onTimerTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TimerScreen(),
                        ),
                      ),
                      onStopwatchTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StopwatchScreen(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: workout.exercises.isEmpty
                          ? const _EmptyWorkout()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                12,
                              ),
                              itemCount: workout.exercises.length,
                              itemBuilder: (context, index) {
                                final exercise = workout.exercises[index];
                                return _ExerciseCard(
                                  key: ValueKey(exercise.exerciseName),
                                  exercise: exercise,
                                  imagePath:
                                      _exerciseImagePaths[exercise
                                          .exerciseName],
                                  onAddSet: () => unawaited(
                                    workoutSession.addSet(exercise),
                                  ),
                                  onRemove: () => unawaited(
                                    workoutSession.removeExercise(exercise),
                                  ),
                                );
                              },
                            ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _addExercise,
                            icon: const Icon(Icons.add),
                            label: const Text('Add exercise'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _EmptyWorkout extends StatelessWidget {
  const _EmptyWorkout();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.fitness_center_rounded,
              color: AppColors.neonYellow,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text('Get started', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Add an exercise to start your workout.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final ExerciseEntry exercise;
  final String? imagePath;
  final VoidCallback onAddSet;
  final VoidCallback onRemove;

  const _ExerciseCard({
    super.key,
    required this.exercise,
    required this.imagePath,
    required this.onAddSet,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ExerciseThumbnail(imagePath: imagePath),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    exercise.exerciseName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove exercise',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                  color: AppColors.textMuted,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 36,
                    height: 36,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 2),
            if (exercise.sets.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 6, 44, 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        'SET',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final (i, title) in switch (kindOf(exercise.exerciseName)) {
                      ExerciseKind.weighted => ['WEIGHT', 'REPS'],
                      ExerciseKind.assisted => ['ASSIST', 'REPS'],
                      ExerciseKind.repsOnly => ['REPS'],
                      ExerciseKind.timed => ['MIN', 'SEC'],
                    }.indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(width: 34),
                  ],
                ),
              ),
            ...exercise.sets.asMap().entries.map(
              (entry) => _SetEditor(
                key: ValueKey(entry.value),
                index: entry.key,
                exercise: exercise,
                set: entry.value,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onAddSet,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add set'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseThumbnail extends StatelessWidget {
  final String? imagePath;

  const _ExerciseThumbnail({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    if (path == null) {
      return const SizedBox(
        width: 48,
        height: 48,
        child: Icon(Icons.fitness_center, color: AppColors.neonYellow),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        path,
        width: 48,
        height: 48,
        cacheWidth: 96,
        cacheHeight: 96,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _SetTypeMarker extends StatelessWidget {
  final String text;
  final Color color;

  const _SetTypeMarker({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 17,
          fontWeight: FontWeight.w300,
        ),
      ),
    );
  }
}

class _SetEditor extends StatefulWidget {
  final int index;
  final ExerciseEntry exercise;
  final WorkoutSet set;

  const _SetEditor({
    super.key,
    required this.index,
    required this.exercise,
    required this.set,
  });

  @override
  State<_SetEditor> createState() => _SetEditorState();
}

class _SetEditorState extends State<_SetEditor> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  ExerciseKind get _kind => kindOf(widget.exercise.exerciseName);
  late final _minController = TextEditingController(
      text: widget.set.seconds < 60 ? '' : '${widget.set.seconds ~/ 60}');
  late final _secController = TextEditingController(
      text: widget.set.seconds % 60 == 0 ? '' : '${widget.set.seconds % 60}');

  Widget _field(TextEditingController c, String suffix, {bool decimal = false}) {
    return Expanded(
      child: TextField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          decimal ? decimalInputFormatter : FilteringTextInputFormatter.digitsOnly
        ],
        onChanged: (_) => _saveValues(),
        decoration: InputDecoration(
            hintText: '0', suffixText: suffix, isDense: true),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: widget.set.weight == 0 ? '' : widget.set.weight.toString(),
    );
    _repsController = TextEditingController(
      text: widget.set.reps == 0 ? '' : widget.set.reps.toString(),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  void _saveValues() {
    unawaited(
      workoutSession.updateSet(
        widget.exercise,
        widget.set,
        reps: int.tryParse(_repsController.text) ?? 0,
        weight: double.tryParse(_weightController.text) ?? 0,
        seconds: (int.tryParse(_minController.text) ?? 0) * 60 +
        (int.tryParse(_secController.text) ?? 0),
      ),
    );
  }

  Future<void> _selectSetType() async {
    final selectedType = await AppBottomSheet.show<WorkoutSetType>(
      context,
      title: 'Select Set Type',
      singleSelect: true,
      selectedValue: widget.set.type,
      options: [
        for (final type in WorkoutSetType.values)
          AppSheetOption<WorkoutSetType>(
            icon: Icons.fitness_center_rounded,
            label: type.label,
            subtitle: switch (type) {
              WorkoutSetType.warmUp => 'A lighter set to prepare',
              WorkoutSetType.normal => 'A regular working set',
              WorkoutSetType.failure => 'Taken to muscular failure',
              WorkoutSetType.drop => 'Reduce weight and continue',
            },
            value: type,
            leading: _SetTypeMarker(
              text: type.marker.isEmpty ? '${widget.index + 1}' : type.marker,
              color: type.accent,
            ),
          ),
        AppSheetOption<WorkoutSetType>(
          icon: Icons.delete_outline_rounded,
          label: 'Remove Set',
          isDestructive: true,
          onTap: () => workoutSession.removeSet(widget.exercise, widget.set),
          leading: const Icon(
            Icons.delete_outline_rounded,
            color: Colors.redAccent,
            size: 24,
          ),
        ),
      ],
    );

    if (!mounted || selectedType == null || selectedType == widget.set.type) {
      return;
    }
    await workoutSession.updateSetType(
      widget.exercise,
      widget.set,
      selectedType,
    );
  }

  Future<void> _toggleCompletion() async {
    final wasCompleted = widget.set.isCompleted;
    await workoutSession.toggleSetCompletion(widget.exercise, widget.set);
    if (!mounted || wasCompleted || !widget.set.isCompleted) return;

    final (value, limits) =
    memeScale(widget.exercise.exerciseName, widget.set);
    var tier = limits.indexWhere((limit) => value < limit);
    if (tier == -1) tier = 3;

    final key = '${workoutSession.startedAt}|${widget.exercise.exerciseName}|$tier';
    if (!_shownMemes.add(key)) return;

    const images = [
      _setVolumeCelebrationImage1,
      _setVolumeCelebrationImage2,
      _setVolumeCelebrationImage3,
      _setVolumeCelebrationImage4,
    ];
    unawaited(showMemeOverlay(context, imageAsset: images[tier]));
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = widget.set.isCompleted;
    final pr = isPr(
      _kind,
      widget.set,
      widget.exercise.sets,
      workoutManager
          .getHistoryForExercise(widget.exercise.exerciseName)
          .map((row) => row.set),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: pr
            ? const Color(0x40FFD700)
            : isCompleted ? AppColors.setCompleted : Colors.transparent,
        border: Border.all(
            color: pr ? const Color(0xFFFFD700) : Colors.transparent),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Tooltip(
            message: 'Set ${widget.index + 1} type: ${widget.set.type.label}',
            child: Material(
              color: Color.alphaBlend(
                widget.set.type.accent.withValues(alpha: 0.18),
                AppColors.surfaceHigh,
              ),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: _selectSetType,
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 36,
                  height: 34,
                  child: Center(
                    child: Text(
                      widget.set.type == WorkoutSetType.normal
                          ? '${widget.index + 1}'
                          : widget.set.type.marker,
                      style: TextStyle(
                            color: widget.set.type.accent,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (_kind == ExerciseKind.timed) ...[
            _field(_minController, 'min'),
            const SizedBox(width: 12),
            _field(_secController, 'sec'),
          ] else ...[
            if (_kind != ExerciseKind.repsOnly) ...[
              _field(_weightController, 'kg', decimal: true),
              const SizedBox(width: 12),
            ],
            _field(_repsController, 'reps'),
          ],
          IconButton(
            tooltip: isCompleted ? 'Mark set incomplete' : 'Mark set done',
            onPressed: () => unawaited(_toggleCompletion()),
            icon: Icon(
              isCompleted ? Icons.check_rounded : Icons.check,
              size: 20,
            ),
            color: isCompleted
                ? AppColors.setCompletedAccent
                : AppColors.textMuted,
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: 'Remove set',
            onPressed: () => unawaited(
              workoutSession.removeSet(widget.exercise, widget.set),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: AppColors.textMuted,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ExercisePicker extends StatefulWidget {
  final Set<String> existingExerciseNames;

  const _ExercisePicker({required this.existingExerciseNames});

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final TextEditingController _searchController = TextEditingController();
  final Set<MuscleGrps> _expandedGroups = {};
  bool _isSearchOpen = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _isSearchOpen = !_isSearchOpen;
      _query = '';
      _searchController.clear();
    });
  }

  List<MapEntry<MuscleGrps, Exerciselist>> get _searchResults {
    final normalizedQuery = _query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return const [];

    return eachMuscleExercises.entries
        .expand(
          (group) =>
              group.value.map((exercise) => MapEntry(group.key, exercise)),
        )
        .where(
          (entry) => entry.value.label.toLowerCase().contains(normalizedQuery),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height * 0.7;

        return SizedBox(
          height: contentHeight,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _isSearchOpen
                          ? TextField(
                              controller: _searchController,
                              autofocus: true,
                              onChanged: (value) =>
                                  setState(() => _query = value),
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: 'Search exercise name',
                                isDense: true,
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                            )
                          : const Text(
                              'Choose by muscle group',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                    ),
                    IconButton(
                      tooltip: _isSearchOpen
                          ? 'Close search'
                          : 'Search exercises',
                      onPressed: _toggleSearch,
                      icon: Icon(_isSearchOpen ? Icons.close : Icons.search),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isSearchOpen
                    ? _buildSearchResults()
                    : _buildMuscleGroups(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMuscleGroups() => ListView.builder(
    itemCount: MuscleGrps.values.length,
    itemBuilder: (context, index) {
      final group = MuscleGrps.values[index];
      final exercises = eachMuscleExercises[group] ?? [];
      final isExpanded = _expandedGroups.contains(group);

      return Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 24),
          childrenPadding: EdgeInsets.zero,
          title: Text(
            _groupLabel(group),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w300,
            ),
          ),
          onExpansionChanged: (expanded) {
            setState(() {
              if (expanded) {
                _expandedGroups.add(group);
              } else {
                _expandedGroups.remove(group);
              }
            });
          },
          children: isExpanded
              ? exercises
                    .map(
                      (exercise) => _exerciseOption(exercise, subtitle: null),
                    )
                    .toList()
              : const [],
        ),
      );
    },
  );

  Widget _buildSearchResults() {
    final results = _searchResults;
    if (_query.trim().isEmpty) {
      return const Center(
        child: Text(
          'Search by exercise name',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    if (results.isEmpty) {
      return const Center(
        child: Text(
          'No exercises found',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) => _exerciseOption(
        results[index].value,
        subtitle: _groupLabel(results[index].key),
      ),
    );
  }

  Widget _exerciseOption(Exerciselist exercise, {required String? subtitle}) {
    final alreadyAdded = widget.existingExerciseNames.contains(exercise.label);
    final tile = AppSheetTile(
      icon: Icons.fitness_center,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          exercise.imagePath,
          width: 52,
          height: 52,
          cacheWidth: 104,
          cacheHeight: 104,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const SizedBox(
            width: 52,
            height: 52,
            child: ColoredBox(
              color: AppColors.surface,
              child: Icon(Icons.fitness_center, color: AppColors.neonYellow),
            ),
          ),
        ),
      ),
      label: exercise.label,
      subtitle: subtitle,
      trailing: Icon(
        alreadyAdded ? Icons.check_rounded : Icons.add_rounded,
        color: AppColors.neonYellow,
      ),
      onTap: () => Navigator.pop(context, exercise),
    );

    return Column(
      children: [
        if (alreadyAdded)
          IgnorePointer(child: Opacity(opacity: 0.55, child: tile))
        else
          tile,
        Divider(
          height: 1,
          thickness: 1,
          indent: 24,
          endIndent: 24,
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ],
    );
  }

  String _groupLabel(MuscleGrps group) {
    final name = group.name;
    return '${name[0].toUpperCase()}${name.substring(1)}';
  }
}
