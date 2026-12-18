# Observations

What SSE was seen to need under Wine, with the Wine version and the evidence. Personal paths and names are removed from every excerpt (AGENTS.md §5). Each row number is referenced from the script step it explains.

## Test setup

| | |
|---|---|
| Machine | Kubuntu test VM (`kubuntu-test`), Ubuntu 26.10, Plasma 6 Wayland |
| Wine | `wine-10.0 (Ubuntu 10.0~repack-12ubuntu1)` from the Ubuntu archive (`wine`, `wine64`, `wine32:i386`); 32-bit programs run in Wine's "experimental wow64 mode" |
| winetricks | 20250102 (installed, not used so far) |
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

## Open

- The community recipe (`crypt32`, `mspatcha` through winetricks) was not needed up to the activation dialog. Whether the installed program, its updates (MSI patches) or ELSTER sending need them is checked after activation (M3).
- Wine was started from a Wayland session without `DISPLAY` and used `winewayland.drv`. A normal desktop start (X11 driver through Xwayland) is still to be compared.
