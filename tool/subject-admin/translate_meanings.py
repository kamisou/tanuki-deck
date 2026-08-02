#!/usr/bin/env python3
"""Adds/refreshes Portuguese (`pt`) meanings on every subject by machine-
translating each unique English meaning phrase via the public Google
Translate `gtx` endpoint. Results are cached to translate_cache.json next to
this script so re-runs (e.g. after generate_from_jisho_db.py adds new
subjects) only translate what's new.

Usage:
    python3 translate_meanings.py data/subjects.json data/subjects.json

Machine translation is a best-effort convenience, not a substitute for
review: short, context-free English phrases sometimes translate to the wrong
sense (e.g. "enter" -> "digitar" instead of "entrar"). `pt` meanings are used
as a fast-path/hint list alongside the LLM semantic grader (see
lib/features/grading/data/firebase_ai_meaning_grader.dart), not as the sole
source of truth, so this tradeoff is acceptable for bulk coverage — but spot
checks or manual corrections for specific entries are welcome.
"""
import json
import os
import sys
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

CACHE_PATH = os.path.join(os.path.dirname(__file__), "translate_cache.json")
ENDPOINT = "https://translate.googleapis.com/translate_a/single"


def translate_one(phrase: str, retries: int = 4) -> str:
    params = urllib.parse.urlencode(
        {"client": "gtx", "sl": "en", "tl": "pt", "dt": "t", "q": phrase}
    )
    url = f"{ENDPOINT}?{params}"
    last_err = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=15) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            return "".join(seg[0] for seg in data[0] if seg[0])
        except Exception as e:  # noqa: BLE001
            last_err = e
            time.sleep(0.5 * (attempt + 1))
    raise RuntimeError(f"failed to translate {phrase!r}: {last_err}")


def main() -> None:
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    in_path, out_path = sys.argv[1], sys.argv[2]

    with open(in_path, "r", encoding="utf-8") as f:
        subjects = json.load(f)

    try:
        with open(CACHE_PATH, "r", encoding="utf-8") as f:
            cache: dict[str, str] = json.load(f)
    except FileNotFoundError:
        cache = {}

    phrases = {m for v in subjects.values() for m in v["meanings"]["en"]}
    todo = [p for p in phrases if p not in cache]
    print(f"{len(phrases)} unique phrases, {len(todo)} left to translate")

    done, errors, last_save = 0, 0, time.time()

    def save_cache():
        with open(CACHE_PATH, "w", encoding="utf-8") as f:
            json.dump(cache, f, ensure_ascii=False)

    with ThreadPoolExecutor(max_workers=12) as pool:
        futures = {pool.submit(translate_one, p): p for p in todo}
        for fut in as_completed(futures):
            phrase = futures[fut]
            try:
                cache[phrase] = fut.result()
            except Exception as e:  # noqa: BLE001
                errors += 1
                print(f"ERROR translating {phrase!r}: {e}", file=sys.stderr)
            done += 1
            if done % 200 == 0 or time.time() - last_save > 15:
                save_cache()
                last_save = time.time()
                print(f"  {done}/{len(todo)} translated ({errors} errors)")

    save_cache()
    print(f"translation done: {done} attempted, {errors} errors")

    for v in subjects.values():
        v["meanings"]["pt"] = [cache.get(m, m) for m in v["meanings"]["en"]]

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(subjects, f, ensure_ascii=False, indent=1)
    print(f"wrote {out_path}")


if __name__ == "__main__":
    main()
