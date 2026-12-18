#!/bin/sh
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Installs your own copy of SteuerSparErklärung (SSE) into a bottle of
# Bottles (the Flatpak from Flathub), with the same recipe as sse-install.sh.
# One bottle holds SSE for every tax year (D-016): next year, run the script
# again with the new installer, or use SSE's own update function.
# You type your activation code yourself in the program's own "Programm
# freischalten" dialog; this script never asks for it, reads it or stores it
# (AGENTS.md §3.1 rule 13).
#
#   bottles/sse-bottles.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
#
# Options:
#   --year YEAR         tax year ("Steuerjahr") of the installer, e.g. 2026
#   --installer FILE    the SSE installer you downloaded (.exe)
#   --bottle NAME       name of the bottle (default: SteuerSparErklärung)
#   --yes               add the tax year to an existing bottle without asking
#   --runner NAME       Bottles runner to use (default: the newest kron4ek-wine-X.Y-amd64)
#   --keep-help-sandbox keep the sandbox of SSE's built-in browser on; by
#                       default it is turned off so the help texts show (D-014)
#
# If the bottle exists already (SSE from an earlier year), the script says
# what it will add, asks first, and keeps a copy of the bottle's registry
# files; it removes nothing. What it changes outside the bottle: it allows Bottles to read and write
# your documents folder (a Flatpak permission, "flatpak override --user
# --filesystem=xdg-documents com.usebottles.bottles"), so that SSE saves your
# tax cases in ~/Documents/Steuerfälle and not inside the bottle (D-012).
# Details: docs/BOTTLES.md, docs/OBSERVATIONS.md.

set -eu

say() { printf '%s\n' "$*"; }
die() { printf 'Fehler / Error: %s\n' "$*" >&2; exit 1; }

app_id=com.usebottles.bottles
year=""
installer=""
bottle=""
runner=""
assume_yes=0
help_sandbox=0

while [ $# -gt 0 ]; do
    case "$1" in
        --year) [ $# -ge 2 ] || die "--year needs a value, e.g. --year 2026"; year=$2; shift 2 ;;
        --installer) [ $# -ge 2 ] || die "--installer needs the path of the SSE .exe"; installer=$2; shift 2 ;;
        --bottle) [ $# -ge 2 ] || die "--bottle needs a name"; bottle=$2; shift 2 ;;
        --runner) [ $# -ge 2 ] || die "--runner needs a name from 'bottles-cli list components'"; runner=$2; shift 2 ;;
        --keep-help-sandbox) help_sandbox=1; shift ;;
        --yes) assume_yes=1; shift ;;
        --no-help-sandbox) help_sandbox=0; shift ;;  # the default; kept for older instructions
        -h|--help) sed -n '5,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option '$1'. See: $0 --help" ;;
    esac
done

case "$year" in
    20[0-9][0-9]) ;;
    *) die "please give the tax year with --year, e.g. --year 2026 (the installer window title says 'Steuerjahr YEAR')." ;;
esac
[ -n "$installer" ] || die "please give the installer with --installer PATH/TO/Win-SteuerSparErklaerung_....exe"
[ -f "$installer" ] || die "installer not found: $installer"
[ -n "$bottle" ] || bottle="SteuerSparErklärung"
case "$bottle" in
    ""|.*|*/*|*\\*|*\"*|*\'*|*[[:space:]]*) die "please use a bottle name without spaces, quotes, '/' or '\\', not starting with '.'." ;;
esac

command -v flatpak >/dev/null 2>&1 || die "Flatpak is not installed. On Kubuntu/Ubuntu: sudo apt install flatpak (see docs/BOTTLES.md)."
flatpak info "$app_id" >/dev/null 2>&1 \
    || die "Bottles is not installed. Install it from Flathub: flatpak install flathub $app_id (see docs/BOTTLES.md)."
command -v 7z >/dev/null 2>&1 || die "7z is not installed. It unpacks the SSE installer. On Kubuntu/Ubuntu: sudo apt install 7zip."

bcli() { flatpak run --command=bottles-cli "$app_id" "$@"; }

# Bottles keeps its data in the Flatpak's own folder.
data_dir="$HOME/.var/app/$app_id/data/bottles"
bottle_dir="$data_dir/bottles/$bottle"
# One bottle for every tax year (D-016). An existing bottle gets the new tax
# year added beside the old one; the script asks first, removes nothing and
# keeps a copy of the registry files (AGENTS.md §3.1 rule 7).
existing=0
if [ -e "$bottle_dir" ]; then
    [ -f "$bottle_dir/bottle.yml" ] && [ -d "$bottle_dir/drive_c" ] \
        || die "$bottle_dir exists but is not a Bottles bottle. Choose another name with --bottle."
    for d in "$bottle_dir/drive_c/Program Files/Steuertipps/SteuerSparErklaerung/Steuerjahr $year" \
             "$bottle_dir/drive_c/Program Files (x86)/Steuertipps/SteuerSparErklaerung/Steuerjahr $year"; do
        [ -d "$d" ] && die "SSE for tax year $year is already installed in the bottle $bottle. For updates use SSE's own update function."
    done
    existing=1
    say "The bottle $bottle exists already (SSE from another tax year)."
    say "This script will add SSE $year to it, beside the other years. It removes nothing;"
    say "your tax cases in Documents are not touched. A copy of the bottle's registry files is kept."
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

# Runner: plain Wine (D-005). Kron4ek's "kron4ek-wine-X.Y-amd64" builds are
# upstream Wine without extra patches (the "-staging" and "-staging-tkg"
# variants are not used). Bottles' built-in "sys-wine-11.0" crashes SSE after
# "Testversion starten", and "soda" is based on Valve's Wine (O-009).
# bottles-cli cannot download runners, so the user installs one in Bottles.
if [ "$existing" -eq 1 ]; then
    runner=$(sed -n 's/^Runner: *//p' "$bottle_dir/bottle.yml" | head -n 1)
