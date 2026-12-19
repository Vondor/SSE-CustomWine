# Glossary

| Users see | Internal term | Meaning |
|---|---|---|
| Steuerjahr / tax year | tax year | SSE ships one separate program per tax year; each gets its own Wine prefix (D-017) and its own tested settings in `years/YEAR.conf` (D-018). |
| Wine-Ordner / Wine folder | prefix (`WINEPREFIX`) | A folder that acts as a small Windows installation for one program. |
| Aktivierungscode / activation code | licence key | The code from the SSE purchase. Only the user types it; never stored here. |
| ELSTER | ERiC | The tax office's online sending. SSE brings its own sending component (ERiC), used as is. |
| winetricks | winetricks verb | A helper that installs a named Windows component into a prefix from its official source. |
