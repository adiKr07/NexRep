import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../exerciselist.dart';
import '../models/workout_mod.dart';
import '../providers/workout_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/decimal_input_formatter.dart';
import '../models/exercise_type.dart';

final Map<String, String> _historyExerciseImages = {
  for (final exercises in eachMuscleExercises.values)
    for (final exercise in exercises) exercise.label: exercise.imagePath,
};

class WorkoutEditScreen extends StatefulWidget {
  final Workout workout;
  final bool isNewWorkout;

  const WorkoutEditScreen({
    super.key,
    required this.workout,
    this.isNewWorkout = false,
  });

  @override
  State<WorkoutEditScreen> createState() => _WorkoutEditScreenState();
}

class _WorkoutEditScreenState extends State<WorkoutEditScreen> {
  late final Workout _draft;
  bool _isSaving = false;
  bool _includeTime = false;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  @override
  void initState() {
    super.initState();
    _draft = Workout(
      date: widget.workout.date,
      startedAt: widget.workout.startedAt,
      endedAt: widget.workout.endedAt,
      exercises: widget.workout.exercises
          .map(
            (exercise) => ExerciseEntry(
              exerciseName: exercise.exerciseName,
              sets: exercise.sets
                  .map(
                    (set) => WorkoutSet(
                      seconds: set.seconds,
                      reps: set.reps,
                      weight: set.weight,
                      isCompleted: set.isCompleted,
                      type: set.type,
                    ),
                  )
                  .toList(),
            ),
          )
          .toList(),
    );
  }

  Future<void> _addExercise() async {
    final exercise = await AppBottomSheet.showContent<Exerciselist>(
      context,
      title: 'Choose an exercise',
      builder: (context) => _HistoryExercisePicker(
        existingExerciseNames: _draft.exercises
            .map((entry) => entry.exerciseName)
            .toSet(),
      ),
    );
    if (exercise != null && mounted) {
      setState(() {
        _draft.exercises.add(
          ExerciseEntry(exerciseName: exercise.label, sets: [WorkoutSet()]),
        );
      });
    }
  }

