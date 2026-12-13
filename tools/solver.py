#!/usr/bin/env python3
"""Level solver: can the party get from the start of every level to its end?

Reads data/levels/l1.txt .. l8.txt through levelc.py and walks the levels in
order with a bag of key items that grows from level to level, the way the
game is played: it takes key items, fits valve wheels, opens locked doors,
rides handcars and falls through sinkholes until nothing new happens, then
asks whether the stairs down (level 8: the way to the Hollow-Keeper) can be
reached. Enemies are no obstacle (they are fought); movement works both ways.

It also reports
  - key items and floor cells that cannot be reached,
  - what lies behind secret walls (they need the Lantern Shard),
  - falls (sinkhole, collapse) after which the end can no longer be reached
    with what the party carried before the fall (a softlock),
  - and with -v the order of the steps that solve the level.

This closes the gap of levelc.py, which only checks that stairs can be reached
when doors and secret walls count as open.

  tools/solver.py          all levels, one line each
  tools/solver.py -v 3 4   levels 3 and 4 with the steps
Exit status 1 when a level cannot be solved. Needs src/textid.inc (run
src/make.sh once).
"""
import argparse
import os
import sys
from collections import Counter, deque

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import levelc  # noqa: E402

SIZE = levelc.SIZE
ITEM = levelc.ITEM_IDS
KEYS = set(levelc.KEY_ITEMS) | {ITEM['LANTERN_SHARD']}
WHEEL, LEVER, SHARD = ITEM['VALVE_WHEEL'], ITEM['HANDCAR_LEVER'], ITEM['LANTERN_SHARD']
HEART = ITEM['HEART_STONE']
NAME = {v: k for k, v in ITEM.items()}
FLOOR = set('.~md<>')                 # open cells (m: moss, ~: water, d: open door)


def cell(x, y):
    return (x, y)


def unpack(p):
    return p & 31, p >> 5


class State:
    def __init__(self, inv):
        self.inv = Counter(inv)
        self.taken = set()          # item events taken
        self.turned = set()         # valves turned
        self.opened = set()         # locked doors opened
        self.secret = set()         # secret walls open
        self.log = []
        self.reach = set()


def flood(lv, start, st, blocked):
    rows = lv['rows']
    edges = {}
    falls = set()
    for x, y, kind, param, _ in lv['events']:
        if kind == 'handcar' and st.inv[LEVER] > 0:
            edges.setdefault((x, y), []).append(unpack(param))
        elif kind in ('sinkhole', 'collapse'):
            edges.setdefault((x, y), []).append(unpack(param))
            falls.add((x, y))
    seen = {start}
    todo = deque([start])
    while todo:
        x, y = todo.popleft()
        nxt = list(edges.get((x, y), []))
        if (x, y) not in falls:
            nxt += [(x + dx, y + dy) for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0))]
        for p in nxt:
            if p in seen or p in blocked or not (0 <= p[0] < SIZE and 0 <= p[1] < SIZE):
                continue
            c = rows[p[1]][p[0]]
            if c in FLOOR or c == 'D' or (c == 'L' and p in st.opened) \
                    or (c == 'S' and p in st.secret):
                seen.add(p)
                todo.append(p)
    return seen


def closure(lv, start, inv, blocked=frozenset(), secret_ok=False):
    """Everything the party can do on this level from `start` with `inv`."""
    st = State(inv)
    ev = lv['events']
    valves = [(x, y) for x, y, k, _, _ in ev if k == 'valve']
    while True:
        st.reach = flood(lv, start, st, blocked)
        changed = False
        for x, y, kind, param, _ in ev:
            if (x, y) not in st.reach:
                continue
            if kind == 'item' and (x, y) not in st.taken and (param >> 8) in KEYS:
                st.taken.add((x, y))
                st.inv[param >> 8] += param & 255
                st.log.append('take %s at %d,%d' % (NAME[param >> 8], x, y))
                changed = True
            elif kind == 'valve' and (x, y) not in st.turned and st.inv[WHEEL] > 0:
                st.turned.add((x, y))
                st.inv[WHEEL] -= 1
                st.log.append('turn a valve at %d,%d (wheels left %d)' % (x, y, st.inv[WHEEL]))
                changed = True
            elif kind == 'secret' and (secret_ok or st.inv[SHARD] > 0):
                tx, ty = unpack(param)
                if (tx, ty) not in st.secret:
                    st.secret.add((tx, ty))
                    st.log.append('open the secret wall at %d,%d (Lantern Shard)' % (tx, ty))
                    changed = True
        for x, y, kind, param, _ in ev:
            if kind != 'lock' or (x, y) in st.opened:
                continue
            ok = (len(st.turned) == len(valves) and valves) if param == WHEEL else st.inv[param] > 0
            if ok and any((x + dx, y + dy) in st.reach for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0))):
                st.opened.add((x, y))
                st.log.append('open the door at %d,%d (%s)' % (x, y, NAME[param]))
                changed = True
        for x, y, t, n, _, _ in lv['groups']:    # the Elder Pale spared: the Heart Stone
            if levelc.enemies.read()[t]['id'] == 'ELDER_PALE' and st.inv[HEART] == 0 and \
                    any((x + dx, y + dy) in st.reach for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0))):
                st.inv[HEART] += 1
                st.log.append('spare the Elder Pale at %d,%d: the Heart Stone' % (x, y))
                changed = True
        if not changed:
            return st


