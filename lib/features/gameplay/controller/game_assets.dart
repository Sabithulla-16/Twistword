import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/dictionary.dart';
import '../models/models.dart';

/// Loaded offline game assets (dictionary Trie + 30 level definitions).
class GameAssets {
  const GameAssets({required this.dictionary, required this.levels});

  final Dictionary dictionary;
  final List<LevelDef> levels;

  LevelDef levelById(int id) =>
      levels.firstWhere((l) => l.id == id, orElse: () => levels.first);
}

/// Holds the initialized [GameAssets] once Splash finishes loading.
final gameAssetsProvider = StateProvider<GameAssets?>((ref) => null);
