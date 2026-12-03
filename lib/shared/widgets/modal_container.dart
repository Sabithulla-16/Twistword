import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/colors.dart';

/// Reusable centered modal overlay with dimmed scrim and animated card.
class ModalContainer extends StatefulWidget {
  const ModalContainer({
    super.key,
    required this.child,
    this.onDismiss,
    this.maxWidth = 360.0,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final VoidCallback? onDismiss;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  State<ModalContainer> createState() => _ModalContainerState();
}

class _ModalContainerState extends State<ModalContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.modal)
      ..forward();
    _scale = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: AppMotion.easeOut));
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final brightness = Theme.of(context).brightness;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onDismiss,
            child: FadeTransition(
              opacity: _opacity,
              child: Container(color: Colors.black.withValues(alpha: 0.55)),
            ),
          ),
        ),
        Center(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: FadeTransition(
                opacity: _opacity,
                child: ScaleTransition(
                  scale: _scale,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: widget.maxWidth),
                    child: Material(
                      color: c.card,
                      borderRadius: AppRadius.xxlAll,
                      child: Container(
                        padding: widget.padding,
                        decoration: BoxDecoration(
                          color: c.card,
                          borderRadius: AppRadius.xxlAll,
                          border: Border.all(color: c.border),
                          boxShadow: AppShadows.card(brightness),
                        ),
                        child: SingleChildScrollView(child: widget.child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
