# test_term.py - the terminal's lines (term.asm): each line typed, and what came back.
# It checks the answers it names and prints the whole session, to be read.
from runcalc import run
import z80sim
low = [0x10000]
_push = z80sim.Z80.push
def push(self, v):
    _push(self, v)
    if self.sp < low[0]: low[0] = self.sp
z80sim.Z80.push = push
def session(lines):
    out = run('../calc.hex', [c for l in lines for c in l + '\r'], loops_per_key=6, lines=True)
    return out
checks = [
 ('12 34 +', 'h 002E  u 46  d 46  b 0000 0000 0010 1110'),
 ('clear $3E05', "h 3E05  u 15877  d 15877  b 0011 1110 0000 0101  c 05 ^E  F ------"),
 ('clear 0x1f 1Fh %11111 0o37 + + +', 'u 124 '),
 ("clear 'A", "c 41 'A'"),
 ('clear -5', 'h FFFB  u 65531  d -5'),
 ('clear 2 sqrt', 'r 1.414213562373095  h 3FF6A09E667F3BCD'),
 ('clear 1.0 3 /', 'r 0.3333333333333333'),
 ('clear .1 .2 +', 'r 0.3 '),
 ('clear 70000', 'r 70000 '),
 ('clear 2 10 pow', 'r 1024 '),
 ('clear 1.5e3 2 *', 'r 3000 '),
 ('clear 30 sin', 'r 0.5 '),
 ('clear rad 1 sin deg', 'r 0.8414709848078965'),
 ('clear 100 ctof', 'r 212 '),
 ('clear pi', 'r 3.141592653589793  h 400921FB54442D18'),
 ('clear 17 5 mod', 'u 2 '),
 ('clear 17 5 swap -', 'd -12 '),
 ('clear 5 dup *', 'u 25 '),
 ('clear 1 2 + undo', 'u 2 '),
 ('clear 1 2 3 + again', 'u 6 '),
 ('clear $F0 $3C and', 'h 0030 '),
 ('clear 1 shl shl', 'u 4 '),
 ('clear 8bit 255 1 + 16bit', 'h 0000 '),
 ('clear 8bit 300 16bit', 'r 300 '),
 ('clear $8000 peek', 'h 00'),
 ('clear 170 fact', 'r 7.257415615307999E306'),
 ('clear $3E05 inst', 'i LD A,05'),
 ('clear 3 fixed', 'q 0.0117'),
 ('hex', 'h 0003 '),
 ('clear 1 0 /', '? Err'),
 ('clear 1.5 2 and', '? no rEAL'),
 ('clear 1e400', '? too biG'),
 ('clear $12345', '? too biG'),
 ('clear frobnicate', '? frobnicate'),
 ('clear 1 2 3 .s', '0: 0003h  3'),
 ('clear', 'empty'),
 ('arith.', 'Add  Sub  Prod  div  rESt  nEG  AbS  inC  dEC  JrEL'),
 ('temp.', 'C to F  F to C'),
 ('clear 7 conv.real', 'r 7 '),
 ('?', 'AritH.  LoGiC.'),
 ('help root', 'root'),
 ('help.stach', '16 nuMbErS'),
]
bad = 0
out = session([c[0] for c in checks])
# what follows each line typed, up to the next prompt
got = {}; cur = None
for l in out:
    if '> ' in l[:5] and l.split('> ', 1)[0].isdigit():
        cur = l.split('> ', 1)[1]; got[cur] = []
    elif cur is not None: got[cur].append(l)
for line, want in checks:
    g = ' / '.join(got.get(line, ['(nothing)']))
    ok = want in g + ' '
    if not ok: bad += 1
    print('%-34s %s%s' % (line, g[:110], '' if ok else '   WANT ' + want))
print('bad', bad, ' lowest stack %04X' % low[0])
