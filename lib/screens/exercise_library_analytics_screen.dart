import 'package:flutter/material.dart';
import '../exerciselist.dart';
import 'exercise_analytics_tab.dart';
import '../theme/app_colors.dart';

class ExerciseLibraryAnalyticsScreen extends StatefulWidget {
  const ExerciseLibraryAnalyticsScreen({super.key});

  @override
  State<ExerciseLibraryAnalyticsScreen> createState() =>
      _ExerciseLibraryAnalyticsScreenState();
}

class _ExerciseLibraryAnalyticsScreenState
    extends State<ExerciseLibraryAnalyticsScreen> {
  final TextEditingController _searchController = TextEditingController();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Exercise Library'),
        centerTitle: false,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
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
                                hintText: 'Search exercises',
                                isDense: true,
                                filled: false,
                                border: InputBorder.none,
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                              ),
                            )
                          : const Text(
                              'Choose by muscle group',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                    ),
                    IconButton(
                      tooltip: _isSearchOpen
                          ? 'Close search'
                          : 'Search exercises',
                      onPressed: _toggleSearch,
                      icon: Icon(
                        _isSearchOpen
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              Expanded(child: _buildGroups()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroups() {
    final normalizedQuery = _query.trim().toLowerCase();
    final groups = MuscleGrps.values
        .map((group) {
          final exercises = eachMuscleExercises[group] ?? [];
          final matches = normalizedQuery.isEmpty
              ? exercises
              : exercises
                    .where(
                      (exercise) => exercise.label.toLowerCase().contains(
                        normalizedQuery,
                      ),
                    )
                    .toList();
          return (group: group, exercises: matches);
        })
        .where((entry) => entry.exercises.isNotEmpty)
        .toList();

    if (groups.isEmpty) {
      return const Center(
        child: Text(
          'No exercises found',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final entry = groups[index];
        return _MuscleGroupTile(
          exercises: entry.exercises,
          formattedName: _formatGroupName(entry.group),
          initiallyExpanded: normalizedQuery.isNotEmpty,
        );
      },
    );
  }

  String _formatGroupName(MuscleGrps group) {
    final name = group.name;
    return '${name[0].toUpperCase()}${name.substring(1)}';
  }
}

class _MuscleGroupTile extends StatefulWidget {
  final List<Exerciselist> exercises;
  final String formattedName;
  final bool initiallyExpanded;

  const _MuscleGroupTile({
    required this.exercises,
    required this.formattedName,
    required this.initiallyExpanded,
  });

  @override
  State<_MuscleGroupTile> createState() => _MuscleGroupTileState();
}

class _MuscleGroupTileState extends State<_MuscleGroupTile> {
  late bool _expanded = widget.initiallyExpanded;

  static const Color _dividerColor = AppColors.divider;

  @override
  void didUpdateWidget(covariant _MuscleGroupTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initiallyExpanded != widget.initiallyExpanded) {
      _expanded = widget.initiallyExpanded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.formattedName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: _expanded
                ? Column(
                    children: [
                      for (final exercise in widget.exercises)
                        _buildExerciseTile(exercise),
                    ],
                  )
                : const SizedBox(width: double.infinity, height: 0),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseTile(Exerciselist exercise) {
    return Column(
      children: [
        Divider(height: 1, color: _dividerColor, indent: 24, endIndent: 24),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 4,
          ),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(12),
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
                  child: Icon(
                    Icons.fitness_center_rounded,
                    color: AppColors.neonYellow,
                  ),
                ),
              ),
            ),
          ),
          title: Text(
            exercise.label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w300,
            ),
          ),
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.neonYellow,
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ExerciseAnalyticsScreen(initialExercise: exercise.label),
              ),
            );
          },
        ),
      ],
    );
  }
}
