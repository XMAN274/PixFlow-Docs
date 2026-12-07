# PixFlow Docs: builds the medical spelling dictionaries into the overlay.
#
#   python tools/build-dictionaries.py          writes overlay/dictionaries/en_US/ and overlay/dictionaries/ar/
#   python tools/build-dictionaries.py --check  fails if the overlay is not what the sources give
#
# overlay/dictionaries/en_US/en_US.dic = the upstream en_US word list (SCOWL)
#                                      + the English medical word list hunspell-en-med-glut (GNU GPL v3)
#                                      + dictionaries/pixflow-radiology-en.txt
# overlay/dictionaries/ar/ar.dic       = the upstream Arabic word list (Ayaspell, GPL 2+ / LGPL 2.1+ / MPL 1.1)
#                                      + dictionaries/pixflow-radiology-ar.txt
# Each entry is kept once, upstream entries first and unchanged. The .aff files are the upstream ones, unchanged:
# this script checks that every flag the added lists use exists in them.
# Written by AlfaTrade for General Supplies, 2026-12-01 (English), extended 2026-12-01 (Arabic) and 2026-12-07\
# (laboratory and pathology lists).
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'dictionaries')
OVERLAY = os.path.join(ROOT, 'overlay', 'dictionaries')

README_EN = """PixFlow Docs medical English spelling dictionary
=================================================

This en_US.dic replaces the en_US word list of ONLYOFFICE Docs v10.0.0 in PixFlow Docs.
It is built by tools/build-dictionaries.py from four lists, each word kept once:

1. The upstream en_US Hunspell word list (SCOWL, http://wordlist.sourceforge.net).
   License: see license.txt and README_en_US.txt in this folder (unchanged upstream files).
2. hunspell-en-med-glut, version 20140410, English medical terms
   (https://github.com/Glutanimate/hunspell-en-med-glut, commit ad719a9).
   Compiled from OpenMedSpel by R. Robinson of e-MedTools and MTH-Med-Spel-Chek by Rajasekharan N. of MT-Herald.
   Copyright (C) 2007-2014 R. Robinson, (C) 2009-2014 Rajasekharan N., (C) 2014-2017 Aristotelis P.
   License: GNU General Public License v3, see LICENSE-en_med_glut-GPL-3.0.txt.
3. The PixFlow radiology word list (dictionaries/pixflow-radiology-en.txt in the PixFlow Docs source),
   by AlfaTrade for General Supplies, 2026-12-01.

Because it contains the GPL v3 list, this combined word list is distributed under the GNU GPL v3.
en_US.aff is the unchanged upstream file. The complete source is at https://github.com/XMAN274/PixFlow-Docs.
"""

README_AR = """PixFlow Docs Arabic medical spelling dictionary
================================================

This ar.dic replaces the Arabic word list of ONLYOFFICE Docs v10.0.0 in PixFlow Docs.
It is built by tools/build-dictionaries.py from three lists:

1. The upstream Arabic Hunspell word list (Ayaspell, Mohamed Kebdani and Taha Zerrouki; packaged by Ahmad Farghal),
   unchanged and in its original order. License: GPL 2.0 or later / LGPL 2.1 or later / MPL 1.1 (see COPYING.txt,
   AUTHORS.txt and README_ar.txt in this folder).
2. The PixFlow Arabic radiology word list (dictionaries/pixflow-radiology-ar.txt in the PixFlow Docs source):
   transliterated terms (سونار، ماموجرام، دوبلر، إيكو ...) and medical words the upstream list lacks (ارتشاح، وذمة،
   حويضة، ليمفاوي ...), each with the flag alias of an upstream word of the same kind, by AlfaTrade for General
   Supplies, 2026-12-01.

The combined word list is distributed under the same three licenses as Ayaspell. ar.aff is the unchanged upstream file.
The complete source is at https://github.com/XMAN274/PixFlow-Docs.
"""


def lines_of(path):
    with open(path, encoding='utf-8') as f:
        return f.read().splitlines()


def added_entries(path):
    return [line.strip() for line in lines_of(path)
            if line.strip() and not line[0].isspace() and not line.startswith('#')]


