#!/usr/bin/env python3
"""Converts a pack's source CSV (canonical,variant1,variant2,...) plus a small
frequency hint into words.json. Not shipped in the app -- an authoring-time
helper only. Usage:

    python3 Scripts/build_pack.py Scripts/PackSources/hinglish-core.csv App/Resources/Packs/hinglish-core/words.json
"""
import csv
import json
import sys


def build(csv_path: str, out_path: str) -> None:
    entries = []
    with open(csv_path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        for row in reader:
            row = [cell.strip() for cell in row if cell.strip()]
            if not row or row[0].startswith("#"):
                continue
            canonical, frequency, *variants = row
            entries.append({
                "canonical": canonical,
                "variants": variants,
                "frequency": int(frequency),
            })

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump({"entries": entries}, f, indent=2, ensure_ascii=False)
        f.write("\n")

    print(f"Wrote {len(entries)} entries to {out_path}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    build(sys.argv[1], sys.argv[2])
