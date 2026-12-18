# Roadmap

| Milestone | Goal | Stage | Status |
|---|---|---|---|
| M0 | Project setup: rules, docs, CI, repository settings | Alpha | in progress |
| M1 | Learn the working setup: what the maintainer's Proton prefix and the community recipe change, by observation | Alpha | open |
| M2 | First recipe: a script that builds a clean plain-Wine prefix for one tax year and runs the SSE installer up to the activation dialog | Alpha | open |
| M3 | Verify on the test VM: install, activation by the maintainer, a full run through the app, ELSTER sending path checked | Alpha | open |
| M4 | Docs for people and agents, per-year updates, first release | Beta | open |

## M0: project setup

- M0.1 Rules and docs from the template (`AGENTS.md`, `docs/`, CI with the forbidden-files check). Status: done. PR: #1

- M0.2 Repository settings, labels and the `Protect main` ruleset applied (ruleset 29920407). Status: done. PR: -

- M0.3 Answers to Q-001 to Q-003 (Q-003 answered: D-011). Status: open. PR: -

## M1: learn the working setup (sketch, planned in its Phase 0)

- M1.1 A small script the maintainer runs on his own machine that prints, without personal data, what his working Proton prefix sets: Windows version, DLL overrides, installed winetricks verbs, relevant registry keys. He checks the output before any agent sees it.

- M1.2 Observe SSE in a clean plain-Wine prefix on the test VM: PE imports, `+loaddll` trace of installer and app; record findings in `docs/OBSERVATIONS.md`.

- M1.3 Compare with the community recipe (win10, crypt32, mspatcha) and write down the minimal set with evidence.
