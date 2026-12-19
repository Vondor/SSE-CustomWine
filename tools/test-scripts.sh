#!/bin/sh
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Tests the install scripts without Wine, Bottles or SSE: small stand-in
# commands (stubs) for wine, wineboot, winecfg and xdg-user-dir record what
# they were asked and create the folders a real Wine prefix would have. The
# tests check option handling, error messages, the never-overwrite rule
# (AGENTS.md §3.1 rule 7), the Documents link (D-012), the VC140.CRT stand-in
# (O-001) and that no script reads from the keyboard (no activation code,
# rule 13). They run in CI and locally:
#
#   sh tools/test-scripts.sh

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sse-test.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM

passed=0
failed=0
ok() { passed=$((passed + 1)); printf 'ok    %s\n' "$1"; }
bad() { failed=$((failed + 1)); printf 'FAIL  %s\n' "$1"; [ -z "${2:-}" ] || printf '      %s\n' "$2"; }

# run NAME SCRIPT ARGS...: runs a script with the stubs first in PATH, a fake
# HOME and stdin closed; sets $rc and $out (stdout and stderr together).
run() {
    script=$1
    shift
    set +e
    out=$(HOME="$work/home" USER=tester PATH="$work/stubs:$PATH" WINE_STUB_VERSION="${WINE_STUB_VERSION:-wine-11.0}" \
        sh "$root/$script" "$@" </dev/null 2>&1)
    rc=$?
    set -e
}
expect_fail() { # NAME PATTERN
    if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q -- "$2"; then ok "$1"; else bad "$1" "exit $rc: $out"; fi
}
check() { # NAME COMMAND...: passes when the command succeeds
    name=$1
    shift
    if "$@"; then ok "$name"; else bad "$name"; fi
}
expect_ok() { # NAME PATTERN
    if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q -- "$2"; then ok "$1"; else bad "$1" "exit $rc: $out"; fi
}

# --- stubs -------------------------------------------------------------
mkdir -p "$work/stubs" "$work/home/Documents"
cat >"$work/stubs/wine" <<'EOF'
#!/bin/sh
[ "${1:-}" = "--version" ] && { echo "$WINE_STUB_VERSION"; exit 0; }
echo "wine $*" >>"$WINEPREFIX/stub.log"
EOF
cat >"$work/stubs/wineboot" <<'EOF'
#!/bin/sh
# Creates what a new prefix has: an empty Documents folder (as Wine does when
# it cannot link it) and the side-by-side manifests folder.
mkdir -p "$WINEPREFIX/drive_c/users/$USER/Documents" "$WINEPREFIX/drive_c/windows/winsxs/manifests"
echo "wineboot $* WINEDLLOVERRIDES=${WINEDLLOVERRIDES:-}" >>"$WINEPREFIX/stub.log"
EOF
cat >"$work/stubs/winecfg" <<'EOF'
#!/bin/sh
echo "winecfg $*" >>"$WINEPREFIX/stub.log"
EOF
cat >"$work/stubs/xdg-user-dir" <<'EOF'
#!/bin/sh
echo "$HOME/Documents"
EOF
chmod +x "$work/stubs/"*

# --- sse-install.sh ----------------------------------------------------
s=sse-install.sh

run $s --help
expect_ok "$s --help shows the options" "--installer FILE"

run $s
expect_fail "$s without --year stops" "please give the tax year"

run $s --year 26
expect_fail "$s rejects a wrong year" "please give the tax year"

run $s --year 2026
expect_fail "$s without --installer stops" "please give the installer"

run $s --year 2026 --installer "$work/missing.exe"
expect_fail "$s with a missing installer file stops" "installer not found"

run $s --year 2026 --frobnicate
expect_fail "$s rejects an unknown option" "unknown option"

# A folder that is not a Wine prefix is refused and left as it was.
mkdir -p "$work/notwine"
echo "user data" >"$work/notwine/keep.txt"
run $s --year 2026 --no-run --prefix "$work/notwine"
expect_fail "$s refuses a folder that is not a Wine prefix" "not a Wine prefix"
check "$s leaves that folder untouched" test "$(ls -A "$work/notwine")" = keep.txt

# A full run of the prefix steps against the stubs.
p="$work/home/.local/share/sse-customwine/SteuerSparErklaerung-2026"
run $s --year 2026 --no-run
expect_ok "$s --no-run prepares a prefix" "The prefix is ready."
check "$s uses the default prefix folder with the year (D-017)" test -d "$p"
check "$s turns off mscoree and mshtml while creating the prefix (O-010)" \
    grep -q 'WINEDLLOVERRIDES=mscoree=;mshtml=' "$p/stub.log"
check "$s sets Windows 11 (O-003)" grep -q 'winecfg -v win11' "$p/stub.log"
docs="$p/drive_c/users/tester/Documents"
if [ -L "$docs" ] && [ "$(readlink -f "$docs")" = "$(readlink -f "$work/home/Documents")" ]; then
    ok "$s links the prefix's Documents to the real one (D-012)"
else
    bad "$s links the prefix's Documents to the real one (D-012)"
fi
n=$(find "$p/drive_c/windows/winsxs/manifests" -name '*_microsoft.vc140.crt_*.manifest' | wc -l)
check "$s writes the two VC140.CRT stand-ins (O-001)" test "$n" -eq 2
if grep -l -i 'file name=\|<file ' "$p/drive_c/windows/winsxs/manifests/"*.manifest >/dev/null 2>&1; then
    bad "the VC140.CRT stand-ins list no files"
else
    ok "the VC140.CRT stand-ins list no files"
fi

