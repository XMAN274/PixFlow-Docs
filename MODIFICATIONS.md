# Modifications to ONLYOFFICE Docs v10.0.0

All paths are relative to the installed server folder.

## 2026-11-28: PixFlow Docs name, logo and About panel (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `web-apps/apps/common/main/resources/img/header/header-logo_s.svg` | Replaced: the PixFlow Docs logo, light text. |
| `web-apps/apps/common/main/resources/img/header/dark-logo_s.svg` | Replaced: the PixFlow Docs logo, dark text. |
| `web-apps/apps/common/main/resources/img/header/pixflow-docs-mark.png` | Added: the PixFlow mark for the About panel. |
| `web-apps/apps/common/main/lib/view/About.js` | The About panel shows PixFlow Docs, says it is a modified version of ONLYOFFICE Docs by Ascensio System SIA, gives the modification date and the trademark notice, and links to the license and to this source. Version shown as `10.0.0.169-pf1`. |
| `web-apps/apps/common/main/lib/view/Header.js` | The header logo opens this repository instead of www.onlyoffice.com. |
| `web-apps/apps/documenteditor/main/app/controller/Main.js` | The window title and licence messages say "PixFlow Docs" instead of "ONLYOFFICE". |
| `web-apps/apps/documenteditor/main/index.html` | Page title "PixFlow Docs". |

No change to the editing engine (`sdkjs`), the server (`server`) or the converter (`core`).
