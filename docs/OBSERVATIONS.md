# Observations

What SSE was seen to need under Wine, with the Wine version and the evidence. Personal paths and names are removed from every excerpt (AGENTS.md §5). Each row number is referenced from the script step it explains.

## Test setup

| | |
|---|---|
| Machine | Kubuntu test VM (`kubuntu-test`), Ubuntu 26.10, Plasma 6 Wayland |
| Wine | `wine-10.0 (Ubuntu 10.0~repack-12ubuntu1)` from the Ubuntu archive (`wine`, `wine64`, `wine32:i386`); 32-bit programs run in Wine's "experimental wow64 mode" |
| winetricks | 20250102 (installed, not used so far) |
| 7-Zip | `7z` from the Ubuntu package `7zip`, to unpack the installer |
| SSE | installer `Win-SteuerSparErklaerung_32.22.17.exe` ("Steuerjahr 2026"), a 7-Zip self-extractor that unpacks `start.exe` (32-bit) and `Data\setup.exe` (64-bit, setup version 14.3.4.10) and an `.msi` |
| Date | 2026-12-18 |

## O-001: "Die Software ist mit Windows 8 nicht kompatibel!"

- **Seen:** in a fresh prefix (Windows version already `win10`), the installer stops with "Die Software ist mit Windows 8 nicht kompatibel! … (Windows 10 64-Bit oder höher)".
- **Evidence:**
  - `WINEDEBUG=+relay` limited to version APIs (`RelayInclude`) shows `Data\setup.exe` getting `GetVersion() = 23f00206`, that is 6.2 build 9200 (Windows 8), while the 32-bit `start.exe` gets 10.0 build 19043.
  - The manifest resource of `setup.exe` lists Windows 10 and 11 as `supportedOS`, and a dependency on the side-by-side assembly `Microsoft.VC140.CRT` 14.40.33810.0 (amd64, `en-US`).
  - `WINEDEBUG=+actctx` shows `fixme:actctx:parse_depend_manifests Could not find dependent assembly L"Microsoft.VC140.CRT" (14.40.33810.0)`. Wine then has no activation context with the `supportedOS` list and reports Windows 8, as Windows does for a program without that list.
- **Not the cause:** adding the release values Wine 10.0 leaves out (`DisplayVersion`, `ReleaseId`, `UBR`, which `setup.exe` reads and does not find) did not change the result.
- **Fix:** a stand-in manifest in `drive_c/windows/winsxs/manifests/` that only declares `Microsoft.VC140.CRT` 14.40.33810.0 (amd64 and x86, `en-US`) and lists no files. Wine then finds the assembly, keeps the manifest, and the installer goes on to its normal pages ("Informationen zu Ihrem Betriebssystem", then "Willkommen" with the activation fields). Confirmed with `sse-install.sh` in a new prefix. Wine looks the file up by the pattern `amd64_Microsoft.VC140.CRT_1fc8b3b9a1e18e3b_14.40.*.*_en-US_*.manifest`, so the language must be part of the file name.
- **Watch:** a later SSE version may name another VC140.CRT version; `+actctx` then shows the new version in the same `Could not find dependent assembly` line.

## O-002: Ubuntu 26.10 refuses `wine32:i386` next to an updated `libgphoto2-6t64`

- **Seen:** `apt install wine32:i386` fails: `libgphoto2-6t64:i386` and `:amd64` (2.5.33-1ubuntu2.2) ship different `/usr/lib/udev/rules.d/60-libgphoto2-6t64.rules` (only the compiler name in a comment differs), so dpkg refuses to overwrite.
- **Workaround used on the test VM:** `sudo dpkg -i --force-overwrite /var/cache/apt/archives/libgphoto2-6t64_*_i386.deb`, then `sudo apt -f install`. This is a distribution packaging bug, not something SSE needs. Whether `wine32:i386` is needed at all with Wine's wow64 mode is still open.

## O-003: Windows 11 instead of Windows 10

