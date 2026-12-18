#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Checks the Lutris install scripts in lutris/ without running Lutris.

Each lutris/steuersparerklaerung-YEAR.yaml must parse as YAML and keep the
recipe steps the docs promise: no Wine-Mono question (O-010), Windows 11
(O-003), the two VC140.CRT stand-ins without files (O-001), the MSI install
with msiexec instead of setup.exe (O-004), the Documents link (D-012), no
DXVK (docs/LUTRIS.md), and the tax year used consistently.

Run: python3 tools/check-lutris.py   (needs PyYAML, Debian/Ubuntu: python3-yaml)
"""

import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
errors = []


def check(path):
    rel = path.relative_to(ROOT)

    def fail(msg):
        errors.append(f"{rel}: {msg}")

    m = re.fullmatch(r"steuersparerklaerung-(20\d\d)\.yaml", path.name)
    if not m:
        fail("file name must be steuersparerklaerung-YEAR.yaml")
        return
    year = m.group(1)
    try:
        doc = yaml.safe_load(path.read_text(encoding="utf-8"))
    except yaml.YAMLError as e:
        fail(f"not valid YAML: {e}")
        return

    for key in ("name", "game_slug", "version", "slug", "runner", "script"):
        if key not in doc:
            fail(f"top-level key '{key}' is missing")
    if doc.get("runner") != "wine":
        fail("runner must be 'wine' (plain Wine, D-005)")
    if year not in str(doc.get("name", "")) or year not in str(doc.get("slug", "")):
        fail(f"name and slug must name the tax year {year}")

    script = doc.get("script") or {}
    game = script.get("game") or {}
    if f"Steuerjahr {year}" not in str(game.get("exe", "")):
        fail(f"game.exe must point into 'Steuerjahr {year}'")
    if game.get("desktop_integration") is not True:
        fail("game.desktop_integration must be true, or Lutris replaces the Documents link (D-012)")

    wine = script.get("wine") or {}
    if wine.get("dxvk") is not False:
        fail("wine.dxvk must be false")
    if "version" in wine:
        fail("wine.version must not be set (Lutris 0.5.22/0.5.23 bug, docs/LUTRIS.md)")

    steps = script.get("installer") or []
    tasks = [s["task"] for s in steps if isinstance(s, dict) and "task" in s]
    names = [t.get("name") for t in tasks]

    prefix = next((t for t in tasks if t.get("name") == "create_prefix"), None)
    if not prefix:
        fail("no create_prefix task")
    else:
        if prefix.get("arch") != "win64":
            fail("create_prefix must use arch win64")
        ov = prefix.get("overrides") or {}
        if ov.get("mscoree") != "disabled" or ov.get("mshtml") != "disabled":
            fail("create_prefix must turn off mscoree and mshtml (no Wine-Mono question, O-010)")
        if names.index("create_prefix") != 0:
            fail("create_prefix must be the first task")

    if not any(t.get("name") == "set_regedit" and t.get("key") == "Version" and t.get("value") == "win11"
               for t in tasks):
        fail("no set_regedit task that sets Windows 11 (O-003)")

    manifests = [s["write_file"] for s in steps if isinstance(s, dict) and "write_file" in s
                 and "microsoft.vc140.crt" in str(s["write_file"].get("file", "")).lower()]
    archs = sorted(re.search(r"manifests/(\w+?)_", w["file"]).group(1) for w in manifests)
    if archs != ["amd64", "x86"]:
        fail(f"need the amd64 and x86 VC140.CRT stand-ins (O-001), found {archs}")
    for w in manifests:
        if re.search(r"<file\b", w.get("content", ""), flags=re.I):
            fail("a VC140.CRT stand-in must list no files (nothing from Microsoft)")

    if not any(isinstance(s, dict) and "extract" in s and s["extract"].get("format") == "7z" for s in steps):
        fail("no 7z extract step for the installer")
    msi = [t for t in tasks if t.get("name") == "wineexec" and t.get("executable") == "msiexec"]
    if not msi:
        fail("no wineexec task that runs msiexec (setup.exe fails, O-004)")
    for t in msi:
        args = str(t.get("args", ""))
        if "/i " not in args or "/qb" not in args or f"SJ-{year}" not in args:
            fail(f"msiexec args must be '/i ...SJ-{year}.msi /qb'")

    if any(str(t.get("executable", "")).lower().endswith("setup.exe") for t in tasks):
        fail("must not run SSE's setup.exe (O-004)")
    text = path.read_text(encoding="utf-8")
    if re.search(r"freischaltcode\s*[:=]", text, flags=re.I):
        fail("must never contain or ask for an activation code (AGENTS.md §3.1 rule 13)")


files = sorted((ROOT / "lutris").glob("*.yaml")) + sorted((ROOT / "lutris").glob("*.yml"))
for f in files:
    check(f)
for e in errors:
    print(e)
print(f"Checked {len(files)} Lutris install script(s): {len(errors)} problem(s).")
sys.exit(1 if errors or not files else 0)
