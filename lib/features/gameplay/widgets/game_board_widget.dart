import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/colors.dart';
import '../../../shared/widgets/letter_tile.dart';
import '../engine/rules.dart';
import '../engine/word_validity.dart';
import '../models/models.dart';

/// Interactive 6x6 (or NxN) letter grid with tap + drag selection,
/// connecting path painter, and in-place struck tiles.
class GameBoardWidget extends StatefulWidget {
  const GameBoardWidget({
    super.key,
    required this.board,
    required this.rules,
    required this.selectedPath,
    required this.hintPath,
    required this.locked,
    required this.onTapTile,
    required this.onDragEnter,
    this.flashStatus,
    this.validityStatus = WordValidityStatus.empty,
    this.hintStartOrder = 1,
  });

  final Board board;
  final RuleSet rules;
  final List<Position> selectedPath;
  final List<Position> hintPath;
  final bool locked;
  final ValueChanged<Position> onTapTile;
  final ValueChanged<Position> onDragEnter;
  final LetterTileStatus? flashStatus;
  final WordValidityStatus validityStatus;
  final int hintStartOrder;

  @override
  State<GameBoardWidget> createState() => _GameBoardWidgetState();
}

class _GameBoardWidgetState extends State<GameBoardWidget>
    with SingleTickerProviderStateMixin {
  Position? _lastDragCell;
  List<Position> _fadingPath = const [];
  late final AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: AppMotion.quick,
    );
  }

  @override
  void didUpdateWidget(covariant GameBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPath.length >= 2 && widget.selectedPath.isEmpty) {
      _fadingPath = List.unmodifiable(oldWidget.selectedPath);
      _fadeController.forward(from: 0);
    } else if (widget.selectedPath.isNotEmpty && _fadingPath.isNotEmpty) {
      _fadingPath = const [];
      _fadeController.stop();
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Position? _hitTest(
    Offset localPos,
    double cellStride,
    double tileSize, {
    required bool useInnerRadius,
  }) {
    final cols = widget.board.cols;
    final rows = widget.board.rows;

    final col = (localPos.dx / cellStride).floor();
    final row = (localPos.dy / cellStride).floor();
    if (row < 0 || row >= rows || col < 0 || col >= cols) return null;

    if (useInnerRadius) {
      final centerX = col * cellStride + tileSize / 2;
      final centerY = row * cellStride + tileSize / 2;
      final dist = Offset(
        localPos.dx - centerX,
        localPos.dy - centerY,
      ).distance;
      // ~60% of tile diameter => 0.30 * tileSize radius, generous 0.42 * tileSize
      if (dist > tileSize * 0.42) return null;
    }
    return Position(row, col);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = math.min(constraints.maxWidth, constraints.maxHeight);
        final n = math.max(widget.board.rows, widget.board.cols);
        const gap = 6.0;
        const pad = 8.0;
        final tileSize = ((maxSide - pad * 2 - gap * (n - 1)) / n).clamp(
          28.0,
          64.0,
        );
        final stride = tileSize + gap;
        final gridSide = tileSize * n + gap * (n - 1);

        final selectedSet = widget.selectedPath.toSet();
        final hintOrderByPos = <Position, int>{
          for (var i = 0; i < widget.hintPath.length; i++)
            widget.hintPath[i]: widget.hintStartOrder + i,
        };

        return Center(
          child: Container(
            padding: const EdgeInsets.all(pad),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.xlAll,
              border: Border.all(color: c.border),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.locked
                  ? null
                  : (details) {
                      final pos = _hitTest(
                        details.localPosition,
                        stride,
                        tileSize,
                        useInnerRadius: false,
                      );
                      if (pos != null) widget.onTapTile(pos);
                    },
              onPanStart: widget.locked
                  ? null
                  : (details) {
                      _lastDragCell = null;
                      final pos = _hitTest(
                        details.localPosition,
                        stride,
                        tileSize,
                        useInnerRadius: false,
                      );
                      if (pos != null) {
                        _lastDragCell = pos;
                        widget.onDragEnter(pos);
                      }
                    },
              onPanUpdate: widget.locked
                  ? null
                  : (details) {
                      final pos = _hitTest(
                        details.localPosition,
                        stride,
                        tileSize,
                        useInnerRadius: true,
                      );
                      if (pos != null && pos != _lastDragCell) {
                        _lastDragCell = pos;
                        widget.onDragEnter(pos);
                      }
                    },
              onPanEnd: (_) => _lastDragCell = null,
              child: SizedBox(
                width: gridSide,
                height: gridSide,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Connecting path line behind/over tiles (with quick fade-out on clear)
                    if (widget.selectedPath.length >= 2)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _PathLinePainter(
                            path: widget.selectedPath,
                            stride: stride,
                            tileSize: tileSize,
                            color: (switch (widget.validityStatus) {
                              WordValidityStatus.valid => c.success,
                              WordValidityStatus.alreadyFound => c.secondary,
                              WordValidityStatus.ruleBroken ||
                              WordValidityStatus.deadEnd => c.error,
                              _ => c.primary,
                            }).withValues(alpha: 0.42),
                          ),
                        ),
                      )
                    else if (_fadingPath.length >= 2)
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _fadeController,
                          builder: (context, _) {
                            final opacity = (1.0 - _fadeController.value).clamp(
                              0.0,
                              1.0,
                            );
                            if (opacity <= 0.01) return const SizedBox.shrink();
                            return CustomPaint(
                              painter: _PathLinePainter(
                                path: _fadingPath,
                                stride: stride,
                                tileSize: tileSize,
                                color: c.primary.withValues(
                                  alpha: 0.42 * opacity,
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                    // Stable-keyed tiles
                    for (var r = 0; r < widget.board.rows; r++)
                      for (var col = 0; col < widget.board.cols; col++)
                        if (widget.board.cells[r][col] != null)
                          _buildTile(
                            tile: widget.board.cells[r][col]!,
                            pos: Position(r, col),
                            stride: stride,
                            tileSize: tileSize,
                            isSelected: selectedSet.contains(Position(r, col)),
                            hintOrder: hintOrderByPos[Position(r, col)],
                          ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile({
    required Tile tile,
    required Position pos,
    required double stride,
    required double tileSize,
    required bool isSelected,
    int? hintOrder,
  }) {
    final restricted = widget.rules.isTileRestricted(tile, widget.board);
    final LetterTileStatus status;
    if (tile.struck) {
      status = LetterTileStatus.struck;
    } else if (restricted) {
      status = LetterTileStatus.restricted;
    } else if (isSelected && widget.flashStatus != null) {
      status = widget.flashStatus!;
    } else if (isSelected) {
      status = switch (widget.validityStatus) {
        WordValidityStatus.valid => LetterTileStatus.valid,
        WordValidityStatus.alreadyFound => LetterTileStatus.warning,
        WordValidityStatus.ruleBroken ||
        WordValidityStatus.deadEnd => LetterTileStatus.invalid,
        _ => LetterTileStatus.selected,
      };
    } else if (tile.special) {
      status = LetterTileStatus.special;
    } else {
      status = LetterTileStatus.normal;
    }

    return Positioned(
      key: ValueKey('${pos.row}_${pos.col}_${tile.id}'),
      left: pos.col * stride,
      top: pos.row * stride,
      width: tileSize,
      height: tileSize,
      child: LetterTile(
        letter: tile.letter,
        size: tileSize,
        status: status,
        points: GameConfig.letterValues[tile.letter],
        isHinted: hintOrder != null,
        hintOrder: hintOrder,
        isSelected: isSelected,
      ),
    );
  }
}

class _PathLinePainter extends CustomPainter {
  const _PathLinePainter({
    required this.path,
    required this.stride,
    required this.tileSize,
    required this.color,
  });

  final List<Position> path;
  final double stride;
  final double tileSize;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (path.length < 2) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = (tileSize * 0.22).clamp(6.0, 14.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final p = Path();
    for (var i = 0; i < path.length; i++) {
      final center = Offset(
        path[i].col * stride + tileSize / 2,
        path[i].row * stride + tileSize / 2,
      );
      if (i == 0) {
        p.moveTo(center.dx, center.dy);
      } else {
        p.lineTo(center.dx, center.dy);
      }
    }
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant _PathLinePainter oldDelegate) =>
      oldDelegate.path != path ||
      oldDelegate.stride != stride ||
      oldDelegate.color != color;
}
