<!--
SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# SSE with Lutris

[`lutris/steuersparerklaerung-2026.yaml`](../lutris/steuersparerklaerung-2026.yaml) installs SteuerSparErklärung 2026 the same way as `sse-install.sh`, but from inside Lutris. Tested on the test VM with Lutris 0.5.22 (Kubuntu 26.10), with WineHQ's Wine 11.0 (the baseline, D-013) and with the distribution's Wine 10.0 (O-008, O-011).

## Before you start

1. Install Lutris (Kubuntu/Ubuntu: `sudo apt install lutris`) and Wine 11: WineHQ's `winehq-stable` package (https://gitlab.winehq.org/wine/wine/-/wikis/Download) or your distribution's Wine 11. Wine 10 from the distribution (`sudo apt install wine wine64`) is the fallback if SSE does not work for you with Wine 11.
2. Start Lutris once and let it finish its first update (it downloads its runtime parts; the install stops with a "runtime component is not installed" message without them).
3. In Lutris, open **Einstellungen / Preferences → Runner → Wine** and set **Wine version** to **System**, that is the `wine` you installed (D-005, D-013). If you keep WineHQ's Wine next to another one, choose **Custom** instead and give `/opt/wine-stable/bin/wine` (that is how it was tested). Without it, Lutris uses its default, a Proton build. (An install script cannot choose system Wine itself in Lutris 0.5.22 and 0.5.23, because of a Lutris bug fixed after 0.5.23.)
4. Download the SSE installer from the vendor yourself.

## Install

```bash
lutris -i lutris/steuersparerklaerung-2026.yaml
```

For SSE 2025 use `lutris/steuersparerklaerung-2025.yaml` (it installs into `Program Files (x86)`, O-006); not yet tested in Lutris.

Lutris asks for the install folder (default `~/Games/steuersparerklarung`; add the year, e.g. `~/Games/steuersparerklarung-2026`, D-017) and for the SSE installer file. It then creates a Wine prefix in that folder, sets Windows 11, unpacks the installer and installs SSE's MSI package (O-004). It downloads nothing from the vendor and never asks for your activation code.

Then click **Starten / Play**. SSE shows "Programm freischalten": type your code there yourself, or start the trial version.

**Next tax year:** install the next year's Lutris script into a **new folder with the year**, for example `~/Games/steuersparerklarung-2027`, so each year has its own prefix (D-017). Lutris proposes `~/Games/steuersparerklarung` each time: change it. To remove an old year, remove it in Lutris together with its folder (O-014).

## Where your tax cases go

SSE saves cases to `Documents\Steuerfälle`. The script sets Lutris's option **"Integrate system files in the prefix"** (`desktop_integration`), so `Documents` inside the prefix is a link to your real `~/Documents` and your cases land in `~/Documents/Steuerfälle` (D-012). Lutris sets that link each time the program starts. If you turn the option off, Lutris replaces the link with a folder inside the prefix, and new cases would be saved there.

## Publishing on lutris.net

lutris.net has no entry for SSE at the moment. To publish, the maintainer creates an entry and pastes the part of the YAML file under `script:` into the installer form; the comments at the top of the file are for this repository only. The `files` entry asks the user for their own installer (`N/A:`), so nothing of the vendor's is downloaded or shared.
