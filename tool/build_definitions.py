#!/usr/bin/env python3
"""Builds the full offline indexed meanings store (assets/dictionary/meanings.twd)
for every word in assets/dictionary/words.txt using Princeton WordNet (NLTK).

Usage:
    python tool/build_definitions.py
"""

from __future__ import annotations

import os
import struct
import zlib
from collections import Counter

from nltk.corpus import wordnet as wn

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS_PATH = os.path.join(ROOT, "assets", "dictionary", "words.txt")
OUT_BIN_PATH = os.path.join(ROOT, "assets", "dictionary", "meanings.twd")
COVERAGE_DOC_PATH = os.path.join(ROOT, "docs", "dictionary_coverage.md")

BLOCK_SIZE = 256
MAX_DEF_LEN = 110

POS_LABELS = {
    wn.NOUN: "noun",
    wn.VERB: "verb",
    wn.ADJ: "adj",
    wn.ADJ_SAT: "adj",
    wn.ADV: "adv",
}


def clean_gloss(text: str, max_len: int = MAX_DEF_LEN) -> str:
    text = " ".join(text.replace("\t", " ").replace("\n", " ").split()).strip()
    if not text:
        return ""
    text = text[0].upper() + text[1:]
    if not text.endswith((".", "!", "?")):
        text += "."
    if len(text) <= max_len:
        return text
    cut = text[: max_len - 1].rsplit(" ", 1)[0].rstrip(",;:")
    if len(cut) < 20:
        cut = text[: max_len - 1]
    return cut + "…"


def first_synset_for(word: str):
    synsets = wn.synsets(word)
    if synsets:
        return synsets[0]
    return None


def candidate_lemmas(word: str) -> list[tuple[str, str]]:
    """Returns (candidate_base, relation_prefix) for inflected forms."""
    out: list[tuple[str, str]] = []
    for pos in (wn.NOUN, wn.VERB, wn.ADJ, wn.ADV):
        m = wn.morphy(word, pos)
        if m and m != word:
            out.append((m, ""))
    if word.endswith("ies") and len(word) > 4:
        out.append((word[:-3] + "y", ""))
    if word.endswith("es") and len(word) > 3:
        out.append((word[:-2], ""))
    if word.endswith("s") and not word.endswith("ss") and len(word) > 3:
        out.append((word[:-1], ""))
    if word.endswith("ied") and len(word) > 4:
        out.append((word[:-3] + "y", "Past/participle of "))
    if word.endswith("ed") and len(word) > 4:
        out.append((word[:-2], "Past/participle of "))
        out.append((word[:-1], "Past/participle of "))
    if word.endswith("ing") and len(word) > 5:
        out.append((word[:-3], "Present participle of "))
        out.append((word[:-3] + "e", "Present participle of "))
    if word.endswith("er") and len(word) > 4:
        out.append((word[:-2], "Comparative/agent of "))
        out.append((word[:-1], "Comparative/agent of "))
    if word.endswith("est") and len(word) > 5:
        out.append((word[:-3], "Superlative of "))
        out.append((word[:-2], "Superlative of "))
    if word.endswith("ly") and len(word) > 4:
        out.append((word[:-2], "In a manner: "))
    return out


def lookup_word(word: str) -> tuple[str, str, str]:
    """Returns (pos, meaning, source_bucket)."""
    syn = first_synset_for(word)
    if syn is not None:
        pos = POS_LABELS.get(syn.pos(), "word")
        return pos, clean_gloss(syn.definition()), "direct"

    for base, prefix in candidate_lemmas(word):
        syn = first_synset_for(base)
        if syn is not None:
            pos = POS_LABELS.get(syn.pos(), "word")
            raw = f"{prefix}{base}: {syn.definition()}" if prefix else syn.definition()
            return pos, clean_gloss(raw), "inflected"

    return "word", "A valid English word.", "fallback"


def main() -> None:
    with open(WORDS_PATH, "r", encoding="utf-8") as f:
        words = sorted({line.strip().lower() for line in f if line.strip()})

    counts = Counter()
    entries: list[tuple[str, str, str]] = []
    for w in words:
        pos, meaning, bucket = lookup_word(w)
        counts[bucket] += 1
        entries.append((w, pos, meaning))

    # Build block-compressed binary:
    # Header: b"TWDF" (4B) + version uint16 (2B) + blockCount uint32 (4B)
    # Index entries (blockCount * 16B): firstWord (8B ASCII NUL-padded) + offset uint32 + length uint32
    blocks: list[tuple[bytes, bytes]] = []
    for i in range(0, len(entries), BLOCK_SIZE):
        chunk = entries[i : i + BLOCK_SIZE]
        first_word = chunk[0][0].encode("ascii")[:8].ljust(8, b"\x00")
        payload = "\n".join(f"{w}\t{pos}\t{m}" for w, pos, m in chunk).encode("utf-8")
        compressed = zlib.compress(payload, level=9)
        blocks.append((first_word, compressed))

    header_size = 10 + len(blocks) * 16
    offset = header_size
    index_bytes = bytearray()
    data_bytes = bytearray()
    for first_word, compressed in blocks:
        index_bytes.extend(first_word)
        index_bytes.extend(struct.pack("<II", offset, len(compressed)))
        data_bytes.extend(compressed)
        offset += len(compressed)

    with open(OUT_BIN_PATH, "wb") as f:
        f.write(b"TWDF")
        f.write(struct.pack("<HI", 1, len(blocks)))
        f.write(index_bytes)
        f.write(data_bytes)

    total = len(words)
    bin_size = os.path.getsize(OUT_BIN_PATH)
    direct = counts["direct"]
    inflected = counts["inflected"]
    fallback = counts["fallback"]
    wn_total = direct + inflected

    doc = f"""# TwistWord Dictionary Meanings Coverage

Generated by `tool/build_definitions.py` from Princeton WordNet (NLTK `wordnet` corpus) against `assets/dictionary/words.txt`.

## Summary

| Metric | Count | Percentage |
|---|---:|---:|
| Total words in `words.txt` | {total:,} | 100.00% |
| Direct WordNet match | {direct:,} | {direct / total * 100:.2f}% |
| Lemmatized / inflection match | {inflected:,} | {inflected / total * 100:.2f}% |
| Total WordNet-backed meanings | {wn_total:,} | {wn_total / total * 100:.2f}% |
| Neutral fallback (`"A valid English word."`) | {fallback:,} | {fallback / total * 100:.2f}% |

## Storage Format

- File: `assets/dictionary/meanings.twd`
- Size: `{bin_size:,}` bytes ({bin_size / (1024 * 1024):.2f} MB)
- Layout: `TWDF` v1 block-compressed index ({len(blocks)} zlib blocks × {BLOCK_SIZE} words/block)
- Max definition length: {MAX_DEF_LEN} characters
- Attribution: Princeton University "About WordNet." WordNet. Princeton University. 2010 (BSD-style open license, included in Settings > Credits).
"""
    with open(COVERAGE_DOC_PATH, "w", encoding="utf-8") as f:
        f.write(doc)

    print(
        f"Total={total}, direct={direct}, inflected={inflected}, "
        f"fallback={fallback}, size={bin_size} bytes"
    )


if __name__ == "__main__":
    main()
