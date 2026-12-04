import 'package:equatable/equatable.dart';

/// Stored state of a tile on the board (valid/invalid are transient UI states).
enum TileState { normal, selected, restricted, special, struck }

/// A single letter tile instance on the fixed board.
class Tile extends Equatable {
  const Tile({
    required this.id,
    required this.letter,
    this.special = false,
    this.struck = false,
  });

  final int id;
  final String letter;
  final bool special;
  final bool struck;

  Tile copyWith({int? id, String? letter, bool? special, bool? struck}) {
    return Tile(
      id: id ?? this.id,
      letter: letter ?? this.letter,
      special: special ?? this.special,
      struck: struck ?? this.struck,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'letter': letter,
    'special': special,
    if (struck) 'struck': true,
  };

  factory Tile.fromJson(Map<String, dynamic> json) {
    return Tile(
      id: (json['id'] as num).toInt(),
      letter: (json['letter'] as String).toUpperCase(),
      special: json['special'] as bool? ?? false,
      struck: json['struck'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [id, letter, special, struck];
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