- **Seen:** with Windows version `win10`, SSE 32.22.17's setup first shows "Informationen zu Ihrem Betriebssystem": Microsoft's regular support for Windows 10 has ended. On Linux this only confuses people.
- **Evidence:** in a prefix set with `winecfg -v win11` (Wine 10.0 then reports "Microsoft Windows 11", build 22000), the setup goes straight to "Willkommen". The installed program starts the same way in both modes.
- **Fix:** the script sets Windows 11. Wine 9 or newer is needed for that.

## O-004: "Integerüberlauf" at the end of SSE's setup (Wine bug 57537)

- **Seen:** after the activation code and "Express-Installation", SSE's `setup.exe` copies all files and then stops with "Die Installation … konnte nicht durchgeführt werden". Its own log (`C:\ProgramData\Steuertipps\SSE\32\Log\APPSetup.log`) says `Exception when installing main` / `Integerüberlauf` / `ERROR_INSTALL_FAILURE`.
- **Evidence:** a filtered `WINEDEBUG=+msi` trace of the same install in trial mode shows Wine's MSI engine sending `INSTALLMESSAGE_PROGRESS` to the setup's UI handler. The total it announces (`1: 0 2: 1508962187`) is about 1.5 GB, but the increments it then sends (24000 per component plus the file sizes) add up to 2,146,532,534 by the last message before the error, just below 2^31. The next one overflows the setup's 32-bit sum. This matches the open Wine bug [57537](https://bugs.winehq.org/show_bug.cgi?id=57537), reported for earlier SSE versions and still present in Wine 11.4 according to its last comment. The only fix posted there is a patch to Wine's `msi.dll` that drops all progress messages.
- **Not affected:** the MSI package itself (`Data\SteuerprogrammSetup\SteuerSparErklaerung_SJ-2026.msi` inside the installer) installs without errors with `wine msiexec /i … /qn` or `/qb` (verbose MSI log: `INSTALL` returns 1).
- **Fix without patching Wine:** the script unpacks the installer with `7z` into a temporary folder, installs the MSI with Wine's `msiexec`, and starts `SteuertippsCenter.exe`. The program then shows its own "Programm freischalten" dialog, where the user types the code. Checked in trial mode: the program starts, shows "Version 32.22" and its start page. With the full code: see M3.
- **Side effect:** SSE's setup sees the product as installed afterwards ("Das Produkt ist vollständig installiert!"), so running the setup again does not break anything.

## O-005: first run after activation

- After the maintainer typed the code in "Programm freischalten", the start page shows "Version 32.22" without the "Demo" label. Started from the desktop icon (Wine on Xwayland), the program opens. "Neu anlegen… → Steuererklärung 2026" opens the tax module with the ELSTER entries, and saving a case works.
- **Where cases are stored:** Wine links the prefix's `Documents` folder to the user's real `~/Documents`, so cases land in `~/Documents/Steuerfälle` (for example `Testfall.ESt2026`), outside the prefix. That is good for backups and for importing last year's case from another year's prefix (M6). It also means that deleting a prefix does **not** delete tax cases, and that the user's data is not inside the per-year prefix.
- **Script check (D-012):** after creating the prefix, `sse-install.sh` checks that `Documents` is a link to the real documents folder (`xdg-user-dir DOCUMENTS`, else `~/Documents`). Tested on the test VM with Wine 10.0: in a normal session Wine had made the link and the script says so; with a home folder that had no `Documents`, Wine made a plain folder inside the prefix, and the script replaced it with a link to a newly created `~/Documents`.
- **Clipboard:** Wine programs started from the desktop session use Wine's X11 driver, and paste from the clipboard works. Started without `DISPLAY` (for example over a remote shell), Wine 10.0 falls back to its Wayland driver, and pasting from other programs did not reach the Wine windows there.

## O-006: SSE 2025 installs into "Program Files (x86)"

