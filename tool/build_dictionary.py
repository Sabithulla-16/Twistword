#!/usr/bin/env python3
"""Builds the strict TwistWord dictionary (assets/dictionary/words.txt) and
offline WordNet meanings store (assets/dictionary/meanings.twd).

Single source of truth: a 3-8 letter word is valid ONLY if it resolves to a
genuine non-proper-noun, non-abbreviation, non-variant-only WordNet sense.
Also computes a commonness flag (1 = common, 0 = uncommon) from WordNet lemma
corpus counts so the level generator prefers familiar words.

Outputs:
- assets/dictionary/words.txt        (format: `<word>\\t<common_flag>`)
- assets/dictionary/meanings.twd     (TWDF v1 block-compressed definitions)
- docs/removed_words.txt             (every removed word + reason)
- docs/dictionary_coverage.md        (before/after/removed breakdown, 100% coverage)
"""

from __future__ import annotations

import os
import re
import struct
import urllib.request
import zlib
from collections import Counter

from nltk.corpus import wordnet as wn

ENABLE_URL = "https://raw.githubusercontent.com/dolph/dictionary/master/enable1.txt"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BEFORE_PATH = os.path.join(ROOT, "tool", "words_before_cleanup.txt")
BLOCKLIST_PATH = os.path.join(ROOT, "tool", "blocklist.txt")
WORDS_OUT_PATH = os.path.join(ROOT, "assets", "dictionary", "words.txt")
MEANINGS_OUT_PATH = os.path.join(ROOT, "assets", "dictionary", "meanings.twd")
REMOVED_OUT_PATH = os.path.join(ROOT, "docs", "removed_words.txt")
COVERAGE_OUT_PATH = os.path.join(ROOT, "docs", "dictionary_coverage.md")

WORD_RE = re.compile(r"^[a-z]{3,8}$")
BLOCK_SIZE = 256
MAX_DEF_LEN = 110

POS_LABELS = {
    wn.NOUN: "noun",
    wn.VERB: "verb",
    wn.ADJ: "adj",
    wn.ADJ_SAT: "adj",
    wn.ADV: "adv",
}

VARIANT_PREFIXES = (
    "variant of ",
    "a variant of ",
    "alternative spelling of ",
    "alternate spelling of ",
    "alternate form of ",
    "alternative form of ",
    "archaic spelling of ",
    "archaic form of ",
    "obsolete spelling of ",
    "obsolete form of ",
    "misspelling of ",
    "eye dialect ",
    "dialectal variant of ",
    "chiefly british spelling of ",
    "british spelling of ",
    "us spelling of ",
    "spelling of ",
)

ABBREV_MARKERS = (
    "abbreviation for ",
    "abbreviation of ",
    "an abbreviation ",
    "acronym for ",
    "acronym of ",
    "initialism ",
    "short for ",
)


