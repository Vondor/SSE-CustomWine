#!/bin/sh
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Fails when the repository tracks a file that must never be committed
# (AGENTS.md §3.1 rule 12): installers and program files, redistributable
# DLLs, Wine prefix parts, certificates and keys, logs and traces.
#
#   tools/check-forbidden-files.sh
#
# Prints the offending paths and exits 1; prints the number of files checked
# and exits 0 when the repository is clean.

set -eu

cd "$(dirname "$0")/.."

pattern='\.(exe|msi|msp|msu|cab|dll|ocx|sys|pfx|p12|key|pem|log|trace)$'
pattern="$pattern"'|(^|/)(drive_c|dosdevices|prefix|prefixes)/'
pattern="$pattern"'|(^|/)(system|user|userdef)\.reg$'

total=$(git ls-files | wc -l)
bad=$(git ls-files | grep -iE "$pattern" || true)
if [ -n "$bad" ]; then
    echo "These files must never be committed (AGENTS.md §3.1 rule 12):"
    echo "$bad"
    exit 1
fi
echo "Checked $total tracked files: none forbidden."
