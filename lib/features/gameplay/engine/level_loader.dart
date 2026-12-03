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

  static const List<ChapterInfo> all = [
    ChapterInfo(
      id: 1,
      title: 'Chapter 1: Word Beginnings',
      description: 'Master the basics and your first letter twists.',
      startLevel: 1,
      endLevel: 10,
    ),
    ChapterInfo(
      id: 2,
      title: 'Chapter 2: Twist Tinkerer',
      description: 'Directional paths, vowel rules, and bonus tiles.',
      startLevel: 11,
      endLevel: 20,
    ),
    ChapterInfo(
      id: 3,
      title: 'Chapter 3: Rule Benders',
      description: 'Multi-rule combos and strategic word mastery.',
      startLevel: 21,
      endLevel: 30,
    ),
  ];

  static ChapterInfo forChapter(int chapter) =>
      all.firstWhere((c) => c.id == chapter, orElse: () => all.first);
}

/// Parses and validates the 30-level JSON campaign.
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
      if (s3 == null ||
          s2 == null ||
          s3 < 1 ||
          s3 >= s2 ||
          s2 >= level.maxMoves) {
        throw FormatException(
          'Level ${level.id} has invalid star thresholds '
          '(star3MaxMoves=$s3, star2MaxMoves=$s2, maxMoves=${level.maxMoves})',
        );
      }
      for (final spec in level.rules) {
        if (!RuleRegistry.isRegistered(spec.id)) {
          throw FormatException(
            'Level ${level.id} references unknown rule "${spec.id}"',
          );
        }
        // Ensure factory runs cleanly
        RuleRegistry.fromSpec(spec);
      }
    }

    return List.unmodifiable(levels);
  }
}
