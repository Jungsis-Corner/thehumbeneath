"""Reads data/enemies.txt; shared by datac.py, levelc.py, gfxc.py, preview.py.

read(path) -> list of dicts in file order (the index is the enemy type):
  id, name, plural (text id names), hp, atk, def, spd, bleed (0-3, or 4
  for 1/2: mixed), poison, boss, xp, sprite, trait (0 none, 1 revive,
  2 illusion, 3 pale, 4 elder, 5 echo, 6 keeper, 7 fear), and the chances
  wound (a hit bleeds / poisons), charge (winds up a heavy blow), fear (a hit frightens), screech
  (screeches instead of a blow): optional columns wound=60 and so on, in percent
"""
import os
import sys

DEFAULT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                       'data', 'enemies.txt')
NUMBERS = ('hp', 'atk', 'def', 'spd', 'bleed', 'poison', 'boss')
# optional columns after the sprite (key=value): chances in percent; the defaults are the
# global values the game used before v1.12 phase 3D, so an enemy without them is unchanged
CHANCES = (('wound', 35), ('charge', 25), ('fear', 30), ('screech', 20))
TRAITS = ('-', 'revive', 'illusion', 'pale', 'elder', 'echo', 'keeper', 'fear')


def read(path=DEFAULT):
    out = []
    for n, raw in enumerate(open(path, encoding='ascii').read().splitlines(), 1):
        f = raw.split('#', 1)[0].split()
        if not f:
            continue
        where = '%s:%d' % (path, n)
        if f[0] != 'enemy' or len(f) < 14 or f[11] not in TRAITS:
            sys.exit('enemies: %s: enemy ID NAME PLURAL hp atk def spd bleed poison '
                     'boss %s xp SPRITE' % (where, '|'.join(TRAITS)))
        e = {'id': f[1], 'name': f[2], 'plural': f[3], 'sprite': f[13], 'where': where,
             'trait': TRAITS.index(f[11])}
        e.update(CHANCES)
        e['scrplus'] = 0
        for extra in f[14:]:
            k, _, v = extra.partition('=')
            if k == 'scrplus' and v in ('0', '1'):      # 1: a screech does not replace the blow (BAL-34)
                e[k] = int(v)
                continue
            if k not in dict(CHANCES) or not v.isdigit() or not 0 <= int(v) <= 100:
                sys.exit('enemies: %s: bad option "%s" (wound= charge= fear= screech=, 0-100)' % (where, extra))
            e[k] = int(v)
        if f[8] == '1/2':               # mixed: a Scratch, now and then a Gash
            f[8] = '4'                  # (BLEED_MIX in combat.asm)
        try:
            e.update(zip(NUMBERS, map(int, f[4:11])))
            e['xp'] = int(f[12])
        except ValueError:
            sys.exit('enemies: %s: number expected' % where)
        if not 0 <= e['bleed'] <= 4:
            sys.exit('enemies: %s: bleed must be 0-3 or 1/2' % where)
        if e['poison'] not in (0, 1) or e['boss'] not in (0, 1):
            sys.exit('enemies: %s: poison and boss must be 0 or 1' % where)
        if any(e['id'] == o['id'] for o in out):
            sys.exit('enemies: %s: id %s used twice' % (where, e['id']))
        out.append(e)
    return out
