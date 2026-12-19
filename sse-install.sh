#!/bin/sh
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Installs your own copy of SteuerSparErklärung (SSE) into its own Wine
# prefix, then starts the program. Each tax year gets its own prefix
# (D-017): next year, run the script again with the new installer and the
# new --year; last year's prefix stays as it is. You type your
# activation code yourself in the program's own "Programm freischalten"
# dialog; this script never asks for it, reads it or stores it
# (AGENTS.md §3.1 rule 13).
#
#   ./sse-install.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
#
# Options:
#   --year YEAR         tax year ("Steuerjahr") of the installer, e.g. 2026
#   --installer FILE    the SSE installer you downloaded (.exe)
#   --prefix DIR        the Wine prefix for SSE
#                       (default: ~/.local/share/sse-customwine/SteuerSparErklaerung-YEAR, D-017)
#   --yes               install into an existing prefix (--prefix) without asking
#   --no-run            prepare the prefix only, do not install SSE
#
# If the prefix exists already (for example one you give with --prefix that
# holds another tax year), the script says what it will add, asks first, and keeps a copy of the prefix's registry
# files; it removes nothing (AGENTS.md §3.1 rule 7). Every recipe step names
# the observation behind it; details are in docs/OBSERVATIONS.md.

set -eu

say() { printf '%s\n' "$*"; }
die() { printf 'Fehler / Error: %s\n' "$*" >&2; exit 1; }

year=""
installer=""
prefix=""
run_installer=1
assume_yes=0

while [ $# -gt 0 ]; do
    case "$1" in
        --year) [ $# -ge 2 ] || die "--year needs a value, e.g. --year 2026"; year=$2; shift 2 ;;
        --installer) [ $# -ge 2 ] || die "--installer needs the path of the SSE .exe"; installer=$2; shift 2 ;;
        --prefix) [ $# -ge 2 ] || die "--prefix needs a folder"; prefix=$2; shift 2 ;;
        --no-run) run_installer=0; shift ;;
        --yes) assume_yes=1; shift ;;
        -h|--help) sed -n '5,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option '$1'. See: $0 --help" ;;
    esac
done

case "$year" in
    20[0-9][0-9]) ;;
    *) die "please give the tax year with --year, e.g. --year 2026 (the installer window title says 'Steuerjahr YEAR')." ;;
esac
if [ "$run_installer" -eq 1 ]; then
    [ -n "$installer" ] || die "please give the installer with --installer PATH/TO/Win-SteuerSparErklaerung_....exe"
    [ -f "$installer" ] || die "installer not found: $installer"
fi
[ -n "$prefix" ] || prefix="${XDG_DATA_HOME:-$HOME/.local/share}/sse-customwine/SteuerSparErklaerung-$year"

