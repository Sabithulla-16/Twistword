import '../models/models.dart';
import 'dictionary.dart';
import 'rules.dart';
import 'scoring.dart';

/// A valid word found on a [Board] along with its tile path and score.
class SolvedWord {
  const SolvedWord({
    required this.word,
    required this.path,
    required this.score,
  });

  final String word;
  final List<Position> path;
  final int score;
}

/// Trie-pruned DFS solver that finds all valid words on a [Board] under [RuleSet].
abstract final class BoardSolver {
  static const List<(int, int)> _dirs8 = [
    (-1, -1),
    (-1, 0),
    (-1, 1),
    (0, -1),
    (0, 1),
    (1, -1),
    (1, 0),
    (1, 1),
  ];

  static const List<(int, int)> _dirs4 = [(-1, 0), (0, -1), (0, 1), (1, 0)];

  static List<SolvedWord> findAll(
    Board board,
    RuleSet rules,
    Dictionary dictionary, {
    Set<String> excludedWords = const {},
    int? stopAtCount,
  }) {
    final maxLen = rules.maxWordLength;
    final dirs = rules.allowDiagonals ? _dirs8 : _dirs4;
    final bestByWord = <String, SolvedWord>{};
    final visited = List.generate(
      board.rows,
      (_) => List<bool>.filled(board.cols, false),
    );
    final path = <Position>[];
    final letters = StringBuffer();

    var done = false;

    void dfs(int r, int c, TrieNode node) {
      if (done) return;
      final pos = Position(r, c);
      final tile = board.cells[r][c];
      if (tile == null || rules.isTileRestricted(tile, board)) return;

      final cu = tile.letter.codeUnitAt(0);
      final nextNode = node.childForCodeUnit(cu);
      if (nextNode == null) return;

      visited[r][c] = true;
      path.add(pos);
      final prevLen = letters.length;
      letters.write(tile.letter);

      if (path.length >= GameConfig.minWordLength && nextNode.isWord) {
        final word = letters.toString();
        if (!excludedWords.contains(word) && rules.isWordAllowed(word)) {
          final score = Scoring.scorePath(path, board, rules: rules);
          final existing = bestByWord[word];
          if (existing == null || score > existing.score) {
            bestByWord[word] = SolvedWord(
              word: word,
              path: List<Position>.unmodifiable(path),
              score: score,
            );
            if (stopAtCount != null && bestByWord.length >= stopAtCount) {
              done = true;
            }
          }
        }
      }

      if (!done && path.length < maxLen) {
        for (final (dr, dc) in dirs) {
          final nr = r + dr;
          final nc = c + dc;
          if (nr < 0 || nr >= board.rows || nc < 0 || nc >= board.cols) {
            continue;
          }
          if (visited[nr][nc]) continue;
          final nextPos = Position(nr, nc);
          if (!rules.canExtend(path, nextPos, board)) continue;
          dfs(nr, nc, nextNode);
          if (done) break;
        }
      }

      path.removeLast();
      visited[r][c] = false;
      final current = letters.toString();
      letters
        ..clear()
        ..write(current.substring(0, prevLen));
    }

    for (var r = 0; r < board.rows && !done; r++) {
      for (var c = 0; c < board.cols && !done; c++) {
        dfs(r, c, dictionary.root);
      }
    }

    final results = bestByWord.values.toList()
      ..sort((a, b) {
        final cmp = b.score.compareTo(a.score);
        if (cmp != 0) return cmp;
        return b.word.length.compareTo(a.word.length);
      });
    return results;
  }

  static SolvedWord? bestWord(
    Board board,
    RuleSet rules,
    Dictionary dictionary, {
    Set<String> excludedWords = const {},
  }) {
    final all = findAll(board, rules, dictionary, excludedWords: excludedWords);
    return all.isEmpty ? null : all.first;
  }

  /// Finds the highest-scoring valid unfound word extending [prefixPath].
  /// Returns `null` if [prefixPath] cannot be extended into any valid word.
  static SolvedWord? bestWordFromPrefix(
    Board board,
    RuleSet rules,
    Dictionary dictionary,
    List<Position> prefixPath, {
    Set<String> excludedWords = const {},
  }) {
    if (prefixPath.isEmpty) {
      return bestWord(board, rules, dictionary, excludedWords: excludedWords);
    }

    final maxLen = rules.maxWordLength;
    if (prefixPath.length >= maxLen) return null;

    final dirs = rules.allowDiagonals ? _dirs8 : _dirs4;
    final visited = List.generate(
      board.rows,
      (_) => List<bool>.filled(board.cols, false),
    );
    final path = <Position>[];
    final letters = StringBuffer();
    var node = dictionary.root;

    for (var i = 0; i < prefixPath.length; i++) {
      final pos = prefixPath[i];
      if (!board.inBounds(pos) || visited[pos.row][pos.col]) return null;
      final tile = board.tileAt(pos);
      if (tile == null || rules.isTileRestricted(tile, board)) return null;
      if (i > 0) {
        if (!pos.isAdjacentTo(
          prefixPath[i - 1],
          allowDiagonal: rules.allowDiagonals,
        )) {
          return null;
        }
        if (!rules.canExtend(path, pos, board)) return null;
      }
      final nextNode = node.childForCodeUnit(tile.letter.codeUnitAt(0));
      if (nextNode == null) return null;
      node = nextNode;
      visited[pos.row][pos.col] = true;
      path.add(pos);
      letters.write(tile.letter);
    }

    SolvedWord? best;

    void dfs(int r, int c, TrieNode currNode) {
      if (path.length >= maxLen) return;
      for (final (dr, dc) in dirs) {
        final nr = r + dr;
        final nc = c + dc;
        if (nr < 0 || nr >= board.rows || nc < 0 || nc >= board.cols) {
          continue;
        }
        if (visited[nr][nc]) continue;
        final nextPos = Position(nr, nc);
        final tile = board.cells[nr][nc];
        if (tile == null || rules.isTileRestricted(tile, board)) continue;
        if (!rules.canExtend(path, nextPos, board)) continue;

        final nextNode = currNode.childForCodeUnit(tile.letter.codeUnitAt(0));
        if (nextNode == null) continue;

        visited[nr][nc] = true;
        path.add(nextPos);
        final prevLen = letters.length;
        letters.write(tile.letter);

        if (path.length >= GameConfig.minWordLength && nextNode.isWord) {
          final word = letters.toString();
          if (!excludedWords.contains(word) && rules.isWordAllowed(word)) {
            final score = Scoring.scorePath(path, board, rules: rules);
            if (best == null ||
                score > best!.score ||
                (score == best!.score && word.length > best!.word.length)) {
              best = SolvedWord(
                word: word,
                path: List<Position>.unmodifiable(path),
                score: score,
              );
            }
          }
        }

        if (path.length < maxLen) {
          dfs(nr, nc, nextNode);
        }

        path.removeLast();
        visited[nr][nc] = false;
        final current = letters.toString();
        letters
          ..clear()
          ..write(current.substring(0, prevLen));
      }
    }

    final last = prefixPath.last;
    dfs(last.row, last.col, node);
    return best;
  }

  static bool hasAtLeast(
    int minWords,
    Board board,
    RuleSet rules,
    Dictionary dictionary, {
    Set<String> excludedWords = const {},
  }) {
    final found = findAll(
      board,
      rules,
      dictionary,
      excludedWords: excludedWords,
      stopAtCount: minWords,
    );
    return found.length >= minWords;
  }
}
