# Modifications to ONLYOFFICE Docs v10.0.0

All paths are relative to the installed server folder.

## 2026-11-28: PixFlow Docs name, logo and About panel (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `web-apps/apps/common/main/resources/img/header/header-logo_s.svg` | Replaced: the PixFlow Docs logo, light text. |
| `web-apps/apps/common/main/resources/img/header/dark-logo_s.svg` | Replaced: the PixFlow Docs logo, dark text. |
| `web-apps/apps/common/main/resources/img/header/pixflow-docs-mark.png` | Added: the PixFlow mark for the About panel. |
| `web-apps/apps/common/main/lib/view/About.js` | The About panel shows PixFlow Docs, says it is a modified version of ONLYOFFICE Docs by Ascensio System SIA, gives the modification date and the trademark notice, and links to the license and to this source. Version shown as `10.0.0.169-pf1`. |
| `web-apps/apps/common/main/lib/view/Header.js` | The header logo opens this repository instead of www.onlyoffice.com (since 2026-12-11 it opens nothing, see below). |
| `web-apps/apps/documenteditor/main/app/controller/Main.js` | The window title and licence messages say "PixFlow Docs" instead of "ONLYOFFICE". |
| `web-apps/apps/documenteditor/main/index.html` | Page title "PixFlow Docs". |

No change to the editing engine (`sdkjs`), the server (`server`) or the converter (`core`).

## 2026-12-01: medical English spelling dictionary (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `dictionaries/en_US/en_US.dic` | Replaced: the upstream en_US word list plus about 88,700 medical and radiology words (hunspell-en-med-glut, GNU GPL v3, and the PixFlow radiology list). Built by `tools/build-dictionaries.py`; see `README_pixflow_medical.txt` beside it. `en_US.aff` is unchanged. |
| `dictionaries/en_US/README_pixflow_medical.txt` | Added: what the word list contains, its sources and licenses. |
| `dictionaries/en_US/LICENSE-en_med_glut-GPL-3.0.txt` | Added: the GNU GPL v3 text that comes with hunspell-en-med-glut. |

`tools/apply-overlay.ps1` now also sets a new cache tag (`bin/documentserver-flush-cache.bat`), so browsers fetch the changed files again.

Measured with `tools/test-dictionaries.py`: of 432 radiology report terms, the upstream list accepts 143 and this one accepts all 432. Of 20 common misspellings of radiology words, the upstream list flags 4 with the right suggestion and this one flags 20.

## 2026-12-01: Arabic medical words (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `dictionaries/ar/ar.dic` | Replaced: the upstream Ayaspell list, unchanged and in its order, plus 20 radiology words it lacks (transliterated terms such as سونار، ماموجرام، دوبلر، إيكو، أنجيو، and medical words such as ارتشاح، وذمة، حويضة، ليمفاوي، عقيدات). Each word has the flag alias of an upstream word of the same kind, so the prefixes and suffixes work. Built by `tools/build-dictionaries.py`. `ar.aff` is unchanged. |
| `dictionaries/ar/README_pixflow_medical.txt` | Added: what the word list contains, its sources and licenses. |

Measured with `tools/test-dictionaries.py`: of 149 Arabic radiology report terms, the upstream list accepts 129 and this one accepts all 149.

## 2026-12-01: the centre's own words (AlfaTrade for General Supplies)

`tools/add-centre-words.ps1` adds the words in `<server>\dictionaries\pixflow-centre-words.txt` to the two dictionaries (Arabic letters to `ar`, others to `en_US`), rebuilding them from this overlay so a removed word goes away; `tools/apply-overlay.ps1` runs it after every update so the words survive. No upstream file changes beyond the dictionaries above.

## 2026-12-01: PixFlow Medical plugin and the name PixFlow Docs Medical (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `sdkjs-plugins/{E00A6BFC-A18F-45A5-96D1-335BFB2FE0AC}/` | Added: the PixFlow Medical plugin (ready report phrases written at the cursor; the preferred medical wording replaced in the document when the doctor asks). Uses only the plugin API (`PasteText`, `SearchAndReplace`). |
| `web-apps/apps/common/main/lib/view/About.js` | The About panel says PixFlow Docs Medical, version `10.0.0.169-pf2`, with a line on the medical edition. All notices kept. |
| `web-apps/apps/documenteditor/main/app/controller/Main.js` | The window title and licence messages say "PixFlow Docs Medical". |
| `web-apps/apps/documenteditor/main/index.html` | Page title "PixFlow Docs Medical". |

`tools/apply-overlay.ps1` moves the upstream plugins (and the plugin manager) to `sdkjs-plugins-off` (moved, not deleted), so PixFlow Medical is the only plugin.

## 2026-12-07: larger PixFlow mark (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `web-apps/apps/common/main/resources/img/header/header-logo_s.svg` | The PixFlow mark fills the full 20 px height of the header logo box (was 16 px); the SVG is 86 x 20, the size of that box in `app.css`. The header shows the PixFlow mark and the name "PixFlow Docs", light text. |
| `web-apps/apps/common/main/resources/img/header/dark-logo_s.svg` | The same, dark text. |
| `web-apps/apps/common/main/lib/view/About.js` | The PixFlow mark in the About panel is 96 px wide (was 64 px). Version `10.0.0.169-pf3`. The notices (original developer, modified version and date, trademark, license link, source link) are unchanged. |