# The Wine version note (D-013): Wine 10 gets a note, Wine 11 none.
if printf '%s' "$out" | grep -q "tested with Wine 11"; then bad "$s: no Wine note with Wine 11"; else ok "$s: no Wine note with Wine 11"; fi
WINE_STUB_VERSION="wine-10.0 (Ubuntu 10.0~repack)" run $s --year 2026 --no-run --prefix "$work/w10"
expect_ok "$s: a note (not an error) with Wine 10" "tested with Wine 11"

# An existing prefix, given with --prefix (D-017 keeps this for experts):
# adding a year beside another one.
mkdir -p "$p/drive_c/Program Files (x86)/Steuertipps/SteuerSparErklaerung/Steuerjahr 2025"
# The stub wineboot writes no registry; give the prefix one, as Wine would.
[ -f "$p/system.reg" ] || echo "REGEDIT4" >"$p/system.reg"
cp "$p/system.reg" "$work/system.reg.before"
before=$(ls -A "$p")
run $s --year 2025 --no-run --yes --prefix "$p"
expect_fail "$s refuses a tax year that is already installed" "already installed"
run $s --year 2027 --no-run --prefix "$p"
expect_fail "$s asks before adding a year, and stops without a terminal" "not asking without a terminal"
check "$s changed nothing when it stopped" test "$(ls -A "$p")" = "$before"
run $s --year 2027 --no-run --yes --prefix "$p"
expect_ok "$s adds a year to the existing prefix with --yes" "using the existing Wine prefix"
backup_matches() { for b in "$p"/sse-customwine-backup-*/system.reg; do cmp -s "$b" "$work/system.reg.before" && return 0; done; return 1; }
check "$s keeps a copy of the registry files" backup_matches
check "$s keeps the other year" test -d "$p/drive_c/Program Files (x86)/Steuertipps/SteuerSparErklaerung/Steuerjahr 2025"

# One prefix per tax year (D-017): another year gets its own default prefix.
before=$(ls -A "$p")
run $s --year 2025 --no-run
expect_ok "$s --no-run prepares a prefix for another year" "The prefix is ready."
check "$s gives another year its own prefix (D-017)" test -d "$work/home/.local/share/sse-customwine/SteuerSparErklaerung-2025"
check "$s leaves the other year's prefix alone" test "$(ls -A "$p")" = "$before"

# Settings per tax year (D-018): years/YEAR.conf.
run $s --year 2026 --no-run --prefix "$work/y2026"
expect_ok "$s reads the settings of its year" "Settings for tax year 2026: years/2026.conf"
run $s --year 2027 --no-run --prefix "$work/y2027"
expect_ok "$s uses the newest earlier year for an untested year" "Using the settings of 2026"
run $s --year 2019 --no-run --prefix "$work/y2019"
expect_ok "$s uses the oldest year for a year before all of them" "Using the settings of 2025"
set +e
out=$(sh -c '. "$1/years/profile.sh"; say() { printf "%s\n" "$*"; }; sse_version=32.22.17
    check_installer_version /tmp/Win-SteuerSparErklaerung_32.99.1.exe
    check_installer_version /tmp/Win-SteuerSparErklaerung_32.22.17.exe' sh "$root" 2>&1)
set -e
has_note() { printf '%s' "$out" | grep -q "your installer is SSE 32.99.1"; }
check "a newer installer than the tested one gets a note" has_note
check "the tested installer gets no note" test "$(printf '%s\n' "$out" | grep -c "your installer")" -eq 1
for f in "$root"/years/20[0-9][0-9].conf; do
    y=${f##*/}
    y=${y%.conf}
    missing=""
    for key in sse_version program_dir windows_version wine_tested bottles_runner; do
        grep -q "^$key=." "$f" || missing="$missing $key"
    done
    if [ -z "$missing" ]; then ok "years/$y.conf has every setting"; else bad "years/$y.conf has every setting" "missing:$missing"; fi
    check "years/$y.conf has a Lutris script" test -f "$root/lutris/steuersparerklaerung-$y.yaml"
done

# --- bottles/sse-bottles.sh ---------------------------------------------
s=bottles/sse-bottles.sh
touch "$work/installer.exe"

run $s --help
expect_ok "$s --help shows the options" "--keep-help-sandbox"

run $s --installer "$work/installer.exe"
expect_fail "$s without --year stops" "please give the tax year"

run $s --year 2026
expect_fail "$s without --installer stops" "please give the installer"

run $s --year 2026 --installer "$work/installer.exe" --bottle 'my bottle'
expect_fail "$s rejects a bottle name with spaces" "without spaces"

run $s --year 2026 --frobnicate
expect_fail "$s rejects an unknown option" "unknown option"

# Without Flatpak the script stops with a hint (PATH without flatpak).
set +e
out=$(HOME="$work/home" PATH="$work/stubs" /bin/sh "$root/$s" --year 2026 --installer "$work/installer.exe" </dev/null 2>&1)
rc=$?
set -e
expect_fail "$s without Flatpak says how to install it" "Flatpak is not installed"

# --- every script ------------------------------------------------------
# No script reads from the keyboard except the yes/no question before a tax
# year is added to an existing prefix (read -r answer): the activation code is
# typed into SSE itself, never into a script (AGENTS.md §3.1 rule 13).
readers=$(git -C "$root" ls-files '*.sh' | grep -v '^tools/test-scripts.sh$' | while read -r f; do
    grep -n -E '(^|[;&|[:space:]])read([[:space:]]|$)' "$root/$f" \
        | grep -v -E '^[0-9]+:[[:space:]]*#' | grep -v -E 'while (IFS= )?read -r|read -r answer$' | sed "s#^#$f:#"
done)
if [ -z "$readers" ]; then ok "no script reads input from the keyboard (besides yes/no)"; else bad "no script reads input from the keyboard (besides yes/no)" "$readers"; fi

printf '\n%s passed, %s failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
