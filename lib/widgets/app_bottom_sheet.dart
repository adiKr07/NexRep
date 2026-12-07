import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

class AppSheetOption<T> {
  final IconData icon;
  final String label;
  final T? value;
  final FutureOr<void> Function()? onTap;
  final bool isDestructive;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;

  const AppSheetOption({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.isDestructive = false,
    this.subtitle,
    this.trailing,
    this.leading,
  }) : assert((onTap == null) != (value == null));
}

class AppBottomSheet {
  AppBottomSheet._();

  static const _animationStyle = AnimationStyle(
    duration: Duration(milliseconds: 280),
    reverseDuration: Duration(milliseconds: 250),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  static Future<T?> show<T>(
    BuildContext context, {
    String? title,
    required List<AppSheetOption<T>> options,
    bool singleSelect = false,
    T? selectedValue,
  }) async {
    AppSheetOption<T>? selectedOption;
    final value = await _showModal<T>(
      context,
      title: title,
      builder: (sheetContext) => _OptionList<T>(
        options: options,
        singleSelect: singleSelect,
        selectedValue: selectedValue,
        onSelected: (option) {
          selectedOption = option;
          Navigator.of(sheetContext).pop(option.value);
        },
      ),
    );

    if (selectedOption?.onTap != null) {
      await Future<void>.delayed(
        (_animationStyle.reverseDuration ?? const Duration(milliseconds: 250)) +
            const Duration(milliseconds: 16),
      );
      await selectedOption!.onTap!();
    }
    return value;
  }

  static Future<T?> singleSelect<T>(
    BuildContext context, {
    String? title,
    required T selectedValue,
    required List<AppSheetOption<T>> options,
  }) => show<T>(
    context,
    title: title,
    options: options,
    singleSelect: true,
    selectedValue: selectedValue,
  );

  static Future<T?> showContent<T>(
    BuildContext context, {
    String? title,
    required WidgetBuilder builder,
  }) => _showModal<T>(context, title: title, builder: builder);

  static Future<bool?> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) => _showModal<bool>(
    context,
    title: title,
    builder: (sheetContext) => ListView(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Text(
            message,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ),
        AppSheetTile(
          icon: Icons.close_rounded,
          label: cancelLabel,
          onTap: () => Navigator.of(sheetContext).pop(false),
        ),
        const _SheetDivider(),
        AppSheetTile(
          icon: isDestructive ? Icons.delete_outline : Icons.check_rounded,
          label: confirmLabel,
          isDestructive: isDestructive,
          onTap: () => Navigator.of(sheetContext).pop(true),
        ),
      ],
    ),
  );

  static Future<T?> _showModal<T>(
    BuildContext context, {
    String? title,
    required WidgetBuilder builder,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: true,
    isDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    clipBehavior: Clip.antiAlias,
    sheetAnimationStyle: _animationStyle,
    builder: (context) => _AppBottomSheetFrame(
      title: title,
      child: Builder(builder: builder),
    ),
  );
}

class AppSheetTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isSelected;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;

  const AppSheetTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
    this.isSelected = false,
    this.subtitle,
    this.trailing,
    this.leading,
  });

  @override
  State<AppSheetTile> createState() => _AppSheetTileState();
}

class _AppSheetTileState extends State<AppSheetTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = widget.isDestructive
        ? Colors.redAccent
        : AppColors.textPrimary;
    final trailing = widget.isSelected
        ? const Icon(
            Icons.check_rounded,
            key: ValueKey('selected'),
            color: AppColors.neonYellow,
          )
        : widget.trailing ??
              const SizedBox(key: ValueKey('empty-trailing'), width: 24);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (widget.isDestructive) {
            HapticFeedback.mediumImpact();
          } else {
            HapticFeedback.selectionClick();
          }
          widget.onTap();
        },
        onHighlightChanged: (pressed) {
          if (_isPressed != pressed) setState(() => _isPressed = pressed);
        },
        child: AnimatedScale(
          scale: _isPressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              children: [
                widget.leading ??
                    Icon(
                      widget.icon,
                      size: 24,
                      color: widget.isDestructive
                          ? Colors.redAccent
                          : AppColors.textSecondary,
                    ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        style: TextStyle(
                          color: foregroundColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.subtitle!,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: trailing,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppBottomSheetFrame extends StatelessWidget {
  final String? title;
  final Widget child;

  const _AppBottomSheetFrame({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              if (title != null) ...[
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    title!,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Flexible(
                fit: FlexFit.loose,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: ColoredBox(color: AppColors.sheetCard, child: child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionList<T> extends StatelessWidget {
  final List<AppSheetOption<T>> options;
  final bool singleSelect;
  final T? selectedValue;
  final ValueChanged<AppSheetOption<T>> onSelected;

  const _OptionList({
    required this.options,
    required this.singleSelect,
    required this.selectedValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < options.length; index++) ...[
            AppSheetTile(
              icon: options[index].icon,
              label: options[index].label,
              subtitle: options[index].subtitle,
              trailing: options[index].trailing,
              leading: options[index].leading,
              isDestructive: options[index].isDestructive,
              isSelected: singleSelect && options[index].value == selectedValue,
              onTap: () => onSelected(options[index]),
            ),
            if (index < options.length - 1) const _SheetDivider(),
          ],
        ],
      ),
    );
  }
}

class _SheetDivider extends StatelessWidget {
  const _SheetDivider();

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: 24,
    endIndent: 24,
    color: Colors.white.withValues(alpha: 0.06),
  );
}
