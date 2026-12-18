# Third-party code and dependencies

Every direct dependency, with its licence, why it is needed, and who approved it (a human gate).

## Licence allowlist

Compatible with GPL-3.0-or-later: GPL-2.0-or-later, GPL-3.0-or-later, LGPL-2.1-or-later, LGPL-3.0-or-later, MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, CC0-1.0.

## Runtime tools (installed by the user, not shipped)

| Name | Licence | Why |
|---|---|---|
| Wine / wine-staging | LGPL-2.1-or-later | runs SSE |
| winetricks | LGPL-2.1-or-later | installs Windows components from their official source |
| Lutris (optional, Ubuntu package `lutris`) | GPL-3.0-or-later | runs `lutris/steuersparerklaerung-2026.yaml` for users who install through Lutris (O-008); the shell script does not need it |
| Bottles (optional, Flatpak `com.usebottles.bottles` from Flathub; the user downloads a Kron4ek Wine runner inside Bottles) | GPL-3.0-or-later | runs `bottles/sse-bottles.sh` for users who manage Windows programs with Bottles (O-009); the shell script does not need it |
| 7-Zip (`7z`, Ubuntu package `7zip`) | LGPL-2.1-or-later (parts BSD-3-Clause; unRAR code not used) | unpacks the user's SSE installer so its MSI package can be installed with Wine's `msiexec` (O-004) |

SteuerSparErklärung and the Windows components winetricks fetches keep their own licences; this project ships none of them.

## Tools used only in CI and local checks (not shipped, not needed by users)

| Name | Licence | Why |
|---|---|---|
| ShellCheck | GPL-3.0-or-later | checks every shell script |
| REUSE tool (`pipx run reuse`) | Apache-2.0 AND CC0-1.0 AND CC-BY-SA-4.0 AND GPL-3.0-or-later | checks licence headers |
| PyYAML (Ubuntu package `python3-yaml`) | MIT | `tools/check-lutris.py` reads the Lutris install scripts |

## Direct dependencies

| Name | Version | Licence | Why | Approved (Q-n / D-n) |
|---|---|---|---|---|

## Code adapted from other projects

| File | Origin | Licence | Copyright | Approved |
|---|---|---|---|---|
