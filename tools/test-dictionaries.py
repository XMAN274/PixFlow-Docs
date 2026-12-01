# PixFlow Docs: tests the medical English spelling dictionary with a real Hunspell engine (spylls, pure Python).
#
#   pip install spylls
#   python tools/test-dictionaries.py [--baseline]
#
# 1. Every word in tests/dictionaries/radiology-terms.txt must be accepted.
# 2. Every misspelling in tests/dictionaries/typos.txt ("wrong right" per line) must be flagged,
#    and the right word must be among the first five suggestions. One miss is allowed.
# --baseline runs the same checks on the upstream word list alone, to show what the medical lists add.
# Written by AlfaTrade for General Supplies, 2026-12-01.
import os
import shutil
import sys
import tempfile

from spylls.hunspell import Dictionary

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(ROOT, 'tests', 'dictionaries')
AFF = os.path.join(ROOT, 'dictionaries', 'sources', 'en_US', 'en_US.aff')


def load(dic_path):
    tmp = tempfile.mkdtemp()
    shutil.copy(AFF, os.path.join(tmp, 'en_US.aff'))
    shutil.copy(dic_path, os.path.join(tmp, 'en_US.dic'))
    return Dictionary.from_files(os.path.join(tmp, 'en_US'))


def main():
    baseline = '--baseline' in sys.argv
    dic = os.path.join(ROOT, 'dictionaries', 'sources', 'en_US', 'en_US.dic') if baseline \
        else os.path.join(ROOT, 'overlay', 'dictionaries', 'en_US', 'en_US.dic')
    d = load(dic)

    terms = [w.strip() for w in open(os.path.join(TESTS, 'radiology-terms.txt'), encoding='utf-8') if w.strip()]
    rejected = [w for w in terms if not all(d.lookup(part) for part in w.split())]

    typos = [line.split() for line in open(os.path.join(TESTS, 'typos.txt'), encoding='utf-8') if line.strip()]
    misses = []
    for wrong, right in typos:
        if d.lookup(wrong):
            misses.append('%s is accepted' % wrong)
        elif right not in list(d.suggest(wrong))[:5]:
            misses.append('%s does not suggest %s' % (wrong, right))

    print('%s: %d of %d radiology terms accepted; %d of %d misspellings flagged with the right suggestion'
          % ('upstream en_US' if baseline else 'PixFlow Docs en_US', len(terms) - len(rejected), len(terms),
             len(typos) - len(misses), len(typos)))
    for w in rejected[:40]:
        print('  rejected: ' + w)
    for m in misses:
        print('  ' + m)
    if not baseline and (rejected or len(misses) > 1):
        raise SystemExit(1)


if __name__ == '__main__':
    main()
