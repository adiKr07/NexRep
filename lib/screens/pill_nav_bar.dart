import 'package:flutter/material.dart';

class PillNavBar extends StatelessWidget {
  static const double pillHeight = 64;
  static const double bottomPadding = 12;
  static double contentBottomPadding(BuildContext context) =>
      pillHeight + bottomPadding + MediaQuery.viewPaddingOf(context).bottom;

  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const PillNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  static const List<IconData> _icons = [
    Icons.home_rounded,
    Icons.fitness_center_rounded,
    Icons.bar_chart_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, bottomPadding),
      child: Container(
        height: pillHeight,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: const Color.fromARGB(
                255,
                54,
                54,
                54,
              ).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(_icons.length, (index) {
            final isSelected = index == currentIndex;
            return Expanded(
              child: GestureDetector(
                onTap: () => onTabSelected(index),
                behavior: HitTestBehavior.opaque,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      _icons[index],
                      color: isSelected
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