- SSE 31.33.49 (Steuerjahr 2025), installed by the script in the same way (MSI through `msiexec`, Windows 11, Wine 10.0), lands in `C:\Program Files (x86)\Steuertipps\…`, while SSE 2026 lands in `C:\Program Files\Steuertipps\…`. The script looks for `SteuertippsCenter.exe` in both. The 2025 program starts in trial mode ("Testversion", Version 31.33) and opens its tax module.

## O-007: importing a 2025 case into SSE 2026 (M6)

- Test on the test VM, Wine 10.0, two prefixes `sse-2025` (trial) and `sse-2026` (activated). In SSE 2025 a synthetic case was saved as `Vorjahr.ESt2025` with one changed value (Familienstand "verheiratet").
- In SSE 2026, "Datenübernahme → Daten übernehmen → Komplette Daten übernehmen" opened its file dialog directly in `Documents\Steuerfälle` and listed the 2025 file, although it was saved from another prefix. Both prefixes link `Documents` to the same real `~/Documents` (O-005), so nothing had to be pointed at.
- SSE 2026 reported "Die Daten wurden erfolgreich übernommen", saved the result as `Vorjahr.ESt2026` in the same real folder, and showed Familienstand "verheiratet". A case made with the 2025 trial version was accepted; an activated 2025 was not needed for this test.

## O-008: installing with Lutris

Lutris 0.5.22 (Ubuntu package), Wine 10.0 from the distribution, test VM. The Lutris script `lutris/steuersparerklaerung-2026.yaml` installs SSE 2026 and the program starts at "Programm freischalten". Four Lutris behaviours shaped the script:

- **System Wine cannot be chosen in the script.** `wine: version: system` fails with "Failed to retrieve wine (system-x86_64) information": Lutris appends the architecture to every version name from an install script, and `system-x86_64` is no known Wine. The same code is in Lutris 0.5.23; Lutris's main branch has a fix (`normalize_wine_version`) that is not released yet. Without a version, Lutris uses its default, a GE-Proton build, which this project does not use (D-005). Workaround: the user sets Lutris's Wine version to "System" before installing; the script then uses `/usr/bin/wine` (log: `Winepath: /usr/bin/wine`).
- **Install steps ignore the script's Wine options.** Lutris's `set_regedit` and `wineexec` steps start a Wine runner with the default options, so a fresh Lutris that has not downloaded its runtime stops with "The 'D3D Extras' runtime component is not installed". After Lutris's first normal start (which downloads the runtime) the install goes through. The script still turns DXVK, VKD3D, D3D Extras and DXVK-NVAPI off for running SSE.
- **Lutris drops arguments for `.msi` files.** Given the `.msi` as executable, Lutris runs `msiexec /i FILE` and loses `/qb`. The package then shows its own UI, which says "Bitte starten Sie die Installation über das 'Start'-Programm! Ein direkter Aufruf der MSI-Datei führt zu einem unvollständigen Installationsergebnis und wird daher nicht unterstützt!" The script therefore calls `msiexec` with `/i "FILE" /qb`, as `sse-install.sh` does.
- **Documents (D-012).** Lutris's game option `desktop_integration` ("Integrate system files in the prefix") is off by default; then, at every start, Lutris replaces Wine's `Documents` link with a plain folder inside the prefix. It is a game option, not a Wine option: under `wine:` it has no effect. With `game: desktop_integration: true` Lutris links `Documents` to `~/Documents` at each start (seen: `Documents -> /home/tester/Documents`), and SSE's "Verzeichnis" listed the cases saved earlier by the script install in `~/Documents/Steuerfälle`.

## O-009: installing with Bottles (Flatpak)

