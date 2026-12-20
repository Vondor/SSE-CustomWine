# Architecture

## Overview

SSE-CustomWine is a set of shell scripts and small registry files. A script prepares a dedicated Wine prefix for one tax year, applies the recipe (Windows version, winetricks verbs, registry tweaks), and starts the user's own SSE installer. It stops at the activation dialog, where the user types the code. After that, SSE runs normally under Wine, including its own ELSTER sending.

```
user's SSE installer ──► install script ──► prefix for tax year N ──► SSE under Wine ──► ELSTER (SSE's own component)
                            │
                            ├─ wine / wine-staging (system)
                            ├─ winetricks verbs (downloaded on the user's machine)
                            └─ registry tweaks (this repository)
```

## Components

| Component | Responsibility | Depends on |
|---|---|---|
| `sse-install.sh` (M2; baseline Wine 11, also tested with Wine 10.0; O-011) | create the year's prefix, apply the recipe, unpack the installer and install its MSI package, start SSE at its activation dialog | Wine, 7-Zip |
| `lutris/steuersparerklaerung-YEAR.yaml` (M5; 2025 and 2026) | the same recipe as a Lutris install script per tax year; needs Lutris's Wine version set to System | Lutris, Wine |
| `bottles/sse-bottles.sh` (M5) | the same recipe in a new bottle of Bottles (Flatpak), through `bottles-cli`; grants Bottles access to the documents folder | Bottles, Flatpak, 7-Zip |
| `years/YEAR.conf`, `years/profile.sh` (D-018) | the tested settings of each tax year (SSE version, install folder, Windows version, Wine versions, Bottles runner) and the reader both install scripts use; an untested year gets the newest earlier year's settings with a note | sh |
| recipe (planned, M1–M2) | winetricks verbs and `.reg` files, each with the reason it is needed | observations |
| `tools/check-forbidden-files.sh` | CI guard against committing installers, prefixes, DLLs, certificates, logs | git |
| `tools/test-scripts.sh` | CI: runs `sse-install.sh` and `bottles/sse-bottles.sh` against stand-ins for Wine and Bottles | sh, git |
| `tools/check-docs.py` | CI: relative links and anchors in the docs, and that every D-, Q- and O-number named exists | Python 3, git |
| `tools/check-lutris.py` | CI: the Lutris install scripts parse and keep the recipe steps | Python 3, PyYAML |
| `tools/build-version.sh` | build number `MAJOR.YYMMDD.N` | git |

## Data storage

Everything the user owns lives on their machine: tax cases in the real documents folder (D-012), the program in one Wine prefix per tax year, `~/.local/share/sse-customwine/SteuerSparErklaerung-YEAR` (D-017; Bottles: bottle `SteuerSparErklärung-YEAR`, Lutris: a folder with the year such as `~/Games/steuersparerklarung-2026`). An old year is removed by deleting its prefix (O-014). The repository never holds a prefix or any part of one. A script installs into an existing prefix only after asking, keeps a copy of its registry files (`sse-customwine-backup-<time>` inside the prefix) and never deletes anything.

## A new tax year (D-018)

1. Install the new SSE on the test VM with the newest year's settings (the scripts fall back to them and say so).
2. Record what was seen in `docs/OBSERVATIONS.md`.
3. Add `years/YEAR.conf` with the tested values, each naming its observation, and `lutris/steuersparerklaerung-YEAR.yaml`. `tools/test-scripts.sh` checks that every year has all settings and a Lutris script.
4. Check the ubuntuusers wiki article [Steuer-Spar-Erklärung](https://wiki.ubuntuusers.de/Steuer-Spar-Erkl%C3%A4rung/). It describes the same manual steps for the newest Ubuntu LTS (installer name, year, `Getestet` line, Wine versions). If a step changed, or a new Ubuntu LTS is out, tell the maintainer. The maintainer edits the article from his own ubuntuusers account. Its text is CC BY-NC-SA 2.0 DE, so it is never copied into this repository.

## Starting points (D-005)

- The maintainer's working Proton prefix: a reference only, read through a settings list his own script prints (M1.1).
- The community recipe: Windows version `win10`, winetricks `crypt32` and `mspatcha`. To be confirmed by observation, with the Wine version noted.

## Boundaries

- No decompiling or patching of SSE (D-006); no native ERiC (D-010); no handling of the activation code (D-009).
- Network use is only what Wine and winetricks need, named in the README.
