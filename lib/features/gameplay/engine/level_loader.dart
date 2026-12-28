import 'dart:convert';

import '../models/models.dart';
import 'rules.dart';

/// Chapter metadata for Level Select and progression.
class ChapterInfo {
  const ChapterInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.startLevel,
    required this.endLevel,
  });

  final int id;
  final String title;
  final String description;
  final int startLevel;
  final int endLevel;

  static const int totalLevels = GameConfig.totalLevels;
  static const int levelsPerChapter = GameConfig.levelsPerChapter;

  static bool isBossLevel(int levelId) => levelId % levelsPerChapter == 0;

  static const List<ChapterInfo> all = [
    ChapterInfo(
      id: 1,
      title: 'Chapter 1: Word Beginnings',
      description: 'Gentle starts, core words, and your first letter twists.',
      startLevel: 1,
      endLevel: 20,
    ),
    ChapterInfo(
      id: 2,
      title: 'Chapter 2: Twist Tinkerer',
      description:
          'Single rules with real bite and your first two-rule puzzles.',
      startLevel: 21,
      endLevel: 40,
    ),
    ChapterInfo(
      id: 3,
      title: 'Chapter 3: Rule Benders',
      description: 'Clever two-rule combinations and a three-rule boss test.',
      startLevel: 41,
      endLevel: 60,
    ),
    ChapterInfo(
      id: 4,
      title: 'Chapter 4: Mind Mazes',
      description: 'Positional constraints, length caps, and rightward paths.',
      startLevel: 61,
      endLevel: 80,
    ),
    ChapterInfo(
      id: 5,
      title: 'Chapter 5: Twist Masters',
      description: 'Double letters, edge starts, and three-rule master bosses.',
      startLevel: 81,
      endLevel: totalLevels,
    ),
  ];

  static ChapterInfo forChapter(int chapter) =>
      all.firstWhere((c) => c.id == chapter, orElse: () => all.first);
}

/// Parses and validates the campaign levels JSON.
abstract final class LevelLoader {
  static List<LevelDef> parseAndValidate(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    final levels = <LevelDef>[
      for (final item in decoded)
        LevelDef.fromJson(item as Map<String, dynamic>),
    ];

    for (var i = 0; i < levels.length; i++) {
      final level = levels[i];
      if (level.id != i + 1) {
        throw FormatException('Expected level id ${i + 1}, got ${level.id}');
      }
      final s3 = level.star3MaxMoves;
      final s2 = level.star2MaxMoves;
      if (s3 != null && s2 != null) {
        if (s3 < 1 || s3 >= s2 || s2 >= level.maxMoves) {
          throw FormatException(
            'Level ${level.id} has invalid star thresholds '
            '(star3MaxMoves=$s3, star2MaxMoves=$s2, maxMoves=${level.maxMoves})',
          );
        }
      }
      for (final spec in level.rules) {
        if (!RuleRegistry.isRegistered(spec.id)) {
          throw FormatException(
            'Level ${level.id} references unknown rule "${spec.id}"',
          );
        }
        RuleRegistry.fromSpec(spec);
      }
    }

    return List.unmodifiable(levels);
  }
}
