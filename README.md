# SSE-CustomWine

**Deutsch** · [English below](#english)

Ein Helfer, um die SteuerSparErklärung (SSE) ohne Probleme unter Linux zu installieren: reproduzierbar, mit Wine (oder wine-staging) und einem eigenen Wine-Prefix für jedes Steuerjahr.

> **Stand: Alpha.** Das Skript `sse-install.sh` installiert SSE und startet es bis zur Eingabe des Freischaltcodes; getestet nur auf der Test-VM (Kubuntu, Wine 11.0 von WineHQ; Wine 10.0 ging auch). Den Fortschritt zeigt [`docs/ROADMAP.md`](docs/ROADMAP.md).

### Installieren (Alpha)

```bash
sudo apt install 7zip
# Wine 11: das Paket winehq-stable von WineHQ (Anleitung: https://gitlab.winehq.org/wine/wine/-/wikis/Download)
# oder Wine 11 deiner Distribution
./sse-install.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
```

**Wine-Version:** Getestet wird mit Wine 11 (D-013). Läuft SSE bei dir mit Wine 11 nicht, probier Wine 10 (bei Kubuntu/Ubuntu 26.04+: `sudo apt install wine wine64`); damit lief SSE in unseren Tests ebenfalls. Lege dafür einen neuen Prefix an (`--prefix`), damit der bisherige unverändert bleibt.

Das Skript legt einen Wine-Ordner unter `~/.local/share/sse-customwine/SteuerSparErklaerung-2026` an (das Jahr aus `--year`), entpackt den Installer, installiert SSE und startet es. Den Freischaltcode tippst du selbst im Fenster „Programm freischalten“ ein. Warum jeder Schritt nötig ist, steht in [`docs/OBSERVATIONS.md`](docs/OBSERVATIONS.md). Du kannst auch deinem KI-Assistenten den Link zu diesem Repository geben; die Anleitung für ihn steht in [`docs/INSTALL_FOR_AGENTS.md`](docs/INSTALL_FOR_AGENTS.md). Mit Lutris: siehe [`docs/LUTRIS.md`](docs/LUTRIS.md).

**Nächstes Steuerjahr:** Starte das Skript noch einmal mit dem neuen Installer und dem neuen `--year`. Es legt einen neuen Wine-Ordner für dieses Jahr an, mit den für dieses Jahr getesteten Einstellungen aus [`years/`](years/); der alte bleibt unverändert und nutzbar. Die Steuerjahre teilen sich keine Dateien, und den Fall vom Vorjahr übernimmst du in SSE aus deinem Ordner „Dokumente“. Ein altes Jahr entfernst du, indem du seinen Wine-Ordner löschst; die Deinstallation von SSE allein lässt einen großen Teil der Dateien liegen (D-017, O-014).

- Dieses Projekt enthält **keine** Teile der SteuerSparErklärung und keine Microsoft-Dateien. Du brauchst deine eigene, rechtmäßig erworbene SSE und deinen eigenen Aktivierungscode, den du selbst eintippst.
- Die ELSTER-Übermittlung läuft über die Windows-App unter Wine, so wie unter Windows.
- Unabhängiges Community-Projekt, nicht vom Hersteller der SteuerSparErklärung. Keine Steuerberatung.

<a id="english"></a>

## English

A helper to install the German tax program SteuerSparErklärung (SSE) on Linux: reproducible, with plain Wine (or wine-staging) and one dedicated Wine prefix per tax year.

> **Status: Alpha.** `sse-install.sh` installs SSE and starts it up to the activation code; tested only on the test VM (Kubuntu, WineHQ Wine 11.0; Wine 10.0 worked too). See [`docs/ROADMAP.md`](docs/ROADMAP.md).

### Install (Alpha)

```bash
sudo apt install 7zip
# Wine 11: WineHQ's package winehq-stable (how: https://gitlab.winehq.org/wine/wine/-/wikis/Download)
# or your distribution's Wine 11
./sse-install.sh --year 2026 --installer ~/Downloads/Win-SteuerSparErklaerung_32.22.17.exe
```

**Wine version:** the tested baseline is Wine 11 (D-013). If SSE does not work for you with Wine 11, try Wine 10 (Kubuntu/Ubuntu 26.04+: `sudo apt install wine wine64`); SSE also ran with it in our tests. Use a new prefix for that (`--prefix`), so the old one stays as it is.

The script creates a Wine prefix in `~/.local/share/sse-customwine/SteuerSparErklaerung-2026` (the year from `--year`), unpacks the installer, installs SSE and starts it. You type the activation code yourself in the "Programm freischalten" window. Why each step is needed is in [`docs/OBSERVATIONS.md`](docs/OBSERVATIONS.md). The script downloads nothing. You can also give your AI assistant the link to this repository; its guide is [`docs/INSTALL_FOR_AGENTS.md`](docs/INSTALL_FOR_AGENTS.md). With Lutris: see [`docs/LUTRIS.md`](docs/LUTRIS.md).

**Next tax year:** run the script again with the new installer and the new `--year`. It creates a new Wine prefix for that year, with the settings tested for that year from [`years/`](years/); the old one stays as it is and keeps working. The tax years share no files, and SSE imports last year's case from your Documents folder. To remove an old year, delete its prefix folder; SSE's own uninstall leaves most of its files behind (D-017, O-014).

- This project contains **no** part of SSE and no Microsoft files. You need your own legally obtained copy of SSE and your own activation code, which you type yourself.
- ELSTER submission runs through the Windows app under Wine, as on Windows.
- An independent community project, not made or endorsed by the vendor of SteuerSparErklärung. Not tax advice.

## Contributing

People and AI agents: read [`AGENTS.md`](AGENTS.md) and [`CONTRIBUTING.md`](CONTRIBUTING.md) first. Never attach tax data, certificates, activation codes or uncleaned Wine logs to an issue. Security problems: [`SECURITY.md`](SECURITY.md).

## Licence

GPL-3.0-or-later. Documentation CC-BY-SA-4.0, small configuration files CC0-1.0; see `REUSE.toml` and `LICENSES/`.
