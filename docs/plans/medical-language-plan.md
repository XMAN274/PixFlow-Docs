# PixFlow Docs: medical language plan (M1–M5)

Mohamed's request (2026-11-30): make PixFlow Docs know medical language, so spelling correction understands radiology reports, and make it part of our own medical product line.

| Phase | What | State |
|---|---|---|
| M1 | Medical English spelling dictionary | delivered 2026-12-01 |
| M2 | Arabic medical and radiology words | delivered 2026-12-01 |
| M3 | The centre's own words (names, places, local terms) | delivered 2026-12-01 |
| M4 | Ready report phrases and preferred medical wording (PixFlow Medical plugin) | delivered 2026-12-01 |
| M5 | The name "PixFlow Docs Medical" | delivered 2026-12-01 |

## M1: medical English spelling dictionary (delivered)

- `overlay/dictionaries/en_US/en_US.dic` = the upstream en_US list + hunspell-en-med-glut (about 90,000 medical terms, GNU GPL v3) + `dictionaries/pixflow-radiology-en.txt` (our radiology list: sequences, scores, abbreviations, British spellings, reporting words). 138,276 entries. The .aff is unchanged.
- Report documents are written as English (United States) by `DocxBuilder`, so this is the dictionary the editor uses for every English report.
- `tools/build-dictionaries.py` builds it; `--check` refuses a stale overlay.
- `tools/test-dictionaries.py` checks it with a Hunspell engine:
  - 432 radiology terms: the upstream list accepts 143, ours accepts 432.
  - 20 common misspellings: the upstream list flags 4 with the right suggestion, ours flags 20.
- `tools/apply-overlay.ps1` now sets a new cache tag, so browsers fetch the new dictionary instead of the one they kept.
- Live check on MIDO (2026-12-01, staff test RIS, study 261128001142): before, "Hypoechoic", "hepatosplenomegaly", "periportal", "lymphadenopathy", "Hypoattenuating" and "SUVmax" were underlined. After, none of them are, the four typos are, and the menu on "atelactasis" offers "atelectasis" first.
- Known: "heterogenous" is a real English word, so it is not flagged. Steering reports to "heterogeneous" belongs to M4.
- RadLex (RSNA) is free for commercial use, but its download needs a free account. Adding its terms is left for later; the medical list already covers the terms tested.

## M2: Arabic medical words (delivered)

- **Measured first.** The upstream Arabic list (Ayaspell, 465,928 entries) already accepts most Arabic report words, and its prefixes and suffixes handle ال، بال، و and the feminine and plural forms. Of 149 report terms it rejected 20.
- **What was missing.**
  - Transliterations: سونار، ماموجرام، ماموجرافي، دوبلر، إيكو، أنجيو، فلوروسكوبي، إكس راي.
  - Anatomy and findings: بروستاتا، أورطي، أبهر، ليمفاوي/لمفاوي، حويضة، وذمة، ارتشاح، عقيدة/عقيدات، أمبولة.
- **How the words were added.** Each new word takes the flag alias of an upstream word of the same kind:
  - /65 for a masculine noun (like انصباب);
  - /72 for a feminine noun (like حصوة);
  - /58 for a relative adjective (like دموي);
  - /61 for a feminine plural (like سيارات).
  - So الماموجرام، بالدوبلر، الليمفاوية and العقيدات all work.
- **The upstream file stays byte for byte.** The words are appended to it and the count on its first line is raised.
- **The test** now covers Arabic too: 149 of 149 terms accepted, and 5 of 5 typos flagged with the right word first.
- **Live check on MIDO** (2026-12-01, staff test RIS, study 261128001143): ارتشاح، الحويضة، وذمة، عقيدات ليمفاوية، بالسونار، والدوبلر and والماموجرام are no longer underlined, while الرئه، المراره، الطحاال and التهااب are. The test text was then removed through the fields mode.

## M3: the centre's own words (delivered)

- **The word list.** `<server>\dictionaries\pixflow-centre-words.txt` (UTF-8, one word per line, `#` for notes).
  - A word in Arabic letters goes to the Arabic dictionary; any other word goes to the English one.
  - A line with a space, a `/` or punctuation is not one word. It is left out and listed.
- **The tool.** `tools\add-centre-words.ps1 -ServerDir <server> -RestartServices`, run as administrator.
  - It rebuilds both dictionaries from the PixFlow medical dictionaries plus the words, so removing a word and running again removes it.
  - It sets a new cache tag and restarts the services.
- **Updates keep the words.** `apply-overlay.ps1` runs it again after every update.
- **Checked on MIDO** (2026-12-01, on a copy of the server folder):
  - Elbaz, Kasr-Alainy, الصاوي and قصرالعيني were added.
  - "two words", "bad/65" and "د.الصاوي" were refused.
  - A second run gives the same files.
  - spylls accepts the new words, and still flags pnuemothorax and الرئه.
- **Not done: a screen in the RIS / PACS.** Writing into the editor's folder and restarting its services needs administrator rights, which the RIS and PACS services must not have. The editor's own "Add to dictionary" still works for one doctor in one browser.

## M4: the PixFlow Medical plugin (delivered)

- `overlay/sdkjs-plugins/{E00A6BFC-A18F-45A5-96D1-335BFB2FE0AC}`: a panel in the editor's Plugins tab («الإضافات» ← «PixFlow الطبي»).
- **Ready phrases.** Pick the examination (CT brain, chest, abdomen; US abdomen; MRI lumbar spine; chest X-ray; Arabic US abdomen), then click a phrase to write it at the cursor. The phrases are starting points for a normal study, and the doctor reviews every one.
- **Preferred medical wording.** One button replaces the known forms in the whole document, and only when pressed:
  - heterogenous → heterogeneous, homogenous → homogeneous, hypoechogenic → hypoechoic, hyperechogenic → hyperechoic;
  - c/w, s/p, b/l, w/o → their full words;
  - المراره، الكليه، الغده، الدرقيه، الرئه، طبيعيه → the forms with ة.
- **Plugins.** The RIS and the PACS now open the editor with plugins on (RIS wave 604). `apply-overlay.ps1` moves the upstream plugins to `sdkjs-plugins-off` (moved, not deleted), so PixFlow Medical is the only one. Several upstream plugins reach the internet (translator, YouTube, OCR, the plugin manager), and report text must not leave the centre's network.
- **Live check on MIDO** (2026-12-01, staff test RIS, rad01, study 261128001142):
  - The plugin opened from the Plugins tab.
  - The first CT brain phrase was written at the cursor.
  - "Liver heterogenous, s/p cholecystectomy." became "Liver heterogeneous, status post cholecystectomy.".
  - The test text was then removed.
- **Not done: dictation inside the editor panel.** It stays on the RIS and PACS report screens, which already write it into the document.

## M5: PixFlow Docs Medical (delivered)

- The window title, the messages and the About panel say "PixFlow Docs Medical", version 10.0.0.169-pf2.
- The About panel has a line on the medical edition (dictionaries and plugin), and keeps every ONLYOFFICE notice.
- Registering "PixFlow Docs Medical" as a trademark is legal work for a lawyer (in Egypt, the Trademarks Office of the Ministry of Supply and Internal Trade). It is not part of this repository.
