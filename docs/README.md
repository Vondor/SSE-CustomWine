# The docs folder: a map

Start here instead of reading the big files in full. Each file below has one line saying what it is for. Read only the files your task needs, and only the part you need.

- **The code is the truth.** Where a document and the code disagree, the document is the bug: fix it in your pull request.
- **Decisions: search, don't read.** Look up the numbers your task names, for example `grep -n '^| D-003 ' docs/DECISIONS.md`, and search for the number in later rows too, since a later row can revise an earlier one.
- **Roadmap: read the newest block.** The milestone table is at the top; the last block is the current work.

| File | What it is |
|---|---|
| [`DECISIONS.md`](DECISIONS.md) | The ledger: every decision (D-nnn) and open question (Q-nnn), with who decided it. |
| [`ROADMAP.md`](ROADMAP.md) | Milestones and their steps with status and pull request. |
| [`ARCHITECTURE.md`](ARCHITECTURE.md) | The parts, how they depend on each other, where data lives. |
| [`GLOSSARY.md`](GLOSSARY.md) | The plain words users see, and the internal terms behind them. |
| [`THIRD_PARTY.md`](THIRD_PARTY.md) | Every dependency with its licence, and the licence allowlist. |
| [`THREAT_MODEL.md`](THREAT_MODEL.md) | What we protect, from whom, and what stops each threat. |
| [`INSTALL_FOR_AGENTS.md`](INSTALL_FOR_AGENTS.md) | Step-by-step guide for a user's AI assistant that installs SSE with the script. |
| [`BOTTLES.md`](BOTTLES.md) | Installing SSE into a Bottles bottle with `bottles/sse-bottles.sh` (blocked by a Wine 11.0 crash, O-009). |
| [`LUTRIS.md`](LUTRIS.md) | Installing SSE through Lutris with the script in `lutris/`, and publishing it on lutris.net. |
| [`OBSERVATIONS.md`](OBSERVATIONS.md) | What SSE was seen to need, with the Wine version and the evidence. |

Add a line here for every new document.
