# Roadmap

| Milestone | Goal | Stage | Status |
|---|---|---|---|
| M0 | Project setup: rules, docs, CI, repository settings | Alpha | in progress |
| M1 | Learn the working setup: what the maintainer's Proton prefix and the community recipe change, by observation | Alpha | in progress |
| M2 | First recipe: a script that builds a clean plain-Wine prefix for one tax year and runs the SSE installer up to the activation dialog | Alpha | in review |
| M3 | Verify on the test VM: install, activation by the maintainer, a full run through the app, ELSTER sending path checked | Alpha | open |
| M4 | Docs for people and agents, per-year updates, first release | Beta | open |
| M5 | Package the plain-Wine recipe as a Bottles installer and a Lutris script, tested on the test VM; the shell script stays the fallback | Beta | open |

## M0: project setup

- M0.1 Rules and docs from the template (`AGENTS.md`, `docs/`, CI with the forbidden-files check). Status: done. PR: #1

- M0.2 Repository settings, labels and the `Protect main` ruleset applied (ruleset 29920407). Status: done. PR: -

- M0.3 Answers to Q-001 to Q-003 (Q-003 answered: D-011). Status: open. PR: -

## M1: learn the working setup (sketch, planned in its Phase 0)

- M1.1 A small script the maintainer runs on his own machine that prints, without personal data, what his working Proton prefix sets: Windows version, DLL overrides, installed winetricks verbs, relevant registry keys. He checks the output before any agent sees it.

- M1.2 Observe SSE in a clean plain-Wine prefix on the test VM: PE imports, `+loaddll` trace of installer and app; record findings in `docs/OBSERVATIONS.md`. Status: installer done up to the activation dialog (O-001, O-002); the installed app follows after activation. PR: (this PR)

- M1.3 Compare with the community recipe (win10, crypt32, mspatcha) and write down the minimal set with evidence.

## M2: first recipe

- M2.1 `sse-install.sh`: new prefix per tax year (default location from Q-001 option A, marked as default until answered), Windows 10, stand-in for the `Microsoft.VC140.CRT` assembly (O-001), then the user's own installer. Tested on the test VM with SSE 32.22.17 (Steuerjahr 2026) and Wine 10.0 up to the activation dialog. Status: in review. PR: (this PR)

## M5: Bottles and Lutris (sketch)

- M5.1 Once the plain-Wine recipe works end to end (M3), package the same steps as a Bottles installer and a Lutris install script, so users can install the way they are used to. Test both on the test VM. Status: open. PR: -