elif [ -z "$runner" ]; then
    runner=$(bcli list components 2>/dev/null | sed -n 's/^- \(kron4ek-wine-[0-9.]*-amd64\)$/\1/p' | sort -V | tail -n 1)
fi
[ -n "$runner" ] || die "no Kron4ek Wine runner installed in Bottles. In Bottles open Preferences > Runner > Kron4ek, download the newest 'kron4ek-wine-...-amd64' (without 'staging'), then run this script again."
say "Bottles runner: $runner"

real_docs=$(xdg-user-dir DOCUMENTS 2>/dev/null || true)
if [ -z "$real_docs" ] || [ "$real_docs" = "$HOME" ]; then
    real_docs="$HOME/Documents"
fi
mkdir -p "$real_docs"

# Step 1: let Bottles use the documents folder (D-012). Without this, the
# Flatpak cannot see ~/Documents at all.
say "Step 1/5: allowing Bottles to use your documents folder $real_docs ..."
say "         (flatpak override --user --filesystem=xdg-documents $app_id; undo with: flatpak override --user --nofilesystem=xdg-documents $app_id)"
flatpak override --user --filesystem=xdg-documents "$app_id" \
    || die "could not give Bottles access to $real_docs."

# Step 2: a new bottle with the "application" environment (no game layers
# such as DXVK) and plain Wine, 64-bit.
if [ "$existing" -eq 1 ]; then
    backup="$bottle_dir/sse-customwine-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir "$backup"
    cp -p "$bottle_dir/system.reg" "$bottle_dir/user.reg" "$bottle_dir/userdef.reg" "$bottle_dir/bottle.yml" "$backup/" 2>/dev/null || true
    say "Step 2/5: using the existing bottle $bottle (copy of its registry files: $backup) ..."
else
    say "Step 2/5: creating the bottle $bottle (this can take a few minutes) ..."
    bcli new --bottle-name "$bottle" --environment application --runner "$runner" --arch win64 >/dev/null 2>&1 \
        || die "Bottles could not create the bottle. Start Bottles once, let it finish its first setup, and try again."
    [ -d "$bottle_dir/drive_c" ] || die "Bottles reported success, but $bottle_dir/drive_c is missing."
fi

# Step 3: Windows 11 (O-003) and the VC140.CRT stand-in that SSE's own
# setup.exe needs (O-001; contains nothing from Microsoft).
say "Step 3/5: setting Windows 11 and adding the VC140.CRT assembly stand-in ..."
# With some runners (seen with Kron4ek's) the first attempt right after
# creating the bottle changes nothing, and a second one works. So check the
# registry and try up to three times. Wine writes system.reg a moment later.
win11_set() { grep -q '"CurrentBuild"="22000"' "$bottle_dir/system.reg" 2>/dev/null; }
attempt=0
until win11_set; do
    attempt=$((attempt + 1))
    [ "$attempt" -le 3 ] || die "could not set the Windows version of $bottle."
    bcli edit -b "$bottle" --win win11 >/dev/null 2>&1 || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do win11_set && break; sleep 2; done
done
# SSE shows its help texts in Qt WebEngine (Chromium). On the test VM they
# stayed empty in Bottles until Chromium's sandbox was turned off (O-009).
# So the sandbox is off by default, so the help texts always show; it lowers
# a protection of that built-in browser, which docs/BOTTLES.md explains, and
# --keep-help-sandbox keeps it on (D-014).
if [ "$help_sandbox" -eq 0 ]; then
    bcli edit -b "$bottle" --env-var QTWEBENGINE_DISABLE_SANDBOX=1 >/dev/null 2>&1 \
        || die "could not set QTWEBENGINE_DISABLE_SANDBOX for $bottle."
    say "         (sandbox of SSE's built-in browser turned off so its help texts show; --keep-help-sandbox keeps it on, see docs/BOTTLES.md)"
