#!/usr/bin/env python3
"""Run rail.hex in a small Z80 and check the game's bookkeeping.

    python3 test/test_rail.py            (from mon/src/rail)

It reads the variables' addresses out of rail.asm and the pieces it
includes, so it follows the source as that changes.  It models port 40
(the column counter and the keys) but not time or brightness: what the
display looks like is for the card to show.
"""
import os, random, re, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from z80 import Z80, load_hex
SRC = os.path.join(HERE, '..', 'rail.asm')
HEX = os.path.join(HERE, '..', 'rail.hex')

# ---- the source's layout
def read_src(path):
    """The source with its INCLUDEs read in, as x-asm reads it."""
    out = []
    for line in open(path).read().split('\n'):
        mm = re.match(r'^\s+INCLUDE\s+"?([\w.]+)"?', line)
        out.append(read_src(os.path.join(os.path.dirname(path), mm.group(1))) if mm else line)
    return '\n'.join(out)
src = read_src(SRC)
def equ(name):
    v = re.search(r'^%s\s+EQU\s+(\w+)' % name, src, re.M).group(1)
    return int(v[:-1], 16) if v.endswith('H') else int(v)
OFF = {}; off = 0
for line in src[src.index('\nVARS\n'):src.index('\nVARSEND')].split('\n'):
    mm = re.match(r'^(\w+)\s+DS\s+(\d+)', line)
    if mm: OFF[mm.group(1)] = off; off += int(mm.group(2))
CSIZE, OCC, C_VEH, C_STEPS, C_GK, C_BENDS = (equ(n) for n in ('CSIZE', 'OCC', 'C_VEH', 'C_STEPS', 'C_GK', 'C_BENDS'))

# ---- the card
class Card:
    def __init__(self):
        c = self.c = Z80(); load_hex(c, HEX); c.pc = 0x8000
        self.col = 0; self.keys = set(); self.F = False
        c.out = self.out; c.inp = self.inp
        assert c.m[0x8011] == 0x21, 'START has changed: LD HL,VARS is not at 8011'
        self.vars = c.m[0x8012] | (c.m[0x8013] << 8)
        assert self.vars + off + 64 < equ('PLA'), 'the program has grown into its tables'
    def out(self, port, v):
        assert v & 0x80, 'a byte went to port 40 with the serial line low'
        self.col = (self.col + 1) & 7
    def inp(self, port):
        v = self.col | 0x98
        for key in self.keys:
            if key < 8 and key == self.col: v &= ~0x08
            if key >= 8 and key - 8 == self.col: v &= ~0x10
        return v | (0x20 if self.F else 0)
    def a(self, name): return self.vars + OFF[name]
    def b(self, name): return self.c.m[self.a(name)]
    def w(self, name):
        v = self.c.rd16(self.a(name)); return v - 65536 if v & 0x8000 else v
    def tick(self, n=1):
        sl = self.a('SLICE')
        for _ in range(n):
            while self.c.m[sl] == 0: self.c.step()
            while self.c.m[sl] != 0: self.c.step()
    def press(self, key, ticks=3, gap=3):
        self.keys.add(key); self.tick(ticks); self.keys.discard(key); self.tick(gap)

k = Card(); m = k.c.m
FONT = {0x5F:'0',0x48:'1',0x3B:'2',0x79:'3',0x6C:'4',0x75:'5',0x77:'6',0x58:'7',0x7F:'8',0x7C:'9',0x6B:'d',0x63:'o',0x62:'n',0x37:'E',
        0x57:'G',0x7E:'A',0x07:'L',0x27:'t',0x22:'r',0x40:'i',0x66:'h',0x67:'b',0x6E:'H',0x43:'u',0x23:'c',0x4F:'U',0x3E:'P',0x36:'F',0x06:'I',0:' '}
def text():
    pg = k.b('FRONT') << 8
    return ''.join(FONT.get(m[pg + c] & 0x7F, '?') for c in range(7)).rstrip()
def level(col, bit):
    pg = k.b('FRONT') << 8
    return sum(((m[pg + 8 * p + col] >> bit) & 1) << p for p in range(4))
