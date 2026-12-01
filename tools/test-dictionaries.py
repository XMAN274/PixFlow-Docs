# PixFlow Docs: tests the medical English spelling dictionary with a real Hunspell engine (spylls, pure Python).
#
#   pip install spylls
#   python tools/test-dictionaries.py [--baseline]
#
# For English (en_US) and Arabic (ar):
# 1. Every word in tests/dictionaries/radiology-terms[-ar].txt must be accepted.
# 2. Every misspelling in tests/dictionaries/typos[-ar].txt ("wrong right" per line) must be flagged,
#    and the right word must be among the first five suggestions. One miss is allowed per language.
# --baseline runs the same checks on the upstream word lists alone, to show what the medical lists add.
# Written by AlfaTrade for General Supplies, 2026-12-01 (English), extended 2026-12-01 (Arabic).
import os
import shutil
import sys
import tempfile

from spylls.hunspell import Dictionary

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(ROOT, 'tests', 'dictionaries')
LANGUAGES = [
    ('en_US', 'radiology-terms.txt', 'typos.txt'),
    ('ar', 'radiology-terms-ar.txt', 'typos-ar.txt'),
]


def load(lang, dic_path):
    tmp = tempfile.mkdtemp()
    shutil.copy(os.path.join(ROOT, 'dictionaries', 'sources', lang, lang + '.aff'), os.path.join(tmp, lang + '.aff'))
    shutil.copy(dic_path, os.path.join(tmp, lang + '.dic'))
    return Dictionary.from_files(os.path.join(tmp, lang))


def check(lang, terms_file, typos_file, baseline):
    dic = os.path.join(ROOT, 'dictionaries', 'sources', lang, lang + '.dic') if baseline \
        else os.path.join(ROOT, 'overlay', 'dictionaries', lang, lang + '.dic')
    d = load(lang, dic)

    terms = [w.strip() for w in open(os.path.join(TESTS, terms_file), encoding='utf-8') if w.strip()]
    rejected = [w for w in terms if not all(d.lookup(part) for part in w.split())]

    typos = [line.split() for line in open(os.path.join(TESTS, typos_file), encoding='utf-8') if line.strip()]
    misses = []
    for wrong, right in typos:
        if d.lookup(wrong):
            misses.append('%s is accepted' % wrong)
        elif right not in list(d.suggest(wrong))[:5]:
            misses.append('%s does not suggest %s' % (wrong, right))

    print('%s %s: %d of %d radiology terms accepted; %d of %d misspellings flagged with the right suggestion'
          % ('upstream' if baseline else 'PixFlow Docs', lang, len(terms) - len(rejected), len(terms),
             len(typos) - len(misses), len(typos)))
    for w in rejected[:40]:
        print('  rejected: ' + w)
    for m in misses:
        print('  ' + m)
    return not baseline and (rejected or len(misses) > 1)


def main():
    baseline = '--baseline' in sys.argv
    failed = [lang for lang, terms, typos in LANGUAGES if check(lang, terms, typos, baseline)]
    if failed:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
