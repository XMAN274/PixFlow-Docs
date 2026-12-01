# PixFlow Docs: medical language plan (M1–M5)

Mohamed's request (2026-11-30): make PixFlow Docs know medical language, so spelling correction understands radiology reports, and make it part of our own medical product line.

| Phase | What | State |
|---|---|---|
| M1 | Medical English spelling dictionary | delivered 2026-12-01 |
| M2 | Arabic medical and radiology words | next |
| M3 | The centre's and the doctor's own words, added from the RIS / PACS | planned |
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

## M2: Arabic medical words

The Arabic dictionary (Ayaspell, `dictionaries/ar`) uses long flags and a large affix file. Plan: a list of Arabic radiology terms and transliterations (الأشعة المقطعية, الرنين المغناطيسي, الموجات فوق الصوتية, تكلس, ارتشاح ...) added with the right Ayaspell flags, tested the same way as M1.

## M3: words of the centre and of each doctor

The editor's own "add to dictionary" keeps words in one browser only. Plan: a screen in the RIS and the PACS for the centre's word list. The server writes it into the dictionary and sets a new cache tag. Words a doctor adds are suggested to the administrator for the centre list.

## M4: autocorrect and quick phrases

Autocorrect of common report typos and preferred wording (heterogenous → heterogeneous). Quick phrases (normal findings by examination) from the report templates. Dictation inside the editor.

## M5: PixFlow Docs Medical

The product name and About panel say "PixFlow Docs Medical". Registering it as a trademark is legal work for a lawyer, not for this repository.
