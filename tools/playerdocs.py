#!/usr/bin/env python3
"""playerdocs.py OUTDIR - the texts of the player package (a public beta): the readme without the
build section, the help list without its two spoiler sections (mini-bosses, keys and puzzles).
Source files stay as they are; nothing from the developer documentation goes in."""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SPOILER = re.compile(r'^(MINI-BOSSE|MINI-BOSSES|SCHLUESSEL UND RAETSEL|KEYS AND PUZZLES)\b')


def read(name):
    return open(os.path.join(ROOT, name), encoding='utf-8').read().split('\n')


def strip_help(lines):
    out, skip = [], False
    for i, ln in enumerate(lines):
        heading = i + 1 < len(lines) and re.fullmatch(r'-{5,}', lines[i + 1] or '') is not None and ln.strip() != ''
        if heading:
            skip = bool(SPOILER.match(ln))
        if ln.startswith('THE HUM BENEATH'):            # the English half starts
            skip = False
        if not skip:
            out.append(ln)
    return out


def strip_build(lines):
    out, skip = [], False
    for i, ln in enumerate(lines):
        if ln in ('BAUEN', 'BUILDING'):
            skip = True
        elif skip and (ln.startswith('-----') or (ln and not ln.startswith(' '))):
            skip = False
        if not skip:
            out.append(ln)
    while out and out[-1] == '':
        out.pop()
    return out + ['']


def main():
    d = sys.argv[1]
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, 'HILFEN_REMEDIES.txt'), 'w', encoding='utf-8').write('\n'.join(strip_help(read('HILFEN_REMEDIES.txt'))))
    open(os.path.join(d, 'LIESMICH_README.txt'), 'w', encoding='utf-8').write('\n'.join(strip_build(read('LIESMICH_README.txt'))))
    open(os.path.join(d, 'FEEDBACK_VORLAGE.txt'), 'w', encoding='utf-8').write('\n'.join(read('FEEDBACK_VORLAGE.txt')))


if __name__ == '__main__':
    main()
