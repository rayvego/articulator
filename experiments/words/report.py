"""Summarize completed streams and export a self-contained blind review."""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path
import random
from statistics import median


ROOT = Path(__file__).resolve().parent
OUT = ROOT / "results"

def blend(ordinary, informed, catalog, limit):
    """Reserve the first position for the ordinary list and backfill without duplicates."""
    selected = [ordinary[0]]
    for word in informed:
        if len(selected) >= limit + 1:
            break
        if word in catalog and word not in selected and word not in ordinary[:2]:
            selected.append(word)
    return list(dict.fromkeys(selected + ordinary + informed))[:5]


def timings(rows, key):
    samples = sorted(r[key] + r["retrievalMS"] for r in rows if key in r)
    if not samples:
        return "-"
    tail = samples[math.ceil(0.95 * len(samples)) - 1]
    return f"{median(samples):.0f}/{tail:.0f} [{samples[0]:.0f}..{samples[-1]:.0f}] n={len(samples)}"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--lists", action="store_true")
    parser.add_argument("--review", default="review.html")
    parser.add_argument("--blend", action="store_true")
    parser.add_argument("--only", nargs="+", help="Review only these model/mode/instructions combinations")
    args = parser.parse_args()
    cases = json.loads((ROOT / "cases.json").read_text()) + json.loads((ROOT / "fresh.json").read_text())
    catalog = set(json.loads((OUT / "dictionary.json").read_text()))
    targets = {c["id"]: c["target"] for c in cases}
    groups = defaultdict(list)
    by_case = defaultdict(dict)
    for name in args.runs:
        paths = sorted((OUT / name).glob("*.json"))
        if not paths:
            raise SystemExit(f"No trials in {name}")
        for file in paths:
            row = json.loads(file.read_text())
            label = row.get("version", row["model"]) + " / " + row["mode"] + " / " + row.get("instructions", "original")
            groups[label].append(row)
            if args.lists:
                print(row["id"], label, *row["words"], row.get("error", ""))
            if not row.get("error") and (not args.only or label in args.only):
                by_case[row["id"]].setdefault(label, row["words"])
    print("Timing ms: median/p95 [min..max], with local retrieval added")
    for name, rows in sorted(groups.items()):
        passed = [r for r in rows if not r.get("error")]
        rare = [r for r in rows if targets[r["id"]] in catalog]
        everyday = [r for r in rows if targets[r["id"]] not in catalog]
        def hits(items, key):
            return sum(targets[r["id"]] in r[key] for r in items)
        print(name, f'complete {len(passed)}/{len(rows)}; first {timings(rows,"ms1")}; five {timings(rows,"ms5")}; '
              f'lexicon in pool {hits(rare,"pool")}/{len(rare)}, in answers {hits(rare,"words")}/{len(rare)}; '
              f'general {hits(everyday,"words")}/{len(everyday)}')
    rng = random.Random(713)
    questions = []
    compared = set(args.only or groups)
    if args.blend:
        compared = {"Natural", "Precise", "Adventurous", "Full list"}
        for key, lists in by_case.items():
            a = lists.get("gemini-3.5-flash-lite / control / original")
            b = lists.get("gemini-3.5-flash-lite / all / original")
            by_case[key] = {}
            if a and b:
                by_case[key]["Full list"] = b
                for name, count in [("Natural", 0), ("Precise", 1), ("Adventurous", 3)]:
                    by_case[key][name] = blend(a, b, catalog, count)
    for case in cases:
        if set(by_case[case["id"]]) != compared:
            continue
        lists = defaultdict(list)
        for label, words in by_case[case["id"]].items():
            lists[tuple(words)].append(label)
        choices = [{"words": words, "labels": labels} for words, labels in lists.items()]
        rng.shuffle(choices)
        if choices:
            questions.append(dict(context=case["context"], kind=case["kind"], choices=choices))
    data = json.dumps(questions).replace("<", "\\u003c")
    page = (ROOT / "review.html").read_text().replace("/*QUESTIONS*/[]", data)
    if questions:
        (OUT / args.review).write_text(page)
        print(f"Blind review: {len(questions)} matched prompts at {OUT / args.review}")
    else:
        print("No complete matched prompts for review.")


if __name__ == "__main__":
    main()