fi
vc_version=14.40.33810.0
manifests="$bottle_dir/drive_c/windows/winsxs/manifests"
[ -d "$manifests" ] || die "Wine did not create $manifests."
for arch in amd64 x86; do
    cat >"$manifests/${arch}_microsoft.vc140.crt_1fc8b3b9a1e18e3b_${vc_version}_en-us_deadbeef.manifest" <<EOF
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
  <assemblyIdentity type="win32" name="Microsoft.VC140.CRT" version="$vc_version" processorArchitecture="$arch" publicKeyToken="1fc8b3b9a1e18e3b" language="en-US"/>
</assembly>
EOF
done

# Step 4: Documents. When it creates a bottle, Bottles replaces Wine's links
# to your home folders with plain folders inside the bottle (O-009). Put the
# link to the real documents folder back for the bottle's user profile. Only
# an empty folder is replaced; one with something in it stops the script. Bottles does not undo this when
# the program starts; it only does it again if you change the bottle's runner.
say "Step 4/5: linking the bottle's Documents folder to $real_docs ..."
linked=0
for profile in "$bottle_dir"/drive_c/users/*; do
    [ -d "$profile" ] && [ ! -L "$profile" ] || continue
    [ "$(basename "$profile")" = Public ] && continue
    docs="$profile/Documents"
    if [ -L "$docs" ] && [ "$(readlink -f "$docs")" = "$(readlink -f "$real_docs")" ]; then
        linked=1
        continue
    fi
    if [ -d "$docs" ] && [ ! -L "$docs" ]; then
        # Soda runners (Proton-style profile) put empty Downloads, Music,
        # Pictures, Templates and Videos folders in Documents. Only empty
        # folders are removed; anything else stops the script.
        find "$docs" -mindepth 1 -maxdepth 1 -type d -empty -delete
        [ -z "$(ls -A "$docs")" ] || die "$docs is not empty, so it is not replaced by a link to $real_docs. Move its files to $real_docs yourself and run the script again."
        rmdir "$docs"
    fi
    [ -e "$docs" ] || ln -s "$real_docs" "$docs"
    linked=1
done
[ "$linked" -eq 1 ] || die "no user profile found in $bottle_dir/drive_c/users."

# Step 5: install SSE's MSI package with msiexec /qb (O-004: SSE's setup.exe
# aborts under Wine). The package is unpacked into Bottles' own cache folder,
# which the Flatpak can read, and deleted afterwards.
cache="$HOME/.var/app/$app_id/cache"
mkdir -p "$cache"
work=$(mktemp -d "$cache/sse-customwine.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM
say "Step 5/5: unpacking the installer (about 1.5 GB) and installing SSE (a few minutes) ..."
7z x -y -o"$work" "$installer" 'Data/SteuerprogrammSetup/*' >/dev/null \
    || die "7z could not unpack $installer. Is it the SSE installer (Win-SteuerSparErklaerung_....exe)?"
msi=$(find "$work/Data/SteuerprogrammSetup" -maxdepth 1 -iname '*.msi' | head -n 1)
[ -n "$msi" ] || die "no .msi package found in the installer. This SSE version is not supported yet; please open an issue."
msi_win="Z:$(printf '%s' "$msi" | sed 's#/#\\#g')"
bcli shell -b "$bottle" -i "msiexec /i \"$msi_win\" /qb" >/dev/null 2>&1 || true

app=$(find "$bottle_dir/drive_c/Program Files/Steuertipps" "$bottle_dir/drive_c/Program Files (x86)/Steuertipps" \
    -ipath "*/Steuerjahr $year/SteuertippsCenter.exe" 2>/dev/null | head -n 1)
[ -n "$app" ] || die "the SSE package did not install into $bottle. Run Bottles from a terminal (flatpak run $app_id) to see its messages."

name="SteuerSparErklärung $year"
bcli add -b "$bottle" -n "$name" -p "$app" >/dev/null 2>&1 \
    || say "Note: could not add '$name' to the bottle's program list; start it with the command below."

say ""
say "SSE is installed in the bottle $bottle. Starting it now."
say "SSE asks for your activation code (Freischaltcode) in the window 'Programm freischalten'."
say "Type it there yourself. Dieses Skript fragt nie nach deinem Freischaltcode und speichert ihn nicht."
say "Your tax cases are saved in $real_docs/Steuerfälle."
say "If SSE closes the first time after 'Testversion starten' or the code, start it again from Bottles (O-009)."
if [ "$help_sandbox" -eq 1 ]; then
    say "You kept the sandbox of SSE's built-in browser on. If its help texts stay empty, see 'Help texts and the sandbox' in docs/BOTTLES.md."
fi
say ""
say "Later, start it from Bottles (bottle $bottle, program '$name') or with:"
say "  flatpak run --command=bottles-cli $app_id run -b $bottle -p '$name'"
bcli run -b "$bottle" -e "$app"
