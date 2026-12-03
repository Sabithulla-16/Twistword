import 'dart:isolate';

/// Compact 26-way Trie node for fast prefix pruning during board solving.
class TrieNode {
  final List<TrieNode?> children = List<TrieNode?>.filled(26, null);
  bool isWord = false;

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
  Dictionary._(this.root, this.wordCount, this._definitions);

  final TrieNode root;
  final int wordCount;
  final Map<String, String> _definitions;

  /// Builds a [Dictionary] from newline-delimited words (3-8 chars).
  factory Dictionary.fromWordList(
    String rawText, {
    Map<String, String> definitions = const {},
  }) {
    final root = TrieNode();
    var count = 0;

    for (final line in rawText.split('\n')) {
      final word = line.trim().toUpperCase();
      if (word.length < 3 || word.length > 8) continue;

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
        count++;
      }
    }

    return Dictionary._(root, count, {
      for (final e in definitions.entries) e.key.trim().toUpperCase(): e.value,
    });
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
    final upper = word.trim().toUpperCase();
    if (upper.length < 3 || upper.length > 8) return false;
    var node = root;
    for (var i = 0; i < upper.length; i++) {
      final next = node.childForCodeUnit(upper.codeUnitAt(i));
      if (next == null) return false;
      node = next;
    }
    return node.isWord;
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
