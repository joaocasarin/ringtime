#!/usr/bin/env python3
"""Fails the build if a language file is missing a key from `enum L10n`, or has an unknown one.

Run by the "Check localization" build phase."""
import json
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
source = (root / "Sources/Ringtime/Localization/L10n.swift").read_text()
enum_body = re.search(r"enum L10n: String, CaseIterable \{(.*?)\n\}", source, re.S).group(1)
keys = set()
for line in enum_body.splitlines():
    line = line.split("//")[0].strip()
    if line.startswith("case "):
        keys.update(k.strip() for k in line[5:].split(",") if k.strip())

ok = True
for path in sorted((root.parent / "shared/localization").glob("*.json")):
    try:
        data = json.loads(path.read_text())
    except PermissionError:
        print(f"error: {path.name}: add it to scripts/localization-files.xcfilelist so the build can read it")
        ok = False
        continue
    if data["language"]["code"] != path.stem:
        print(f"error: {path.name}: language.code is {data['language']['code']!r}, expected {path.stem!r}")
        ok = False
    present = set(data["strings"])
    for key in sorted(keys - present):
        print(f"error: {path.name}: missing key {key!r}")
        ok = False
    for key in sorted(present - keys):
        print(f"error: {path.name}: unknown key {key!r} (not in enum L10n)")
        ok = False

if not ok:
    sys.exit(1)
print(f"Localization OK: {len(keys)} keys in every language.")
