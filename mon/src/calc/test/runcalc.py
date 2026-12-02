# runcalc.py HEX "keys..." : run the calculator on the host; keys as the serial line takes them
# (0-9 a-f, /x = F+x, \r, ?), a space between presses.  Prints what the display mirror says.
# runcalc.py HEX -l "line" ... : the terminal's lines, as term.asm takes them; prints what it writes.
import sys
from z80sim import Z80, FC, FZ

def run(hexfile, keys, loops_per_key=40, quiet=False, lines=False):
    if not lines: keys = ['\t'] + list(keys)      # Tab: the terminal takes keys, not lines
    z = Z80()
    start = z.load_hex(hexfile)
    q = []; out = []; state = {'n': 0, 'k': list(keys)}
    def put(z): out.append(chr(z.a & 127))
    def inch(z):
        state['n'] += 1
        t = (z.rd16(0xFFF0) + 20) & 0xFFFF; z.wr16(0xFFF0, t)      # the clock moves on
        if not q and state['k'] and state['n'] % loops_per_key == 0:
            q.extend(state['k'].pop(0))
        if q:
            z.a = ord(q.pop(0)); z.f &= ~FC
        else:
            z.f |= FC
    def key(z): z.a = 0; z.f |= FZ
    z.traps = {0x0045: put, 0x0051: inch, 0x00B9: key, 0x00BC: lambda z: None}
    z.sp = 0xFB00; z.pc = start
    idle = 0
    while idle < loops_per_key * 6:
        n0 = state['n']
        while state['n'] == n0: z.step()
        idle = idle + 1 if not state['k'] and not q else 0
    text = ''.join(out)
    return [l for l in text.replace('\r', '').split('\n') if l]

if __name__ == '__main__':
    if sys.argv[2] == '-l':
        keys = [c for line in sys.argv[3:] for c in line + '\r']
        for l in run(sys.argv[1], keys, loops_per_key=6, lines=True): print(l)
    else:
        keys = sys.argv[2].replace('\\r', '\r').split(' ')
        for l in run(sys.argv[1], keys): print(l)
