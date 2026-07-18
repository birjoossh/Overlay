#!/usr/bin/env python3
"""Builds hinglish-core/words.json from open datasets:

- Dakshina Hindi romanization lexicon (CC BY-SA 4.0, Google):
  Devanagari word -> attested Latin romanizations with counts.
  Most-attested romanization becomes the canonical spelling; the other
  attested romanizations become variants.
- OpenSubtitles Hindi frequency list (hermitdave/FrequencyWords, CC BY-SA):
  ranks words by daily-conversation usage. Words absent from it fall back
  to Dakshina attestation totals for ranking.
- The curated seed CSV (PackSources/hinglish-core.csv) is merged in last and
  wins on conflicts, preserving hand-picked typo variants (e.g. kse -> kaise).

Usage:
    python3 build_hinglish_pack.py [--limit 5000]
"""
import argparse
import csv
import json
import re
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).parent
LEXICON = HERE / "datasets" / "hi.translit.sampled.train.tsv"
FREQ = HERE / "datasets" / "hi_50k.txt"
EN_FREQ = HERE / "datasets" / "en_full.txt"
SEED_CSV = HERE / "PackSources" / "hinglish-core.csv"
OUT = HERE.parent / "App" / "Resources" / "Packs" / "hinglish-core" / "words.json"

ROM_RE = re.compile(r"^[a-z]{2,}$")

# Variants that are themselves common English words (e.g. "case" attested as a
# romanization of kaise) must not trigger corrections when the user is simply
# typing English.
COMMON_ENGLISH_CUTOFF = 2000


def load_common_english():
    words = set()
    for line in EN_FREQ.read_text(encoding="utf-8").splitlines()[:COMMON_ENGLISH_CUTOFF]:
        parts = line.split()
        if parts:
            words.add(parts[0])
    return words


def load_frequency():
    freq = {}
    for line in FREQ.read_text(encoding="utf-8").splitlines():
        parts = line.split()
        if len(parts) == 2 and parts[1].isdigit():
            freq[parts[0]] = int(parts[1])
    return freq


def load_lexicon():
    """dev_word -> list of (romanization, attestation_count)"""
    lex = defaultdict(list)
    for line in LEXICON.read_text(encoding="utf-8").splitlines():
        parts = line.split("\t")
        if len(parts) != 3:
            continue
        dev, rom, count = parts[0], parts[1].strip().lower(), parts[2]
        if ROM_RE.match(rom) and count.isdigit():
            lex[dev].append((rom, int(count)))
    return lex


def load_seed():
    entries = {}
    if not SEED_CSV.exists():
        return entries
    with SEED_CSV.open(newline="", encoding="utf-8") as f:
        for row in csv.reader(f):
            row = [c.strip() for c in row if c.strip()]
            if not row or row[0].startswith("#"):
                continue
            canonical, frequency, *variants = row
            entries[canonical.lower()] = {
                "variants": [v.lower() for v in variants],
                "frequency": int(frequency),
            }
    return entries


def main(limit):
    freq = load_frequency()
    lex = load_lexicon()

    scored = []
    for dev, roms in lex.items():
        roms.sort(key=lambda rc: -rc[1])
        canonical = roms[0][0]
        variants = [r for r, _ in roms[1:] if r != canonical]
        attest_total = sum(c for _, c in roms)
        conversational = freq.get(dev, 0)
        scored.append((conversational, attest_total, canonical, variants))

    # Daily-conversation words first, then Wikipedia-attestation weight.
    scored.sort(key=lambda t: (-t[0], -t[1], t[2]))

    merged = {}  # canonical -> {"variants": set, "frequency": int}
    for conversational, attest_total, canonical, variants in scored:
        if len(merged) >= limit and canonical not in merged:
            continue
        entry = merged.setdefault(canonical, {"variants": set(), "frequency": 0})
        entry["variants"].update(variants)
        entry["frequency"] = max(entry["frequency"], conversational or attest_total)

    # Curated seed entries win: their variants are appended, frequency kept
    # at the higher of the two, and they are always included.
    for canonical, seed in load_seed().items():
        entry = merged.setdefault(canonical, {"variants": set(), "frequency": 0})
        entry["variants"].update(seed["variants"])
        entry["frequency"] = max(entry["frequency"], seed["frequency"])

    common_english = load_common_english()
    seed_variants = {v for s in load_seed().values() for v in s["variants"]}

    entries = []
    for canonical in sorted(merged):
        e = merged[canonical]
        variants = sorted(
            v for v in e["variants"]
            if v != canonical and (v in seed_variants or v not in common_english)
        )
        entries.append({
            "canonical": canonical,
            "variants": variants,
            "frequency": e["frequency"],
        })

    OUT.write_text(
        json.dumps({"entries": entries}, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(entries)} entries to {OUT}")
    print(f"  with variants: {sum(1 for e in entries if e['variants'])}")
    print(f"  total variant strings: {sum(len(e['variants']) for e in entries)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--limit", type=int, default=5000)
    main(parser.parse_args().limit)
