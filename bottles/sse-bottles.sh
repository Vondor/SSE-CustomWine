#!/bin/sh
# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Installs your own copy of SteuerSparErklärung (SSE) into a bottle of
# Bottles (the Flatpak from Flathub), with the same recipe as sse-install.sh.
# Each tax year gets its own bottle (D-017): next year, run the script again
# with the new installer and the new --year; last year's bottle stays as it is.
# You type your activation code yourself in the program's own "Programm
# freischalten" dialog; this script never asks for it, reads it or stores it
# (AGENTS.md §3.1 rule 13).
#
#   bottles/sse-bottles.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
#
# Options:
#   --year YEAR         tax year ("Steuerjahr") of the installer, e.g. 2026
#   --installer FILE    the SSE installer you downloaded (.exe)
#   --bottle NAME       name of the bottle (default: SteuerSparErklärung-YEAR, D-017)
#   --yes               install into an existing bottle (--bottle) without asking
#   --runner NAME       Bottles runner to use (default: the newest kron4ek-wine-X.Y-amd64)
#   --keep-help-sandbox keep the sandbox of SSE's built-in browser on; by
#                       default it is turned off so the help texts show (D-014)
#
# If the bottle exists already (for example one you give with --bottle that
# holds another tax year), the script says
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
[ -n "$bottle" ] || bottle="SteuerSparErklärung-$year"
case "$bottle" in
    ""|.*|*/*|*\\*|*\"*|*\'*|*[[:space:]]*) die "please use a bottle name without spaces, quotes, '/' or '\\', not starting with '.'." ;;
esac

command -v flatpak >/dev/null 2>&1 || die "Flatpak is not installed. On Kubuntu/Ubuntu: sudo apt install flatpak (see docs/BOTTLES.md)."
flatpak info "$app_id" >/dev/null 2>&1 \
    || die "Bottles is not installed. Install it from Flathub: flatpak install flathub $app_id (see docs/BOTTLES.md)."
command -v 7z >/dev/null 2>&1 || die "7z is not installed. It unpacks the SSE installer. On Kubuntu/Ubuntu: sudo apt install 7zip."

# The settings tested for this tax year (D-018): years/YEAR.conf.
here=${0%/*}
[ "$here" = "$0" ] && here=.
here=$(cd "$here" && pwd)
# shellcheck source=years/profile.sh
. "$here/../years/profile.sh"
load_year_profile "$here/../years" "$year"
check_installer_version "$installer"

bcli() { flatpak run --command=bottles-cli "$app_id" "$@"; }

# Bottles keeps its data in the Flatpak's own folder.
data_dir="$HOME/.var/app/$app_id/data/bottles"

# Bottles knows a bottle by the name in its bottle.yml, not by its folder:
# a bottle can live in a folder with another name (e.g. "Name__133" after an
# import), and a folder whose bottle.yml is empty or broken is no bottle at
# all for Bottles (it only logs "Config data should be dict type"). So ask
# Bottles itself for the folder and runner of the bottle with this name.
# Prints two lines, the folder and the runner, or nothing.
bottle_info() {
    bcli --json list bottles 2>/dev/null | flatpak run --command=python3 "$app_id" -I -c '
import json, os, sys
name, data = sys.argv[1], sys.argv[2]
try:
    bottles = json.load(sys.stdin)
except ValueError:
    sys.exit(0)
for key, conf in bottles.items():
    if not isinstance(conf, dict) or conf.get("Name", key) != name:
        continue
    path = conf.get("Path") or key
    if not conf.get("Custom_Path"):
        path = os.path.join(data, "bottles", path)
    print(path)
    print(conf.get("Runner") or "")
    break
' "$1" "$data_dir" 2>/dev/null
}

# All checks come before the first change: when the script stops, the bottle
# and your documents are as they were (AGENTS.md §1, §3.1 rule 7).
existing=0
info=$(bottle_info "$bottle")
if [ -n "$info" ]; then
    bottle_dir=$(printf '%s\n' "$info" | sed -n 1p)
    [ -z "$runner" ] && runner=$(printf '%s\n' "$info" | sed -n 2p)
    [ -f "$bottle_dir/bottle.yml" ] && [ -d "$bottle_dir/drive_c" ] \
        || die "Bottles lists the bottle $bottle in $bottle_dir, but that folder has no bottle.yml or drive_c. Check the bottle in Bottles first."
    for d in "$bottle_dir/drive_c/Program Files/Steuertipps/SteuerSparErklaerung/Steuerjahr $year" \
             "$bottle_dir/drive_c/Program Files (x86)/Steuertipps/SteuerSparErklaerung/Steuerjahr $year"; do
        [ -d "$d" ] && die "SSE for tax year $year is already installed in the bottle $bottle. For updates use SSE's own update function."
    done
    existing=1
else
    bottle_dir="$data_dir/bottles/$bottle"
    [ -e "$bottle_dir" ] \
        && die "the folder $bottle_dir exists, but Bottles has no bottle named $bottle (its bottle.yml is empty, broken or names another bottle). The script leaves it alone. If your bottle has another name in Bottles, give it with --bottle NAME; otherwise move that folder away, or choose a new name with --bottle."
fi

# Runner: plain Wine (D-005). Kron4ek's "kron4ek-wine-X.Y-amd64" builds are
# upstream Wine without extra patches (the "-staging" and "-staging-tkg"
# variants are not used). Bottles' built-in "sys-wine-11.0" crashes SSE after
# "Testversion starten", and "soda" is based on Valve's Wine (O-009). An
# existing bottle keeps its own runner. A new bottle gets the runner the
# year was tested with (years/YEAR.conf, D-018) if it is installed, else the
# newest Kron4ek runner.
# bottles-cli cannot download runners, so the user installs one in Bottles.
if [ -z "$runner" ]; then
    components=$(bcli list components 2>/dev/null || true)
    if [ -n "$bottles_runner" ] && printf '%s\n' "$components" | grep -qx -- "- $bottles_runner"; then
        runner=$bottles_runner
    else
        runner=$(printf '%s\n' "$components" | sed -n 's/^- \(kron4ek-wine-[0-9.]*-amd64\)$/\1/p' | sort -V | tail -n 1)
        [ -n "$runner" ] && [ -n "$bottles_runner" ] \
            && say "Note: tax year $profile_year was tested with the runner $bottles_runner, which is not installed; using $runner."
    fi
fi
if [ -z "$runner" ]; then
    [ "$existing" -eq 1 ] && die "Bottles names no runner for the bottle $bottle. Choose one in the bottle's settings in Bottles, then run this script again."
    die "no Kron4ek Wine runner installed in Bottles. In Bottles open Preferences > Runner > Kron4ek, download the newest 'kron4ek-wine-...-amd64' (without 'staging'), then run this script again."
fi

real_docs=$(xdg-user-dir DOCUMENTS 2>/dev/null || true)
if [ -z "$real_docs" ] || [ "$real_docs" = "$HOME" ]; then
    real_docs="$HOME/Documents"
fi

# Documents (D-012). Bottles replaces Wine's links to your home folders with
# plain folders inside a new bottle (O-009); the script puts the link to your
# real documents folder back. A Documents folder that holds anything (in an
# existing bottle: probably your tax cases) is left exactly as it is, and SSE
# keeps saving there. Only one that is empty, or holds nothing but empty
# folders (Soda runners create Downloads, Music, ... there), is replaced.
docs_link=""
docs_keep=""
if [ "$existing" -eq 1 ]; then
    profiles=$(find "$bottle_dir/drive_c/users" -mindepth 1 -maxdepth 1 -type d ! -name Public 2>/dev/null)
    [ -n "$profiles" ] || die "no user profile found in $bottle_dir/drive_c/users."
    while IFS= read -r profile; do
        docs="$profile/Documents"
        if [ -L "$docs" ] && [ "$(readlink -f "$docs")" = "$(readlink -f "$real_docs")" ]; then
            continue
        elif [ -d "$docs" ] && [ ! -L "$docs" ] \
            && [ -n "$(find "$docs" -mindepth 1 -maxdepth 1 ! \( -type d -empty \) | head -n 1)" ]; then
            docs_keep="$docs_keep
  $docs"
        else
            docs_link="$docs_link
  $docs"
        fi
    done <<EOF
$profiles
EOF
fi

if [ "$existing" -eq 1 ]; then
    say "The bottle $bottle exists already (folder $bottle_dir, runner $runner)."
    say "This script will install SSE $year into it, beside anything already there. It removes nothing"
    say "and keeps a copy of the bottle's registry files and bottle.yml. It will:"
    say "  - allow Bottles to use your documents folder $real_docs (a Flatpak permission),"
    say "  - set Windows 11 and add the VC140.CRT stand-in (two small manifest files),"
    [ "$help_sandbox" -eq 0 ] && say "  - set QTWEBENGINE_DISABLE_SANDBOX=1 in the bottle so SSE's help texts show (--keep-help-sandbox: not),"
    [ -n "$docs_link" ] && say "  - link these Documents folders (empty now) to $real_docs:$docs_link"
    [ -n "$docs_keep" ] && say "  - leave these Documents folders alone; they hold files, and SSE keeps using them:$docs_keep"
    say "  - install SSE $year."
    if [ "$assume_yes" -eq 0 ]; then
        [ -t 0 ] || die "not asking without a terminal. Run it in a terminal, or add --yes to agree. Nothing was changed."
        printf 'Weiter? / Continue? [j/y/N] '
        read -r answer
        case "$answer" in
            j|J|y|Y|ja|Ja|yes|Yes) ;;
            *) die "stopped; nothing was changed." ;;
        esac
    fi
fi
say "Bottles runner: $runner"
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
    info=$(bottle_info "$bottle")
    [ -n "$info" ] && bottle_dir=$(printf '%s\n' "$info" | sed -n 1p)
    [ -d "$bottle_dir/drive_c" ] || die "Bottles reported success, but $bottle_dir/drive_c is missing."
fi

# Step 3: Windows 11 (O-003) and the VC140.CRT stand-in that SSE's own
# setup.exe needs (O-001; contains nothing from Microsoft).
say "Step 3/5: setting $windows_version (years/$profile_year.conf) and adding the VC140.CRT assembly stand-in ..."
# With some runners (seen with Kron4ek's) the first attempt right after
# creating the bottle changes nothing, and a second one works. So check the
# registry and try up to three times. Wine writes system.reg a moment later.
# The check knows only Windows 11's build number (22000, O-009); another
# Windows version is set once without it.
win11_set() { grep -q '"CurrentBuild"="22000"' "$bottle_dir/system.reg" 2>/dev/null; }
if [ "$windows_version" = win11 ]; then
    attempt=0
    until win11_set; do
        attempt=$((attempt + 1))
        [ "$attempt" -le 3 ] || die "could not set the Windows version of $bottle."
        bcli edit -b "$bottle" --win win11 >/dev/null 2>&1 || true
        for _ in 1 2 3 4 5 6 7 8 9 10; do win11_set && break; sleep 2; done
    done
else
    bcli edit -b "$bottle" --win "$windows_version" >/dev/null 2>&1 \
        || die "could not set the Windows version of $bottle."
fi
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

# Step 4: Documents (D-012), as checked before the first change above.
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
        if [ -n "$(find "$docs" -mindepth 1 -maxdepth 1 ! \( -type d -empty \) | head -n 1)" ]; then
            say "         $docs holds files: left as it is, SSE keeps saving there."
            continue
        fi
        # Only empty folders are in it (Soda: Downloads, Music, ...).
        find "$docs" -mindepth 1 -maxdepth 1 -type d -empty -delete
        rmdir "$docs" || { say "         could not replace $docs; left as it is."; continue; }
    fi
    [ -e "$docs" ] || ln -s "$real_docs" "$docs"
    linked=1
done
[ "$linked" -eq 1 ] || [ "$existing" -eq 1 ] || die "no user profile found in $bottle_dir/drive_c/users."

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
if [ -n "$docs_keep" ]; then
    say "Your tax cases stay where they were, in the bottle's own Documents folder."
else
    say "Your tax cases are saved in $real_docs/Steuerfälle."
fi
say "If SSE closes the first time after 'Testversion starten' or the code, start it again from Bottles (O-009)."
if [ "$help_sandbox" -eq 1 ]; then
    say "You kept the sandbox of SSE's built-in browser on. If its help texts stay empty, see 'Help texts and the sandbox' in docs/BOTTLES.md."
fi
say ""
say "Later, start it from Bottles (bottle $bottle, program '$name') or with:"
say "  flatpak run --command=bottles-cli $app_id run -b $bottle -p '$name'"
bcli run -b "$bottle" -e "$app"
