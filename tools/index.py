#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Writes widgets.json from the manifests; --check only compares."""
import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
VERSION = (REPO / "VERSION").read_text().strip()
manifests = [json.loads(p.read_text(encoding="utf-8")) for p in (REPO / "widgets").glob("*/manifest.json")]
widgets = [{k: v for k, v in m.items() if k != "order"} for m in sorted(manifests, key=lambda m: m["order"])]
text = json.dumps({"interface": 1, "version": VERSION, "widgets": widgets}, ensure_ascii=False, indent=2) + "\n"
target = REPO / "widgets.json"
if "--check" in sys.argv:
    sys.exit(0 if target.read_text(encoding="utf-8") == text else "widgets.json is out of date: run tools/index.py")
target.write_text(text, encoding="utf-8")
