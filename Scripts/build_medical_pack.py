#!/usr/bin/env python3
"""Builds medical-general/words.json from open datasets:

- MeSH 2026 descriptors (US National Library of Medicine; freely usable
  vocabulary produced by the US government): descriptor names and entry
  terms provide the medical vocabulary. Only single, purely-alphabetic
  words are kept, since the keyboard engine matches word tokens.
- OpenSubtitles English frequency list (hermitdave/FrequencyWords) ranks
  terms by daily-conversation usage. The most common English words are
  excluded (the stock iOS dictionary already handles them); the next
  `limit` most frequent medical terms are kept.
- The curated seed CSV (PackSources/medical-general.csv) is merged in last
  and wins on conflicts, preserving hand-picked misspelling variants.

Usage:
    python3 build_medical_pack.py [--limit 5000] [--exclude-top 3000]
"""
import argparse
import csv
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).parent
MESH_XML = HERE / "datasets" / "desc2026.xml"
FREQ = HERE / "datasets" / "en_full.txt"
SEED_CSV = HERE / "PackSources" / "medical-general.csv"
OUT = HERE.parent / "App" / "Resources" / "Packs" / "medical-general" / "words.json"

WORD_RE = re.compile(r"^[a-z]{4,}$")


def load_frequency():
    freq = {}
    for rank, line in enumerate(FREQ.read_text(encoding="utf-8").splitlines()):
        parts = line.split()
        if len(parts) == 2 and parts[1].isdigit():
            freq[parts[0]] = (rank, int(parts[1]))
    return freq


# MeSH tree categories to keep: A=Anatomy, C=Diseases, D=Chemicals & Drugs,
# E=Analytical/Diagnostic/Therapeutic Techniques, F03=Mental Disorders.
# Excludes organisms, geography, social/occupational categories, and general
# behavior/psychology (F01/F02), which otherwise fill the list with
# non-clinical words (cats, persia, smiling, guilt...).
CLINICAL_TREES = ("A", "C", "D", "E", "F03")


def mesh_terms():
    """Yields lowercase single-word strings from clinical-category descriptors."""
    seen = set()
    for _, elem in ET.iterparse(MESH_XML, events=("end",)):
        if elem.tag != "DescriptorRecord":
            continue
        trees = [t.text or "" for t in elem.iter("TreeNumber")]
        if any(t.startswith(CLINICAL_TREES) for t in trees):
            for s in elem.iter("String"):
                text = (s.text or "").strip().lower()
                if WORD_RE.match(text) and text not in seen:
                    seen.add(text)
                    yield text
        elem.clear()  # keep memory bounded on the 300MB file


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


def main(limit, exclude_top):
    freq = load_frequency()

    ranked = []
    for term in mesh_terms():
        rank, count = freq.get(term, (None, 0))
        if rank is not None and rank < exclude_top:
            continue  # ordinary English, stock dictionary covers it
        ranked.append((count, term))

    ranked.sort(key=lambda t: (-t[0], t[1]))
    kept = ranked[:limit]

    merged = {term: {"variants": set(), "frequency": count} for count, term in kept}

    for canonical, seed in load_seed().items():
        entry = merged.setdefault(canonical, {"variants": set(), "frequency": 0})
        entry["variants"].update(seed["variants"])
        entry["frequency"] = max(entry["frequency"], seed["frequency"])

    entries = []
    for canonical in sorted(merged):
        e = merged[canonical]
        variants = sorted(v for v in e["variants"] if v != canonical)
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
    print(f"  in daily-use frequency list: {sum(1 for c, _ in kept if c > 0)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--limit", type=int, default=5000)
    parser.add_argument("--exclude-top", type=int, default=3000)
    args = parser.parse_args()
    main(args.limit, args.exclude_top)
