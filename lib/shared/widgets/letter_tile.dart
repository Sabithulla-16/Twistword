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
  });

  final String letter;
  final LetterTileStatus status;
  final double size;
  final int? points;
  final VoidCallback? onTap;
  final bool isHinted;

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
    };

    final double scale = switch (status) {
      LetterTileStatus.selected ||
      LetterTileStatus.valid ||
      LetterTileStatus.warning => 1.05,
      LetterTileStatus.restricted => 0.96,
      _ => 1.0,
    };

    final double radius = (size * 0.28).clamp(AppRadius.sm, AppRadius.lg);
    final double fontSize = (size * 0.48).clamp(14.0, 30.0);

    return Semantics(
      label:
          'Letter $letter'
          '${status == LetterTileStatus.restricted ? ', restricted' : ''}'
          '${status == LetterTileStatus.special ? ', bonus tile' : ''}',
      button: onTap != null,
      enabled: status != LetterTileStatus.restricted,
      child: GestureDetector(
        onTap: status == LetterTileStatus.restricted ? null : onTap,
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
              border: isHinted
                  ? Border.all(color: c.secondary, width: 2.5)
                  : (borderColor != null
                        ? Border.all(
                            color: borderColor,
                            width: status == LetterTileStatus.special
                                ? 2.0
                                : 1.0,
                          )
                        : null),
              boxShadow: status == LetterTileStatus.restricted
                  ? const []
                  : AppShadows.tile(brightness),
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
                if (points != null && status != LetterTileStatus.restricted)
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
