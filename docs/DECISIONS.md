# Decisions

One row per decision. Numbers are handed out by the coordinator and never reused. Rephrase the maintainer's words, never quote him; attribute by question number, and say who decided (**Vondor**, or the AI by tool and model).

**Reserved rows.** Every handed-out number exists here as a `Reserved` row. A pull request replaces its own row and never appends at the end, so parallel pull requests do not conflict.

| ID | Status | Decision | Source |
|---|---|---|---|
| D-000 | Decided | The project is called **SSE-CustomWine**; decided by Vondor. | repository name |
| D-001 | Decided | Code licence **GPL-3.0-or-later**; documentation CC-BY-SA-4.0, small configuration files CC0-1.0 (`REUSE.toml`). Proposed by Claude (Opus 5.5); decided by Vondor by merging the setup pull request (#1). | human gate |
| D-002 | Decided | Every commit is signed off under the DCO. Agents of the maintainer's team sign off every commit in his own git identity as committer, as a standing permission for all his projects (2026-12-18, as in KassenSturz); never in their own or anyone else's name; decided by Vondor. | AGENTS.md §7.10 |
| D-003 | Decided | Merging pull requests that touch no human gate may be delegated to the maintainer's own agent team through its rules in Agent-Teams; for this repository not yet granted (Q-003); decided by Vondor (team standard). | AGENTS.md §3.2 |
| D-004 | Decided | Build numbers are `MAJOR.YYMMDD.N`, computed from git by `tools/build-version.sh`; decided by Vondor (team standard). | AGENTS.md §7.11 |
| D-005 | Decided | Plain Wine or wine-staging with one dedicated prefix per tax year (since D-016: one prefix for all tax years), not Proton. The maintainer's working Proton prefix and the known community recipe (win10, crypt32, mspatcha) are the starting point; decided by Vondor. | project brief |
| D-006 | Decided | What SSE needs is found by observation (PE imports, `WINEDEBUG` traces such as `+loaddll`), never by decompiling; decided by Vondor. | project brief |
| D-007 | Decided | New SSE or Wine versions and changed scripts are tested on the Kubuntu test VM first, never first on the maintainer's main machine; decided by Vondor. | project brief |
| D-008 | Decided | The repository holds only scripts, winetricks steps, registry tweaks, README, docs and `AGENTS.md`; never the installer, installed files, a prefix, Microsoft DLLs, tax data or logs with personal data. CI checks file types; decided by Vondor, check added by Claude (Opus 5.5). | project brief |
| D-009 | Decided | Agents and scripts never ask for, paste, store or script the activation code; they stop at the activation dialog and the maintainer types it; decided by Vondor. | project brief |
| D-010 | Decided | ELSTER sending runs through the Windows app under Wine; no native ERiC swap; decided by Vondor. | project brief |
| D-011 | Decided | Agents merge their own pull requests that touch no human gate once CI is green, under the Agent-Teams self-merge rules (answers Q-003); gated pull requests wait for the maintainer; decided by Vondor. | Q-003, AGENTS.md §3.2 |
| D-012 | Decided | Tax cases are saved in the user's real documents folder (`~/Documents` or the XDG documents folder), never only inside a Wine prefix. Every way this project offers to install SSE (the script, Bottles, Lutris) keeps the prefix's `Documents` folder linked to it and is tested for that on the test VM; decided by Vondor. | O-005, O-007, M5 |
| D-013 | Decided | Wine 11 is the baseline for every way of installing (script, Lutris, Bottles): plain Wine 11 from WineHQ (`winehq-stable`) or the distribution, and in Bottles Kron4ek's plain Wine runner. Wine 10 stays documented as a fallback for users who have problems with Wine 11 (answers Q-002); decided by Vondor. | Q-002, O-011 |
| D-014 | Decided | In Bottles, `bottles/sse-bottles.sh` turns off the sandbox of SSE's built-in browser by default (`QTWEBENGINE_DISABLE_SANDBOX=1`), so SSE's help texts always show (O-009). It follows D-015: `docs/BOTTLES.md` explains what it costs and how to keep the sandbox on (`--keep-help-sandbox`, or deleting the variable in Bottles) (answers Q-004); decided by Vondor. | Q-004, O-009 |
| D-015 | Decided | Defaults are chosen for the user with no IT knowledge, who should get a working program with the least effort; experienced users get the choice through options or documented manual steps, and the script and docs say plainly what a default trades away. Tax data, activation codes and existing prefixes stay protected as in AGENTS.md §1 and §3. Changes the AGENTS.md §1 sentence "Defaults never lower protection" to "... the protection of the user's data"; decided by Vondor. | AGENTS.md §1, §2, D-014 |
| D-016 | Decided | One Wine prefix (or bottle, or Lutris folder) for SSE, shared by every tax year, named without a year: `~/.local/share/sse-customwine/SteuerSparErklaerung` for the script, the bottle `SteuerSparErklärung` in Bottles, Lutris's `~/Games/steuersparerklarung`. A new tax year is added to it beside the old one, like SSE's own update function; an old year is rarely needed again. Before adding a year to an existing prefix a script says what it adds, asks (or `--yes`), keeps a copy of the registry files and removes nothing. Replaces the per-year prefixes of D-005 (answers Q-001); decided by Vondor. | Q-001, D-005, O-012 |
| D-017 | Reserved | spare number | |

# Open questions

| ID | Asked by | Question | Options (R = recommended) | Answer |
|---|---|---|---|---|
| Q-001 | Claude (Opus 5.5) | Where do the per-year prefixes live, and how are they named? | A: `~/.local/share/sse-customwine/sse-<year>` (R, XDG data dir, one folder for all years); B: `~/.wine-sse-<year>`; C: user chooses each time | Answered by D-016: one prefix for all tax years, `~/.local/share/sse-customwine/SteuerSparErklaerung` |
| Q-002 | Claude (Opus 5.5) | Which Wine is the baseline: distribution Wine, WineHQ stable, or wine-staging? | A: WineHQ stable, staging only where a needed fix is missing (R); B: wine-staging always; C: distribution package | Answered by D-013: Wine 11, WineHQ stable or the distribution's; Wine 10 as fallback |
| Q-003 | Claude (Opus 5.5) | May the agent team self-merge pull requests here that touch no human gate (Agent-Teams `ci-failures-and-self-merge.md`)? | A: yes, once required checks are set (R); B: no, the maintainer merges everything | A (Vondor, D-011) |
| Q-004 | Claude (Opus 5.5) | Should `bottles/sse-bottles.sh` turn off the sandbox of SSE's built-in browser by default (`QTWEBENGINE_DISABLE_SANDBOX=1`), since SSE's help texts stayed empty without it on the test VM (O-009)? | A: only on request, `--no-help-sandbox` and a hint (R, current); B: always in Bottles; C: always, also in `sse-install.sh` | Answered by D-014: off by default in Bottles, `--keep-help-sandbox` to keep it on |
| Q-005 | Reserved | spare number | | |
