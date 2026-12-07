PixFlow Docs Arabic medical spelling dictionary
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