def goal_cells(lv, n):
    rows = lv['rows']
    out = [(x, y) for y in range(SIZE) for x in range(SIZE) if rows[y][x] == '>']
    if out:
        return out, 'stairs down'
    boss = [(x, y) for x, y, t, _, _, _ in lv['groups'] if t in levelc.BOSSES]
    return boss, 'the Hollow-Keeper'


def reaches(lv, st, goals, kind):
    if kind == 'stairs down':
        return any(g in st.reach for g in goals)
    return any((x + dx, y + dy) in st.reach for x, y in goals
               for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('levels', nargs='*', type=int, help='level numbers (default 1-8)')
    ap.add_argument('-v', '--verbose', action='store_true', help='print the solving steps')
    ap.add_argument('--dir', default=os.path.join(ROOT, 'data', 'levels'),
                    help='folder of the level files l1.txt .. l8.txt (default data/levels)')
    a = ap.parse_args()
    tid = os.path.join(ROOT, 'src', 'textid.inc')
    if not os.path.exists(tid):
        sys.exit('solver: %s is missing: run src/make.sh once' % tid)
    ids = levelc.read_textids(tid)
    lvs = {n: levelc.parse(os.path.join(a.dir, 'l%d.txt' % n), ids)
           for n in range(1, 9)}
    wanted = a.levels or sorted(lvs)
    inv = Counter()
    start = {n: tuple(lvs[n]['start'][:2]) for n in lvs}
    bad = 0
    for n in range(1, 9):
        lv = lvs[n]
        rows = lv['rows']
        st = closure(lv, start[n], inv)
        goals, gkind = goal_cells(lv, n)
        ok = reaches(lv, st, goals, gkind)
        floor = {(x, y) for y in range(SIZE) for x in range(SIZE) if rows[y][x] in FLOOR | {'D'}}
        sec = closure(lv, start[n], inv, secret_ok=True)
        secret_cells = sec.reach - st.reach
        missing = sorted(floor - st.reach - secret_cells)
        keyleft = [(x, y, NAME[p >> 8]) for x, y, k, p, _ in lv['events']
                   if k == 'item' and (p >> 8) in KEYS and (x, y) not in st.taken]
        shut = [(x, y) for x, y, k, _, _ in lv['events'] if k == 'lock' and (x, y) not in st.opened]
        # a fall must not cut the party off from the end
        risks = []
        for x, y, k, p, _ in lv['events']:
            if k in ('sinkhole', 'collapse') and (x, y) in st.reach:
                pre = closure(lv, start[n], inv, blocked={(x, y)})
                after = closure(lv, unpack(p), pre.inv)
                if not reaches(lv, after, goals, gkind):
                    risks.append((x, y, unpack(p)))
        problems = []
        if not ok:
            problems.append('the end (%s) cannot be reached' % gkind)
        if keyleft:
            problems.append('key items out of reach: %s' % keyleft)
        if shut:
            problems.append('doors that never open: %s' % shut)
        if risks:
            problems.append('softlock after a fall: %s' % risks)
        if n in wanted:
            tag = 'OK ' if not problems else 'FAIL'
            print('level %d  %s  start %d,%d  %d cells reachable, %d behind secret walls, '
                  '%d floor cells unreachable, key items %s'
                  % (n, tag, start[n][0], start[n][1], len(st.reach), len(secret_cells),
                     len(missing), sorted({s.split()[1] for s in st.log
                                           if s.startswith('take')}) or '-'))
            for pr in problems:
                print('         !', pr)
            if missing:
                print('         floor cells not reached (first 8): %s' % missing[:8])
            if a.verbose:
                for i, step in enumerate(st.log, 1):
                    print('         %2d. %s' % (i, step))
        bad += bool(problems) and n in wanted
        inv = st.inv                                  # the bag goes on to the next level
        for x, y, k, p, _ in lv['events']:
            if k == 'stairs' and rows[y][x] == '>' and p[0] == n + 1:
                start[n + 1] = (p[1], p[2])
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
