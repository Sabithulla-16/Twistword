import '../../core/utils/seeded_random.dart';
import '../gameplay/engine/board_generator.dart';
import '../gameplay/engine/dictionary.dart';
import '../gameplay/engine/rules.dart';
import '../gameplay/models/models.dart';

/// Generated deterministic puzzle for a single calendar date (`yyyy-MM-dd`).
class DailyPuzzle {
  const DailyPuzzle({
    required this.dateKey,
    required this.seed,
    required this.level,
    required this.generatedBoard,
  });

  final String dateKey;
  final int seed;
  final LevelDef level;
  final GeneratedBoard generatedBoard;
}

/// Pure-Dart, fully offline, deterministic daily puzzle generator.
/// Uses FNV-1a 32-bit hashing + [SeededRandom] so every device produces the
/// exact same puzzle for a given [dateKey] and [Dictionary.dictionaryVersion].
abstract final class DailyPuzzleGenerator {
  static String dateKeyFor(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a `yyyy-MM-dd` key into a UTC calendar midnight [DateTime]
  /// so arithmetic is completely immune to DST transitions.
  static DateTime parseDateKeyUtc(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Adds [days] calendar days to [dateKey] without DST drift.
  static String addDays(String dateKey, int days) {
    final utc = parseDateKeyUtc(dateKey);
    return dateKeyFor(DateTime.utc(utc.year, utc.month, utc.day + days));
  }

  /// Signed calendar-day difference (`toDateKey - fromDateKey`), DST-safe.
  static int calendarDaysBetween(String fromDateKey, String toDateKey) {
    final from = parseDateKeyUtc(fromDateKey);
    final to = parseDateKeyUtc(toDateKey);
    return to.difference(from).inDays;
  }

  /// Stable 32-bit FNV-1a hash (never uses Dart `hashCode`).
  static int fnv1a32(String input) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  static int dailySeed(String dateKey) {
    return fnv1a32(
      'twistword-daily-v1|$dateKey|${Dictionary.dictionaryVersion}',
    );
  }

  static final List<RuleSpec> _singleRulePool = [
    const RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
    const RuleSpec(id: 'no_letter', params: {'letter': 'A'}),
    const RuleSpec(id: 'min_length', params: {'n': 4}),
    const RuleSpec(id: 'max_length', params: {'n': 4}),
    const RuleSpec(id: 'exact_length', params: {'n': 4}),
    const RuleSpec(id: 'min_vowels', params: {'n': 2}),
    const RuleSpec(id: 'max_vowels', params: {'n': 1}),
    const RuleSpec(id: 'must_contain', params: {'letter': 'R'}),
    const RuleSpec(id: 'must_contain', params: {'letter': 'S'}),
    const RuleSpec(id: 'starts_with', params: {'letter': 'S'}),
    const RuleSpec(id: 'ends_with', params: {'letter': 'E'}),
    const RuleSpec(id: 'no_repeat_letters'),
    const RuleSpec(id: 'double_letter'),
    const RuleSpec(id: 'downward_only'),
    const RuleSpec(id: 'rightward_only'),
    const RuleSpec(id: 'no_diagonal'),
    const RuleSpec(id: 'start_on_edge'),
  ];

  /// Weekday-based difficulty parameters:
  /// - Mon/Tue: easy (1 rule, K 3-4)
  /// - Wed/Thu: medium (1-2 rules, K 4-5)
  /// - Fri/Sat: hard (2 rules, K 5-6)
  /// - Sun: special (2-3 rules, K 6-7, bigger goal)
  static ({int ruleCount, int chapter, Goal goal}) _difficultyForWeekday(
    int weekday,
    SeededRandom rng,
  ) {
    return switch (weekday) {
      DateTime.monday ||
      DateTime.tuesday => (ruleCount: 1, chapter: 1, goal: const WordsGoal(3)),
      DateTime.wednesday || DateTime.thursday => (
        ruleCount: rng.nextInt(2) == 0 ? 1 : 2,
        chapter: 2,
        goal: const WordsGoal(4),
      ),
      DateTime.friday ||
      DateTime.saturday => (ruleCount: 2, chapter: 3, goal: const WordsGoal(5)),
      _ => (
        ruleCount: rng.nextInt(2) == 0 ? 2 : 3,
        chapter: 4,
        goal: const WordsGoal(6),
      ),
    };
  }

  /// Generates the deterministic [LevelDef] (without board) for [dateKey].
  static LevelDef levelForDate(String dateKey, Dictionary dictionary) {
    final seed = dailySeed(dateKey);
    final rng = SeededRandom(seed);
    final dt = DateTime.parse(dateKey);
    final diff = _difficultyForWeekday(dt.weekday, rng);

    for (var attempt = 0; attempt < 40; attempt++) {
      final subRng = SeededRandom(seed ^ (attempt * 0x9E3779B9));
      final picked = <RuleSpec>[];
      final usedIds = <String>{};
      for (var i = 0; i < 20 && picked.length < diff.ruleCount; i++) {
        final cand = _singleRulePool[subRng.nextInt(_singleRulePool.length)];
        if (usedIds.contains(cand.id)) continue;
        picked.add(cand);
        usedIds.add(cand.id);
      }

      if (picked.length < diff.ruleCount) continue;
      final ruleSet = RuleSet(RuleRegistry.fromSpecs(picked));
      if (ruleSet.isSatisfiable(dictionary, minRequiredWords: 12)) {
        return LevelDef(
          id: 0,
          chapter: diff.chapter,
          rules: picked,
          goal: diff.goal,
          maxMoves: 8,
          seed: seed,
        );
      }
    }

    // Guaranteed fallback if random draws all conflicted.
    return LevelDef(
      id: 0,
      chapter: diff.chapter,
      rules: const [
        RuleSpec(id: 'min_length', params: {'n': 4}),
      ],
      goal: diff.goal,
      maxMoves: 8,
      seed: seed,
    );
  }

  static DailyPuzzle generateForDate(String dateKey, Dictionary dictionary) {
    final level = levelForDate(dateKey, dictionary);
    final generated = BoardGenerator.generate(level, dictionary);
    return DailyPuzzle(
      dateKey: dateKey,
      seed: level.seed,
      level: level,
      generatedBoard: generated,
    );
  }
}
