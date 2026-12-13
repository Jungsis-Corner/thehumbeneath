#!/usr/bin/env python3
"""BUG-04 check (part of tools/dist.sh): every Scratch-Mark wall ('=') must belong to exactly one mark event on an
open cell next to it, and every mark event must have its wall. Also lists, per wall, the
open cells that look at it (a mark can be SEEN from there, but is only READ on its event cell).
Run: tools/markcheck.py [level numbers]"""
import glob, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import levelc  # noqa: E402

ROOT = os.path.dirname(HERE)
tid = levelc.read_textids(os.path.join(ROOT, 'src', 'textid.inc'))
bad = 0
total = 0
for path in sorted(glob.glob(os.path.join(ROOT, 'data', 'levels', 'l[0-9].txt'))):
    lv = levelc.parse(path, tid)
    n = lv['number']
    if sys.argv[1:] and str(n) not in sys.argv[1:]:
        continue
    rows = levelc.decorate(lv)
    marks = [(x, y) for x, y, k, _, _ in lv['events'] if k == 'mark']
    walls = [(x, y) for y in range(32) for x in range(32) if rows[y][x] == '=']
    total += len(marks)
    msg = []
    if len(walls) != len(marks):
        msg.append('%d mark events but %d mark walls' % (len(marks), len(walls)))
    for (wx, wy) in walls:
        near = [(x, y) for (x, y) in marks if abs(x - wx) + abs(y - wy) == 1]
        if len(near) != 1:
            msg.append('wall (%d,%d): %d mark events next to it %s' % (wx, wy, len(near), near))
        # the other open cells that see it: straight line of open cells, up to 4
        see = []
        for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
            cx, cy, k = wx + dx, wy + dy, 0
            while 0 < cx < 31 and 0 < cy < 31 and k < 4 and not levelc.blocks(rows[cy][cx]):
                if (cx, cy) not in near and k >= 1:
                    see.append((cx, cy))
                cx, cy, k = cx + dx, cy + dy, k + 1
        if see:
            print('level %d wall (%d,%d): also seen from %s (read only on its event cell %s)' % (n, wx, wy, see, near))
    others = {}                     # every cell another event or group may stand on, in any seed
    for i, e in enumerate(lv['events']):
        if e[2] != 'mark':
            others.setdefault((e[0], e[1]), []).append('event %d (%s)' % (i, e[2]))
    for g in lv['groups']:
        others.setdefault((g[0], g[1]), []).append('group %s' % (g[2],))
    for kind, i, places, where in lv.get('alts', []):
        for p in places:
            others.setdefault(p, []).append('another place of a %s' % ('group' if kind else 'event'))
    for m in marks:
        if m in others:
            msg.append('mark event %s shares its cell with %s' % (m, others[m]))
        if levelc.blocks(rows[m[1]][m[0]]):
            msg.append('mark event %s is not on an open cell' % (m,))
        nw = [(wx, wy) for (wx, wy) in walls if abs(m[0] - wx) + abs(m[1] - wy) == 1]
        if not nw:
            msg.append('mark event %s has no wall next to it' % (m,))
    if msg:
        bad += len(msg)
        for m in msg:
            print('level %d: %s' % (n, m))
print('%d mark events checked, %d problems' % (total, bad))
sys.exit(1 if bad else 0)
