#!/bin/sh
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Installs your own copy of SteuerSparErklärung (SSE) into a new, dedicated
# Wine prefix for one tax year, and starts the SSE installer. You click
# through the installer and type your activation code yourself; this script
# never asks for it, reads it or stores it (AGENTS.md §3.1 rule 13).
#
#   ./sse-install.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
#
# Options:
#   --year YEAR         tax year ("Steuerjahr") of the installer, e.g. 2026
#   --installer FILE    the SSE installer you downloaded (.exe)
#   --prefix DIR        where to create the prefix
#                       (default: ~/.local/share/sse-customwine/sse-YEAR, Q-001)
#   --no-run            prepare the prefix only, do not start the installer
#
# The prefix must not exist yet: the script never touches an existing prefix
# (AGENTS.md §3.1 rule 7). Every recipe step names the observation behind it;
# details are in docs/OBSERVATIONS.md.

set -eu

say() { printf '%s\n' "$*"; }
die() { printf 'Fehler / Error: %s\n' "$*" >&2; exit 1; }

year=""
installer=""
prefix=""
run_installer=1

while [ $# -gt 0 ]; do
    case "$1" in
        --year) [ $# -ge 2 ] || die "--year needs a value, e.g. --year 2026"; year=$2; shift 2 ;;
        --installer) [ $# -ge 2 ] || die "--installer needs the path of the SSE .exe"; installer=$2; shift 2 ;;
        --prefix) [ $# -ge 2 ] || die "--prefix needs a folder"; prefix=$2; shift 2 ;;
        --no-run) run_installer=0; shift ;;
        -h|--help) sed -n '5,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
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
[ -n "$prefix" ] || prefix="${XDG_DATA_HOME:-$HOME/.local/share}/sse-customwine/sse-$year"

command -v wine >/dev/null 2>&1 || die "Wine is not installed. On Kubuntu/Ubuntu: sudo apt install wine wine64 (see README)."

if [ -e "$prefix" ]; then
    die "the folder $prefix already exists. This script never changes an existing prefix. Choose another folder with --prefix, or move the old one away yourself first."
fi

say "Wine: $(wine --version)"
say "Prefix for tax year $year: $prefix"

WINEPREFIX=$prefix
WINEDEBUG=${WINEDEBUG:--all}
export WINEPREFIX WINEDEBUG

mkdir -p "$(dirname "$prefix")"

# Step 1: a fresh 64-bit prefix. The SSE setup program (Data\setup.exe inside
# the self-extracting installer) is a 64-bit program, and SSE asks for
# "Windows 10 64-Bit or newer".
say "Step 1/3: creating the Wine prefix (this can take a minute) ..."
wineboot -i >/dev/null 2>&1 || die "wineboot failed. Run 'WINEPREFIX=$prefix wineboot -i' to see Wine's messages."

# Step 2: Windows version Windows 10. Wine 10.0 already defaults to it; set it
# explicitly so older or newer Wine versions behave the same.
say "Step 2/3: setting the Windows version to Windows 10 ..."
wine reg add 'HKCU\Software\Wine' /v Version /t REG_SZ /d win10 /f >/dev/null 2>&1 \
    || die "could not set the Windows version in $prefix."

# Step 3: an empty stand-in for the "Microsoft.VC140.CRT" side-by-side
# assembly. SSE's setup.exe names it as a dependency in its manifest. Wine
# cannot find it ("Could not find dependent assembly Microsoft.VC140.CRT") and
# then drops the whole manifest, including the part that says the program
# supports Windows 10. GetVersion then reports Windows 8 (6.2.9200) and the
# installer stops with "Die Software ist mit Windows 8 nicht kompatibel!".
# The stand-in only declares the assembly's name and version; it lists no
# files and contains nothing from Microsoft. The C++ runtime DLLs themselves
# ship with SSE. See docs/OBSERVATIONS.md (O-001).
say "Step 3/3: adding the VC140.CRT assembly stand-in (fixes the 'Windows 8' stop) ..."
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
    say "Start the installer later with:"
    say "  WINEPREFIX='$prefix' wine '/path/to/Win-SteuerSparErklaerung_....exe'"
    exit 0
fi

say ""
say "Starting the SSE installer. Click through it as on Windows."
say "When SSE asks for the activation code (Aktivierungscode), type it yourself."
say "Dieses Skript fragt nie nach deinem Aktivierungscode und speichert ihn nicht."
wine "$installer"
say ""
say "Installer closed. Start SSE from your application menu, or with:"
say "  WINEPREFIX='$prefix' wine start /unix \"\$(find '$prefix/drive_c' -iname 'SteuerSparErklaerung*.exe' -path '*Program Files*' | head -n 1)\""
