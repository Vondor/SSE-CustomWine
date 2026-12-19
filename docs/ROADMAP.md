# Roadmap

| Milestone | Goal | Stage | Status |
|---|---|---|---|
| M0 | Project setup: rules, docs, CI, repository settings | Alpha | in progress |
| M1 | Learn the working setup: what the maintainer's Proton prefix and the community recipe change, by observation | Alpha | in progress |
| M2 | First recipe: a script that builds a clean plain-Wine prefix for one tax year and runs the SSE installer up to the activation dialog | Alpha | done |
| M3 | Verify on the test VM: install, activation by the maintainer, a full run through the app, ELSTER sending path checked | Alpha | done except ELSTER sending: install, activation, real cases and ELSTER Belegabruf worked (O-013) |
| M4 | Docs for people and agents, per-year updates, first release | Beta | open |
| M5 | Package the plain-Wine recipe as a Bottles installer and a Lutris script, tested on the test VM; the shell script stays the fallback | Beta | open |
| M6 | Upgrade path: install SSE 2025 in its own prefix, then 2026, and check that 2026's import of the 2025 cases works under Wine | Beta | first test passed (O-007) |

## M0: project setup

- M0.1 Rules and docs from the template (`AGENTS.md`, `docs/`, CI with the forbidden-files check). Status: done. PR: #1

- M0.2 Repository settings, labels and the `Protect main` ruleset applied (ruleset 29920407). Status: done. PR: -

- M0.3 Answers to Q-001 to Q-003 (Q-001 answered: D-016; Q-003 answered: D-011). Status: open. PR: -

- M0.4 More CI tests: the install scripts run against stand-ins for Wine and Bottles (options, error messages, never touching an existing prefix, Documents link, no keyboard input), docs links and D/Q/O numbers, and the Lutris install script's recipe steps. Status: in review. PR: (this PR)

## M1: learn the working setup (sketch, planned in its Phase 0)

- M1.1 A small script the maintainer runs on his own machine that prints, without personal data, what his working Proton prefix sets: Windows version, DLL overrides, installed winetricks verbs, relevant registry keys. He checks the output before any agent sees it.

- M1.2 Observe SSE in a clean plain-Wine prefix on the test VM: PE imports, `+loaddll` trace of installer and app; record findings in `docs/OBSERVATIONS.md`. Status: installer and first program start done (O-001 to O-007); activation and first saved case done. PR: #3, #4

- M1.3 Compare with the community recipe (win10, crypt32, mspatcha) and write down the minimal set with evidence.

## M2: first recipe

- M2.1 `sse-install.sh`: new prefix per tax year (default location from Q-001 option A, marked as default until answered), Windows 10, stand-in for the `Microsoft.VC140.CRT` assembly (O-001), then the user's own installer. Tested on the test VM with SSE 32.22.17 (Steuerjahr 2026) and Wine 10.0 up to the activation dialog. Status: done. PR: #3

- M2.2 Windows 11 instead of Windows 10 (O-003); install SSE's MSI with Wine's `msiexec` instead of SSE's `setup.exe`, which overflows on Wine's progress messages (O-004); activation in the program's own dialog. Status: done. PR: #4

- M2.3 Wine 11 as the baseline for every way of installing, Wine 10 as the documented fallback (D-013): `sse-install.sh`, Lutris and Bottles tested on the test VM with Wine 11, SSE 2025 and 2026 and the 2025 → 2026 import (O-011). Status: in review. PR: (this PR)

## M5: Bottles and Lutris (sketch)

- M5.1 Once the plain-Wine recipe works end to end (M3), package the same steps as a Bottles installer and a Lutris install script, so users can install the way they are used to. Test both on the test VM. Requirement (D-012): the prefix's `Documents` folder is linked to the user's real documents folder, so tax cases are saved outside the prefix; each package is tested for that. Status: in progress. PR: -

- M5.2 Lutris: `lutris/steuersparerklaerung-2026.yaml` and `docs/LUTRIS.md`. Tested on the test VM with Lutris 0.5.22, system Wine 10.0 and WineHQ Wine 11.0 (O-011): installs, starts at the activation dialog, cases in `~/Documents` (O-008). Publishing on lutris.net is the maintainer's step. Status: done. PR: #6, Wine 11 update in #9

- M5.3 Bottles (Flatpak): `bottles/sse-bottles.sh` and `docs/BOTTLES.md`. With Kron4ek's plain Wine 11.21 runner: install, trial start, case list from the documents folder and tax module work on the test VM; Bottles' built-in Wine 11.0 does not (O-009). Empty help texts on the test VM fixed by turning off Chromium's sandbox, by default (D-014). Status: done. PR: #7

## M6: upgrade from the previous tax year (sketch)

- M6.1 On the test VM: install SSE 2025 (31.33.49) with the script into `sse-2025`, create a synthetic case, install 2026 into `sse-2026`, and check that 2026 can find and import the 2025 case across the two prefixes. First test passed: the import found the 2025 case in the shared real `Documents` folder and took its data over (O-007). Still to do with an activated 2025 and a fuller case. Status: in progress. PR: #5

- M6.2 One prefix for every tax year (D-016): `sse-install.sh` and `bottles/sse-bottles.sh` add a new year to the existing prefix or bottle after asking, with a registry backup. Tested on the test VM with 2025 then 2026, both years start (O-012). Status: done, then replaced by M6.3. PR: #14
- M6.3 One prefix per tax year again (D-017, O-014): default prefix and bottle named with the year; adding to an existing one only with `--prefix` or `--bottle`. Still to do on the test VM: a fresh bottle with the new default name. Status: in review. PR: (this PR)
- M6.4 Settings per tax year in the repository (D-018): `years/YEAR.conf` for 2025 and 2026, read by both install scripts; an untested year uses the newest earlier one with a note. Status: in review. PR: (this PR)