Bottles 67.12 from Flathub, test VM. First tried with its built-in runner `sys-wine-11.0` (WineHQ's Wine 11.0 as a Flatpak extension), later with `soda-11.0-10` and Kron4ek's `kron4ek-wine-11.21-amd64`. `bottles/sse-bottles.sh` drives Bottles through `bottles-cli`.

- **Install works.** `bottles-cli new --environment application --runner sys-wine-11.0`, then `edit --win win11` (the registry then says build 22000, although `bottle.yml` keeps `Windows: win10`), the VC140.CRT stand-in, and `msiexec /i … /qb` through `bottles-cli shell`. `SteuertippsCenter.exe` is installed and added as a program of the bottle.
- **Documents (D-012).** The Flatpak has no access to `~/Documents` by default (`flatpak info --show-permissions`). And when Bottles creates a bottle, it replaces Wine's links to the home folders with plain folders inside the bottle (`WineUtils.unlink_user_profile_links`, also run when the runner changes, not at program start). The script grants `--filesystem=xdg-documents` with `flatpak override --user` and links the new bottle's empty `Documents` to the real folder (seen: `Documents -> /home/tester/Documents`).
- **SSE quits under Wine 11.0 at the start** right after loading Qt's Windows 11 style `plugins\styles\qmodernwindowsstyle.dll`: once with "Unhandled page fault on read access to FFFFFFFFFFFFFFFF" inside the builtin `ucrtbase.dll`, twice without a message. With the distribution's Wine 10.0 the same DLLs load (all C runtime DLLs builtin in both) and SSE starts. With `QT_STYLE_OVERRIDE=windowsvista` SSE starts under Wine 11.0 and shows "Programm freischalten"; the script sets this in the bottle's environment variables.
- **Open: SSE still crashes under Wine 11.0 after "Testversion starten"**, while it contacts its server: once inside the builtin `cryptnet.dll` (read access to 0x8, thread doing TLS through Qt's Schannel backend), once at another address. Not seen with Wine 10.0, and not with WineHQ's Wine 11.0 outside the Flatpak either (O-010). Also in a bottle with the "custom" environment (no fonts, Mono, Gecko or DXVK) SSE crashed at the start under `sys-wine-11.0`. So `sys-wine-11.0` is not used.
- **`soda-11.0-10`** (Bottles' default runner, based on Valve's Wine): the trial starts and the case list shows the cases in `~/Documents`, but the tax module's window stays black, also with DXVK's DLL overrides removed. Soda also puts empty `Downloads`, `Music`, … folders into the profile's `Documents`; the script removes such empty folders before it links `Documents`. Not used (D-005).
- **`kron4ek-wine-11.21-amd64`** (plain upstream Wine; a Kron4ek 11.x runner is also what a working community setup uses): install, trial, case list from `~/Documents` and the tax module work, and an opened case shows its path `C:\users\<user>\Documents\Steuerfälle\…`. Two things differ from `sys-wine-11.0`: (1) with `QT_STYLE_OVERRIDE=windowsvista` set, SSE stops reacting after "Testversion starten", so the script no longer sets it; with Qt's Windows 11 look it works. (2) the first `bottles-cli edit --win win11` right after `bottles-cli new` leaves the registry unchanged and a second one works, so the script checks `CurrentBuild` 22000 in `system.reg` and tries up to three times.
- The first start right after the install (by the script) ended after "Testversion starten" twice: `SteuertippsCenter.exe` exits (defunct) while its dialog stays on screen. Every later start, by program entry or by path, worked. The script says so.
- **Empty help texts.** Under Bottles (Kron4ek runner) the welcome text of the tax module, the "Anleitung" window and the "Einführung", "Eingabehilfe" and "Steuertipps" panels stayed white on the test VM. With `sse-install.sh` (Wine 10.0 or WineHQ 11.0) the same texts show, and a Bottles install of SSE 2025 on a computer with a real graphics card (Kron4ek 11.13, no environment variables) shows them too. SSE draws them with Qt WebEngine (`Qt6WebEngineCore.dll`, `QtWebEngineProcess.exe` in SSE's folder); its renderer processes run, but stay blank. Not the cause: DXVK's DLL overrides, `mshtml` turned off, or `QTWEBENGINE_CHROMIUM_FLAGS=--disable-gpu`. The cause: Chromium's sandbox. With `QTWEBENGINE_DISABLE_SANDBOX=1` in the bottle's environment variables every one of those texts shows (test VM, Bottles 67.12, `kron4ek-wine-11.21-amd64`, SSE 32.22.17). The script sets it by default; `--keep-help-sandbox` leaves the sandbox on (D-014).

## O-010: SSE 2026 with WineHQ's Wine 11.0

Test VM, WineHQ package `wine-stable` 11.0 (installed into `/opt/wine-stable`, next to the distribution's Wine 10.0), `sse-install.sh` run with `/opt/wine-stable/bin` first in `PATH`, new prefix.

- Install, start, "Testversion starten", the case list in `~/Documents/Steuerfälle` and opening a case in the tax module all work, with Qt's Windows 11 style and without any workaround. So the crashes in Bottles (O-009) are not caused by Wine 11.0 as such, but by the Bottles Flatpak's Wine build or its environment.
- WineHQ's Wine asks to download Wine-Mono while `wineboot` creates the prefix (the distribution's Wine does not ask). The question blocks the script until someone answers it. SSE needs neither Mono nor Gecko, so the script creates the prefix with `WINEDLLOVERRIDES="mscoree=;mshtml="`; the question no longer appears with Wine 11.0, and nothing changed with Wine 10.0.
- On the terminal, Wine 11.0 prints one "GnuTLS error: Die abgefragten Daten waren nicht verfügbar." when SSE starts; no visible effect.

## O-011: every way of installing on Wine 11 (test matrix)

Test VM (Kubuntu 26.10), 18 Dec 2026. "Wine 11" is WineHQ's `wine-stable` 11.0 in `/opt/wine-stable` (put first in `PATH` for the script, chosen as "Custom" Wine in Lutris); the distribution's Wine 10.0 stayed installed. Trial version, synthetic cases only. "Documents" means: the prefix's `Documents` is a link to the real `~/Documents`, SSE lists the cases there, and a case saved by SSE lands there.

| Way | SSE | Install | Trial start | Cases from `~/Documents` | Tax module | Notes |
|---|---|---|---|---|---|---|
| `sse-install.sh` | 2026 (32.22.17) | ok | ok | ok | ok | O-010 |
| `sse-install.sh` | 2025 (31.33.49) | ok | ok | ok | ok | installs to `Program Files (x86)` (O-006) |
| 2025 → 2026 import (script prefixes) | 2026 | n/a | ok | ok, saved `Vorjahr.ESt2026` to `~/Documents/Steuerfälle` | ok | "Die Daten wurden erfolgreich übernommen"; in the trial version |
| Lutris 0.5.22 | 2026 | ok | ok | ok (link set at first start) | ok | Wine-Mono question during prefix creation, fixed in the script (below) |
| Bottles 67.12, `kron4ek-wine-11.21-amd64` | 2026 | ok | ok from the second start | ok | ok, help texts empty on the VM | details and the other Bottles runners in O-009 |

- **Wine-Mono question in Lutris.** WineHQ's Wine asks to download Wine-Mono while Lutris creates the prefix. Lutris's own `install_mono: "False"` and `install_gecko: "False"` do not stop it with Lutris 0.5.22 (they only set variables WineHQ's Wine ignores, and the DLL overrides they add come too late). The script's `create_prefix` task now passes `overrides: {mscoree: disabled, mshtml: disabled}`, the same as `sse-install.sh` (O-010); with it no question appeared. Not repeated with Wine 10.0.
- **Desktop icons.** The icons SSE's setup creates start `wine` from `PATH`. In this test that was still Wine 10.0, because WineHQ's Wine was only in `/opt`. With WineHQ's `winehq-stable` package (which replaces the distribution's Wine) or a distribution Wine 11, `wine` is Wine 11.
- **Wine 10 as fallback.** Everything above except Bottles also worked with the distribution's Wine 10.0 before (O-005 to O-008), so the docs keep it as the fallback (D-013).

## O-012: SSE 2025 and 2026 in one prefix (D-016)

Test VM (Kubuntu 26.10), 19 Dec 2026, trial version, synthetic data only.

- **Script, WineHQ Wine 11.0.** `sse-install.sh --year 2025` created `~/.local/share/sse-customwine/SteuerSparErklaerung` and installed 2025 into `Program Files (x86)\Steuertipps\SteuerSparErklaerung\Steuerjahr 2025`. Then `--year 2026` on the same prefix: without a terminal and without `--yes` it stopped and changed nothing; `--year 2025` again stopped with "already installed"; with `--yes` it kept a copy of `system.reg`, `user.reg` and `userdef.reg` in `sse-customwine-backup-<time>` and installed 2026 into `Program Files\Steuertipps\SteuerSparErklaerung\Steuerjahr 2026`. Both folders are there; SSE 2026 (32.22) and SSE 2025 (31.33) each start, reach the trial and list `Dokumente\Steuerfälle`. SSE 2025 closed after its first "Testversion starten" in the shared prefix and worked on the next start, like the first-start behaviour in O-009.
- **Bottles 67.12, `kron4ek-wine-11.21-amd64`.** `bottles/sse-bottles.sh --year 2025` created the bottle `SteuerSparErklärung` (the name with "ä" works; Bottles names the folder the same), then `--year 2026 --yes` added 2026 to it with a registry copy. Both years are in the bottle, and 2026 starts from its program entry and reaches the trial.
- Both years' installs put their own desktop icons and do not remove the other year. Since each tax year is a separate program in its own folder, an old year stays usable; the import of last year's case works through the shared documents folder (O-007).

## O-013: real-data test in Bottles, and adding a year to an existing bottle

**A test with real data on the test VM** (19 Dec 2026, Bottles 67.12, `kron4ek-wine-11.21-amd64`, SSE 2025 31.33.49 then 2026 32.22.17, bottle made by `bottles/sse-bottles.sh`). SSE 2025 was activated, real cases were opened from a shared folder, SSE 2026 was added to the same bottle with the script (`--yes`), and tax data was fetched from ELSTER (Belegabruf). No problems seen. The logs afterwards: SSE's update check reached its server ("installed version is current"; the 2025 program does not offer the 2026 one), ERiC 43.5.4 loaded all its plugins, both ELSTER requests returned OK and the answer was decrypted. One later attempt to open the ELSTER certificate again ended with `ERIC_CRYPT_E_PSE_PATH` (certificate file not found at the path given); most likely a second click in SSE, not checked further.

- **Case folders must be writable.** SSE's "Ordner auswählen" did not open a read-only folder (a read-only share): SSE writes backups into its case folder. Wine's folder dialog lists no files, only folders.
- **Flatpak sandbox:** Bottles sees only the documents folder (`xdg-documents`, step 1 of the script). A folder elsewhere needs its own permission, e.g. `flatpak override --user --filesystem=/path/to/folder com.usebottles.bottles`, and SSE must be started again afterwards.

**Adding a year to a bottle the script did not make** (a computer with a real graphics card, Bottles Flatpak, `kron4ek-wine-11.13-amd64`; the bottle came from an older Proton prefix). Found by an AI assistant helping with the upgrade, then reproduced on the test VM with synthetic data:

- **The bottle's folder had another name than the bottle** (`<name>__133`, as Bottles names folders when a name is taken), and beside it lay an empty leftover folder with the plain name whose `bottle.yml`, `system.reg`, `user.reg` were 0 bytes. Bottles knows bottles by the `Name` in `bottle.yml` (written as `"SteuerSparErkl\xE4rung"`), not by the folder, and skips the leftover with the harmless log line `TypeError: Config data should be dict type, but it was <class 'NoneType'>`. The script took the folder of the plain name, found no runner in the empty `bottle.yml` and stopped with a misleading "no Kron4ek Wine runner installed"; with `--bottle <name>__133` the folder was right, but `bottles-cli -b` knows no bottle of that name. Fixed: the script asks Bottles (`bottles-cli --json list bottles`) for the folder and runner of the bottle with that name, and leaves a folder Bottles does not list alone, with a message.
- **The bottle's `Documents` was a real folder with the cases in it.** The script had already allowed the documents folder, kept the registry copy, set the sandbox variable, written the VC140.CRT stand-ins and deleted empty subfolders of that `Documents`, and only then stopped with "is not empty". Fixed: every check comes before the first change, the question before adding a year lists every change, and a `Documents` folder that holds files is left as it is (SSE keeps saving there); only one with nothing but empty folders is replaced by the link.
- By hand the upgrade went through: copy of the registry files and `bottle.yml`, the VC140.CRT stand-ins, SSE 2026's MSI package with `msiexec /i … /qb` in the bottle, and the program added in Bottles (1.5 GB, 32.22.17 in the registry). Afterwards SSE 2026 started from that bottle, was activated, and showed its help texts, all without `QTWEBENGINE_DISABLE_SANDBOX` set (Chromium's sandbox on). So on that computer the help texts do not need the sandbox turned off, unlike on the test VM (O-009, D-014).

## O-014: what the tax years share, from the installer packages (D-017)

Read from the Windows Installer tables of the two MSI packages inside the installers of SSE 2025 (31.33.49) and SSE 2026 (32.22.17): files with size, version and checksum, components, registry entries, shortcuts and upgrade rules. Nothing was run or decompiled. Uninstall behaviour checked against Wine's installer code (`dlls/msi/action.c`).

- **Separate products.** Each year has its own product code and its own upgrade code; the upgrade rule only looks for newer builds of the same year. A new year never replaces the old one; it installs beside it.
- **No shared files.** Every file goes into `Program Files\Steuertipps\SteuerSparErklaerung\Steuerjahr YYYY` (2025: 4,297 files, 1,411 MB; 2026: 4,314 files, 1,430 MB); nothing into Common Files, ProgramData, AppData or Windows. About 2,090 files (517 MB, e.g. `Qt6WebEngineCore.dll`) are identical in both years but are copied twice. ELSTER is per year: own `ericapi.dll` (2026.43.5.4 vs 2026.45.2.4), `ElsterService.dll` and check plugins.
- **No shared settings from the installer.** Registry `HKLM\SOFTWARE\Steuertipps\Programme\Support\Types\SE31` (2025) and `SE32` (2026), own shortcuts and file types (`.ESt2025`, `.ESt2026`). SSE's log folder is numbered by version too (O-004). What the running program writes to AppData was not checked.
- **Uninstall leaves files in a shared prefix.** 333 of about 375 components use the same component ID in both years although their files sit in different folders. Windows Installer, and Wine's copy of it ("multiple clients uses … disallowing uninstallation"), keeps a component's files while another product still uses its ID. So uninstalling 2025 while 2026 is in the same prefix leaves about 1,781 files (~1,070 MB) in `Steuerjahr 2025`. Predicted from the tables and Wine's code, not yet seen on the test VM.

## Privacy note: the activation code during SSE's own setup

When SSE's `setup.exe` is used (not by this script), it passes the activation code to its installer process on the command line (`-uc …`). The code is then visible in process lists (`ps`), and Wine traces with `+relay`, `+process` or similar channels can contain it. Never share process lists or traces taken during that setup. The script's path (activation inside the program) does not put the code on a command line.

## Open

- The community recipe (`crypt32`, `mspatcha` through winetricks) was not needed to install and start the program. Whether activation, updates (MSI patches through `OnlineUpdate.exe`) or ELSTER sending need them is checked in M3.
- SSE's MSI package says, when started with its own UI, that a direct MSI install is not supported and gives an incomplete result (O-008). With `/qb` (no UI), the program installs, activates, opens its tax module and saves cases (O-004, O-005). Which parts of the vendor's setup are missing (for example the online update service or the `License` folder next to the MSI) is checked with updates and ELSTER in M3.
- The start page showed the documents folder as "DokumenteSteuerfälle" (no separator) in trial mode. Saving works (O-005), so it looks cosmetic.
