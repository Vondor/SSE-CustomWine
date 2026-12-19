# SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=sh
#
# Reads the settings of one tax year from years/YEAR.conf (D-018), for
# sse-install.sh and bottles/sse-bottles.sh. Sourced, not run.
#
#   load_year_profile YEARS_DIR YEAR
#
# Sets profile_year (the file used), sse_version, program_dir,
# windows_version, wine_tested and bottles_runner. If there is no file for
# YEAR (a new tax year nobody has tested yet), it uses the newest earlier
# year, or else the oldest one, and says so. The file is read as data, never
# run as shell code.

profile_value() { # FILE KEY: prints the value of KEY, or nothing
    sed -n "s/^$2=//p" "$1" | tail -n 1
}

load_year_profile() {
    years_dir=$1
    want=$2
    profile_year=""
    for f in "$years_dir"/20[0-9][0-9].conf; do
        [ -f "$f" ] || continue
        y=${f##*/}
        y=${y%.conf}
        if [ "$y" = "$want" ]; then
            profile_year=$y
            break
        fi
        if [ "$y" -lt "$want" ]; then
            profile_year=$y # files come sorted, so the last earlier one wins
        elif [ -z "$profile_year" ] && [ -z "${first_later:-}" ]; then
            first_later=$y
        fi
    done
    [ -n "$profile_year" ] || profile_year=${first_later:-}
    unset first_later
    [ -n "$profile_year" ] || die "no settings found in $years_dir (years/YEAR.conf). Is the repository complete?"
    f="$years_dir/$profile_year.conf"
    # The scripts that source this file use these values.
    # shellcheck disable=SC2034
    {
        sse_version=$(profile_value "$f" sse_version)
        program_dir=$(profile_value "$f" program_dir)
        windows_version=$(profile_value "$f" windows_version)
        wine_tested=$(profile_value "$f" wine_tested)
        bottles_runner=$(profile_value "$f" bottles_runner)
    }
    case "$windows_version" in
        win10|win11) ;;
        *) die "years/$profile_year.conf: windows_version must be win10 or win11, not '$windows_version'." ;;
    esac
    if [ "$profile_year" = "$want" ]; then
        say "Settings for tax year $want: years/$want.conf (tested with SSE $sse_version, Wine $wine_tested)."
    else
        say "Note: tax year $want has not been tested yet. Using the settings of $profile_year (years/$profile_year.conf)."
        say "      If something does not work, please open an issue (see README)."
    fi
}

# check_installer_version FILE: a note when the installer's version (from its
# file name) differs from the version the year's settings were tested with.
check_installer_version() {
    v=$(printf '%s\n' "${1##*/}" | sed -n 's/^Win-SteuerSparErklaerung_\([0-9.]*\)\.exe$/\1/p')
    if [ -n "$v" ] && [ "$v" != "$sse_version" ]; then
        say "Note: your installer is SSE $v; these settings were tested with $sse_version. It most likely works the same."
    fi
}
