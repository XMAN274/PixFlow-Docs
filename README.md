# PixFlow Docs

PixFlow Docs is the document editor used by PixFlow PACS and PixFlow RIS to write radiology reports in Word format (.docx), beside the images.

**PixFlow Docs (product name: PixFlow Docs Medical) is a modified version of [ONLYOFFICE Docs](https://github.com/ONLYOFFICE/DocumentServer) Community Edition, originally developed by Ascensio System SIA.** It is not affiliated with or endorsed by Ascensio System SIA. ONLYOFFICE is a trademark of Ascensio System SIA.

- Upstream base: ONLYOFFICE Docs **v10.0.0** (build 10.0.0.169, released 2026-10-12)
- Modified by: AlfaTrade for General Supplies
- First modified: 2026-11-28
- License: GNU AGPL v3 with the upstream additional terms, see [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md)

## What this repository holds

| Path | What it is |
|---|---|
| `overlay/` | Every upstream file we changed or added, at its path inside the installed server. Each changed file says so in its header, with the date. |
| `MODIFICATIONS.md` | The list of changes, with dates. |
| `tools/apply-overlay.ps1` | Applies the overlay to an installed ONLYOFFICE Docs v10.0.0 (Windows), keeping a backup of every replaced file. |
| `tools/configure-pixflow.ps1` | The deployment settings PixFlow needs: documents fetched from the centre's own network, the editor bound to this machine only (docservice on 127.0.0.1:8000, the proxy on 127.0.0.1 and [::1]), and the PixFlow Docs name and icon in the Start Menu and Apps and features. |
| `tools/pixflow-docs.ico` | The PixFlow Docs icon (16, 32, 48 and 256 px), made from the PixFlow mark in `assets/`. |
| `dictionaries/` | The sources of the medical spelling dictionaries: the upstream en_US and Arabic lists, hunspell-en-med-glut (GNU GPL v3), and the PixFlow radiology lists in English and Arabic. |
| `tools/build-dictionaries.py` | Builds `overlay/dictionaries/en_US/` and `overlay/dictionaries/ar/` from `dictionaries/`. `--check` fails when the overlay is out of date. |
| `tools/add-centre-words.ps1` | Adds the centre's own words (names, places, local terms) from `<server>\dictionaries\pixflow-centre-words.txt` to the dictionaries; run as administrator with `-RestartServices`. |
| `tools/test-dictionaries.py` | Checks the dictionary with a Hunspell engine: radiology terms accepted, common misspellings caught with the right suggestion (`pip install spylls`). |

The rest of the program is the unmodified upstream source: <https://github.com/ONLYOFFICE/DocumentServer> (tag `v10.0.0`) and its sub-repositories (`web-apps`, `sdkjs`, `server`, `core`).

## Install

1. Install the official ONLYOFFICE Docs Community v10.0.0 for Windows. For example:

   ```
   onlyoffice-documentserver.exe /DS_PORT=6610 /DIR=C:\PixFlowDocs\server
   ```

2. As administrator, apply the overlay and settings, then restart the services:

   ```
   powershell -ExecutionPolicy Bypass -File tools\apply-overlay.ps1 -ServerDir C:\PixFlowDocs\server
   powershell -ExecutionPolicy Bypass -File tools\configure-pixflow.ps1 -ServerDir C:\PixFlowDocs\server
   ```

   `configure-pixflow.ps1` also removes the upstream "ONLYOFFICE" Start Menu items and shows the editor in Apps and features as "PixFlow Docs Medical &lt;version&gt;" with `tools/pixflow-docs.ico` (publisher: PixFlow, based on ONLYOFFICE Docs by Ascensio System SIA). The uninstaller is unchanged. Without administrator rights this step is skipped with a warning.

## Security notes for an installation

- JWT is on by default, with a random secret in `config\local.json`. The integrating program signs every editor configuration with it and verifies every callback.
- `configure-pixflow.ps1`, run as administrator, lets only Administrators and SYSTEM change `config\` and only the editor's services and the PixFlow programs that need the secret (PACS API, RIS API and Web services, or accounts given with `-SecretReaders`) read it. Run it again after installing the PACS or the RIS as a service, so their account is added.
- After `configure-pixflow.ps1`, neither the internal document service (8000) nor the proxy (6610) listens on the network: both answer on this machine only. Browsers reach the editor through the PACS's or the RIS's own `/pixflow-docs` proxy. If the editor must run on another machine than the product, change the listen addresses deliberately and protect them with the firewall.
