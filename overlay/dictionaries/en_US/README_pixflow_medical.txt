PixFlow Docs medical English spelling dictionary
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
