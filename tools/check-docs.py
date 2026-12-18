#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Checks the docs without network access.

1. Every relative link in a Markdown file points to a file that exists, and
   a link with "#anchor" to a heading that exists (GitHub's heading ids).
2. Every decision, question and observation number named anywhere in the
   repository (D-012, Q-004, O-009, ...) exists: D and Q as a row in
   docs/DECISIONS.md that is not "Reserved", O as a heading in
   docs/OBSERVATIONS.md.

Run: python3 tools/check-docs.py
"""

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors = []


def tracked(pattern):
    out = subprocess.run(["git", "ls-files", "-z", pattern], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout
    return [ROOT / p for p in out.split("\0") if p]


def strip_code(text):
    """Removes fenced code blocks and inline code, where links are examples."""
    text = re.sub(r"^```.*?^```", "", text, flags=re.S | re.M)
    return re.sub(r"`[^`\n]*`", "", text)


def slug(heading):
    """GitHub's heading id: lower case, punctuation dropped, spaces to '-'."""
    heading = re.sub(r"[`*_]", "", heading.strip()).lower()
    heading = re.sub(r"[^\w\- ]", "", heading)
    return heading.replace(" ", "-")


def anchors(path, cache={}):
    if path not in cache:
        text = re.sub(r"^```.*?^```", "", path.read_text(encoding="utf-8"), flags=re.S | re.M)
        ids, seen = set(), {}
        for h in re.findall(r"^#{1,6}\s+(.+?)\s*#*\s*$", text, flags=re.M):
            s = slug(h)
            n = seen.get(s, 0)
            seen[s] = n + 1
            ids.add(s if n == 0 else f"{s}-{n}")
        ids.update(re.findall(r'<a\s+(?:id|name)="([^"]+)"', text))
        cache[path] = ids
    return cache[path]


# 1. Links
link_re = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
for md in tracked("*.md"):
    for target in link_re.findall(strip_code(md.read_text(encoding="utf-8"))):
        if re.match(r"^[a-z][a-z0-9+.-]*:", target, flags=re.I):
            continue  # https:, mailto: and so on: not checked offline
        file_part, _, anchor = target.partition("#")
        dest = (md.parent / file_part).resolve() if file_part else md
        rel = md.relative_to(ROOT)
        if not dest.exists():
            errors.append(f"{rel}: link to missing file '{target}'")
            continue
        if anchor and dest.suffix == ".md" and anchor not in anchors(dest):
            errors.append(f"{rel}: link to missing heading '{target}'")

# 2. D-, Q- and O- numbers
decisions = (ROOT / "docs/DECISIONS.md").read_text(encoding="utf-8")
defined = {}
for num, status in re.findall(r"^\|\s*([DQ]-\d{3})\s*\|\s*([^|]*?)\s*\|", decisions, flags=re.M):
    defined[num] = status
observations = (ROOT / "docs/OBSERVATIONS.md").read_text(encoding="utf-8")
defined.update({num: "heading" for num in re.findall(r"^##\s+(O-\d{3})\b", observations, flags=re.M)})

files = [p for p in tracked("*") if p.suffix in {".md", ".sh", ".yaml", ".yml", ".py", ".reg"}]
for path in files:
    text = path.read_text(encoding="utf-8")
    for num in sorted(set(re.findall(r"\b([DQO]-\d{3})\b", text))):
        rel = path.relative_to(ROOT)
        if num not in defined:
            errors.append(f"{rel}: names {num}, which is not defined")
        elif defined[num] == "Reserved" and path.name != "DECISIONS.md":
            errors.append(f"{rel}: names {num}, which is only a Reserved row")

for e in errors:
    print(e)
print(f"Checked links in {len(tracked('*.md'))} Markdown files and numbers in {len(files)} files: "
      f"{len(errors)} problem(s).")
sys.exit(1 if errors else 0)
