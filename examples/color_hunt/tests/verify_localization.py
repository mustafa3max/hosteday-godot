#!/usr/bin/env python3
import csv
import pathlib
import re
import sys


root = pathlib.Path(__file__).resolve().parents[1]
csv_path = root / "localization" / "translations.csv"
with csv_path.open(encoding="utf-8-sig", newline="") as stream:
    rows = list(csv.DictReader(stream))

defined = {row["keys"] for row in rows}
used: set[str] = set()
files = list(root.rglob("*.gd")) + list(root.rglob("*.tscn"))
for path in files:
    content = path.read_text(encoding="utf-8")
    used.update(re.findall(r'tr\(["\']([a-z0-9_]+)["\']\)', content))

missing = sorted(used - defined)
if missing:
    print("Missing translation keys:", ", ".join(missing))
    sys.exit(1)

required = {"keys", "en", "ar"}
with csv_path.open(encoding="utf-8-sig", newline="") as stream:
    columns = set(next(csv.reader(stream)))
if not required.issubset(columns):
    print("translations.csv must contain keys,en,ar columns")
    sys.exit(1)

allowed_symbols = {"", "▲"}
for path in root.rglob("*.tscn"):
    content = path.read_text(encoding="utf-8")
    for literal in re.findall(r'(?:^|\n)(?:text|placeholder_text) = "([^"]*)"', content):
        if literal not in defined and literal not in allowed_symbols:
            print(f"Untranslated scene text in {path.relative_to(root)}: {literal}")
            sys.exit(1)

print(f"PASS: {len(used)} used translation keys are defined in {len(defined)} entries")
