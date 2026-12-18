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

## Privacy note: the activation code during SSE's own setup

When SSE's `setup.exe` is used (not by this script), it passes the activation code to its installer process on the command line (`-uc …`). The code is then visible in process lists (`ps`), and Wine traces with `+relay`, `+process` or similar channels can contain it. Never share process lists or traces taken during that setup. The script's path (activation inside the program) does not put the code on a command line.

## Open

- The community recipe (`crypt32`, `mspatcha` through winetricks) was not needed to install and start the program. Whether activation, updates (MSI patches through `OnlineUpdate.exe`) or ELSTER sending need them is checked in M3.
- The start page showed the documents folder as "DokumenteSteuerfälle" (no separator) in trial mode. Saving works (O-005), so it looks cosmetic.
