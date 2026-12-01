# PixFlow Docs: builds the medical English spelling dictionary into the overlay.
#
#   python tools/build-dictionaries.py          writes overlay/dictionaries/en_US/
#   python tools/build-dictionaries.py --check  fails if the overlay is not what the sources give
#
# overlay/dictionaries/en_US/en_US.dic = the upstream en_US word list (SCOWL)
#                                      + the English medical word list hunspell-en-med-glut (GNU GPL v3)
#                                      + dictionaries/pixflow-radiology-en.txt
# Each entry is kept once, in that order. The .aff file is the upstream one, unchanged: every flag the two
# added lists use exists in it (this script checks that).
# Written by AlfaTrade for General Supplies, 2026-12-01.
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'dictionaries')
OUT = os.path.join(ROOT, 'overlay', 'dictionaries', 'en_US')

UPSTREAM_DIC = os.path.join(SRC, 'sources', 'en_US', 'en_US.dic')
MEDICAL_DIC = os.path.join(SRC, 'sources', 'en_med_glut', 'en_med_glut.dic')
RADIOLOGY = os.path.join(SRC, 'pixflow-radiology-en.txt')
AFF_FLAGS = set('ABCDEFGHIJKLMNPRSTUVXYZcmnpt')

README = """PixFlow Docs medical English spelling dictionary
=================================================

This en_US.dic replaces the en_US word list of ONLYOFFICE Docs v10.0.0 in PixFlow Docs.
It is built by tools/build-dictionaries.py from three lists, each word kept once:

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


def entries(path, header_count):
    with open(path, encoding='utf-8') as f:
        lines = f.read().splitlines()
    if header_count:
        lines = lines[1:]
    out = []
    for line in lines:
        if not line.strip() or line[0].isspace() or line.startswith('#'):
            continue
        out.append(line.strip())
    return out


def build():
    upstream = entries(UPSTREAM_DIC, True)
    added = entries(MEDICAL_DIC, True) + entries(RADIOLOGY, False)
    bad = sorted({e for e in added if '/' in e and set(e.split('/', 1)[1]) - AFF_FLAGS})
    if bad:
        raise SystemExit('flags missing from en_US.aff: ' + ', '.join(bad[:10]))
    seen = set(upstream)
    words = list(upstream)
    for e in added:
        if e not in seen:
            seen.add(e)
            words.append(e)
    dic = '%d\n%s\n' % (len(words), '\n'.join(words))
    return dic, len(upstream), len(words)


def main():
    dic, upstream, total = build()
    files = {
        'en_US.dic': dic.encode('utf-8'),
        'README_pixflow_medical.txt': README.replace('\n', '\r\n').encode('utf-8'),
        'LICENSE-en_med_glut-GPL-3.0.txt': open(os.path.join(SRC, 'sources', 'en_med_glut', 'LICENSE-GPL-3.0.txt'), 'rb').read(),
    }
    if '--check' in sys.argv:
        stale = [n for n, data in files.items()
                 if not os.path.isfile(os.path.join(OUT, n)) or open(os.path.join(OUT, n), 'rb').read() != data]
        if stale:
            raise SystemExit('overlay/dictionaries/en_US is out of date (' + ', '.join(stale) + '): run tools/build-dictionaries.py')
        print('OK - overlay/dictionaries/en_US matches its sources (%d words, %d added to en_US)' % (total, total - upstream))
        return
    os.makedirs(OUT, exist_ok=True)
    for name, data in files.items():
        with open(os.path.join(OUT, name), 'wb') as f:
            f.write(data)
    print('wrote overlay/dictionaries/en_US: %d words (%d upstream + %d medical and radiology)' % (total, upstream, total - upstream))


if __name__ == '__main__':
    main()