def build_english():
    upstream = [line.strip() for line in lines_of(os.path.join(SRC, 'sources', 'en_US', 'en_US.dic'))[1:]
                if line.strip() and not line[0].isspace() and not line.startswith('#')]
    medical = [line.strip() for line in lines_of(os.path.join(SRC, 'sources', 'en_med_glut', 'en_med_glut.dic'))[1:]
               if line.strip() and not line[0].isspace() and not line.startswith('#')]
    added = medical + added_entries(os.path.join(SRC, 'pixflow-radiology-en.txt')) \
        + added_entries(os.path.join(SRC, 'pixflow-lab-en.txt'))
    aff = open(os.path.join(SRC, 'sources', 'en_US', 'en_US.aff'), encoding='utf-8').read()
    flags = set(re.findall(r'^(?:PFX|SFX)\s+(\S)\s+[YN]\s+\d+', aff, re.M)) | {'c', 'n', 'm', 'p', 't'}
    bad = sorted({e for e in added if '/' in e and set(e.split('/', 1)[1]) - flags})
    if bad:
        raise SystemExit('en_US: flags missing from en_US.aff: ' + ', '.join(bad[:10]))
    seen = set(upstream)
    words = list(upstream)
    for e in added:
        if e not in seen:
            seen.add(e)
            words.append(e)
    files = {
        'en_US.dic': ('%d\n%s\n' % (len(words), '\n'.join(words))).encode('utf-8'),
        'README_pixflow_medical.txt': README_EN.replace('\n', '\r\n').encode('utf-8'),
        'LICENSE-en_med_glut-GPL-3.0.txt': open(os.path.join(SRC, 'sources', 'en_med_glut', 'LICENSE-GPL-3.0.txt'), 'rb').read(),
    }
    return 'en_US', files, len(upstream), len(words)


def build_arabic():
    # The upstream file is kept byte for byte (its header and comment lines included); the new entries are appended
    # and the count on the first line is raised by their number.
    raw = lines_of(os.path.join(SRC, 'sources', 'ar', 'ar.dic'))
    header = raw[0].split('\t', 1)
    count = int(header[0])
    body = raw[1:]
    while body and not body[-1].strip():
        body.pop()
    existing = set(line.strip() for line in body)
    aff = open(os.path.join(SRC, 'sources', 'ar', 'ar.aff'), encoding='utf-8').read()
    aliases = int(re.search(r'^AF\s+(\d+)', aff, re.M).group(1))
    added = []
    for entry in added_entries(os.path.join(SRC, 'pixflow-radiology-ar.txt')) \
            + added_entries(os.path.join(SRC, 'pixflow-lab-ar.txt')):
        if '/' not in entry or not entry.split('/', 1)[1].isdigit() or not 1 <= int(entry.split('/', 1)[1]) <= aliases:
            raise SystemExit('ar: "%s" needs a flag alias between 1 and %d (FLAG long with AF aliases)' % (entry, aliases))
        if entry not in existing:
            existing.add(entry)
            added.append(entry)
    first = str(count + len(added)) + ('\t' + header[1] if len(header) > 1 else '')
    dic = first + '\n' + '\n'.join(body + added) + '\n'
    files = {
        'ar.dic': dic.encode('utf-8'),
        'README_pixflow_medical.txt': README_AR.replace('\n', '\r\n').encode('utf-8'),
    }
    return 'ar', files, count, count + len(added)


def main():
    built = [build_english(), build_arabic()]
    if '--check' in sys.argv:
        stale = []
        for lang, files, _, _ in built:
            for name, data in files.items():
                path = os.path.join(OVERLAY, lang, name)
                if not os.path.isfile(path) or open(path, 'rb').read() != data:
                    stale.append(lang + '/' + name)
        if stale:
            raise SystemExit('overlay/dictionaries is out of date (' + ', '.join(stale) + '): run tools/build-dictionaries.py')
        for lang, _, upstream, total in built:
            print('OK - overlay/dictionaries/%s matches its sources (%d entries, %d added)' % (lang, total, total - upstream))
        return
    for lang, files, upstream, total in built:
        os.makedirs(os.path.join(OVERLAY, lang), exist_ok=True)
        for name, data in files.items():
            with open(os.path.join(OVERLAY, lang, name), 'wb') as f:
                f.write(data)
        print('wrote overlay/dictionaries/%s: %d entries (%d upstream + %d added)' % (lang, total, upstream, total - upstream))


if __name__ == '__main__':
    main()