# The settings tested for this tax year (D-018): years/YEAR.conf.
here=${0%/*}
[ "$here" = "$0" ] && here=.
here=$(cd "$here" && pwd)
# shellcheck source=years/profile.sh
. "$here/years/profile.sh"
load_year_profile "$here/years" "$year"
[ "$run_installer" -eq 1 ] && check_installer_version "$installer"

command -v wine >/dev/null 2>&1 || die "Wine is not installed. On Kubuntu/Ubuntu: sudo apt install wine wine64 7zip (see README)."
if [ "$run_installer" -eq 1 ]; then
    command -v 7z >/dev/null 2>&1 || die "7z is not installed. It unpacks the SSE installer. On Kubuntu/Ubuntu: sudo apt install 7zip (see README)."
fi

# One prefix per tax year (D-017), so a new year can never break the one in
# use, and an old year is removed by deleting its folder: SSE's own uninstall
# leaves most files behind while a newer year shares the prefix (O-014).
# An existing prefix (an earlier --no-run, or one given with --prefix) gets
# the tax year added beside whatever is in it; the script asks first, removes nothing and
# keeps a copy of the registry files, the only files it changes besides
# adding the program (AGENTS.md §3.1 rule 7).
existing=0
if [ -e "$prefix" ]; then
    [ -f "$prefix/system.reg" ] && [ -d "$prefix/drive_c" ] \
        || die "the folder $prefix exists but is not a Wine prefix. Choose another folder with --prefix."
    for d in "$prefix/drive_c/Program Files/Steuertipps/SteuerSparErklaerung/Steuerjahr $year" \
             "$prefix/drive_c/Program Files (x86)/Steuertipps/SteuerSparErklaerung/Steuerjahr $year"; do
        [ -d "$d" ] && die "SSE for tax year $year is already installed in $prefix. For updates use SSE's own update function."
    done
    existing=1
    say "The Wine prefix $prefix exists already."
    say "This script will install SSE $year into it, beside anything already there. It removes nothing;"
    say "your tax cases in Documents are not touched. A copy of the prefix's registry files is kept."
    if [ "$assume_yes" -eq 0 ]; then
        [ -t 0 ] || die "not asking without a terminal. Run it in a terminal, or add --yes to agree."
        printf 'Weiter? / Continue? [j/y/N] '
        read -r answer
        case "$answer" in
            j|J|y|Y|ja|Ja|yes|Yes) ;;
            *) die "stopped; nothing was changed." ;;
        esac
    fi
fi

say "Wine: $(wine --version)"
# Baseline is Wine 11 (D-013, O-011). Wine 10 worked as well (O-001 to O-008),
# so an older Wine only gets a note, not an error.
wine_major=$(wine --version 2>/dev/null | sed -n 's/^wine-\([0-9][0-9]*\).*/\1/p')
if [ -n "$wine_major" ] && [ "$wine_major" -lt 11 ]; then
    say "Note: this project is tested with Wine 11 (WineHQ 'winehq-stable'). Wine 10 also worked in our tests; see README."
fi
say "Prefix for tax year $year: $prefix"

WINEPREFIX=$prefix
WINEDEBUG=${WINEDEBUG:--all}
export WINEPREFIX WINEDEBUG

mkdir -p "$(dirname "$prefix")"

if [ "$existing" -eq 1 ]; then
    backup="$prefix/sse-customwine-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir "$backup"
    cp -p "$prefix/system.reg" "$prefix/user.reg" "$prefix/userdef.reg" "$backup/" 2>/dev/null || true
    say "Copy of the registry files: $backup"
fi

# Step 1: a fresh 64-bit prefix. The SSE setup program (Data\setup.exe inside
# the self-extracting installer) is a 64-bit program, and SSE asks for
# "Windows 10 64-Bit or newer".
if [ "$existing" -eq 1 ]; then
    say "Step 1/3: using the existing Wine prefix ..."
else
    say "Step 1/3: creating the Wine prefix (this can take a minute) ..."
    # Wine builds from WineHQ (not the distribution's) ask to download Wine-Mono
    # and Wine-Gecko while the prefix is created. SSE needs neither (O-010), so
    # the script turns off the two DLLs that trigger the question, only for this
    # step.
    WINEDLLOVERRIDES="mscoree=;mshtml=" wineboot -i >/dev/null 2>&1 \
        || die "wineboot failed. Run 'WINEPREFIX=$prefix wineboot -i' to see Wine's messages."
fi

# Tax cases belong in the user's real documents folder, not inside the prefix
# (D-012): then they survive a new prefix, are in the user's normal backups,
# and next year's prefix can import them. SSE saves to "Documents\Steuerfälle".
# Wine normally links the prefix's Documents folder to the real one (O-005);
# check that, and make the link if Wine made a plain empty folder instead.
# A folder with something in it is never replaced.
real_docs=$(xdg-user-dir DOCUMENTS 2>/dev/null || true)
if [ -z "$real_docs" ] || [ "$real_docs" = "$HOME" ]; then
    real_docs="$HOME/Documents"
fi
wine_docs="$prefix/drive_c/users/${USER:-$(id -un)}/Documents"
if [ -L "$wine_docs" ] && [ "$(readlink -f "$wine_docs")" = "$(readlink -f "$real_docs")" ]; then
    say "Tax cases will be saved in $real_docs/Steuerfälle (outside the prefix)."
elif [ -d "$wine_docs" ] && [ ! -L "$wine_docs" ] && [ -z "$(ls -A "$wine_docs")" ]; then
    mkdir -p "$real_docs"
    if ! { rmdir "$wine_docs" && ln -s "$real_docs" "$wine_docs"; }; then
        die "could not link $wine_docs to $real_docs."
    fi
    say "Linked the prefix's Documents folder to $real_docs; tax cases will be saved in $real_docs/Steuerfälle."
else
    say "WARNING: the prefix's Documents folder ($wine_docs) is not a link to $real_docs."
    say "         SSE would save tax cases inside the prefix. Choose a folder under $real_docs when you save."
fi

# Step 2: Windows version Windows 11. SSE asks for "Windows 10 64-Bit or
# newer". With Windows 10 its setup shows a page that Microsoft's support for
# Windows 10 has ended, which only confuses people on Linux; with Windows 11
# it goes straight on (O-003).
say "Step 2/3: setting the Windows version to $windows_version (years/$profile_year.conf) ..."
winecfg -v "$windows_version" >/dev/null 2>&1 \
    || die "could not set the Windows version in $prefix. Wine 9 or newer is needed for Windows 11."

# Step 3: an empty stand-in for the "Microsoft.VC140.CRT" side-by-side
# assembly. SSE's setup.exe names it as a dependency in its manifest. Wine
# cannot find it ("Could not find dependent assembly Microsoft.VC140.CRT") and
# then drops the whole manifest, including the part that says the program
# supports Windows 10. GetVersion then reports Windows 8 (6.2.9200) and the
# installer stops with "Die Software ist mit Windows 8 nicht kompatibel!".
# The stand-in only declares the assembly's name and version; it lists no
# files and contains nothing from Microsoft. The C++ runtime DLLs themselves
# ship with SSE. This script installs the MSI directly (see below), but the
# stand-in keeps SSE's own setup.exe working for anyone who runs it, for
# example for a later update. See docs/OBSERVATIONS.md (O-001).
say "Step 3/3: adding the VC140.CRT assembly stand-in (keeps SSE's setup.exe working) ..."
vc_version=14.40.33810.0
manifests="$prefix/drive_c/windows/winsxs/manifests"
[ -d "$manifests" ] || die "Wine did not create $manifests. Is this a normal Wine installation?"
for arch in amd64 x86; do
    cat >"$manifests/${arch}_microsoft.vc140.crt_1fc8b3b9a1e18e3b_${vc_version}_en-us_deadbeef.manifest" <<EOF
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
  <assemblyIdentity type="win32" name="Microsoft.VC140.CRT" version="$vc_version" processorArchitecture="$arch" publicKeyToken="1fc8b3b9a1e18e3b" language="en-US"/>
</assembly>
EOF
done

say "The prefix is ready."

if [ "$run_installer" -eq 0 ]; then
    say "Install SSE later by running this script again for a new prefix."
    exit 0
fi

# Install: SSE's own setup.exe aborts under Wine with "Integerüberlauf"
# (integer overflow, Wine bug 57537, O-004): it adds up Wine's MSI progress
# messages, and Wine sends more progress than the total it announced, so the
# sum passes 2^31. The setup only wraps SSE's own MSI package, which Wine's
# msiexec installs without problems. So the script unpacks the installer with
# 7z into a temporary folder, installs the MSI package with msiexec, and
# deletes the temporary folder again. You activate SSE afterwards in the
# program itself.
work=$(mktemp -d "${TMPDIR:-/tmp}/sse-customwine.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM
say ""
say "Unpacking the installer (about 1.5 GB, this takes a minute) ..."
7z x -y -o"$work" "$installer" 'Data/SteuerprogrammSetup/*' >/dev/null \
    || die "7z could not unpack $installer. Is it the SSE installer (Win-SteuerSparErklaerung_....exe)?"
msi=$(find "$work/Data/SteuerprogrammSetup" -maxdepth 1 -iname '*.msi' | head -n 1)
[ -n "$msi" ] || die "no .msi package found in the installer. This SSE version is not supported yet; please open an issue."

say "Installing SSE (Wine shows a progress window; this takes a few minutes) ..."
wine msiexec /i "$(winepath -w "$msi")" /qb \
    || die "the SSE package did not install. Run the script again with WINEDEBUG=err+msi to see Wine's messages."

# SSE 2026's package installs into "Program Files", SSE 2025's into
# "Program Files (x86)" (O-006); the year's settings name the folder, and the
# script looks in both in case a new version moves.
app=$(find "$prefix/drive_c/$program_dir/Steuertipps" "$prefix/drive_c/Program Files/Steuertipps" "$prefix/drive_c/Program Files (x86)/Steuertipps" \
    -ipath "*/Steuerjahr $year/SteuertippsCenter.exe" 2>/dev/null | head -n 1)
[ -n "$app" ] || die "SSE was installed, but SteuertippsCenter.exe was not found in $prefix."

say ""
say "SSE is installed. Starting it now."
say "SSE asks for your activation code (Freischaltcode) in the window 'Programm freischalten'."
say "Type it there yourself. Dieses Skript fragt nie nach deinem Freischaltcode und speichert ihn nicht."
say ""
say "Later, start SSE from the desktop icon or with:"
say "  WINEPREFIX='$prefix' wine '$(winepath -w "$app")'"
cd "$(dirname "$app")"
wine "$(basename "$app")"
