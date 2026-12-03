import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Structured offline definition for a single TwistWord dictionary word.
class WordDefinition {
  const WordDefinition({
    required this.word,
    required this.pos,
    required this.meaning,
  });

  final String word;
  final String pos;
  final String meaning;
}

class _BlockMeta {
  const _BlockMeta({
    required this.firstWord,
    required this.offset,
    required this.length,
  });

  final String firstWord;
  final int offset;
  final int length;
}

/// Fast, offline, block-compressed indexed repository for all 80,240 words
/// in `assets/dictionary/meanings.twd`.
class DefinitionRepository {
  DefinitionRepository();

  Uint8List? _bytes;
  List<_BlockMeta> _blocks = const [];
  final Map<int, Map<String, WordDefinition>> _blockCache = {};
  static const int _maxCachedBlocks = 32;

  bool get isLoaded => _bytes != null && _blocks.isNotEmpty;
  int get blockCount => _blocks.length;

  /// Loads from the bundled Flutter asset.
  Future<void> loadFromAsset([
    String assetPath = 'assets/dictionary/meanings.twd',
  ]) async {
    final data = await rootBundle.load(assetPath);
    loadFromBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  /// Parses the `TWDF` v1 header and block index synchronously.
  void loadFromBytes(Uint8List bytes) {
    if (bytes.length < 10) {
      throw const FormatException('meanings.twd too short');
    }
    final magic = ascii.decode(bytes.sublist(0, 4));
    if (magic != 'TWDF') {
      throw FormatException('Invalid meanings magic: $magic');
    }
    final bd = ByteData.sublistView(bytes);
    final version = bd.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('Unsupported meanings version: $version');
    }
    final blockCount = bd.getUint32(6, Endian.little);
    final blocks = <_BlockMeta>[];
    var pos = 10;
    for (var i = 0; i < blockCount; i++) {
      final rawWord = bytes.sublist(pos, pos + 8);
      final nul = rawWord.indexOf(0);
      final firstWord = ascii
          .decode(nul >= 0 ? rawWord.sublist(0, nul) : rawWord)
          .toUpperCase();
      final offset = bd.getUint32(pos + 8, Endian.little);
      final length = bd.getUint32(pos + 12, Endian.little);
      blocks.add(
        _BlockMeta(firstWord: firstWord, offset: offset, length: length),
      );
      pos += 16;
    }

    _bytes = bytes;
    _blocks = blocks;
    _blockCache.clear();
  }

  /// Looks up [word] in <1ms using binary search + single-block zlib decode.
  WordDefinition? lookup(String word) {
    final bytes = _bytes;
    if (bytes == null || _blocks.isEmpty) return null;
    final upper = word.trim().toUpperCase();
    if (upper.isEmpty) return null;

    var lo = 0;
    var hi = _blocks.length - 1;
    var matchIdx = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final cmp = _blocks[mid].firstWord.compareTo(upper);
      if (cmp <= 0) {
        matchIdx = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    if (matchIdx < 0) return null;

    final blockMap = _getOrDecodeBlock(matchIdx, bytes);
    return blockMap[upper];
  }

  WordDefinition lookupOrFallback(String word) {
    final upper = word.trim().toUpperCase();
    return lookup(upper) ??
        WordDefinition(
          word: upper,
          pos: 'word',
          meaning: 'A valid English word.',
        );
  }

  Map<String, WordDefinition> _getOrDecodeBlock(int idx, Uint8List bytes) {
    final cached = _blockCache.remove(idx);
    if (cached != null) {
      _blockCache[idx] = cached; // refresh LRU order
      return cached;
    }

    final meta = _blocks[idx];
    final compressed = bytes.sublist(meta.offset, meta.offset + meta.length);
    final raw = utf8.decode(zlib.decode(compressed));
    final map = <String, WordDefinition>{};
    for (final line in raw.split('\n')) {
      if (line.isEmpty) continue;
      final parts = line.split('\t');
      if (parts.length < 3) continue;
      final w = parts[0].toUpperCase();
      map[w] = WordDefinition(word: w, pos: parts[1], meaning: parts[2]);
    }

    if (_blockCache.length >= _maxCachedBlocks) {
      _blockCache.remove(_blockCache.keys.first);
    }
    _blockCache[idx] = map;
    return map;
  }
}

final definitionRepositoryProvider = Provider<DefinitionRepository>((ref) {
  return DefinitionRepository();
});
