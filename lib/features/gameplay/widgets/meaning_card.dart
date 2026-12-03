import 'package:flutter/material.dart';

import '../../../core/dictionary/definition_repository.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';

/// Fixed-height reserved slot during gameplay that displays the latest
/// discovered word's POS + meaning without shifting the board layout.
class MeaningCardSlot extends StatelessWidget {
  const MeaningCardSlot({
    super.key,
    required this.definition,
    required this.visible,
    required this.onDismiss,
    this.onSpeak,
  });

  final WordDefinition? definition;
  final bool visible;
  final VoidCallback onDismiss;
  final VoidCallback? onSpeak;

  static const double slotHeight = 68.0;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final def = definition;

    return SizedBox(
      height: slotHeight,
      width: double.infinity,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: (!visible || def == null)
            ? const SizedBox.shrink(key: ValueKey('empty'))
            : Container(
                key: ValueKey(def.word),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                def.word,
                                style: AppTextStyles.labelSm.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: c.onCard,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: c.surface,
                                  borderRadius: AppRadius.fullAll,
                                ),
                                child: Text(
                                  def.pos,
                                  style: AppTextStyles.labelSm.copyWith(
                                    fontSize: 10,
                                    fontStyle: FontStyle.italic,
                                    color: c.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            def.meaning,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSm.copyWith(
                              fontSize: 11.5,
                              height: 1.2,
                              color: c.onCard.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onSpeak != null)
                      IconButton(
                        onPressed: onSpeak,
                        tooltip: 'Read word and meaning aloud',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 18,
                          color: c.primary,
                        ),
                      ),
                    IconButton(
                      onPressed: onDismiss,
                      tooltip: 'Dismiss meaning',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.close_rounded, size: 16, color: c.muted),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