  Future<void> _save() async {
    if (widget.isNewWorkout) {
      final hasInvalidSets =
          _draft.exercises.isEmpty ||
          _draft.exercises.any(
            (exercise) =>
                exercise.sets.isEmpty ||
                exercise.sets.any((set) => !isSetFilled(exercise.exerciseName, set)),
          );
      if (hasInvalidSets) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Add exercises and enter reps and weight for each set.',
            ),
          ),
        );
        return;
      }
      if (_includeTime && (_startTime == null || _endTime == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Choose both a start time and an end time.'),
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      if (widget.isNewWorkout) {
        final startAt = _includeTime ? _dateAt(_startTime!) : null;
        var endAt = _includeTime ? _dateAt(_endTime!) : null;
        if (startAt != null && endAt != null && !endAt.isAfter(startAt)) {
          endAt = DateTime(
            endAt.year,
            endAt.month,
            endAt.day + 1,
            endAt.hour,
            endAt.minute,
          );
        }

        final workout = Workout(
          date: DateTime(_draft.date.year, _draft.date.month, _draft.date.day),
          startedAt: startAt,
          endedAt: endAt,
          exercises: _draft.exercises,
        );
        await workoutManager.addCompletedWorkout(workout);
        if (mounted) Navigator.pop(context, workout);
      } else {
        await workoutManager.updateWorkout(widget.workout, _draft);
        if (mounted) Navigator.pop(context, _draft);
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'workout history',
          context: ErrorDescription(
            widget.isNewWorkout
                ? 'while saving a manually logged workout'
                : 'while updating a completed workout',
          ),
        ),
      );
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isNewWorkout
                  ? 'Could not save this workout.'
                  : 'Could not save workout changes.',
            ),
          ),
        );
      }
    }
  }

  DateTime _dateAt(TimeOfDay time) => DateTime(
    _draft.date.year,
    _draft.date.month,
    _draft.date.day,
    time.hour,
    time.minute,
  );

  Future<void> _chooseTime({required bool isStartTime}) async {
    final initialTime = isStartTime
        ? _startTime ?? TimeOfDay.now()
        : _endTime ?? _startTime ?? TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: isStartTime ? 'Workout start time' : 'Workout end time',
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (isStartTime) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Widget _buildOptionalTimeCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Add workout time'),
            value: _includeTime,
            onChanged: (value) => setState(() {
              _includeTime = value;
              if (!value) {
                _startTime = null;
                _endTime = null;
              }
            }),
          ),
          if (_includeTime) ...[
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _chooseTime(isStartTime: true),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(_startTime?.format(context) ?? 'Start time'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _chooseTime(isStartTime: false),
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(_endTime?.format(context) ?? 'End time'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(widget.isNewWorkout ? 'Log workout' : 'Edit workout'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: _WorkoutEditSummary(workout: _draft),
                  ),
                ),
                if (widget.isNewWorkout)
                  SliverToBoxAdapter(child: _buildOptionalTimeCard()),
                if (_draft.exercises.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'Add an exercise to this workout.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final exercise = _draft.exercises[index];
                        return _EditableExerciseCard(
                          key: ObjectKey(exercise),
                          exercise: exercise,
                          imagePath:
                              _historyExerciseImages[exercise.exerciseName],
                          onAddSet: () =>
                              setState(() => exercise.sets.add(WorkoutSet())),
                          onRemoveSet: (set) =>
                              setState(() => exercise.sets.remove(set)),
                          onRemoveExercise: () =>
                              setState(() => _draft.exercises.remove(exercise)),
                        );
                      }, childCount: _draft.exercises.length),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _addExercise,
                  icon: const Icon(Icons.add),
                  label: const Text('Add exercise'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutEditSummary extends StatelessWidget {
  final Workout workout;

  const _WorkoutEditSummary({required this.workout});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.neonYellow.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'WORKOUT DATE',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            MaterialLocalizations.of(context).formatFullDate(workout.date),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${workout.exercises.length} exercises  ·  '
            '${workout.totalSets} sets  ·  '
            '${workout.totalVolume.toStringAsFixed(0)} kg volume',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _EditableExerciseCard extends StatelessWidget {
  final ExerciseEntry exercise;
  final String? imagePath;
  final VoidCallback onAddSet;
  final ValueChanged<WorkoutSet> onRemoveSet;
  final VoidCallback onRemoveExercise;
  // final ExerciseKind kind;

  const _EditableExerciseCard({
    super.key,
    required this.exercise,
    required this.imagePath,
    required this.onAddSet,
    required this.onRemoveSet,
    required this.onRemoveExercise,
    
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: imagePath == null
                      ? const ColoredBox(
                          color: AppColors.background,
                          child: Icon(
                            Icons.fitness_center,
                            color: AppColors.neonYellow,
                          ),
                        )
                      : Image.asset(
                          imagePath!,
                          fit: BoxFit.cover,
                          cacheWidth: 112,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.background,
                            child: Icon(
                              Icons.fitness_center,
                              color: AppColors.neonYellow,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  exercise.exerciseName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove exercise',
                onPressed: onRemoveExercise,
                icon: const Icon(Icons.delete_outline),
                color: AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (exercise.sets.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'No sets yet',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ),
          ...List.generate(exercise.sets.length, (index) {
            final set = exercise.sets[index];
            return _EditableSetRow(
              kind: kindOf(exercise.exerciseName),
              key: ObjectKey(set),
              set: set,
              setNumber: index + 1,
              onRemove: () => onRemoveSet(set),
            );
          }),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onAddSet,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add set'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableSetRow extends StatefulWidget {
  final WorkoutSet set;
  final int setNumber;
  final ExerciseKind kind;
  final VoidCallback onRemove;

  const _EditableSetRow({
    super.key,
    required this.set,
    required this.setNumber,
    required this.kind,
    required this.onRemove,
  });

  @override
  State<_EditableSetRow> createState() => _EditableSetRowState();
}

class _EditableSetRowState extends State<_EditableSetRow> {
  late final _weight = TextEditingController(
      text: widget.set.weight == 0 ? '' : '${widget.set.weight}');
  late final _reps = TextEditingController(
      text: widget.set.reps == 0 ? '' : '${widget.set.reps}');
  late final _min = TextEditingController(
      text: widget.set.seconds < 60 ? '' : '${widget.set.seconds ~/ 60}');
  late final _sec = TextEditingController(
      text: widget.set.seconds % 60 == 0 ? '' : '${widget.set.seconds % 60}');

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    _min.dispose();
    _sec.dispose();
    super.dispose();
  }

  void _saveTime(String _) => widget.set.seconds =
      (int.tryParse(_min.text) ?? 0) * 60 + (int.tryParse(_sec.text) ?? 0);

  Widget _field(TextEditingController c, String label,
      void Function(String) onChanged, {bool decimal = false}) {
    return Expanded(
      child: TextField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          decimal ? decimalInputFormatter : FilteringTextInputFormatter.digitsOnly
        ],
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text('${widget.setNumber}',
                style: const TextStyle(
                    color: AppColors.textMuted, fontWeight: FontWeight.w400)),
          ),
          if (kind == ExerciseKind.timed) ...[
            _field(_min, 'Min', _saveTime),
            const SizedBox(width: 10),
            _field(_sec, 'Sec', _saveTime),
          ] else ...[
            if (kind != ExerciseKind.repsOnly) ...[
              _field(
                _weight,
                kind == ExerciseKind.assisted ? 'Assist (kg)' : 'Weight (kg)',
                (v) => widget.set.weight = double.tryParse(v) ?? 0,
                decimal: true,
              ),
              const SizedBox(width: 10),
            ],
            _field(_reps, 'Reps',
                (v) => widget.set.reps = int.tryParse(v) ?? 0),
          ],
          IconButton(
            tooltip: 'Remove set',
            onPressed: widget.onRemove,
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _HistoryExercisePicker extends StatelessWidget {
  final Set<String> existingExerciseNames;

  const _HistoryExercisePicker({required this.existingExerciseNames});

  @override
  Widget build(BuildContext context) {
    final groups = eachMuscleExercises.entries
        .map(
          (entry) => MapEntry(
            entry.key,
            entry.value
                .where(
                  (exercise) => !existingExerciseNames.contains(exercise.label),
                )
                .toList(),
          ),
        )
        .where((entry) => entry.value.isNotEmpty)
        .toList();

    return ListView.builder(
      shrinkWrap: true,
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 24),
            childrenPadding: EdgeInsets.zero,
            title: Text(
              _groupLabel(group.key.name),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w300,
              ),
            ),
            children: [
              for (
                var exerciseIndex = 0;
                exerciseIndex < group.value.length;
                exerciseIndex++
              ) ...[
                AppSheetTile(
                  icon: Icons.fitness_center,
                  label: group.value[exerciseIndex].label,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      group.value[exerciseIndex].imagePath,
                      width: 52,
                      height: 52,
                      cacheWidth: 104,
                      cacheHeight: 104,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(
                            width: 52,
                            height: 52,
                            child: ColoredBox(
                              color: AppColors.surface,
                              child: Icon(
                                Icons.fitness_center,
                                color: AppColors.neonYellow,
                              ),
                            ),
                          ),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.add_rounded,
                    color: AppColors.neonYellow,
                  ),
                  onTap: () =>
                      Navigator.pop(context, group.value[exerciseIndex]),
                ),
                if (exerciseIndex < group.value.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 24,
                    endIndent: 24,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

String _groupLabel(String name) =>
    '${name[0].toUpperCase()}${name.substring(1)}';