def cons():
    out = []
    for i in range(4):
        a = k.a('CONS') + CSIZE * i; n = m[a]
        if not n: continue
        v = k.c.rd16(a + 1); v = v - 65536 if v & 0x8000 else v
        gk = m[a + C_GK]; gk = gk - 256 if gk > 127 else gk
        out.append(dict(id=i + 1, n=n, v=v, nose=m[a + 5], alarm=m[a + 6], gk=gk, bends=m[a + C_BENDS],
                        veh=list(m[a + C_VEH:a + C_VEH + n]), steps=list(m[a + C_STEPS:a + C_STEPS + 8 * n])))
    return out
def layout():
    """The layout dealt: its segments' flags and each step's neighbours, from its tables in memory."""
    nseg = k.b('NSEG'); segp = k.c.rd16(k.a('SEGP')); linkp = k.c.rd16(k.a('LINKP'))
    if (segp, linkp) in _LAY: return _LAY[segp, linkp]
    flags = [m[segp + 3 * i + 2] for i in range(nseg)]
    nb = {}
    for st in range(8 * nseg):
        r = set()
        for end, inside in ((0, st + 1), (7, st - 1)):
            if st & 7 != end: continue
            a = linkp + 6 * (st >> 3) + (3 if end else 0)
            if m[a + 1] != 0x80: r.add(m[a])
            if m[a + 1] in (1, 2): r.add(m[a + 2])
        for t in (st - 1, st + 1):
            if t >> 3 == st >> 3: r.add(t)
        nb[st] = r
    _LAY[segp, linkp] = flags, nb
    return flags, nb
_LAY = {}
def neighbours(s): return layout()[1][s]
def oval_neighbours(s):
    if s < 144:
        r = {(s + 1) % 144, (s - 1) % 144}
        if s == 64: r.add(168)
        if s == 136: r.add(144)
        return r
    r = set()
    if s not in (167, 191): r.add(s + 1)
    r.add(64 if s == 168 else 136 if s == 144 else s - 1)
    return r
def check(tag):
    """Four vehicles, no two on a step, every consist unbroken, OCC agreeing."""
    cs = cons(); occ = {}; nb = layout()[1]
    assert sorted(v for c in cs for v in c['veh']) == [1, 2, 3, 4], (tag, cs)
    for c in cs:
        for i, s in enumerate(c['steps']):
            assert s not in occ, (tag, 'two on step', s)
            occ[s] = c['id']
            if i: assert s in nb[c['steps'][i - 1]], (tag, 'broken consist', c)
        assert (c['nose'] != 0) == (4 in c['veh']), (tag, 'nose', c)
    for s in range(256): assert m[OCC + s] == occ.get(s, 0), (tag, 'OCC', s)
