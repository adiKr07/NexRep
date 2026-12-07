import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class FeaturedPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color accent;

  const FeaturedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 22,
    this.accent = AppColors.neonYellow,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: accent.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surfaceHigh,
                Color(0xFF20211D),
                AppColors.surface,
              ],
              stops: [0, 0.48, 1],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _FeaturedPanelSheenPainter(accent: accent),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedPanelSheenPainter extends CustomPainter {
  final Color accent;

  const _FeaturedPanelSheenPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final sheen = Paint()..color = Colors.white.withValues(alpha: 0.025);
    final accentSheen = Paint()..color = accent.withValues(alpha: 0.025);

    final firstBand = Path()
      ..moveTo(size.width * 0.56, 0)
      ..lineTo(size.width * 0.75, 0)
      ..lineTo(size.width * 0.48, size.height)
      ..lineTo(size.width * 0.29, size.height)
      ..close();
    canvas.drawPath(firstBand, sheen);

    final secondBand = Path()
      ..moveTo(size.width * 0.84, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.74, size.height)
      ..lineTo(size.width * 0.58, size.height)
      ..close();
    canvas.drawPath(secondBand, accentSheen);
  }

  @override
  bool shouldRepaint(covariant _FeaturedPanelSheenPainter oldDelegate) =>
      accent != oldDelegate.accent;
}
