import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/ads/hint_ad_controller.dart';
import '../../../core/audio/tts_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../daily/daily_notifier.dart';
import '../../home/progress_notifier.dart';
import '../../pause/pause_modal.dart';
import '../../rule_intro/rule_intro_modal.dart';
import '../controller/game_controller.dart';
import '../models/models.dart';
import '../widgets/game_action_row.dart';
import '../widgets/game_board_widget.dart';
import '../widgets/game_header_bar.dart';
import '../widgets/meaning_card.dart';
import '../widgets/no_way_forward_modal.dart';
import '../widgets/refill_choice_modal.dart';
import '../widgets/word_preview_bar.dart';

/// Main non-scrolling Gameplay Screen matching Stitch `06_gameplay_light/dark.html`.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({
    super.key,
    this.levelId = 1,
    this.autoStart = true,
    this.autoHint = false,
    this.isDaily = false,
  });

  final int levelId;
  final bool autoStart;
  final bool autoHint;
  final bool isDaily;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  bool _pauseDialogOpen = false;
  bool _navigatedResult = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final ctrl = ref.read(gameControllerProvider.notifier);
        if (widget.isDaily) {
          final dateKey = ref.read(dailyNotifierProvider).effectiveDateKey;
          await ctrl.startDaily(dateKey);
        } else {
          await ctrl.startLevel(widget.levelId, autoHint: widget.autoHint);
        }
        if (!mounted) return;
        final phase = ref.read(gameControllerProvider).phase;
        if (phase == ControllerPhase.paused) {
          _openPauseModal();
        } else if (phase == ControllerPhase.noWayForward) {
          _openNoWayForwardModal();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (ref.read(hintAdControllerProvider).adShowing) {
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      final ctrl = ref.read(gameControllerProvider.notifier);
      ctrl.saveSnapshotNow();
      if (state == AppLifecycleState.paused) {
        _openPauseModal();
      }
    }
  }

  Future<void> _openPauseModal() async {
    if (_pauseDialogOpen || !mounted) return;
    final phase = ref.read(gameControllerProvider).phase;
    if (phase != ControllerPhase.playing && phase != ControllerPhase.paused) {
      return;
    }
    _pauseDialogOpen = true;
    ref.read(gameControllerProvider.notifier).pause();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (_) => const PauseModal(),
    );
    _pauseDialogOpen = false;
  }

  Future<void> _openNoWayForwardModal() async {
    if (_pauseDialogOpen || !mounted) return;
    _pauseDialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (dialogCtx) => Consumer(
        builder: (context, ref, _) {
          final st = ref.watch(gameControllerProvider);
          final storedUndos = ref.watch(progressNotifierProvider).storedUndos;
          return NoWayForwardModal(
            canUndo: st.canUndo,
            undosLeft: st.undosLeft,
            storedUndos: storedUndos,
            hasUndoMove: st.hasUndoMove,
            isDaily: st.isDaily,
            onUndo: () async {
              Navigator.of(dialogCtx).pop();
              await ref.read(gameControllerProvider.notifier).undo();
            },
            onRestart: () async {
              Navigator.of(dialogCtx).pop();
              await ref.read(gameControllerProvider.notifier).restart();
            },
            onLevelSelect: () async {
              Navigator.of(dialogCtx).pop();
              final wasDaily = st.isDaily;
              await ref.read(gameControllerProvider.notifier).abandonGame();
              if (mounted) {
                this.context.go(wasDaily ? AppRoutes.daily : AppRoutes.levels);
              }
            },
          );
        },
      ),
    );
    _pauseDialogOpen = false;
  }

  Future<void> _openRuleInfo() async {
    final st = ref.read(gameControllerProvider);
    final level = st.level;
    if (level == null || level.rules.isEmpty) return;
    await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) => RuleIntroModal(
        level: level,
        isDaily: st.isDaily,
        primaryLabel: 'GOT IT',
        secondaryLabel: 'Close',
        replayAll: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);

    ref.listen<ControllerPhase>(gameControllerProvider.select((s) => s.phase), (
      prev,
      next,
    ) {
      if (!mounted || _navigatedResult) return;
      final isDaily = ref.read(gameControllerProvider).isDaily;
      if (next == ControllerPhase.completed) {
        _navigatedResult = true;
        context.go(isDaily ? AppRoutes.dailyComplete : AppRoutes.complete);
      } else if (next == ControllerPhase.failed) {
        _navigatedResult = true;
        context.go(isDaily ? AppRoutes.dailyFailed : AppRoutes.failed);
      } else if (next == ControllerPhase.noWayForward) {
        _openNoWayForwardModal();
      }
    });

    ref.listen<HintAdState>(hintAdControllerProvider, (prev, next) {
      if (!mounted) return;
      final msg = next.feedbackMessage;
      if (msg != null &&
          next.feedbackIsSnackbar &&
          msg != prev?.feedbackMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
        ref.read(hintAdControllerProvider.notifier).clearFeedback();
      }
    });

    final hintAdState = ref.watch(hintAdControllerProvider);
    final storedUndos = ref.watch(
      progressNotifierProvider.select((p) => p.storedUndos),
    );

    final level = state.level;
    final board = state.board;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _openPauseModal();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: (level == null || board == null)
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      GameHeaderBar(
                        level: level,
                        rules: state.rules,
                        score: state.score,
                        movesLeft: state.movesLeft,
                        foundWordsCount: state.foundWords.length,
                        foundQualifyingWordsCount: state.foundWords
                            .where(
                              (w) =>
                                  w.length >=
                                  (level.goal is WordsGoal
                                      ? (level.goal as WordsGoal).minLength
                                      : 3),
                            )
                            .length,
                        starsPreview: state.starsPreview,
                        isDaily: state.isDaily,
                        dailyDateKey: state.dailyDateKey,
                        onPause: _openPauseModal,
                        onRuleInfo: _openRuleInfo,
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      // Reserved fixed-height meaning card slot (no layout shift)
                      MeaningCardSlot(
                        definition: state.activeDefinition,
                        visible:
                            state.phase == ControllerPhase.playing ||
                            state.phase == ControllerPhase.animating,
                        onDismiss: () => ref
                            .read(gameControllerProvider.notifier)
                            .dismissDefinition(),
                        onSpeak: state.activeDefinition == null
                            ? null
                            : () {
                                final def = state.activeDefinition!;
                                ref
                                    .read(ttsServiceProvider)
                                    .speakWordAndMeaning(
                                      def.word,
                                      meaning: def.meaning,
                                      force: true,
                                    );
                              },
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      // 6x6 Letter Grid gets highest priority
                      Expanded(
                        child: GameBoardWidget(
                          board: board,
                          rules: state.rules,
                          selectedPath: state.selectedPath,
                          hintPath: state.hintPath,
                          hintStartOrder: state.hintStartOrder,
                          validityStatus: state.validityStatus,
                          locked: state.phase != ControllerPhase.playing,
                          onTapTile: (pos) => ref
                              .read(gameControllerProvider.notifier)
                              .selectTile(pos),
                          onDragEnter: (pos) => ref
                              .read(gameControllerProvider.notifier)
                              .dragEnter(pos),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      WordPreviewBar(
                        word: state.currentWord,
                        potentialScore: state.potentialScore,
                        isValid: state.isCurrentWordValid,
                        validityStatus: state.validityStatus,
                        violatedRuleTitle: state.violatedRuleTitle,
                        feedbackMessage: state.feedbackMessage,
                        onClear: () => ref
                            .read(gameControllerProvider.notifier)
                            .clearSelection(),
                        onSubmit: () =>
                            ref.read(gameControllerProvider.notifier).submit(),
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      GameActionRow(
                        hintsLeft: state.hintsLeft,
                        shufflesLeft: state.shufflesLeft,
                        undosLeft: state.undosLeft,
                        storedUndos: storedUndos,
                        canUndo: state.canUndo,
                        hasUndoMove: state.hasUndoMove,
                        locked:
                            state.phase != ControllerPhase.playing ||
                            hintAdState.adShowing,
                        hintVisualState: hintAdState.visualState,
                        justGrantedHints: hintAdState.justGrantedHints,
                        showAdTooltip: hintAdState.showFirstTimeTooltip,
                        onDismissAdTooltip: () => ref
                            .read(hintAdControllerProvider.notifier)
                            .dismissFirstTimeTooltip(),
                        onHint: () {
                          if (state.hintsLeft > 0) {
                            ref.read(gameControllerProvider.notifier).hint();
                          } else {
                            RefillChoiceModal.show(
                              context,
                              RefillPowerUpKind.hint,
                            );
                          }
                        },
                        onShuffle: () {
                          if (state.shufflesLeft > 0) {
                            ref.read(gameControllerProvider.notifier).shuffle();
                          } else {
                            RefillChoiceModal.show(
                              context,
                              RefillPowerUpKind.shuffle,
                            );
                          }
                        },
                        onUndo: () =>
                            ref.read(gameControllerProvider.notifier).undo(),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