Note on the 2026-11-28 entry: it names version `10.0.0.169-pf1`; the 2026-12-01 entry changed it to `-pf2`, and this entry to `-pf3`.

Known and left as upstream: the window titles of the spreadsheet, presentation, PDF and Visio editors still say "ONLYOFFICE" (PixFlow uses only the document editor), and the Help, Feedback and Support links and the licence-error "Buy now" / "Contact sales" buttons still open onlyoffice.com addresses.

## 2026-12-07: the JWT secret protected (AlfaTrade for General Supplies)

No upstream file changes. `tools/configure-pixflow.ps1` now, from an administrator PowerShell, gives `<server>\config` (which holds the JWT secret in `local.json`) full control for Administrators and SYSTEM only, read only for the account the Ds* services run as and for the PixFlow programs that read the secret (the `PixFlowPacsApi`, `PixFlowRisApi` and `PixFlowRisWeb` services when installed, others with `-SecretReaders`), and removes the inherited rules (on a data drive: Authenticated Users Modify, Users Read). The editor does not write into `config\` (its runtime settings go to `C:\ProgramData\ONLYOFFICE\Data\runtime.json`). The script also writes `local.json`, `ds.conf` and `http-common.conf` only when their content changes.

## 2026-12-07: standalone PixFlow Docs setup (AlfaTrade for General Supplies)

No upstream file changes. Added `installer/PixFlow-Docs.iss` and `installer/build-installer.ps1` (an Inno Setup setup, "PixFlow Docs Medical <version>", that carries the official ONLYOFFICE Docs setup and installs the editor with the overlay and settings), and `tools/install-pixflow-docs.ps1` / `tools/uninstall-pixflow-docs.ps1`, which it runs. An editor already installed is reused, not installed again. `tools/configure-pixflow.ps1` has a new `-HideUpstreamEntry` switch: used by that setup for an editor it installed, it hides the upstream Apps-and-features entry (`SystemComponent = 1`) instead of renaming it.

## 2026-12-07: laboratory and pathology content, Arabic paragraph direction, version pf4 (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `dictionaries/en_US/en_US.dic` | Also holds the PixFlow laboratory and pathology list (`dictionaries/pixflow-lab-en.txt`, 92 entries): British spellings and plurals (haematocrit, leucocytes, haemolysis, thalassaemia), tests and abbreviations (HbA1c, eGFR, procalcitonin, hs-CRP, FT4, CA-125), organisms and resistance (Clostridioides, ESBL, carbapenemase), immunohistochemistry and staging codes (Ki-67, HER2, CK7, CD34, TTF-1, pT2, pN1), cytology (LSIL, HSIL, ASC-US, NILM). Only words the dictionary did not already accept. |
| `dictionaries/ar/ar.dic` | 27 more words appended (`dictionaries/pixflow-lab-ar.txt`): هيموجلوبين، كرياتينين، بيليروبين، كوليسترول، كالسيوم، بروثرومبين، مستضد، ملليجرام، ديسيلتر، هستوباثولوجي، نسيجي، سرطانة، تنسج، نقائل and others, each with the flag alias of an upstream word of the same kind. |
| `dictionaries/*/README_pixflow_medical.txt` | Name the new lists. |
| `sdkjs-plugins/{E00A6BFC-A18F-45A5-96D1-335BFB2FE0AC}/` | PixFlow Medical 1.1.0: the exam list is grouped (radiology, laboratory, pathology); new ready phrases for CBC, chemistry, coagulation, urinalysis, culture, histopathology and cytology, in English and Arabic; Arabic paragraph direction (below). |
| `web-apps/apps/common/main/lib/view/About.js` | Version `10.0.0.169-pf4`; the medical edition line names the laboratory and pathology content and the paragraph direction. The notices are unchanged. |

Arabic paragraph direction uses the plugin API only (`ApiParagraph.SetReadingOrder("rtl")` through `callCommand`): an Arabic phrase written into a paragraph with no English letters makes that paragraph right-to-left; one button does it for the paragraph at the cursor, another for every Arabic-only paragraph of the document. Text, formatting and alignment are not touched. Typing alone does not change the direction (that would need a change in `sdkjs`).

Measured with `tools/test-dictionaries.py`, which now has laboratory and pathology sets:

| Set | Upstream | pf3 | pf4 |
|---|---|---|---|
| English laboratory and pathology terms (492) | 161 | 433 | 492 |
| English laboratory and pathology misspellings flagged with the right suggestion (33) | 9 | 32 | 33 |
| Arabic laboratory and pathology terms (205) | 168 | 172 | 205 |
| Arabic laboratory and pathology misspellings flagged with the right suggestion (9) | 7 | 7 | 9 |

The radiology sets are unchanged: English 432 of 432 and 20 of 20, Arabic 149 of 149 and 5 of 5.

## 2026-12-11: the header logo is a plain image, version pf5 (AlfaTrade for General Supplies)

| File | Change |
|---|---|
| `web-apps/apps/common/main/lib/view/Header.js` | The header logo opens no page: its click handler is removed (it opened this repository since 2026-11-28), it never gets the `link` class, and it shows the normal cursor. A host's `customization.logo.url` has no effect any more; `customization.logo.image` and `visible` still work. |
| `web-apps/apps/common/main/lib/view/About.js` | Version `10.0.0.169-pf5`. The notices and the links to the source and the licence in File > About are unchanged. |
