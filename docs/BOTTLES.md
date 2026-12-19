<!--
SPDX-FileCopyrightText: 2026 SSE-CustomWine contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# SSE with Bottles

> **Status: works.** With Kron4ek's plain Wine runner the install, the trial start, the case list from `~/Documents` and the tax module work on the test VM. If SSE's help texts stay empty, see [Help texts and the sandbox](#help-texts-and-the-sandbox) (O-009). Bottles' built-in `sys-wine-11.0` runner does not work with SSE.

[`bottles/sse-bottles.sh`](../bottles/sse-bottles.sh) installs SteuerSparErklärung into a new bottle of [Bottles](https://usebottles.com) (the Flatpak from Flathub), with the same recipe as `sse-install.sh`. Tested on the test VM with Bottles 67.12 and the runner `kron4ek-wine-11.21-amd64` (O-009). A working Bottles setup with a Kron4ek runner is also described by the [Move To Linux guide](https://www.movetolinux.de/anwendungen/bueroprogramme/39-steuersparerklaerung), which pointed the way here.

Bottles has no file format for third-party installers; its own installer catalogue is maintained by the Bottles project. So this is a shell script that drives Bottles through its command line (`bottles-cli`). Afterwards the bottle and the program appear in Bottles as usual.

## Before you start

1. Install Flatpak, Bottles and 7-Zip (Kubuntu/Ubuntu: `sudo apt install flatpak 7zip`, then `flatpak install flathub com.usebottles.bottles`).
2. Start Bottles once and let it finish its first setup.
3. In Bottles open **Preferences → Runner → Kron4ek** and download the newest `kron4ek-wine-…-amd64` (the plain one, not `staging` or `staging-tkg`). The script uses the newest of these it finds. Bottles' own command line cannot download runners.
4. Download the SSE installer from the vendor yourself.

## Install

```bash
bottles/sse-bottles.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
```

The script:

1. allows Bottles to use your documents folder (see below),
2. creates the bottle `SteuerSparErklärung-2026` (one bottle per tax year, named with the year from `--year`, D-017) with the "Application" environment and the Kron4ek runner (plain upstream Wine; D-005); `--runner NAME` picks another one,
3. sets Windows 11 and adds the VC140.CRT stand-in (O-001, O-003),
4. links the bottle's `Documents` folder to your real documents folder,
5. unpacks the installer and installs SSE's MSI package (O-004), adds "SteuerSparErklärung 2026" to the bottle's programs and starts it.

It downloads nothing from the vendor and never asks for your activation code: SSE shows "Programm freischalten", where you type it yourself or start the trial version. 

**Next tax year:** run the script again with the new installer and the new `--year`. It creates a new bottle for that year (for example `SteuerSparErklärung-2027`); last year's bottle stays as it is. To remove an old year, delete its bottle in Bottles (D-017, O-014). To add a year to an existing bottle anyway, give it with `--bottle NAME`: the script says what it changes, asks first (`--yes` skips the question), keeps a copy of the bottle's registry files and deletes nothing (O-012, O-013).

## Where your tax cases go

SSE saves cases to `Documents\Steuerfälle`. A Flatpak cannot see your home folder unless it is allowed to, and Bottles replaces Wine's links to your home folders with plain folders inside each new bottle. The script therefore

- gives Bottles access to your documents folder: `flatpak override --user --filesystem=xdg-documents com.usebottles.bottles` (undo with `--nofilesystem=xdg-documents`), and
- replaces the new bottle's empty `Documents` folder with a link to your real one.

Your cases then land in `~/Documents/Steuerfälle` (D-012). Bottles only removes such links when it creates a bottle or when you change the bottle's runner. If you change the runner, run the check in [O-009](OBSERVATIONS.md) again or set the link back.

## Known differences

- Bottles' settings page may still show "Windows 10" for the bottle; the bottle's registry says Windows 11 (build 22000), which is what SSE reads.
- On the test VM, the first start after the install closed SSE right after "Testversion starten"; every later start worked (O-009). If that happens to you, start it again from Bottles; if it happens while you type the activation code, type it again.
- Bottles' "Application" environment installs fonts, Wine-Mono, Wine-Gecko and turns on DXVK in the bottle. SSE does not need them; the script leaves Bottles' defaults alone.
- If SSE does not work for you with the newest Kron4ek runner, try an older one (for example a 10.x build) with `--runner`.

## A bottle the script did not make

The script finds a bottle by the name Bottles shows for it, not by its folder: Bottles may keep a bottle in a folder with another name (for example `SteuerSparErklärung__133` after an import or a name clash). If your bottle has another name, pass it with `--bottle NAME`. A folder with the bottle's name that Bottles does not list (its `bottle.yml` is empty or broken; Bottles then logs a harmless `TypeError: Config data should be dict type`) is left alone, and the script says so.

If the bottle's `Documents` folder holds files (your tax cases, for example), the script leaves it as it is and SSE keeps saving there; it links only an empty `Documents` to your real documents folder. Before it changes anything in an existing bottle, it lists every change and asks (O-013).

## Help texts and the sandbox

SSE shows its welcome text, the "Anleitung" (F1) and the side panels such as "Einführung" in a built-in browser (Qt WebEngine, which is Chromium). On the test VM these stayed white in Bottles, while the same SSE showed them with `sse-install.sh`. They appeared once Chromium's sandbox was turned off with the environment variable `QTWEBENGINE_DISABLE_SANDBOX=1` (O-009). Some other Bottles installs show the texts with the sandbox on.

**So the script turns the sandbox off by default** (D-014): it sets `QTWEBENGINE_DISABLE_SANDBOX=1` in the bottle's environment variables, and the help texts always show.

What it costs: Chromium's sandbox keeps the pages SSE shows from reaching the rest of the bottle. SSE's help pages come from SSE itself, and Wine is no security boundary to the rest of your computer anyway, but it is still a protection that is turned off.

To keep the sandbox on:

- when installing: `bottles/sse-bottles.sh --keep-help-sandbox …`, or
- afterwards: in Bottles, open the bottle → **Settings / Einstellungen → Environment Variables / Umgebungsvariablen**, delete `QTWEBENGINE_DISABLE_SANDBOX`, and start SSE again.

If the help texts then stay empty, add the variable again (value `1`).
