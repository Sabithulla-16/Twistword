import 'package:equatable/equatable.dart';

import 'tile.dart';

/// A word pre-planted into the board at generation time along with its path.
class PlantedWord extends Equatable {
  PlantedWord({required this.word, required List<Position> path})
    : path = List.unmodifiable(path);

  final String word;
  final List<Position> path;

  Map<String, dynamic> toJson() => {
    'word': word,
    'path': [for (final p in path) p.toJson()],
  };

  factory PlantedWord.fromJson(Map<String, dynamic> json) {
    final rawPath = json['path'] as List<dynamic>? ?? const [];
    return PlantedWord(
      word: (json['word'] as String? ?? '').toUpperCase(),
      path: [
        for (final p in rawPath) Position.fromJson(p as Map<String, dynamic>),
      ],
    );
  }

  @override
  List<Object?> get props => [word, path];
}
