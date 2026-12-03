import 'package:equatable/equatable.dart';

/// Stored state of a tile on the board (valid/invalid are transient UI states).
enum TileState { normal, selected, restricted, special }

/// A single letter tile instance with a stable [id] across gravity drops.
class Tile extends Equatable {
  const Tile({required this.id, required this.letter, this.special = false});

  final int id;
  final String letter;
  final bool special;

  Tile copyWith({int? id, String? letter, bool? special}) {
    return Tile(
      id: id ?? this.id,
      letter: letter ?? this.letter,
      special: special ?? this.special,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'letter': letter,
    'special': special,
  };

  factory Tile.fromJson(Map<String, dynamic> json) {
    return Tile(
      id: (json['id'] as num).toInt(),
      letter: (json['letter'] as String).toUpperCase(),
      special: json['special'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [id, letter, special];
}

/// Grid coordinate where `row == 0` is top and `col == 0` is left.
class Position extends Equatable {
  const Position(this.row, this.col);

  final int row;
  final int col;

  bool isAdjacentTo(Position other, {required bool allowDiagonal}) {
    final dr = (row - other.row).abs();
    final dc = (col - other.col).abs();
    if (dr == 0 && dc == 0) return false;
    if (allowDiagonal) {
      return dr <= 1 && dc <= 1;
    }
    return dr + dc == 1;
  }

  Map<String, dynamic> toJson() => {'row': row, 'col': col};

  factory Position.fromJson(Map<String, dynamic> json) {
    return Position((json['row'] as num).toInt(), (json['col'] as num).toInt());
  }

  @override
  List<Object?> get props => [row, col];

  @override
  String toString() => '($row,$col)';
}
