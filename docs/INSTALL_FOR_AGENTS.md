# Installing SSE for a user: guide for AI assistants

This page is for an AI assistant (Claude, ChatGPT, Gemini or another) that a person asks to install SteuerSparErklärung (SSE) on their Linux computer with this repository, for example by giving it only the repository link. It is not about working on this repository; for that, read [`AGENTS.md`](../AGENTS.md).

Status: **Beta** (D-019). A run with real data in Bottles worked (activation, last year's cases, the next tax year, ELSTER Belegabruf; O-013); sending through ELSTER is not tested yet. The recipe has been tested only on Kubuntu 26.10, with WineHQ's Wine 11.0 (the baseline, D-013) and with Wine 10.0, for SSE 32.22.17 (Steuerjahr 2026) and 31.33.49 (Steuerjahr 2025). Say so to the user, and tell them about other distributions that they are untested.

## Rules you must keep

1. **Never ask for, read, type, paste, store or log the activation code** (Freischaltcode). The user types it into SSE themselves. If they paste it into the chat by mistake, do not repeat or save it; tell them once and suggest deleting the message.
2. **Never touch tax data.** Do not open, read, copy or upload the user's tax cases, ELSTER certificates (`.pfx`) or the SSE data folders.
3. **Ask before `sudo`.** Show the exact package command and let the user agree to it, or run it themselves.
4. **Never delete or overwrite an existing Wine prefix.** The script refuses to; do not work around that.
5. **Do not download SSE for the user** unless they ask you to. They get the installer from the vendor themselves (their purchase or the vendor's download page). This project ships no part of SSE.
6. Wine output can contain personal paths. Do not paste raw Wine logs into public issues; shorten and clean them first.

## Steps

### 1. Check the computer

```bash
. /etc/os-release && echo "$PRETTY_NAME"
uname -m
wine --version 2>/dev/null || echo "no wine"
command -v 7z || echo "no 7z"
```

- The machine must be `x86_64`. SSE is a 64-bit Windows program.
- Wine 11 is the tested baseline (D-013). Wine 10 also worked; Wine 9 or newer is the minimum (the script sets Windows 11 mode, O-003).
- The user must run the script from their own desktop session (a terminal on their desktop), so that SSE's windows appear on their screen.

### 2. Install Wine and 7-Zip (ask first)

Preferred: Wine 11. If the distribution ships Wine 11 or newer, use its package. Otherwise use WineHQ's `winehq-stable` package, set up as WineHQ's download page describes for the user's distribution (https://gitlab.winehq.org/wine/wine/-/wikis/Download); it replaces the distribution's Wine. Install 7-Zip from the distribution.

If SSE does not work for the user with Wine 11, Wine 10 is the fallback (it also worked in the tests): install it into a new prefix (`--prefix`), never over the existing one.

| Distribution | Command (distribution Wine) | Tested |
|---|---|---|
| Kubuntu / Ubuntu 26.04 or newer, Debian 13 | `sudo apt install wine wine64 7zip` (Wine 10 on Ubuntu 26.10) | Kubuntu 26.10: yes |
| Older Ubuntu / Debian | `sudo apt install wine wine64 p7zip-full` | no |
| Fedora | `sudo dnf install wine p7zip p7zip-plugins` | no |
| Arch, Manjaro | `sudo pacman -S wine 7zip` | no |
| openSUSE | `sudo zypper install wine 7zip` | no |

Do not pick an unofficial Wine repository.

### 3. Get the repository and the installer

```bash
git clone https://github.com/Vondor/SSE-CustomWine.git
cd SSE-CustomWine
```

Ask the user where their SSE installer is (a file like `Win-SteuerSparErklaerung_32.22.17.exe`, usually in `~/Downloads`) and which tax year it is for. The installer window title and the vendor's page say "Steuerjahr 2026" and so on.

### 4. Run the script

```bash
./sse-install.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
```

The script:

1. creates the Wine prefix `~/.local/share/sse-customwine/SteuerSparErklaerung-YEAR` (one prefix per tax year, D-017; a new year never goes into last year's prefix. If the prefix exists anyway, the script asks before it changes it: let the user answer the question, or pass `--yes` only after the user agreed),
2. sets Windows 11 mode and one small compatibility file (O-001),
3. unpacks the installer with 7-Zip and installs SSE's own MSI package with Wine's `msiexec` (about 2 GB, a few minutes),
4. starts SSE.

It downloads nothing itself. Do not run SSE's `setup.exe` directly instead: under Wine it fails at the end with "Integerüberlauf" (Wine bug 57537, O-004).

### 5. Hand over for activation

When SSE shows the window **"Programm freischalten"**, stop and tell the user: "Please type your Freischaltcode into the field and click 'Freischaltcode eingeben'. I will not read or type it." Wait until they say it is done.

Afterwards SSE may ask about the "Programm zur Verbesserung der Benutzerfreundlichkeit" (usage statistics). That is the user's choice; if they ask you, the privacy-friendly answer is "Ich möchte zurzeit nicht am Programm teilnehmen".

### 6. Done

SSE puts an icon on the desktop. Tell the user how to start it later; the script prints the exact command at the end.

## Troubleshooting

| What you see | What to do |
|---|---|
| "the folder … already exists" | A prefix for that year is already there. Ask the user. To install again beside it, use `--prefix` with a new folder. Never delete the old one for them. |
| "could not set the Windows version … Wine 9 or newer" | Wine is too old. See step 2. |
| "7z is not installed" | Install 7-Zip (step 2). |
| "no .msi package found in the installer" | The SSE version is newer than this recipe. Tell the user and suggest opening an issue with the version number only. |
| "the SSE package did not install" | Run again into a new prefix with `WINEDEBUG=err+msi` and look at the last `err:` lines. Clean personal paths before sharing them. |
| Ubuntu refuses to install `wine32:i386` (libgphoto2 file clash) | Not needed for this recipe. If the user wants it anyway: O-002 in `docs/OBSERVATIONS.md`. |
| Copy and paste does not reach SSE | Start SSE from the desktop icon or a terminal in the user's desktop session, not over SSH. |

Background for every step, with the evidence: [`docs/OBSERVATIONS.md`](OBSERVATIONS.md).

## When something goes wrong: report it

This project welcomes error reports. If the install fails or SSE misbehaves and the steps above do not help, offer to help the user open an issue at https://github.com/Vondor/SSE-CustomWine/issues (they file it with their own GitHub account, or you do with their go-ahead). Put in:

- distribution and version, `wine --version`, the SSE version (installer file name), and the way of installing (script, Lutris, Bottles and its runner),
- the step that failed and the exact error message,
- at most a short excerpt of Wine's output.

Clean it first: no activation code, no tax data or case names, no names, user names, addresses or tax numbers, and no personal paths (write `/home/<user>/…`). Never attach a whole log, a prefix or files from it. Developers who already have a fix are welcome to open a pull request directly; see [`AGENTS.md`](../AGENTS.md).
