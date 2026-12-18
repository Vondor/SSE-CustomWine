<!--
SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# SSE with Bottles

> **Status: blocked.** The install and the documents folder work, but SSE crashes under Bottles' Wine 11.0 runner after the activation dialog (O-009). WineHQ's own Wine 11.0 runs SSE fine (O-010), so the problem is specific to the Bottles Flatpak. Use `sse-install.sh` or Lutris for now.

[`bottles/sse-bottles.sh`](../bottles/sse-bottles.sh) installs SteuerSparErklärung into a new bottle of [Bottles](https://usebottles.com) (the Flatpak from Flathub), with the same recipe as `sse-install.sh`. Tested on the test VM with Bottles 67.12 and its plain WineHQ runner `sys-wine-11.0` (O-009).

Bottles has no file format for third-party installers; its own installer catalogue is maintained by the Bottles project. So this is a shell script that drives Bottles through its command line (`bottles-cli`). Afterwards the bottle and the program appear in Bottles as usual.

## Before you start

1. Install Flatpak, Bottles and 7-Zip (Kubuntu/Ubuntu: `sudo apt install flatpak 7zip`, then `flatpak install flathub com.usebottles.bottles`).
2. Start Bottles once and let it finish its first setup.
3. Download the SSE installer from the vendor yourself.

## Install

```bash
bottles/sse-bottles.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
```

The script:

1. allows Bottles to use your documents folder (see below),
2. creates the bottle `SSE-2026` with the "Application" environment and Bottles' plain Wine runner (`sys-wine-…`, WineHQ's Wine; D-005),
3. sets Windows 11 and adds the VC140.CRT stand-in (O-001, O-003), and sets `QT_STYLE_OVERRIDE=windowsvista` in the bottle's environment variables (O-009),
4. links the bottle's `Documents` folder to your real documents folder,
5. unpacks the installer and installs SSE's MSI package (O-004), adds "SteuerSparErklärung 2026" to the bottle's programs and starts it.

It downloads nothing from the vendor and never asks for your activation code: SSE shows "Programm freischalten", where you type it yourself or start the trial version. The script never changes an existing bottle.

## Where your tax cases go

SSE saves cases to `Documents\Steuerfälle`. A Flatpak cannot see your home folder unless it is allowed to, and Bottles replaces Wine's links to your home folders with plain folders inside each new bottle. The script therefore

- gives Bottles access to your documents folder: `flatpak override --user --filesystem=xdg-documents com.usebottles.bottles` (undo with `--nofilesystem=xdg-documents`), and
- replaces the new bottle's empty `Documents` folder with a link to your real one.

Your cases then land in `~/Documents/Steuerfälle` (D-012). Bottles only removes such links when it creates a bottle or when you change the bottle's runner. If you change the runner, run the check in [O-009](OBSERVATIONS.md) again or set the link back.

## Known differences

- Bottles' settings page may still show "Windows 10" for the bottle; the bottle's registry says Windows 11 (build 22000), which is what SSE reads.
- With `QT_STYLE_OVERRIDE=windowsvista`, SSE uses Qt's older Windows look instead of the Windows 11 look.
