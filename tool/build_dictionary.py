#!/usr/bin/env python3
"""Downloads the public-domain ENABLE word list and filters it to 3-8 letter
lowercase a-z words, removing blocklisted terms, for TwistWord."""

import os
import re
import urllib.request

ENABLE_URL = "https://raw.githubusercontent.com/dolph/dictionary/master/enable1.txt"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLOCKLIST_PATH = os.path.join(ROOT, "tool", "blocklist.txt")
OUTPUT_PATH = os.path.join(ROOT, "assets", "dictionary", "words.txt")
WORD_RE = re.compile(r"^[a-z]{3,8}$")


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


def main() -> None:
    print(f"Downloading {ENABLE_URL}...")
    with urllib.request.urlopen(ENABLE_URL, timeout=30) as resp:
        raw = resp.read().decode("utf-8", errors="ignore")

    blocked = load_blocklist()
    words = sorted(
        {
            w.strip().lower()
            for w in raw.splitlines()
            if WORD_RE.match(w.strip().lower()) and w.strip().lower() not in blocked
        }
    )

    os.makedirs(os.path.dirname(OUTPUT_PATH), exist_ok=True)
    with open(OUTPUT_PATH, "w", encoding="utf-8", newline="\n") as out:
        out.write("\n".join(words))
        out.write("\n")

    print(f"Wrote {len(words)} words to {OUTPUT_PATH}")


if __name__ == "__main__":
    main()
