#!/usr/bin/env python3
"""Generates the 100-level campaign (5 chapters x 20 levels) in assets/levels/levels.json."""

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
        # Chapter 1: Word Beginnings (1-20)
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
        make_level(16, 1, [rule("must_contain", letter="E")], words_goal(3), 7, "must_contain"),
        make_level(17, 1, [rule("no_letter", letter="O")], score_goal(115), 8, "no_letter"),
        make_level(18, 1, [rule("min_length", n=4), rule("must_contain", letter="R")], words_goal(3, 4), 7),
        make_level(19, 1, [rule("min_vowels", n=2), rule("no_letter", letter="E")], score_goal(125), 8),
        make_level(20, 1, [rule("no_letter", letter="A"), rule("min_length", n=4)], combined_goal(145, 4), 8),

        # Chapter 2: Twist Tinkerer (21-40)
        make_level(21, 2, [rule("exact_length", n=4)], words_goal(4, 4), 7, "exact_length"),
        make_level(22, 2, [rule("exact_length", n=4)], score_goal(110), 8),
        make_level(23, 2, [rule("no_diagonal")], words_goal(4), 7, "no_diagonal"),
        make_level(24, 2, [rule("no_diagonal")], score_goal(130), 8),
        make_level(25, 2, [rule("downward_only")], words_goal(4), 7, "downward_only"),
        make_level(26, 2, [rule("downward_only")], score_goal(130), 8),
        make_level(27, 2, [rule("no_letter", letter="T")], words_goal(4), 7, "no_letter"),
        make_level(28, 2, [rule("must_contain", letter="S")], words_goal(4), 7, "must_contain"),
        make_level(29, 2, [rule("exact_length", n=5)], words_goal(4, 5), 7, "exact_length"),
        make_level(30, 2, [rule("no_diagonal"), rule("min_length", n=4)], score_goal(140), 8),
        make_level(31, 2, [rule("no_letter", letter="E"), rule("min_vowels", n=2)], words_goal(4), 7),
        make_level(32, 2, [rule("downward_only"), rule("must_contain", letter="R")], words_goal(4), 7),
        make_level(33, 2, [rule("must_contain", letter="S"), rule("min_length", n=4)], score_goal(150), 8),
        make_level(34, 2, [rule("exact_length", n=4), rule("no_letter", letter="T")], combined_goal(110, 4), 8),
        make_level(35, 2, [rule("no_diagonal"), rule("min_vowels", n=2)], combined_goal(160, 5), 9),
        make_level(36, 2, [rule("downward_only"), rule("no_letter", letter="A")], words_goal(4), 7),
        make_level(37, 2, [rule("exact_length", n=4), rule("must_contain", letter="E")], score_goal(120), 8),
        make_level(38, 2, [rule("no_diagonal"), rule("must_contain", letter="R")], words_goal(4), 7),
        make_level(39, 2, [rule("no_letter", letter="T"), rule("min_length", n=4)], score_goal(145), 8),
        make_level(40, 2, [rule("downward_only"), rule("min_vowels", n=2)], combined_goal(160, 5), 9),

        # Chapter 3: Rule Benders (41-60)
        make_level(41, 3, [rule("must_contain", letter="A")], words_goal(5), 8, "must_contain"),
        make_level(42, 3, [rule("no_letter", letter="S")], words_goal(5), 8, "no_letter"),
        make_level(43, 3, [rule("no_letter", letter="E"), rule("no_diagonal")], score_goal(160), 8),
        make_level(44, 3, [rule("min_length", n=4), rule("min_vowels", n=2)], words_goal(5, 4), 8),
        make_level(45, 3, [rule("downward_only"), rule("no_letter", letter="E")], score_goal(150), 8),
        make_level(46, 3, [rule("exact_length", n=4), rule("must_contain", letter="R")], words_goal(5, 4), 8),
        make_level(47, 3, [rule("no_diagonal"), rule("must_contain", letter="S")], combined_goal(150, 5), 8),
        make_level(48, 3, [rule("min_length", n=5), rule("min_vowels", n=2)], words_goal(4, 5), 7),
        make_level(49, 3, [rule("downward_only"), rule("no_diagonal")], score_goal(150), 8),
        make_level(50, 3, [rule("no_letter", letter="A"), rule("must_contain", letter="S")], words_goal(5), 8),
        make_level(51, 3, [rule("exact_length", n=5), rule("min_vowels", n=2)], words_goal(4, 5), 7),
        make_level(52, 3, [rule("no_diagonal"), rule("no_letter", letter="T")], combined_goal(170, 5), 8),
        make_level(53, 3, [rule("downward_only"), rule("min_length", n=4)], words_goal(5, 4), 8),
        make_level(54, 3, [rule("min_vowels", n=2), rule("must_contain", letter="R")], score_goal(180), 8),
        make_level(55, 3, [rule("no_diagonal"), rule("no_letter", letter="E"), rule("min_length", n=4)], combined_goal(180, 5), 9),
        make_level(56, 3, [rule("exact_length", n=4), rule("no_diagonal")], words_goal(5, 4), 8),
        make_level(57, 3, [rule("no_letter", letter="S"), rule("min_vowels", n=2)], score_goal(165), 8),
        make_level(58, 3, [rule("downward_only"), rule("must_contain", letter="S")], words_goal(5), 8),
        make_level(59, 3, [rule("min_length", n=4), rule("no_letter", letter="A")], combined_goal(170, 5), 8),
        make_level(60, 3, [rule("no_diagonal"), rule("no_letter", letter="T"), rule("min_vowels", n=2)], combined_goal(185, 5), 9),

        # Chapter 4: Mind Mazes (61-80)
        make_level(61, 4, [rule("starts_with", letter="S")], words_goal(4), 6, "starts_with"),
        make_level(62, 4, [rule("ends_with", letter="E")], words_goal(4), 6, "ends_with"),
        make_level(63, 4, [rule("max_length", n=4)], words_goal(5), 7, "max_length"),
        make_level(64, 4, [rule("no_repeat_letters")], words_goal(5), 7, "no_repeat_letters"),
        make_level(65, 4, [rule("rightward_only")], words_goal(4), 6, "rightward_only"),
        make_level(66, 4, [rule("max_vowels", n=1)], words_goal(4), 6, "max_vowels"),
        make_level(67, 4, [rule("starts_with", letter="S"), rule("min_length", n=4)], score_goal(150), 8),
        make_level(68, 4, [rule("ends_with", letter="E"), rule("no_diagonal")], words_goal(5), 7),
        make_level(69, 4, [rule("max_length", n=4), rule("min_vowels", n=2)], words_goal(5), 7),
        make_level(70, 4, [rule("no_repeat_letters"), rule("min_length", n=4)], combined_goal(160, 5), 8),
        make_level(71, 4, [rule("rightward_only"), rule("must_contain", letter="A")], words_goal(5), 7),
        make_level(72, 4, [rule("max_vowels", n=1), rule("no_diagonal")], words_goal(4), 6),
        make_level(73, 4, [rule("starts_with", letter="S"), rule("no_repeat_letters")], score_goal(170), 8),
        make_level(74, 4, [rule("rightward_only"), rule("max_length", n=4)], combined_goal(160, 5), 8),
        make_level(75, 4, [rule("ends_with", letter="E"), rule("no_repeat_letters"), rule("min_length", n=4)], combined_goal(180, 5), 8),
        make_level(76, 4, [rule("starts_with", letter="C")], words_goal(4), 6, "starts_with"),
        make_level(77, 4, [rule("ends_with", letter="S")], words_goal(5), 7, "ends_with"),
        make_level(78, 4, [rule("rightward_only"), rule("no_repeat_letters")], score_goal(165), 8),
        make_level(79, 4, [rule("max_vowels", n=1), rule("min_length", n=4)], words_goal(4, 4), 7),
        make_level(80, 4, [rule("starts_with", letter="S"), rule("no_diagonal"), rule("min_length", n=4)], combined_goal(185, 5), 9),

        # Chapter 5: Twist Masters (81-100)
        make_level(81, 5, [rule("double_letter")], words_goal(4), 6, "double_letter"),
        make_level(82, 5, [rule("start_on_edge")], words_goal(5), 7, "start_on_edge"),
        make_level(83, 5, [rule("double_letter"), rule("min_length", n=4)], score_goal(160), 8),
        make_level(84, 5, [rule("start_on_edge"), rule("no_diagonal")], words_goal(5), 7),
        make_level(85, 5, [rule("double_letter"), rule("no_letter", letter="A")], words_goal(4), 6),
        make_level(86, 5, [rule("start_on_edge"), rule("downward_only")], score_goal(160), 8),
        make_level(87, 5, [rule("starts_with", letter="S"), rule("ends_with", letter="E")], words_goal(4), 6),
        make_level(88, 5, [rule("no_repeat_letters"), rule("rightward_only")], words_goal(5), 7),
        make_level(89, 5, [rule("max_vowels", n=1), rule("start_on_edge")], combined_goal(150, 5), 7),
        make_level(90, 5, [rule("double_letter"), rule("no_diagonal"), rule("min_length", n=4)], words_goal(4, 4), 6),
        make_level(91, 5, [rule("start_on_edge"), rule("no_letter", letter="E"), rule("min_vowels", n=2)], combined_goal(170, 5), 8),
        make_level(92, 5, [rule("no_repeat_letters"), rule("downward_only"), rule("min_length", n=4)], words_goal(5, 4), 7),
        make_level(93, 5, [rule("max_length", n=4), rule("double_letter"), rule("start_on_edge")], score_goal(170), 8),
        make_level(94, 5, [rule("rightward_only"), rule("no_repeat_letters"), rule("min_vowels", n=2)], combined_goal(180, 5), 8),
        make_level(95, 5, [rule("double_letter"), rule("start_on_edge")], score_goal(175), 8),
        make_level(96, 5, [rule("start_on_edge"), rule("rightward_only"), rule("min_length", n=4)], words_goal(5, 4), 8),
        make_level(97, 5, [rule("no_repeat_letters"), rule("ends_with", letter="E"), rule("no_diagonal")], combined_goal(175, 5), 8),
        make_level(98, 5, [rule("double_letter"), rule("no_letter", letter="T"), rule("min_vowels", n=2)], words_goal(4), 7),
        make_level(99, 5, [rule("start_on_edge"), rule("no_letter", letter="A"), rule("min_length", n=4)], combined_goal(190, 5), 9),
        make_level(100, 5, [rule("start_on_edge"), rule("no_diagonal"), rule("min_length", n=4)], combined_goal(200, 6), 9),
    ]


def main() -> None:
    levels = build_levels()
    assert len(levels) == 100
    with open(OUT_PATH, "w", encoding="utf-8", newline="\n") as f:
        json.dump(levels, f, indent=2)
        f.write("\n")
    print(f"Wrote {len(levels)} levels to {OUT_PATH}")


if __name__ == "__main__":
    main()
