"""Run prepare.swift first. Only synthetic cases and single words go to Google."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import time

import requests


ROOT = Path(__file__).resolve().parent
OUT = ROOT / "results"
MODELS = {"gemini-3.5-flash-lite": "minimal", "gemini-3.5-flash": "minimal", "gemini-3.8-flash": "low",
          "gemini-3.1-flash-lite": "minimal", "gemini-2.5-flash-lite": None}
STYLES = {
    "natural": "Prioritize ordinary conversational language. Use a word from the bank only if it is equally natural in casual speech.",
    "precise": "Lead with the most exact word for this specific context, even if less familiar. Include straightforward alternatives.",
    "adventurous": "Keep one reliable everyday option first. For the remaining choices explore vivid, less expected words, including a figurative use when it fits. Preserve meaning, register and grammar. Never invent words.",
}


def read(name):
    return json.loads((ROOT / name).read_text())


def choices(text, final):
    lines = text.split("\n")
    words = (s.strip().lower() for s in (lines if final else lines[:-1]))
    return list(dict.fromkeys(w for w in words if w.isalpha()))


def generate(session, model, instructions, prompt):
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:streamGenerateContent?alt=sse"
    payload = {
        "systemInstruction": {"parts": [{"text": instructions}]},
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0, "maxOutputTokens": 128,
                             "thinkingConfig": {"thinkingLevel": MODELS[model]} if MODELS[model] else {"thinkingBudget": 0}},
    }
    start = time.perf_counter()
    result = {"model": model, "words": [], "raw": ""}
    try:
        with session.post(url, json=payload, stream=True, timeout=(5, 18), allow_redirects=False) as response:
            if response.status_code != 200:
                return {"model": model, "error": response.status_code, "words": []}
            for line in response.iter_lines(chunk_size=1):
                if not line.startswith(b"data:"):
                    continue
                part = json.loads(line[5:])
                result["version"] = part.get("modelVersion", model)
                result["usage"] = part.get("usageMetadata", {})
                for candidate in part.get("candidates", []):
                    result["raw"] += "".join(p.get("text", "") for p in candidate.get("content", {}).get("parts", [])
                                             if not p.get("thought"))
                    finish = candidate.get("finishReason")
                    if finish:
                        result["finish"] = finish
                    valid = choices(result["raw"], finish == "STOP")
                    result["words"] = valid[:5]
                    for n in [1, 5]:
                        if len(valid) >= n:
                            result.setdefault(f"ms{n}", (time.perf_counter() - start) * 1000)
            if result.get("finish") != "STOP" or len(result["words"]) < 5:
                result["error"] = result.get("finish", "interrupted") + ":incomplete"
    except (requests.RequestException, ValueError) as exc:
        result["error"] = type(exc).__name__
    result["totalMS"] = (time.perf_counter() - start) * 1000
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("run")
    parser.add_argument("--fresh", action="store_true")
    parser.add_argument("--styles", nargs="+", choices=["original", "precision", *STYLES], default=["original"])
    parser.add_argument("--models", nargs="+", choices=MODELS, default=list(MODELS)[:2])
    parser.add_argument("--modes", nargs="+", choices=["control", "short", "all", "pos"], default=["control", "short", "all"])
    args = parser.parse_args()
    cases = read("fresh.json" if args.fresh else "cases.json")
    catalog = read("results/dictionary.json")
    banks = read("results/banks.json")
    rows = {r["id"]: r for r in read("results/retrieval.json")}
    if args.fresh and "short" in args.modes:
        parser.error("The semantic shortlist only covers the original cases.")
    folder = OUT / args.run
    folder.mkdir(exist_ok=True)
    jobs = [(case, model, mode, style) for case in cases for mode in args.modes for model in args.models
            for style in args.styles]
    random.Random(107).shuffle(jobs)
    with requests.Session() as session:
        session.headers.update({"x-goog-api-key": os.environ["GEMINI_API_KEY"]})
        for case, model, mode, style in jobs:
            instructions = (ROOT / ("precision.txt" if style == "precision" else "instructions.txt")).read_text().strip()
            if style in STYLES:
                instructions += "\n" + STYLES[style]
            if mode == "short":
                pool = rows[case["id"]]["words"]
            else:
                pool = {"control": [], "pos": banks[case["kind"]], "all": catalog}[mode]
            if not all(w.isalpha() and w in catalog for w in pool):
                raise ValueError("Invalid vocabulary entry")
            context = f"{case['kind']}: {case['context']}"
            prompt = ("Vocabulary: " + ", ".join(pool) + "\n" if pool else "") + context
            fingerprint = hashlib.sha256((instructions + prompt).encode()).hexdigest()
            path = folder / f"{case['id']}-{model}-{mode}-{style}.json"
            if path.exists():
                if json.loads(path.read_text())["promptHash"] != fingerprint:
                    raise ValueError("Use a fresh run name after changing inputs.")
                continue
            result = generate(session, model, instructions, prompt)
            result.update(id=case["id"], mode=mode, promptHash=fingerprint, pool=pool,
                          instructions=style,
                          retrievalMS=rows[case["id"]]["ms"] if mode == "short" else 0)
            path.write_text(json.dumps(result, ensure_ascii=False))
            if "error" in result:
                print(case["id"], model, mode, result["error"], flush=True)
                if isinstance(result["error"], int):
                    break
    print(folder)


if __name__ == "__main__":
    main()
