/// Distinct play modes in TwistWord.
enum GameMode { level, daily }

/// Tunable gameplay constants for the TwistWord pure-Dart engine.
abstract final class GameConfig {
  static const int defaultGridSize = 6;
  static const int minWordLength = 3;
  static const int maxWordLength = 8;
  static const int letterScale = 5;
  static const double specialBonusMultiplier = 1.5;
  static const double specialChance = 0.04;
  static const int maxInitialSpecials = 2;
  static const int minPlayableWords = 3;
  static const int maxRareLettersOnBoard = 2;
  static const double minVowelRatio = 0.30;
  static const double maxVowelRatio = 0.45;

  static const int totalLevels = 100;
  static const int levelsPerChapter = 20;

  static const int freeHintsPerLevel = 3;
  static const int hintsPerRewardedAd = 3;
  static const int maxAdRefillsPerLevel = 3;
  static const int maxShuffleAdRefillsPerLevel = 3;
  static const int shufflesPerLevel = 2;
  static const int shufflesPerRewardedAd = 2;
  static const int undosPerLevel = 3;

  // Store pricing & pack sizes
  static const int hintPackSize = 3;
  static const int hintPackPrice = 50;
  static const int shufflePackSize = 2;
  static const int shufflePackPrice = 40;
  static const int undoPackSize = 2;
  static const int undoPackPrice = 40;
  static const int streakFreezePrice = 100;
  static const int themeUnlockPrice = 120;

  /// Extra move slack added to planted word count `K` to derive `maxMoves`.
  static int moveSlackForChapter(int chapter) {
    if (chapter <= 1) return 4;
    if (chapter <= 3) return 3;
    return 2;
  }

  static const Set<String> vowels = {'A', 'E', 'I', 'O', 'U'};
  static const Set<String> rareLetters = {'Q', 'J', 'X', 'Z'};

  static const Map<int, double> lengthMultipliers = {
    3: 1.0,
    4: 1.5,
    5: 2.0,
    6: 3.0,
    7: 4.0,
    8: 5.0,
  };

  static const Map<String, int> letterValues = {
    'A': 1,
    'B': 3,
    'C': 3,
    'D': 2,
    'E': 1,
    'F': 4,
    'G': 2,
    'H': 4,
    'I': 1,
    'J': 8,
    'K': 5,
    'L': 1,
    'M': 3,
    'N': 1,
    'O': 1,
    'P': 3,
    'Q': 10,
    'R': 1,
    'S': 1,
    'T': 1,
    'U': 1,
    'V': 4,
    'W': 4,
    'X': 8,
    'Y': 4,
    'Z': 10,
  };

  /// English letter frequency weights used by the seeded generator.
  static const Map<String, double> letterWeights = {
    'E': 12.7,
    'T': 9.1,
    'A': 8.2,
    'O': 7.5,
    'I': 7.0,
    'N': 6.7,
    'S': 6.3,
    'H': 6.1,
    'R': 6.0,
    'D': 4.3,
    'L': 4.0,
    'U': 2.8,
    'C': 2.8,
    'M': 2.4,
    'W': 2.4,
    'F': 2.2,
    'G': 2.0,
    'Y': 2.0,
    'P': 1.9,
    'B': 1.5,
    'V': 1.0,
    'K': 0.8,
    'J': 0.15,
    'X': 0.15,
    'Q': 0.10,
    'Z': 0.07,
  };
}
