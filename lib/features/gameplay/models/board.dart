import 'package:equatable/equatable.dart';

import 'tile.dart';

/// Immutable 2D grid of [Tile]s (`rows` x `cols`).
class Board extends Equatable {
  Board({
    required this.rows,
    required this.cols,
    required List<List<Tile?>> cells,
  }) : cells = List.unmodifiable(
         cells.map((row) => List<Tile?>.unmodifiable(row)),
       );

  final int rows;
  final int cols;
  final List<List<Tile?>> cells;

  bool inBounds(Position pos) =>
      pos.row >= 0 && pos.row < rows && pos.col >= 0 && pos.col < cols;

  Tile? tileAt(Position pos) => inBounds(pos) ? cells[pos.row][pos.col] : null;

  Board copyWithCells(List<List<Tile?>> newCells) {
    return Board(rows: rows, cols: cols, cells: newCells);
  }

  List<List<Tile?>> toMutableCells() {
    return [for (final row in cells) List<Tile?>.from(row)];
  }

  Map<String, dynamic> toJson() => {
    'rows': rows,
    'cols': cols,
    'cells': [
      for (final row in cells) [for (final cell in row) cell?.toJson()],
    ],
  };

  factory Board.fromJson(Map<String, dynamic> json) {
    final rows = (json['rows'] as num).toInt();
    final cols = (json['cols'] as num).toInt();
    final rawCells = json['cells'] as List<dynamic>;
    final cells = <List<Tile?>>[];
    for (final rawRow in rawCells) {
      final rowList = rawRow as List<dynamic>;
      cells.add([
        for (final item in rowList)
          item == null ? null : Tile.fromJson(item as Map<String, dynamic>),
      ]);
    }
    return Board(rows: rows, cols: cols, cells: cells);
  }

  @override
  List<Object?> get props => [rows, cols, cells];
}
