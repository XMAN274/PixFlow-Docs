# PixFlow Docs: medical language plan (M1–M5)

Mohamed's request (2026-11-30): make PixFlow Docs know medical language, so spelling correction understands radiology reports, and make it part of our own medical product line.

| Phase | What | State |
|---|---|---|
| M1 | Medical English spelling dictionary | delivered 2026-12-01 |
| M2 | Arabic medical and radiology words | delivered 2026-12-01 |
| M3 | The centre's own words (names, places, local terms) | delivered 2026-12-01 |
| M4 | Autocorrect of common report typos, preferred wording, quick phrases | planned |
| M5 | "PixFlow Docs Medical" name and look | planned |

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

## M4: autocorrect and quick phrases

Autocorrect of common report typos and preferred wording (heterogenous → heterogeneous). Quick phrases (normal findings by examination) from the report templates. Dictation inside the editor.

## M5: PixFlow Docs Medical

The product name and About panel say "PixFlow Docs Medical". Registering it as a trademark is legal work for a lawyer, not for this repository.
