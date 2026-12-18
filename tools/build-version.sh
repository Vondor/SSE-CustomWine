#!/bin/sh
# SPDX-FileCopyrightText: 2026 Vondor
# SPDX-License-Identifier: CC0-1.0
#
# Prints the version of the build made from the checked-out commit (D-004):
#
#   tools/build-version.sh            -> e.g. 0.261218.0
#
# The form is MAJOR.YYMMDD.N: MAJOR is 0 until the maintainer declares the
# first shippable release (then raise MAJOR below, in a pull request that
# prepares a build for users). YYMMDD is the commit's date in UTC; N counts
# the commits of that date on the branch's first-parent line, starting at 0.
# On main every merged pull request is one such commit, so each merge raises
# the number and no pull request edits a version file. Needs the full history
# (CI checks out with fetch-depth 0). Prints nothing, and succeeds, when git
# can't tell.

set -eu

MAJOR=0

cd "$(dirname "$0")/.."

date=$(TZ=UTC git log -1 --date=format-local:%y%m%d --format=%cd 2>/dev/null) || exit 0
[ -n "$date" ] || exit 0
count=$(TZ=UTC git log --first-parent --date=format-local:%y%m%d --format=%cd 2>/dev/null |
    grep -c "^$date\$") || exit 0
[ "$count" -ge 1 ] || exit 0
echo "$MAJOR.$date.$((count - 1))"
