import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/ads/hint_ad_controller.dart';
import '../../core/audio/audio_service.dart';
import '../../core/dictionary/definition_repository.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/primary_button.dart';
import '../gameplay/controller/game_assets.dart';
import '../gameplay/engine/dictionary.dart';
import '../gameplay/engine/level_loader.dart';
import '../rule_intro/rule_demo.dart';

/// Splash Screen matching Stitch `01_splash_light/dark.html` while loading
/// the dictionary Trie in an isolate, levels, and audio settings.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.minDuration = const Duration(milliseconds: 1100),
    this.assetLoaderOverride,
  });

  final Duration minDuration;
  final Future<GameAssets> Function()? assetLoaderOverride;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    setState(() => _error = null);
    final startedAt = DateTime.now();

    try {
      final GameAssets assets;
      if (widget.assetLoaderOverride != null) {
        assets = await widget.assetLoaderOverride!();
      } else {
        final dictFuture = rootBundle.loadString('assets/dictionary/words.txt');
        final defsFuture = rootBundle
            .loadString('assets/dictionary/definitions.json')
            .catchError((_) => '{}');
        final levelsFuture = rootBundle.loadString('assets/levels/levels.json');
        final demosFuture = rootBundle
            .loadString('assets/rule_demos/demos.json')
            .catchError((_) => '{}');

        final results = await Future.wait([
          dictFuture,
          defsFuture,
          levelsFuture,
          demosFuture,
        ]);
        if (results[3].trim().length > 2) {
          RuleDemoRegistry.loadFromJsonString(results[3]);
        }

        final rawDefs = jsonDecode(results[1]) as Map<String, dynamic>;
        final definitions = <String, String>{
          for (final e in rawDefs.entries)
            if (e.value is String) e.key: e.value as String,
        };

        final dictionary = await Dictionary.loadInIsolate(
          results[0],
          definitions: definitions,
        );
        final defRepo = ref.read(definitionRepositoryProvider);
        await defRepo.loadFromAsset();
        assert(() {
          if (defRepo.isLoaded) {
            for (final w in dictionary.words) {
              if (!defRepo.hasDefinition(w)) {
                throw StateError(
                  'Dictionary word $w has no definition in meanings.twd',
                );
              }
            }
          }
          return true;
        }());
        await ref
            .read(progressRepositoryProvider)
            .pruneInvalidWords(dictionary.contains);
        final levels = LevelLoader.parseAndValidate(results[2]);
        assets = GameAssets(dictionary: dictionary, levels: levels);
      }

      if (!mounted) return;
      ref.read(gameAssetsProvider.notifier).state = assets;
      unawaited(ref.read(audioServiceProvider).syncWithSettings());

      final elapsed = DateTime.now().difference(startedAt);
      if (elapsed < widget.minDuration) {
        await Future<void>.delayed(widget.minDuration - elapsed);
      }
      if (!mounted) return;

      final onboardingDone = ref
          .read(settingsRepositoryProvider)
          .isOnboardingDone();
      unawaited(
        ref.read(hintAdControllerProvider.notifier).initializeAfterSplash(),
      );
      context.go(onboardingDone ? AppRoutes.home : AppRoutes.onboarding);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Failed to load game data. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            children: [
              const Spacer(flex: 1),
              Expanded(
                flex: 6,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 326,
                      height: 390,
                      child: _SplashComposition(animation: _animController),
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 1),
              if (_error != null)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMd.copyWith(color: c.error),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(
                      label: 'Retry',
                      expand: false,
                      onPressed: _initialize,
                    ),
                  ],
                )
              else
                _LoadingFooter(animation: _animController),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashComposition extends StatelessWidget {
  const _SplashComposition({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Subtle supporting board halo
        Positioned(
          left: 24,
          right: 24,
          top: 40,
          bottom: 40,
          child: Container(
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.72),
              borderRadius: AppRadius.xxlAll,
            ),
          ),
        ),

        // Ghosted vacated tile slot
        Positioned(
          top: 24,
          left: 120,
          child: Transform.rotate(
            angle: -0.05,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.surface.withValues(alpha: 0.4),
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: c.secondary.withValues(alpha: 0.6),
                  width: 2,
                ),
              ),
            ),
          ),
        ),

        // Curved shifting-tile motion arcs
        Positioned.fill(
          child: CustomPaint(painter: _MotionArcsPainter(color: c.secondary)),
        ),

        // Floating tiles
        _FloatingTile(
          animation: animation,
          top: 16,
          left: 20,
          angle: -0.15,
          phaseOffset: 0.0,
          letter: 'T',
        ),
        _FloatingTile(
          animation: animation,
          top: 56,
          left: 104,
          angle: 0.10,
          phaseOffset: 0.5,
          letter: 'W',
          pipColor: c.primary,
        ),
        _FloatingTile(
          animation: animation,
          top: 32,
          right: 24,
          angle: -0.09,
          phaseOffset: 0.25,
          letter: 'I',
        ),
        _FloatingTile(
          animation: animation,
          bottom: 48,
          left: 24,
          angle: 0.14,
          phaseOffset: 0.7,
          letter: 'S',
        ),
        _FloatingTile(
          animation: animation,
          bottom: 20,
          left: 152,
          angle: -0.12,
          phaseOffset: 0.35,
          letter: 'T',
          pipColor: c.secondary,
        ),
        _FloatingTile(
          animation: animation,
          bottom: 56,
          right: 20,
          angle: 0.17,
          phaseOffset: 0.85,
          letter: 'O',
        ),

        // Central wordmark & tagline
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dot(10, c.primary),
                const SizedBox(width: AppSpacing.xs),
                _dot(8, c.secondary),
                const SizedBox(width: AppSpacing.xs),
                _dot(6, c.accent),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'TwistWord',
              style: AppTextStyles.displayLg.copyWith(color: c.accent),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 6,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: AppRadius.fullAll,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  width: 12,
                  height: 6,
                  decoration: BoxDecoration(
                    color: c.secondary,
                    borderRadius: AppRadius.fullAll,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Words. Rules. Twists.',
              style: AppTextStyles.titleMd.copyWith(
                color: c.muted,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dot(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _FloatingTile extends StatelessWidget {
  const _FloatingTile({
    required this.animation,
    required this.letter,
    required this.angle,
    required this.phaseOffset,
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.pipColor,
  });

  final Animation<double> animation;
  final String letter;
  final double angle;
  final double phaseOffset;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final Color? pipColor;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final brightness = Theme.of(context).brightness;

    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final dy =
              math.sin((animation.value + phaseOffset) * math.pi * 2) * 3.5;
          return Transform.translate(
            offset: Offset(0, dy),
            child: Transform.rotate(angle: angle, child: child),
          );
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: c.tile,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: c.border),
            boxShadow: AppShadows.tile(brightness),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                letter,
                style: AppTextStyles.tileLetter.copyWith(
                  color: c.onTile,
                  fontSize: 28,
                ),
              ),
              if (pipColor != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: pipColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingFooter extends StatelessWidget {
  const _LoadingFooter({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 160,
          height: 8,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppRadius.fullAll,
          ),
          clipBehavior: Clip.antiAlias,
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final alignX = -0.7 + animation.value * 1.4;
              return FractionallySizedBox(
                widthFactor: 0.55,
                alignment: Alignment(alignX, 0),
                child: AnimatedContainer(
                  duration: AppMotion.quick,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: AppRadius.fullAll,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Loading', style: AppTextStyles.labelSm.copyWith(color: c.muted)),
      ],
    );
  }
}

class _MotionArcsPainter extends CustomPainter {
  const _MotionArcsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final topArc = Path()
      ..moveTo(160, 42)
      ..cubicTo(184, 22, 222, 24, 240, 46);
    _drawDashed(canvas, topArc, paint);

    final bottomArc = Path()
      ..moveTo(78, 332)
      ..cubicTo(102, 356, 134, 358, 156, 340);
    _drawDashed(canvas, bottomArc, paint);
  }

  void _drawDashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MotionArcsPainter oldDelegate) =>
      oldDelegate.color != color;
}
