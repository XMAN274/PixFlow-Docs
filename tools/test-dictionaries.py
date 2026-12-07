# PixFlow Docs: tests the medical spelling dictionaries with a real Hunspell engine (spylls, pure Python).
#
#   pip install spylls
#   python tools/test-dictionaries.py [--baseline] [en_US|ar]
#
# For English (en_US) and Arabic (ar), and for each test set (radiology; laboratory and pathology):
# 1. Every word in the set's term list (tests/dictionaries/<set>-terms[-ar].txt) must be accepted.
# 2. Every misspelling in its typo list ("wrong right" per line) must be flagged, and the right word must be among the
#    first five suggestions. One miss is allowed per set.
# --baseline runs the same checks on the upstream word lists alone, to show what the medical lists add.
# Written by AlfaTrade for General Supplies, 2026-12-01 (English), extended 2026-12-01 (Arabic) and 2026-12-07
# (laboratory and pathology sets).
import os
import shutil
import sys
import tempfile

from spylls.hunspell import Dictionary

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(ROOT, 'tests', 'dictionaries')
SETS = [
    ('en_US', 'radiology', 'radiology-terms.txt', 'typos.txt'),
    ('en_US', 'laboratory and pathology', 'lab-terms.txt', 'lab-typos.txt'),
    ('ar', 'radiology', 'radiology-terms-ar.txt', 'typos-ar.txt'),
    ('ar', 'laboratory and pathology', 'lab-terms-ar.txt', 'lab-typos-ar.txt'),
]
_loaded = {}


def load(lang, baseline):
    key = (lang, baseline)
    if key not in _loaded:
        dic = os.path.join(ROOT, 'dictionaries', 'sources', lang, lang + '.dic') if baseline \
            else os.path.join(ROOT, 'overlay', 'dictionaries', lang, lang + '.dic')
        tmp = tempfile.mkdtemp()
        shutil.copy(os.path.join(ROOT, 'dictionaries', 'sources', lang, lang + '.aff'), os.path.join(tmp, lang + '.aff'))
        shutil.copy(dic, os.path.join(tmp, lang + '.dic'))
        _loaded[key] = Dictionary.from_files(os.path.join(tmp, lang))
    return _loaded[key]


def check(lang, name, terms_file, typos_file, baseline):
    d = load(lang, baseline)

    terms = [w.strip() for w in open(os.path.join(TESTS, terms_file), encoding='utf-8') if w.strip()]
    rejected = [w for w in terms if not all(d.lookup(part) for part in w.split())]

    typos = [line.split() for line in open(os.path.join(TESTS, typos_file), encoding='utf-8') if line.strip()]
    misses = []
    for wrong, right in typos:
        if d.lookup(wrong):
            misses.append('%s is accepted' % wrong)
        elif right not in list(d.suggest(wrong))[:5]:
            misses.append('%s does not suggest %s' % (wrong, right))

    print('%s %s: %d of %d %s terms accepted; %d of %d misspellings flagged with the right suggestion'
          % ('upstream' if baseline else 'PixFlow Docs', lang, len(terms) - len(rejected), len(terms), name,
             len(typos) - len(misses), len(typos)))
    for w in rejected[:200]:
        print('  rejected: ' + w)
    for m in misses:
        print('  ' + m)
    return not baseline and (rejected or len(misses) > 1)


def main():
    baseline = '--baseline' in sys.argv
    only = [a for a in sys.argv[1:] if not a.startswith('--')]
    failed = [(lang, name) for lang, name, terms, typos in SETS
              if (not only or lang in only) and check(lang, name, terms, typos, baseline)]
    if failed:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
