import 'dart:isolate';

/// Compact 26-way Trie node for fast prefix pruning during board solving.
class TrieNode {
  final List<TrieNode?> children = List<TrieNode?>.filled(26, null);
  bool isWord = false;
  bool isCommon = false;

  TrieNode? childForCodeUnit(int upperCodeUnit) {
    final idx = upperCodeUnit - 65; // 'A' == 65
    if (idx < 0 || idx >= 26) return null;
    return children[idx];
  }

  TrieNode getOrCreateChild(int upperCodeUnit) {
    final idx = upperCodeUnit - 65;
    return children[idx] ??= TrieNode();
  }
}

/// Pure-Dart offline word dictionary backed by a [TrieNode] tree.
class Dictionary {
  Dictionary._(
    this.root,
    this.wordCount,
    this._definitions,
    this._words,
    this._commonWords,
  );

  /// Bumped whenever `assets/dictionary/words.txt` changes.
  static const String dictionaryVersion = 'strict-v2';

  final TrieNode root;
  final int wordCount;
  final Map<String, String> _definitions;
  final List<String> _words;
  final List<String> _commonWords;

  /// All valid dictionary words in sorted uppercase order.
  List<String> get words => _words;

  /// Subset of [words] marked common (`common=1`) for generator preference.
  List<String> get commonWords => _commonWords;

  /// Builds a [Dictionary] from newline-delimited words (3-8 chars).
  /// Each line may be `<word>` or `<word>\t<common_flag>`.
  factory Dictionary.fromWordList(
    String rawText, {
    Map<String, String> definitions = const {},
  }) {
    final root = TrieNode();
    final words = <String>[];
    final commonWords = <String>[];

    for (final line in rawText.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final tabIdx = trimmed.indexOf('\t');
      final word = (tabIdx >= 0 ? trimmed.substring(0, tabIdx) : trimmed)
          .trim()
          .toUpperCase();
      if (word.length < 3 || word.length > 8) continue;

      final isCommon = tabIdx >= 0
          ? trimmed.substring(tabIdx + 1).trim() == '1'
          : true;

      var node = root;
      var valid = true;
      for (var i = 0; i < word.length; i++) {
        final cu = word.codeUnitAt(i);
        if (cu < 65 || cu > 90) {
          valid = false;
          break;
        }
        node = node.getOrCreateChild(cu);
      }
      if (valid && !node.isWord) {
        node.isWord = true;
        node.isCommon = isCommon;
        words.add(word);
        if (isCommon) commonWords.add(word);
      }
    }

    words.sort();
    commonWords.sort();

    return Dictionary._(
      root,
      words.length,
      {
        for (final e in definitions.entries)
          e.key.trim().toUpperCase(): e.value,
      },
      List.unmodifiable(words),
      List.unmodifiable(commonWords),
    );
  }

  /// Builds the Trie in a background isolate so UI startup never stutters.
  static Future<Dictionary> loadInIsolate(
    String rawText, {
    Map<String, String> definitions = const {},
  }) {
    return Isolate.run(
      () => Dictionary.fromWordList(rawText, definitions: definitions),
    );
  }

  bool contains(String word) {
    final node = _findNode(word.trim().toUpperCase());
    return node != null && node.isWord;
  }

  bool isCommon(String word) {
    final node = _findNode(word.trim().toUpperCase());
    return node != null && node.isWord && node.isCommon;
  }

  TrieNode? _findNode(String upper) {
    if (upper.length < 3 || upper.length > 8) return null;
    var node = root;
    for (var i = 0; i < upper.length; i++) {
      final next = node.childForCodeUnit(upper.codeUnitAt(i));
      if (next == null) return null;
      node = next;
    }
    return node;
  }

  bool hasPrefix(String prefix) {
    final upper = prefix.trim().toUpperCase();
    var node = root;
    for (var i = 0; i < upper.length; i++) {
      final next = node.childForCodeUnit(upper.codeUnitAt(i));
      if (next == null) return false;
      node = next;
    }
    return true;
  }

  String? definitionOf(String word) => _definitions[word.trim().toUpperCase()];
}
