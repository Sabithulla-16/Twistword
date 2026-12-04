import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';

/// Visual state of a [LetterTile] on the game board or illustrations.
enum LetterTileStatus {
  normal,
  selected,
  valid,
  warning,
  invalid,
  restricted,
  special,
  struck,
}

/// Tactile rounded-square letter tile matching the Stitch design system.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    this.status = LetterTileStatus.normal,
    this.size = 52.0,
    this.points,
    this.onTap,
    this.isHinted = false,
    this.hintOrder,
  });

  final String letter;
  final LetterTileStatus status;
  final double size;
  final int? points;
  final VoidCallback? onTap;
  final bool isHinted;
  final int? hintOrder;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final brightness = Theme.of(context).brightness;

    final (Color bg, Color fg, Color? borderColor) = switch (status) {
      LetterTileStatus.normal => (c.tile, c.onTile, c.border),
      LetterTileStatus.selected => (c.primary, c.onPrimary, null),
      LetterTileStatus.valid => (c.success, c.onSuccess, null),
      LetterTileStatus.warning => (c.secondary, c.onSecondary, null),
      LetterTileStatus.invalid => (c.error, c.onError, null),
      LetterTileStatus.restricted => (c.locked, c.onLocked, c.border),
      LetterTileStatus.special => (c.surface, c.onSurface, c.secondary),
      LetterTileStatus.struck => (
        c.surface.withValues(alpha: 0.55),
        c.muted.withValues(alpha: 0.72),
        c.border.withValues(alpha: 0.5),
      ),
    };

    final double scale = switch (status) {
      LetterTileStatus.selected ||
      LetterTileStatus.valid ||
      LetterTileStatus.warning => 1.05,
      LetterTileStatus.restricted => 0.96,
      LetterTileStatus.struck => 0.95,
      _ => 1.0,
    };

    final double radius = (size * 0.28).clamp(AppRadius.sm, AppRadius.lg);
    final double fontSize = (size * 0.48).clamp(14.0, 30.0);
    final isDisabled =
        status == LetterTileStatus.restricted ||
        status == LetterTileStatus.struck;

    return Semantics(
      label:
          'Letter $letter'
          '${status == LetterTileStatus.restricted ? ', restricted' : ''}'
          '${status == LetterTileStatus.struck ? ', used' : ''}'
          '${status == LetterTileStatus.special ? ', bonus tile' : ''}',
      button: onTap != null,
      enabled: !isDisabled,
      child: GestureDetector(
        onTap: isDisabled ? null : onTap,
        child: AnimatedScale(
          scale: scale,
          duration: AppMotion.quick,
          curve: AppMotion.easeOut,
          child: AnimatedContainer(
            duration: AppMotion.quick,
            curve: AppMotion.easeOut,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(radius),
              border: (isHinted || hintOrder != null)
                  ? Border.all(color: c.secondary, width: 2.5)
                  : (borderColor != null
                        ? Border.all(
                            color: borderColor,
                            width: status == LetterTileStatus.special
                                ? 2.0
                                : 1.0,
                          )
                        : null),
              boxShadow: isDisabled
                  ? const []
                  : [
                      ...AppShadows.tile(brightness),
                      if (isHinted || hintOrder != null)
                        BoxShadow(
                          color: c.secondary.withValues(alpha: 0.45),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                    ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  letter.toUpperCase(),
                  style: AppTextStyles.tileLetter.copyWith(
                    color: fg,
                    fontSize: fontSize,
                  ),
                ),
                if (status == LetterTileStatus.special)
                  Positioned(
                    top: size * 0.12,
                    right: size * 0.12,
                    child: Container(
                      width: (size * 0.15).clamp(5.0, 9.0),
                      height: (size * 0.15).clamp(5.0, 9.0),
                      decoration: BoxDecoration(
                        color: c.secondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                if (status == LetterTileStatus.restricted)
                  Positioned(
                    top: size * 0.1,
                    right: size * 0.1,
                    child: Icon(
                      Icons.block_rounded,
                      size: (size * 0.24).clamp(10.0, 15.0),
                      color: c.onLocked,
                    ),
                  ),
                if (hintOrder != null)
                  Positioned(
                    top: size * 0.06,
                    left: size * 0.08,
                    child: _HintOrderBadge(order: hintOrder!, size: size),
                  ),
                if (points != null && !isDisabled)
                  Positioned(
                    bottom: size * 0.08,
                    right: size * 0.12,
                    child: Text(
                      '$points',
                      style: AppTextStyles.labelSm.copyWith(
                        fontSize: (size * 0.2).clamp(8.0, 11.0),
                        color: fg.withValues(alpha: 0.7),
                        height: 1.0,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: status == LetterTileStatus.struck ? 0.0 : 0.0,
                        end: status == LetterTileStatus.struck ? 1.0 : 0.0,
                      ),
                      duration: AppMotion.normal,
                      curve: AppMotion.easeOut,
                      builder: (context, progress, _) {
                        if (progress <= 0.01) return const SizedBox.shrink();
                        return CustomPaint(
                          painter: _StrikeLinePainter(
                            progress: progress,
                            color: c.muted.withValues(alpha: 0.78),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StrikeLinePainter extends CustomPainter {
  const _StrikeLinePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width * 0.18, size.height * 0.82);
    final end = Offset(size.width * 0.82, size.height * 0.18);
    final current = Offset.lerp(start, end, progress)!;
    final paint = Paint()
      ..color = color
      ..strokeWidth = (size.width * 0.075).clamp(2.0, 4.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(start, current, paint);
  }

  @override
  bool shouldRepaint(covariant _StrikeLinePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _HintOrderBadge extends StatefulWidget {
  const _HintOrderBadge({required this.order, required this.size});

  final int order;
  final double size;

  @override
  State<_HintOrderBadge> createState() => _HintOrderBadgeState();
}

class _HintOrderBadgeState extends State<_HintOrderBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final badgeSize = (widget.size * 0.34).clamp(15.0, 20.0);
    return ScaleTransition(
      scale: Tween<double>(
        begin: 0.92,
        end: 1.12,
      ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
      child: Container(
        width: badgeSize,
        height: badgeSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.secondary, shape: BoxShape.circle),
        child: Text(
          '${widget.order}',
          style: AppTextStyles.labelSm.copyWith(
            fontSize: (badgeSize * 0.58).clamp(9.0, 12.0),
            fontWeight: FontWeight.w800,
            color: c.onSecondary,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}