def load_blocklist() -> set[str]:
    blocked: set[str] = set()
    if not os.path.exists(BLOCKLIST_PATH):
        return blocked
    with open(BLOCKLIST_PATH, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip().lower()
            if line and not line.startswith("#"):
                blocked.add(line)
    return blocked


def load_source_words() -> list[str]:
    if os.path.exists(BEFORE_PATH):
        with open(BEFORE_PATH, "r", encoding="utf-8") as f:
            raw = f.read()
    else:
        print(f"Downloading {ENABLE_URL}...")
        with urllib.request.urlopen(ENABLE_URL, timeout=30) as resp:
            raw = resp.read().decode("utf-8", errors="ignore")
        with open(BEFORE_PATH, "w", encoding="utf-8", newline="\n") as f:
            f.write(raw)

    words = sorted(
        {
            line.split("\t")[0].strip().lower()
            for line in raw.splitlines()
            if line.strip()
        }
    )
    return words


def clean_gloss(text: str, max_len: int = MAX_DEF_LEN) -> str:
    # Strip any non-ASCII / pictographic characters for offline safety & no-emoji policy.
    text = text.encode("ascii", errors="ignore").decode("ascii")
    text = " ".join(text.replace("\t", " ").replace("\n", " ").split()).strip()
    if not text:
        return ""
    text = text[0].upper() + text[1:]
    if not text.endswith((".", "!", "?")):
        text += "."
    if len(text) <= max_len:
        return text
    cut = text[: max_len - 3].rsplit(" ", 1)[0].rstrip(",;:")
    if len(cut) < 20:
        cut = text[: max_len - 3]
    return cut + "..."


def _is_variant_gloss(gloss_lower: str) -> bool:
    return gloss_lower.startswith(VARIANT_PREFIXES)


def _is_abbrev_gloss(gloss_lower: str) -> bool:
    return any(gloss_lower.startswith(m) for m in ABBREV_MARKERS)


def _analyze_synsets(target: str) -> tuple[object | None, str | None, int]:
    """Analyzes WordNet synsets for `target`.

    Returns (best_synset, rejection_reason_if_none, total_lemma_count).
    """
    syns = wn.synsets(target)
    if not syns:
        return None, "no-definition", 0

    saw_abbrev = False
    saw_proper = False
    saw_variant = False

    valid_syns: list[tuple[int, object]] = []

    for syn in syns:
        gloss_lower = syn.definition().strip().lower()
        matching_lemmas = [
            l for l in syn.lemmas() if l.name().lower().replace("_", "") == target
        ]
        # Fallback if WordNet matched via morphy internally:
        if not matching_lemmas:
            matching_lemmas = list(syn.lemmas())

        has_lower = any(l.name().islower() for l in matching_lemmas)
        has_upper_only = all(l.name().isupper() for l in matching_lemmas)
        has_cap_only = all(
            l.name()[0].isupper() for l in matching_lemmas if l.name()
        )

        if has_upper_only or _is_abbrev_gloss(gloss_lower):
            saw_abbrev = True
            continue
        if not has_lower and has_cap_only:
            saw_proper = True
            continue
        if _is_variant_gloss(gloss_lower):
            saw_variant = True
            continue

        # Score synset by lemma corpus count so the most common sense comes first.
        count = sum(l.count() for l in matching_lemmas)
        valid_syns.append((count, syn))

    if valid_syns:
        valid_syns.sort(key=lambda pair: pair[0], reverse=True)
        total_count = sum(c for c, _ in valid_syns)
        return valid_syns[0][1], None, total_count

    if saw_abbrev:
        return None, "abbreviation", 0
    if saw_proper:
        return None, "proper-noun", 0
    if saw_variant:
        return None, "variant-only", 0
    return None, "no-definition", 0


def candidate_lemmas(word: str) -> list[tuple[str, str]]:
    """Returns (candidate_base, relation_prefix) for inflected forms."""
    out: list[tuple[str, str]] = []
    seen: set[tuple[str, str]] = set()

    def add(base: str, prefix: str) -> None:
        if base and base != word and (base, prefix) not in seen:
            seen.add((base, prefix))
            out.append((base, prefix))

    for pos in (wn.NOUN, wn.VERB, wn.ADJ, wn.ADV):
        m = wn.morphy(word, pos)
        if m and m != word:
            add(m, "")
    if word.endswith("ies") and len(word) > 4:
        add(word[:-3] + "y", "")
    if word.endswith("es") and len(word) > 3:
        add(word[:-2], "")
    if word.endswith("s") and not word.endswith("ss") and len(word) > 3:
        add(word[:-1], "")
    if word.endswith("ied") and len(word) > 4:
        add(word[:-3] + "y", "Past/participle of ")
    if word.endswith("ed") and len(word) > 4:
        add(word[:-2], "Past/participle of ")
        add(word[:-1], "Past/participle of ")
    if word.endswith("ing") and len(word) > 5:
        add(word[:-3], "Present participle of ")
        add(word[:-3] + "e", "Present participle of ")
    if word.endswith("er") and len(word) > 4:
        add(word[:-2], "Comparative/agent of ")
        add(word[:-1], "Comparative/agent of ")
    if word.endswith("est") and len(word) > 5:
        add(word[:-3], "Superlative of ")
        add(word[:-2], "Superlative of ")
    if word.endswith("ly") and len(word) > 4:
        add(word[:-2], "In a manner: ")
    return out


def resolve_word(
    word: str, blocked: set[str]
) -> tuple[bool, str, str, str, int]:
    """Resolves a word strictly.

    Returns (accepted, pos, meaning, reason_or_bucket, commonness_score).
    """
    if not WORD_RE.match(word):
        return False, "", "", "junk", 0
    if word in blocked:
        return False, "", "", "blocked", 0
    if len(set(word)) == 1:
        return False, "", "", "junk", 0

    syn, reason, count = _analyze_synsets(word)
    if syn is not None:
        pos = POS_LABELS.get(syn.pos(), "word")
        meaning = clean_gloss(syn.definition())
        if meaning:
            # Direct words with >= 1 corpus occurrence or >= 2 synsets are common.
            common = 1 if (count >= 1 or len(wn.synsets(word)) >= 2) else 0
            return True, pos, meaning, "direct", common

    best_reason = reason or "no-definition"
    for base, prefix in candidate_lemmas(word):
        syn, base_reason, base_count = _analyze_synsets(base)
        if syn is not None:
            pos = POS_LABELS.get(syn.pos(), "word")
            raw = (
                f"{prefix}{base}: {syn.definition()}"
                if prefix
                else syn.definition()
            )
            meaning = clean_gloss(raw)
            if meaning:
                common = 1 if base_count >= 2 else 0
                return True, pos, meaning, "inflected", common
        elif best_reason == "no-definition" and base_reason is not None:
            best_reason = base_reason

    return False, "", "", best_reason, 0


def write_meanings_twd(entries: list[tuple[str, str, str]]) -> int:
    blocks: list[tuple[bytes, bytes]] = []
    for i in range(0, len(entries), BLOCK_SIZE):
        chunk = entries[i : i + BLOCK_SIZE]
        first_word = chunk[0][0].encode("ascii")[:8].ljust(8, b"\x00")
        payload = "\n".join(f"{w}\t{pos}\t{m}" for w, pos, m in chunk).encode(
            "utf-8"
        )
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

    with open(MEANINGS_OUT_PATH, "wb") as f:
        f.write(b"TWDF")
        f.write(struct.pack("<HI", 1, len(blocks)))
        f.write(index_bytes)
        f.write(data_bytes)
    return len(blocks)


def main() -> None:
    blocked = load_blocklist()
    source_words = load_source_words()

    kept_entries: list[tuple[str, str, str]] = []
    kept_words_lines: list[str] = []
    removed_lines: list[str] = []
    buckets = Counter()
    removed_reasons = Counter()
    common_count = 0

    for w in source_words:
        ok, pos, meaning, tag, common = resolve_word(w, blocked)
        if ok:
            buckets[tag] += 1
            common_count += common
            kept_entries.append((w, pos, meaning))
            kept_words_lines.append(f"{w}\t{common}")
        else:
            removed_reasons[tag] += 1
            removed_lines.append(f"{w}\t{tag}")

    os.makedirs(os.path.dirname(WORDS_OUT_PATH), exist_ok=True)
    with open(WORDS_OUT_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(kept_words_lines))
        f.write("\n")

    os.makedirs(os.path.dirname(REMOVED_OUT_PATH), exist_ok=True)
    with open(REMOVED_OUT_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(removed_lines))
        f.write("\n")

    block_count = write_meanings_twd(kept_entries)
    bin_size = os.path.getsize(MEANINGS_OUT_PATH)

    before_total = len(source_words)
    after_total = len(kept_entries)
    removed_total = len(removed_lines)
    direct = buckets["direct"]
    inflected = buckets["inflected"]

    doc = f"""# TwistWord Dictionary Meanings Coverage

Generated by `tool/build_dictionary.py` from Princeton WordNet (NLTK `wordnet` corpus).
Single source of truth: every word in `assets/dictionary/words.txt` has a genuine offline WordNet definition (0 fallback entries).

## Summary

| Metric | Count | Percentage |
|---|---:|---:|
| Words before cleanup (`tool/words_before_cleanup.txt`) | {before_total:,} | 100.00% |
| Words after strict filtering (`assets/dictionary/words.txt`) | {after_total:,} | {after_total / before_total * 100:.2f}% |
| Removed words (`docs/removed_words.txt`) | {removed_total:,} | {removed_total / before_total * 100:.2f}% |
| Direct WordNet match | {direct:,} | {direct / after_total * 100:.2f}% of kept |
| Lemmatized / inflection match | {inflected:,} | {inflected / after_total * 100:.2f}% of kept |
| Neutral fallback (`"A valid English word."`) | 0 | 0.00% |
| **Definition coverage of `words.txt`** | **{after_total:,}** | **100.00%** |
| Common words (`common=1`) | {common_count:,} | {common_count / after_total * 100:.2f}% of kept |

## Removed Words by Reason

| Reason | Count |
|---|---:|
| `no-definition` | {removed_reasons['no-definition']:,} |
| `proper-noun` | {removed_reasons['proper-noun']:,} |
| `abbreviation` | {removed_reasons['abbreviation']:,} |
| `variant-only` | {removed_reasons['variant-only']:,} |
| `blocked` | {removed_reasons['blocked']:,} |
| `junk` | {removed_reasons['junk']:,} |

## Storage Format

- Word list: `assets/dictionary/words.txt` (`<word>\\t<common_flag>`)
- Meanings: `assets/dictionary/meanings.twd` (`{bin_size:,}` bytes, {bin_size / (1024 * 1024):.2f} MB)
- Layout: `TWDF` v1 block-compressed index ({block_count} zlib blocks x {BLOCK_SIZE} words/block)
- Max definition length: {MAX_DEF_LEN} characters
- Attribution: Princeton University "About WordNet." WordNet. Princeton University. 2010 (BSD-style open license, included in Settings > Credits).
"""
    with open(COVERAGE_OUT_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write(doc)

    print(
        f"Before={before_total}, Kept={after_total} "
        f"(direct={direct}, inflected={inflected}, common={common_count}), "
        f"Removed={removed_total} ({dict(removed_reasons)}), "
        f"meanings.twd={bin_size} bytes"
    )


if __name__ == "__main__":
    main()
