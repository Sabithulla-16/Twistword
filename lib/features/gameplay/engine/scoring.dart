import '../models/models.dart';
import 'rules.dart';

/// Pure-Dart word scoring calculator following GAME_LOGIC_SPEC §5.
abstract final class Scoring {
  static int letterValue(String letter) =>
      GameConfig.letterValues[letter.toUpperCase()] ?? 1;

  static int scoreWord(
    String word, {
    bool hasSpecialTile = false,
    RuleSet rules = const RuleSet([]),
  }) {
    final upper = word.trim().toUpperCase();
    if (upper.length < GameConfig.minWordLength) return 0;

    var baseSum = 0;
    for (var i = 0; i < upper.length; i++) {
      baseSum += letterValue(upper[i]);
    }
    final base = baseSum * GameConfig.letterScale;
    final lenMul = GameConfig.lengthMultipliers[upper.length] ?? 5.0;
    var score = (base * lenMul).round();

    if (hasSpecialTile) {
      score = (score * GameConfig.specialBonusMultiplier).round();
    }

    return rules.adjustScore(upper, score);
  }

  static int scorePath(
    List<Position> path,
    Board board, {
    RuleSet rules = const RuleSet([]),
  }) {
    if (path.length < GameConfig.minWordLength) return 0;
    final buffer = StringBuffer();
    var hasSpecial = false;
    for (final pos in path) {
      final tile = board.tileAt(pos);
      if (tile == null) continue;
      buffer.write(tile.letter);
      if (tile.special) hasSpecial = true;
    }
    return scoreWord(
      buffer.toString(),
      hasSpecialTile: hasSpecial,
      rules: rules,
    );
  }
}
