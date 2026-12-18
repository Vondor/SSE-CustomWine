## What and why

<!-- What does this change, and why? Link the roadmap item or issue if there is one. -->

## Made by

<!-- Who made this: Vondor or Claude (outside reviewers write issues only), with the model where known, e.g. "Claude (model-name 1.2)". For a fix of an outside reviewer's finding: "based on <tool>'s finding" and the issue link. -->

## Definition of done (AGENTS.md §7.10)

- [ ] CI green (DCO, REUSE, ShellCheck, Forbidden files)
- [ ] Tested on the test VM where the change runs Wine or SSE (D-007)
- [ ] No session links, tax data, activation codes or uncleaned logs in commits or text
- [ ] Docs updated (`docs/ROADMAP.md`, `docs/ARCHITECTURE.md`, `docs/GLOSSARY.md`, as relevant)
- [ ] `docs/DECISIONS.md` updated if this makes or changes a decision
- [ ] No `TODO` without an issue reference
- [ ] SPDX header on every new source file, checked by `reuse lint`
- [ ] Every commit is signed off under the DCO (`git commit -s`, D-002)
- [ ] Labels set: a milestone, the areas, a kind, and `human-gate` if one is ticked below (AGENTS.md §7.8)

## Human gates (AGENTS.md §3.2)

These need the maintainer's explicit approval, not just a review. Keep the whole list and tick what applies:

- [ ] Changes to licence, mission, principles or boundaries
- [ ] Adding or changing a direct dependency, or the licence allowlist
- [ ] A script change that modifies or migrates an existing user prefix
- [ ] Credentials, the activation step, certificates or ELSTER sending
- [ ] Running anything on the maintainer's main machine
- [ ] Code adapted from another project
- [ ] Tagging, signing or publishing a release
- [ ] Author is not the maintainer's own agent team
- [ ] No human gate applies