def upright(s): return layout()[0][s >> 3] & 1
def land(c):
    """The hills' pull on a consist and the corners it is bent round, worked out afresh."""
    st = c['steps']; gk = 0; bends = 0
    for i, s in enumerate(st):
        if i:                      # is the head up the numbers here: the step before, just above, or beyond the high end
            p = st[i - 1]; inc = p == s + 1 or (p != s - 1 and s & 7 == 7)
        else:                      # at the head: the step behind, just below, or beyond the low end
            b = st[1]; inc = b == s - 1 or (b != s + 1 and s & 7 == 0)
        mass = m[k.a('MASST') + c['veh'][i // 8] - 1]
        sl = m[k.c.rd16(k.a('LANDP')) + (s >> 3)]           # above 0: down is up the numbers; below, down them
        sl = sl - 256 if sl > 127 else sl
        gk += mass * abs(sl) * (1 if (sl > 0) == inc else -1)
        if i and upright(st[i - 1]) != upright(s): bends += 1
    return gk, bends
def landcheck(tag):
    for c in cons(): assert (c['gk'], c['bends']) == land(c), (tag, 'land', c)
def run(n, tag=''):
    for i in range(n): k.tick(); check('%s tic %d' % (tag, i))
def notch(n):
    while k.b('NOTCH') != (n & 0xFF):
        cur = k.b('NOTCH'); cur = cur - 256 if cur > 127 else cur
        k.press(6 if n > cur else 4, 3, 2)
def stop():
    k.press(0); k.keys.add(2); run(45, 'stop'); k.keys.discard(2); k.tick(3)
def engine(): return [c for c in cons() if c['nose']][0]
def goal(): return [w for w in m[k.a('GOALL'):k.a('GOALL') + 3] if w], [w for w in m[k.a('GOALR'):k.a('GOALR') + 3] if w]
def place(right_order):
    """Stand the cars in the sidings as the goal asks (or with each siding's order turned round)."""
    gl, gr = goal()
    if not right_order: gl, gr = gl[::-1], gr[::-1]
    base = k.a('CONS')
    for i in range(4 * CSIZE): m[base + i] = 0
    for i in range(256): m[OCC + i] = 0
    recs = [(4, 1, list(range(39, 31, -1)))]
    lb, rb = m[k.a('SIDES') + 1], m[k.a('SIDES') + 3]           # the sidings' buffer steps
    recs += [(w, 0, list(range(lb - 8 * i, lb - 8 - 8 * i, -1))) for i, w in enumerate(gl)]
    recs += [(w, 0, list(range(rb - 8 * i, rb - 8 - 8 * i, -1))) for i, w in enumerate(gr)]
    for n, (w, nose, steps) in enumerate(recs):
        a = base + CSIZE * n; m[a] = 1; m[a + 5] = nose; m[a + C_VEH] = w
        for j, st in enumerate(steps): m[a + C_STEPS + j] = st; m[OCC + st] = n + 1
def ok(what): print('ok  ', what)

if __name__ != '__main__': raise SystemExit
t0 = time.time()
k.tick(3); check('start')
e = engine(); assert e['n'] == 4 and e['steps'][0] == 39 and e['steps'][-1] == 8
assert [level(c, 4) for c in range(7)][4] == 15, 'the engine is not at full on digit 5'
ok('start: the engine and three cars on the top row')

names = []
for i in range(5): k.press(12); names.append(text())
assert names == ['GoAL', 'HiLL5', 'routE', 'coUPLE', 'trAin'], names     # S and 5 are one pattern
ok('C goes round the five views and names each')

def picture(): return [[level(c, b) for b in range(7)] for c in range(7)]
k.tick(50); before = picture(); lamps = m[(k.b('FRONT') << 8) + 7]
k.press(10); said = text(); k.tick(50); after = picture()
assert said == 'InuErt', said
assert after == [[16 - v if v else 0 for v in col] for col in before], (before, after)
assert after[4][4] == 1 and any(v == 15 for col in after for v in col), 'the engine is not dim, or no track bright'
k.press(10); said = text(); k.tick(50)
assert said == 'PLAIn' and picture() == before, (said, picture())
k.press(10); k.press(11); k.tick(50); assert k.b('INVERT') == 1 and picture()[4][4] == 1, 'a deal undid the inverting'
k.press(10); k.tick(50)
ok('A turns the track bright and the stock dark, and back; a deal keeps it')

notch(4); run(60, 'ahead')
k.F = True; k.tick(3); t = text(); k.F = False; k.tick(2)
assert re.match(r'Ah 4 \d\d$', t), t
ok('F held shows the figures: [%s]' % t)

k.press(8); assert len(cons()) == 2 and k.b('LIFTON') == 1
run(70, 'pull away'); assert k.b('LIFTON') == 0
stop(); notch(-2); run(260, 'back onto it'); assert len(cons()) == 1, cons()
ok('uncoupled, pulled away, backed gently on: coupled again')

stop(); k.press(8); notch(5); run(70, 'run off'); stop(); notch(-8); knocked = False
for i in range(200):
    k.tick(); check('knock')
    if any(c['alarm'] and not c['nose'] for c in cons()): knocked = True; break
assert knocked
ok('charged back at full throttle: the car was knocked on and blinks')

k.press(11); k.tick(3); notch(4); run(52, 'to the hill'); stop(); landcheck('on the hill')
e = engine(); assert e['gk'] > 0, e
before = e['steps'][0]; run(40, 'rolling'); assert engine()['steps'][0] != before
ok('stopped on the right-hand hill, brake off: it rolls')

k.press(11); k.tick(3)
for i in range(3): k.press(8)
notch(8); off_at = None
for i in range(300):
    k.tick(); check('derail')
    if engine()['alarm']: off_at = i; break
assert off_at is not None and k.b('NOTCH') == 0 and k.b('BEEPT')
ok('the engine alone at notch 8 came off at a corner, throttle shut, beeper on')

k.press(11); k.tick(3)
place(False); k.tick(4); check('wrong order')
both = goal(); assert k.b('SOLVED') == (1 if max(len(both[0]), len(both[1])) < 2 else 0)
k.press(11); k.tick(3)
while max(len(goal()[0]), len(goal()[1])) < 2: k.press(11); k.tick(3)
place(False); k.tick(4); assert k.b('SOLVED') == 0
place(True); k.tick(3); check('right order'); assert k.b('SOLVED') == 1 and text() == 'donE'
ok('cars in the sidings: wrong order is not done, right order says donE')

def setfuel(units):
    v = units * 4096
    for i in range(4): m[k.a('FUELA') + i] = (v >> 8 * i) & 0xFF
def fuela(): return sum(m[k.a('FUELA') + i] << 8 * i for i in range(4))
def solve_in(secs, fuel=100):
    """Deal again, set the clock and the fuel, stand the cars as the goal asks; what is said after donE."""
    k.press(11); k.tick(3); m[k.a('TSECS')] = secs & 0xFF; m[k.a('TSECS') + 1] = secs >> 8; setfuel(fuel)
    place(True); k.tick(3); assert text() == 'donE', text()
    said = []
    for i in range(400):
        k.tick(); t = text()
        if t != (said[-1] if said else 'donE') and k.b('TEXTON'): said.append(t)
        if not k.b('SAYT'): break
    return said
s0 = k.w('TSECS'); k.tick(60); assert k.w('TSECS') == s0, 'the clock ran on after donE'
k.press(11); k.tick(3); a = k.w('TSECS'); k.tick(256); assert k.w('TSECS') - a == 9, k.w('TSECS') - a
ok('the clock: 9 seconds in 256 tics, and stopped once done')
assert solve_in(205, 100) == ['b  3 25', 'bF  100'], 'first time, the best and the least'
assert solve_in(300, 120) == ['t  5 00', 'b  3 25', ' F  120', 'bF  100'], 'slower and more: each, then the best'
assert solve_in(205, 100) == ['t  3 25', 'b  3 25', ' F  100', 'bF  100'], 'as fast and as little are not new'
assert solve_in(64, 90) == ['b  1 04', 'bF   90'], 'faster and less: new best and least'
assert solve_in(9000, 20000) == ['t 99 59', 'b  1 04', ' F 9999', 'bF   90'], 'a long time shows as 99 59, much fuel as 9999'
k.press(9); k.press(7)
said = []
for i in range(200):
    k.tick(); t = text()
    if k.b('TEXTON') and t not in said: said.append(t)
assert said == ['5ort', 'b  1 04', 'bF   90'], said
ok('donE, then the time and the fuel (b when the best or least yet), then the best and least; a level chosen says them')

k.press(11); k.tick(3); m[k.a('TSECS')] = 125; m[k.a('TFRAC')] = 0
k.press(13, 2, 1); assert text() == 't  2 05', text()
k.tick(57); assert text() == 't  2 07', text()
for i in range(120):
    k.tick()
    if text().startswith('b'): break
assert text() == 'b  1 04', text()
ok('D: the time so far, counting on while it shows, then the best')

k.press(11); k.tick(3); assert fuela() == 0, 'the fuel is not 0 at the deal'
run(60, 'standing'); assert fuela() == 0, 'fuel burnt standing'
notch(4); run(80, 'running'); f1 = fuela(); assert f1 > 0, 'no fuel burnt running'
k.press(0); run(40, 'coasting'); assert fuela() == f1, 'fuel burnt coasting'
stop(); setfuel(33); k.press(5, 2, 1); assert text() == ' F   33', text()
for i in range(120):
    k.tick()
    if text().startswith('b'): break
assert text() == 'bF   90', text()
ok('fuel: none standing or coasting, some running; 5 says it so far, then the least')

deals = set()
random.seed(3)
for i in range(12):
    k.tick(random.randint(1, 9)); k.press(11, 3, 2)
    deals.add((tuple(m[k.a('CONS') + C_VEH + 1:k.a('CONS') + C_VEH + 4]), tuple(goal()[0]), tuple(goal()[1])))
assert len(deals) >= 6, deals
ok('B deals different puzzles: %d in 12' % len(deals))

# ---- the levels
def level(n):
    while k.b('LEVEL') != n: k.press(9)
    k.tick(3)
level(0); names = []
for i in range(13): k.press(9); names.append(text()); check('level %d' % k.b('LEVEL')); landcheck('level start')
assert names == ['5Hunt', '5tEEP', 'diP', 'GLA55', 'tunnEL', 'turn', 'FAn', '5Hort', '5LoPE', '5HuFFLE', 'round', 'LooP', '5ort'], names          # S and 5 are one pattern
k.press(7); assert text() == 'LooP'; level(0)
ok('9 and 7 go round the thirteen levels and name each')
assert all(neighbours(st) == oval_neighbours(st) for st in range(192))
ok('the oval\'s links in its tables join the steps as the oval does')
for n in range(13):
    level(n); assert sum(m[k.a('MASST') + i] for i in range(4)) <= 5, 'level %d is too heavy for the sums' % n
ok('no level weighs more than 5 in all')

level(1); cs = cons(); assert len(cs) == 4 and engine()['n'] == 1
at = {c['steps'][0]: c['veh'][0] for c in cs if not c['nose']}
assert goal() == ([at[191]], [at[159], at[167]]), (goal(), at)
ok('SHunt: the cars start in the sidings, and the goal is the record\'s for the cars dealt')

def climbs(drop):
    k.press(11); k.tick(2)
    for i in range(drop): k.press(8)
    notch(7)
    for i in range(700):
        k.tick(); t = engine()['steps'][-1]
        if t < 60 or t >= 144: return True
    return False
level(2); assert not climbs(0), 'StEEP: the whole train got up the hill'
assert climbs(1), 'StEEP: the engine could not take two cars up'
ok('StEEP: the whole train stalls on the hill; with one car dropped it gets up')

level(3); landcheck('diP'); k.press(8); k.tick(2)
a = k.a('CONS') + CSIZE; car = [c for c in cons() if not c['nose']][0]        # stand the loose car at the right siding's mouth
for s in car['steps']: m[OCC + s] = 0
for j in range(8): m[a + C_STEPS + j] = 175 - j; m[OCC + 175 - j] = car['id']
run(200, 'diP'); car = [c for c in cons() if not c['nose']][0]
assert car['steps'][0] == 191 and car['v'] == 0, car
ok('diP: a car left at a siding\'s mouth rolls down to the buffer')

level(0); k.press(1); notch(-2); moved = False                  # the whole train astern into the left siding
for i in range(600):
    k.tick(); check('to the buffer')
    if engine()['v']: moved = True
    elif moved: break
k.press(0); k.press(8); k.press(8); run(80, 'two left'); e = engine()
assert e['n'] == 2 and upright(e['steps'][0]) and len(cons()) == 3, cons()
ok('two cars uncoupled at the buffer, the engine on the hill behind them: they stay uncoupled')

def seglev(col, bit):
    pg = k.b('FRONT') << 8
    return sum(((m[pg + 8 * p + col] >> bit) & 1) << p for p in range(4))
level(5); k.tick(70); landcheck('tunnEL')                                # the mountain: digit 7's uprights are the tunnel
assert (seglev(6, 3), seglev(6, 6)) == (1, 1), 'an empty tunnel at level 1'
notch(4); seen = set(); inside = False
for i in range(900):
    k.tick(); check('through the tunnel')
    e = engine(); n = sum(56 <= st < 104 for st in e['steps'])
    if n == 32:
        inside = True
        assert all(seglev(c, b) <= 1 for c in range(6) for b in range(7)), 'stock shown outside the tunnel'
        assert 5 in (seglev(6, 3), seglev(6, 6)), (seglev(6, 3), seglev(6, 6))
    if inside and e['steps'][-1] < 50 and e['steps'][0] < 56: break
assert inside, 'the train was never wholly in the tunnel'
assert e['steps'][0] < 56 and len(cons()) == 1, 'it did not come round'
ok('tunnEL: the train goes into the tunnel, unseen but for the uprights glowing, and comes round')
stop()
def roll(lev, first):                                           # a lone car stood on a slope: its speed 10 tics on
    level(lev); a = k.a('CONS'); e = engine()
    for st in e['steps']: m[OCC + st] = 0
    for j in range(32): m[a + C_STEPS + j] = 0
    m[a] = 1; m[a + C_VEH] = 4; m[a + 5] = 1
    for j in range(8): m[a + C_STEPS + j] = 7 - j + 8 * 0; m[OCC + 7 - j] = 1        # the engine alone at the top left
    for n, (w, st0) in enumerate(((1, first), (2, 120), (3, 112)), 1):
        b = a + CSIZE * n; m[b] = 1; m[b + C_VEH] = w; m[b + 5] = 0
        for j in range(8): m[b + C_STEPS + j] = st0 - j; m[OCC + st0 - j] = n + 1
    run(10, 'roll'); c = [c for c in cons() if c['veh'] == [1]][0]
    return abs(c['v'])
steep, gentle = roll(0, 71), roll(5, 71)
assert 0 < gentle < steep * 0.6, (gentle, steep)
ok('a car left on the tunnel\'s gentle slope rolls, slower than on the oval\'s steep one (%d against %d)' % (gentle, steep))
level(5); place(True); k.tick(3); assert k.b('SOLVED') == 1 and text() == 'donE', text()
ok('tunnEL: cars in its sidings as the goal asks: donE')

level(6); k.tick(70); landcheck('turn'); run(20, 'turn'); assert k.b('SOLVED') == 0, 'turn: done before it was turned'
k.press(1); notch(-3); glowed = False                         # astern round the top, through the left points
for i in range(2500):                                       # and along the middle, out down the right
    k.tick(); check('turning')
    if seglev(3, 5) == 5: glowed = True
    st = engine()['steps']
    if len(st) == 32 and all(76 <= x <= 124 for x in st): break
assert glowed, 'the tunnel under digit 4 never glowed'
assert all(76 <= x <= 124 for x in engine()['steps']), engine()
stop(); k.tick(3); assert k.b('SOLVED') == 1 and text() == 'donE', (k.b('SOLVED'), text())
ok('turn: backed through the middle line and its tunnel, the train is on the bottom row facing the other way: donE')

level(7); k.tick(70); landcheck('FAn'); cs = cons(); nb = layout()[1]                # the fan: a headshunt, three sidings
assert all(s in nb[t] for s in range(168) for t in nb[s]), 'the fan\'s links do not join both ways'
at = {c['steps'][0]: c['veh'][0] for c in cs if not c['nose']}
assert engine()['n'] == 1 and engine()['steps'][0] == 7 and sorted(at) == [63, 71, 79], cs
g3 = list(m[k.a('GOAL3'):k.a('GOAL3') + 3])
assert g3 == [at[63], at[71], at[79]] and not any(m[k.a('GOALL'):k.a('GOALL') + 6]), (g3, at)
k.press(12); k.tick(70); assert k.b('VIEW') == 1
assert seglev(6, 5) >= 4 * g3[0] and all(seglev(c, 4) == 0 for c in range(2, 7)), 'GoAL: the middle siding, the top dark'
k.press(12); k.press(12); k.press(12); k.press(12); k.tick(70); assert k.b('VIEW') == 0
ok('FAn: the engine in the headshunt, the cars in the middle siding, the goal theirs turned end for end')
def drive(n, until, tag):
    notch(n)
    for i in range(2500):
        k.tick(); check(tag)
        if until(): break
    else: raise AssertionError(('did not get there', tag, cons()))
    stop()
def fsteps(): return engine()['steps']
def inshunt(): return all(st < 40 for st in fsteps())
def pts(l, r):
    if k.b('PTL') != l: k.press(1)
    if k.b('PTR') != r: k.press(3)
def fetch(tag):                                             # ahead onto standing cars, couple, back into the headshunt
    n0 = engine()['n']; drive(2, lambda: engine()['n'] > n0, tag); drive(-3, inshunt, tag)
def drop(upto, tag):                                        # ahead until the front is at upto, and leave the farthest car
    drive(3, lambda: max(fsteps()) >= upto, tag); k.press(8); k.tick(3)
    if upto > 60: drive(-3, inshunt, tag)
pts(0, 0); fetch('the cut'); assert engine()['n'] == 4, 'the touching cars did not all couple'
pts(1, 0); drop(110, 'to the top'); pts(0, 1); drop(150, 'to the bottom'); pts(0, 0); drop(76, 'to the middle')
assert k.b('SOLVED') == 0, 'FAn: done before the goal'
pts(0, 1); fetch('from the bottom'); pts(0, 0); drop(66, 'to the middle')
pts(1, 0); fetch('from the top'); pts(0, 0); drop(58, 'to the middle')
run(5, 'FAn done'); assert k.b('SOLVED') == 1 and text() == 'donE', (k.b('SOLVED'), text(), cons())
ok('FAn: the cut out into the headshunt, a car to each siding, and back into the middle turned round: donE')

SHUNT = [40]                                                # the headshunt's steps are those below this
def inshunt(): return all(st < SHUNT[0] for st in fsteps())
def drop(upto, tag, back=True):
    drive(3, lambda: max(fsteps()) >= upto, tag); k.press(8); k.tick(3)
    if back: drive(-3, inshunt, tag)
level(8); k.tick(70); landcheck('SHort'); SHUNT[0] = 24                # the short fan: the headshunt holds two cars
nb = layout()[1]; assert all(s in nb[t] for s in range(152) for t in nb[s]), 'the short fan\'s links do not join both ways'
pts(0, 0); couple0 = engine()['n']; drive(2, lambda: engine()['n'] > couple0, 'onto the cut')
assert engine()['n'] == 4
k.press(8); k.tick(3); drive(-3, inshunt, 'two out')       # the cut will not fit: one left at the buffer
assert engine()['n'] == 3 and max(fsteps()) == 23, ('two cars and the engine fill the headshunt', fsteps())
pts(1, 0); drop(90, 'to the top'); pts(0, 1); drop(130, 'to the bottom')
pts(0, 0); fetch('the one left'); pts(1, 0); drop(74, 'short of the other in the top')
pts(0, 1); fetch('from the bottom'); pts(0, 0); drop(60, 'to the middle buffer')
pts(1, 0); n0 = engine()['n']; drive(2, lambda: engine()['n'] > n0, 'onto the near one')
n0 = engine()['n']; drive(2, lambda: engine()['n'] > n0, 'and the far one'); drive(-3, inshunt, 'both out')
pts(0, 0); drop(48, 'to the middle', back=False); k.press(8); k.tick(3)
run(5, 'SHort done'); assert k.b('SOLVED') == 1 and text() == 'donE', (k.b('SOLVED'), text(), cons())
ok('SHort: the cut split where it stood, its cars round the sidings and back in the middle turned round: donE')

level(9); k.tick(70); landcheck('SLoPE'); SHUNT[0] = 40                # the fan's sidings slope to their buffers
pts(0, 0); fetch('the middle one'); pts(1, 0); drop(100, 'to the top')
run(120, 'rolling'); top = sorted(c['steps'][0] for c in cons() if not c['nose'] and 80 <= c['steps'][0] < 128)
assert len(top) == 2 and top[1] - top[0] == 8, ('the car let go rolled down onto the other', cons())
n0 = engine()['n']; drive(1, lambda: engine()['n'] > n0, 'onto them'); assert engine()['n'] == 3, 'not the pair'
drive(-3, inshunt, 'the pair out, uphill'); pts(0, 0); drop(70, 'the far one to the middle')
pts(0, 1); fetch('from the bottom'); pts(0, 0); drop(60, 'to the middle', back=False)
k.press(8); k.tick(3); drive(-3, inshunt, 'away'); run(150, 'settling')
assert k.b('SOLVED') == 1, (k.b('SOLVED'), text(), cons())
ok('SLoPE: cars let go roll down to the buffer or the next car; gathered in the middle in order: donE')

level(10); k.tick(3); shapes = set()                          # SHuFFLE: a goal drawn over the three sidings
for i in range(24):
    k.press(11); k.tick(3)
    g = [list(m[k.a('GOALL') + 3 * j:k.a('GOALL') + 3 * j + 3]) for j in range(3)]
    assert sorted(w for gs in g for w in gs if w) == [1, 2, 3], g
    assert all(gs == [w for w in gs if w] + [0] * (3 - len([w for w in gs if w])) for gs in g), g
    shape = tuple(len([w for w in gs if w]) for gs in g); assert shape != (0, 0, 3), g
    shapes.add(shape)
assert len(shapes) >= 5, shapes
def place3():
    base = k.a('CONS')
    for i in range(4 * CSIZE): m[base + i] = 0
    for i in range(256): m[OCC + i] = 0
    recs = [(4, 1, list(range(7, -1, -1)))]
    for j in range(3):
        buf = m[k.a('SIDES') + 2 * j + 1]
        recs += [(w, 0, list(range(buf - 8 * i, buf - 8 - 8 * i, -1))) for i, w in enumerate(m[k.a('GOALL') + 3 * j:k.a('GOALL') + 3 * j + 3]) if w]
    for n, (w, nose, steps) in enumerate(recs):
        a = base + CSIZE * n; m[a] = 1; m[a + 5] = nose; m[a + C_VEH] = w
        for j, st in enumerate(steps): m[a + C_STEPS + j] = st; m[OCC + st] = n + 1
k.tick(70); assert k.b('SOLVED') == 0; place3(); k.tick(3); check('SHuFFLE placed')
assert k.b('SOLVED') == 1 and text() == 'donE', text()
ok('SHuFFLE: B draws a goal over all three sidings (%d shapes seen in 24), and the cars stood so say donE' % len(shapes))

level(11); k.tick(70); landcheck('round'); SHUNT[0] = 40          # the loop: the engine must run round its cars
nb = layout()[1]; assert all(s in nb[t] for s in range(176) for t in nb[s]), 'the loop\'s links do not join both ways'
assert engine()['steps'][0] == 175 and engine()['nose'] == 0xFF
pts(0, 0); n0 = engine()['n']; drive(2, lambda: engine()['n'] > n0, 'ahead onto the cut in the left spur')
assert engine()['n'] == 4 and engine()['veh'][0] == 4, 'the engine is not at the right-hand end'
drive(-3, lambda: all(st < 40 for st in fsteps()), 'out onto the bottom track')
for i in range(3): k.press(8); k.tick(3)
assert engine()['n'] == 1
drive(-3, lambda: all(st >= 136 for st in fsteps()), 'the engine on into the right spur')
pts(0, 1); drive(3, lambda: all(100 <= st < 136 for st in fsteps()), 'round the top track into the left spur')
assert k.b('SOLVED') == 0
pts(0, 0); n0 = engine()['n']; drive(-2, lambda: engine()['n'] > n0, 'back onto the cars')
assert engine()['n'] == 4 and engine()['veh'][-1] == 4, 'the engine is not at the left-hand end'
drive(-3, lambda: max(fsteps()) >= 172, 'pushing them into the right spur')
for i in range(3): k.press(8); k.tick(3)
run(5, 'round done'); assert k.b('SOLVED') == 1 and text() == 'donE', (k.b('SOLVED'), text(), cons())
ok('round: the cars out onto the loop, the engine round them by the top track, and pushed into the right spur: donE')

level(12); k.tick(3)                                        # LooP: a goal drawn over the two spurs
for i in range(12):
    k.press(11); k.tick(3)
    g = [[w for w in m[k.a('GOALL') + 3 * j:k.a('GOALL') + 3 * j + 3] if w] for j in range(3)]
    assert sorted(g[0] + g[1]) == [1, 2, 3] and 1 <= len(g[0]) <= 2 and not g[2], g
k.tick(70); assert k.b('SOLVED') == 0; place3(); k.tick(3); check('LooP placed')
assert k.b('SOLVED') == 1 and text() == 'donE', text()
ok('LooP: B draws a goal over the two spurs, and the cars stood so say donE')

level(4); k.press(1); notch(-6); lost = False                  # astern into the left siding, too fast to couple
for i in range(400):
    k.tick()
    if k.b('SOLVED') == 2: lost = True; break
assert lost; k.tick(3); assert text() == 'Lo5t', text()
k.tick(90); check('redealt'); assert k.b('SOLVED') == 0 and len(cons()) == 4 and engine()['steps'][0] == 39
ok('GLASS: a knock says LoSt and the level is dealt again')
level(0)

for seed in (7, 8):
    random.seed(seed)
    for i in range(600):
        r = random.random()
        if r < 0.12: k.press(random.choice([4, 6, 6, 4, 1, 3, 8, 0, 12, 13, 11 if random.random() < 0.1 else 8, 9 if random.random() < 0.15 else 6]), 3, 1)
        elif r < 0.15: k.keys.add(2); k.tick(6); k.keys.discard(2)
        elif r < 0.17: k.F = True; k.tick(4); k.F = False
        else: k.tick(2)
        check('random keys, seed %d, press %d' % (seed, i))
        if i % 25 == 0 and all(c['v'] == 0 for c in cons()) and k.b('SAYT') == 0: k.tick(2); landcheck('random keys')
ok('1200 random key presses across the levels, with the bookkeeping checked after each')
print('all passed in %.0f s' % (time.time() - t0))
