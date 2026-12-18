# Threat model

| ID | Asset | Threat | Mitigation | Test or check |
|---|---|---|---|---|
| T-01 | Tax data, ELSTER certificate | committed or attached to an issue by mistake | forbidden-files check, `.gitignore`, issue forms warn | CI `Forbidden files` |
| T-02 | Activation code | pasted into a session, script or log | never asked for or scripted (D-009) | review |
| T-03 | Existing working prefix | overwritten by a script | confirmation and backup before any change (AGENTS.md §3.1 rule 7) | script tests (M2) |
| T-04 | Maintainer's main machine | broken by an untested Wine or SSE version | test VM first (D-007) | process |
| T-05 | Wine logs | personal paths and names published | only cleaned excerpts in issues and docs | review |
| T-06 | Downloaded components | tampered download | winetricks checks its known hashes; only official sources | review |
