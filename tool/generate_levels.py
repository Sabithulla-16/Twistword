#!/usr/bin/env python3
"""Generates the 75-level campaign in assets/levels/levels.json."""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "assets", "levels", "levels.json")


def rule(rid: str, **params):
    return {"id": rid, "params": params} if params else {"id": rid}


def score_goal(target: int):
    return {"type": "score", "target": target}


def words_goal(count: int, min_length: int = 3):
    return {"type": "words", "count": count, "minLength": min_length}


def combined_goal(target_score: int, word_count: int):
    return {
        "type": "combined",
        "targetScore": target_score,
        "wordCount": word_count,
    }


def make_level(
    lid: int,
    chapter: int,
    rules: list,
    goal: dict,
    max_moves: int = 8,
    intro_rule_id: str | None = None,
):
    obj = {
        "id": lid,
        "chapter": chapter,
        "rules": rules,
        "goal": goal,
        "maxMoves": max_moves,
        "seed": 1000 + lid * 7919,
        "gridSize": 6,
    }
    if intro_rule_id is not None:
        obj["introRuleId"] = intro_rule_id
    return obj


def build_levels() -> list[dict]:
    return [
        # Chapter 1: Word Beginnings (1-15)
        make_level(1, 1, [], score_goal(90), 7),
        make_level(2, 1, [], words_goal(3), 7),
        make_level(3, 1, [], score_goal(110), 8),
        make_level(4, 1, [rule("no_letter", letter="E")], words_goal(3), 7, "no_letter"),
        make_level(5, 1, [rule("no_letter", letter="E")], score_goal(100), 8),
        make_level(6, 1, [rule("min_length", n=4)], words_goal(3, 4), 7, "min_length"),
        make_level(7, 1, [rule("min_length", n=4)], score_goal(120), 8),
        make_level(8, 1, [rule("min_vowels", n=2)], words_goal(3), 7, "min_vowels"),
        make_level(9, 1, [rule("min_vowels", n=2)], score_goal(110), 8),
        make_level(10, 1, [rule("must_contain", letter="R")], words_goal(3), 7, "must_contain"),
        make_level(11, 1, [rule("must_contain", letter="R")], score_goal(120), 8),
        make_level(12, 1, [rule("no_letter", letter="A")], words_goal(3), 7, "no_letter"),
        make_level(13, 1, [rule("min_length", n=5)], words_goal(3, 5), 7, "min_length"),
        make_level(14, 1, [rule("min_vowels", n=2)], combined_goal(120, 4), 8),
        make_level(15, 1, [rule("no_letter", letter="E"), rule("min_length", n=4)], combined_goal(140, 4), 8),

        # Chapter 2: Twist Tinkerer (16-30)
        make_level(16, 2, [rule("exact_length", n=4)], words_goal(4, 4), 7, "exact_length"),
        make_level(17, 2, [rule("exact_length", n=4)], score_goal(110), 8),
        make_level(18, 2, [rule("no_diagonal")], words_goal(4), 7, "no_diagonal"),
        make_level(19, 2, [rule("no_diagonal")], score_goal(130), 8),
        make_level(20, 2, [rule("downward_only")], words_goal(4), 7, "downward_only"),
        make_level(21, 2, [rule("downward_only")], score_goal(130), 8),
        make_level(22, 2, [rule("no_letter", letter="T")], words_goal(4), 7, "no_letter"),
        make_level(23, 2, [rule("must_contain", letter="S")], words_goal(4), 7, "must_contain"),
        make_level(24, 2, [rule("exact_length", n=5)], words_goal(4, 5), 7, "exact_length"),
        make_level(25, 2, [rule("no_diagonal"), rule("min_length", n=4)], score_goal(140), 8),
        make_level(26, 2, [rule("no_letter", letter="E"), rule("min_vowels", n=2)], words_goal(4), 7),
        make_level(27, 2, [rule("downward_only"), rule("must_contain", letter="R")], words_goal(4), 7),
        make_level(28, 2, [rule("must_contain", letter="S"), rule("min_length", n=4)], score_goal(150), 8),
        make_level(29, 2, [rule("exact_length", n=4), rule("no_letter", letter="T")], combined_goal(110, 4), 8),
        make_level(30, 2, [rule("no_diagonal"), rule("min_vowels", n=2)], combined_goal(160, 5), 9),

        # Chapter 3: Rule Benders (31-45)
        make_level(31, 3, [rule("must_contain", letter="A")], words_goal(5), 8, "must_contain"),
        make_level(32, 3, [rule("no_letter", letter="S")], words_goal(5), 8, "no_letter"),
        make_level(33, 3, [rule("no_letter", letter="E"), rule("no_diagonal")], score_goal(160), 8),
        make_level(34, 3, [rule("min_length", n=4), rule("min_vowels", n=2)], words_goal(5, 4), 8),
        make_level(35, 3, [rule("downward_only"), rule("no_letter", letter="E")], score_goal(150), 8),
        make_level(36, 3, [rule("exact_length", n=4), rule("must_contain", letter="R")], words_goal(5, 4), 8),
        make_level(37, 3, [rule("no_diagonal"), rule("must_contain", letter="S")], combined_goal(150, 5), 8),
        make_level(38, 3, [rule("min_length", n=5), rule("min_vowels", n=2)], words_goal(4, 5), 7),
        make_level(39, 3, [rule("downward_only"), rule("no_diagonal")], score_goal(150), 8),
        make_level(40, 3, [rule("no_letter", letter="A"), rule("must_contain", letter="S")], words_goal(5), 8),
        make_level(41, 3, [rule("exact_length", n=5), rule("min_vowels", n=2)], words_goal(4, 5), 7),
        make_level(42, 3, [rule("no_diagonal"), rule("no_letter", letter="T")], combined_goal(170, 5), 8),
        make_level(43, 3, [rule("downward_only"), rule("min_length", n=4)], words_goal(5, 4), 8),
        make_level(44, 3, [rule("min_vowels", n=2), rule("must_contain", letter="R")], score_goal(180), 8),
        make_level(45, 3, [rule("no_diagonal"), rule("no_letter", letter="E"), rule("min_length", n=4)], combined_goal(180, 5), 9),

        # Chapter 4: Mind Mazes (46-60)
        make_level(46, 4, [rule("starts_with", letter="S")], words_goal(4), 6, "starts_with"),
        make_level(47, 4, [rule("ends_with", letter="E")], words_goal(4), 6, "ends_with"),
        make_level(48, 4, [rule("max_length", n=4)], words_goal(5), 7, "max_length"),
        make_level(49, 4, [rule("no_repeat_letters")], words_goal(5), 7, "no_repeat_letters"),
        make_level(50, 4, [rule("rightward_only")], words_goal(4), 6, "rightward_only"),
        make_level(51, 4, [rule("max_vowels", n=1)], words_goal(4), 6, "max_vowels"),
        make_level(52, 4, [rule("starts_with", letter="S"), rule("min_length", n=4)], score_goal(150), 8),
        make_level(53, 4, [rule("ends_with", letter="E"), rule("no_diagonal")], words_goal(5), 7),
        make_level(54, 4, [rule("max_length", n=4), rule("min_vowels", n=2)], words_goal(5), 7),
        make_level(55, 4, [rule("no_repeat_letters"), rule("min_length", n=4)], combined_goal(160, 5), 8),
        make_level(56, 4, [rule("rightward_only"), rule("must_contain", letter="A")], words_goal(5), 7),
        make_level(57, 4, [rule("max_vowels", n=1), rule("no_diagonal")], words_goal(4), 6),
        make_level(58, 4, [rule("starts_with", letter="S"), rule("no_repeat_letters")], score_goal(170), 8),
        make_level(59, 4, [rule("rightward_only"), rule("max_length", n=4)], combined_goal(160, 5), 8),
        make_level(60, 4, [rule("ends_with", letter="E"), rule("no_repeat_letters"), rule("min_length", n=4)], combined_goal(180, 5), 8),

        # Chapter 5: Twist Masters (61-75)
        make_level(61, 5, [rule("double_letter")], words_goal(4), 6, "double_letter"),
        make_level(62, 5, [rule("start_on_edge")], words_goal(5), 7, "start_on_edge"),
        make_level(63, 5, [rule("double_letter"), rule("min_length", n=4)], score_goal(160), 8),
        make_level(64, 5, [rule("start_on_edge"), rule("no_diagonal")], words_goal(5), 7),
        make_level(65, 5, [rule("double_letter"), rule("no_letter", letter="A")], words_goal(4), 6),
        make_level(66, 5, [rule("start_on_edge"), rule("downward_only")], score_goal(160), 8),
        make_level(67, 5, [rule("starts_with", letter="S"), rule("ends_with", letter="E")], words_goal(4), 6),
        make_level(68, 5, [rule("no_repeat_letters"), rule("rightward_only")], words_goal(5), 7),
        make_level(69, 5, [rule("max_vowels", n=1), rule("start_on_edge")], combined_goal(150, 5), 7),
        make_level(70, 5, [rule("double_letter"), rule("no_diagonal"), rule("min_length", n=4)], words_goal(4, 4), 6),
        make_level(71, 5, [rule("start_on_edge"), rule("no_letter", letter="E"), rule("min_vowels", n=2)], combined_goal(170, 5), 8),
        make_level(72, 5, [rule("no_repeat_letters"), rule("downward_only"), rule("min_length", n=4)], words_goal(5, 4), 7),
        make_level(73, 5, [rule("max_length", n=4), rule("double_letter"), rule("start_on_edge")], score_goal(170), 8),
        make_level(74, 5, [rule("rightward_only"), rule("no_repeat_letters"), rule("min_vowels", n=2)], combined_goal(180, 5), 8),
        make_level(75, 5, [rule("start_on_edge"), rule("no_diagonal"), rule("min_length", n=4)], combined_goal(200, 6), 9),
    ]


def main() -> None:
    levels = build_levels()
    assert len(levels) == 75
    with open(OUT_PATH, "w", encoding="utf-8", newline="\n") as f:
        json.dump(levels, f, indent=2)
        f.write("\n")
    print(f"Wrote {len(levels)} levels to {OUT_PATH}")


if __name__ == "__main__":
    main()
