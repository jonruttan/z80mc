# test_functions.py - the functions and decimal in and out, against Python's doubles
import struct, random, math, sys
from rig import machine, sy, ulps, put as _put, get as _get
import ref
from decimal import Decimal, ROUND_HALF_UP, ROUND_HALF_EVEN
z = machine()
N = int(sys.argv[1]) if len(sys.argv) > 1 else 150
def put(a, x): _put(z, a, x)
def get(a): return _get(z, a)
def fn(name, x, y=None):
    z.m[sy['FERR']] = 0
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FUNPA'])
    if y is not None: put(sy['ARG2'], y); z.sethl(sy['ARG2']); z.call(sy['FUNPB'])
    n = z.call(sy[name], limit=50_000_000)
    z.sethl(sy['RES']); z.call(sy['FPACK'])
    return get(sy['RES']), z.m[sy['FERR']], n
random.seed(2)
U = random.uniform
tests = [
 ('FSQRT', ref.sqrt, lambda: 10 ** U(-300, 300)),
 ('FSQRT', ref.sqrt, lambda: float(random.randint(1, 30000)) ** 2),
 ('FLN', ref.ln, lambda: 10 ** U(-300, 300)),
 ('FLN', ref.ln, lambda: U(0.5, 2)),
 ('FLOG', ref.log10, lambda: 10 ** U(-300, 300)),
 ('FEXP', ref.exp, lambda: U(-700, 700)),
 ('FEXP', ref.exp, lambda: U(-1, 1)),
 ('FALOG', ref.alog, lambda: U(-300, 300)),
 ('FSIN', ref.sin, lambda: U(-7, 7)),
 ('FCOS', ref.cos, lambda: U(-7, 7)),
 ('FSIN', ref.sin, lambda: U(-30000, 30000)),
 ('FTAN', ref.tan, lambda: U(-1.5, 1.5)),
 ('FATAN', ref.atan, lambda: U(-1, 1) * 10 ** U(-3, 4)),
 ('FASIN', ref.asin, lambda: U(-1, 1)),
 ('FACOS', ref.acos, lambda: U(-1, 1)),
 ('FFRAC', lambda x: math.fmod(x, 1), lambda: U(-1000, 1000)),
]
for name, reff, gen in tests:
    worst = 0; wx = None; errs = 0; steps = 0; off = 0
    for i in range(N):
        x = gen()
        got, err, n = fn(name, x); steps = max(steps, n)
        want = reff(x)
        if err: errs += 1; continue
        u = ulps(got, want)
        if u: off += 1
        if u > worst: worst, wx = u, (x, got, want)
    print('%-6s worst %3d ulps, %3d of %d not the same %s errs %d, %d instr' % (name, worst, off, N, wx if worst > 1 else '', errs, steps))
for x in (0, 1, 2, 5, 10, 20, 25, 100, 170):
    got, err, n = fn('FFACT', float(x)); print('fact', x, got, ulps(got, float(math.factorial(x))), err, end=' | ')
print()
print('fact 171', fn('FFACT', 171.0)[1], 'fact 2.5', fn('FFACT', 2.5)[1], 'ln 0', fn('FLN', 0.0)[1], 'sqrt -1', fn('FSQRT', -1.0)[1], 'asin 2', fn('FASIN', 2.0)[1], 'exp 710', fn('FEXP', 710.0)[1], 'exp -750', fn('FEXP', -750.0)[:2])
for y, x in ((2, 10), (2.5, 4), (10, -3), (0, 0), (0, 2), (9, 0.5), (2, 0.5), (1.0000001, 255), (10, 300), (3.7, 100.5), (-2, 3), (2, 1023)):
    g = fn('FPOW', float(y), float(x))
    print('pow', y, x, g[0], g[1], ulps(g[0], ref.pow(float(y), float(x))) if y else 0, end=' | ')
print()
for y, x in ((17, 5), (-17, 5), (7.5, 2), (1e6, 7)):
    print('rem', y, x, fn('FREM', float(y), float(x))[:2], math.fmod(y, x), end=' | ')
print()
print('asin 1', fn('FASIN', 1.0)[:2], 'asin -1', fn('FASIN', -1.0)[:2], 'sin 0', fn('FSIN', 0.0)[:2], 'cos 0', fn('FCOS', 0.0)[:2], 'exp 0', fn('FEXP', 0.0)[:2], 'ln 1', fn('FLN', 1.0)[:2], '10 to 3', fn('FALOG', 3.0)[:2], '10 to -2', fn('FALOG', -2.0)[:2])
z.m[sy['FDEG']] = 1
print('degrees: sin 30', fn('FSIN', 30.0)[:2], 'sin 180', fn('FSIN', 180.0)[:2], 'cos 60', fn('FCOS', 60.0)[:2], 'cos 90', fn('FCOS', 90.0)[:2], 'tan 45', fn('FTAN', 45.0)[:2], 'tan 90', fn('FTAN', 90.0)[1], 'sin 1e6', fn('FSIN', 1e6)[1])
z.m[sy['FDEG']] = 0
# decimal out
def out(x, n=None):
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FUNPA']); z.setde(sy['FBUF'])
    if n is None: z.call(sy['FOUT'], limit=50_000_000)
    else: z.a = n; z.call(sy['FOUTN'], limit=50_000_000)
    b = bytes(z.m[sy['FBUF']:sy['FBUF'] + 32]); return b[:b.index(0)].decode()
for x in (0, 1, -1, math.pi, 100, 1234567, 12345678, 0.5, 0.001, 0.000123, 1.5e-3, 1e10, 6.02e23, -2.5e-10, 299792458, 0.1, 1/3, 2/3, 9999999.5, 123.456, 65535, 1e-300, 1.7976931348623157e308, 2.2250738585072014e-308, 0.007, 1e15, 1e16, 1e17, 9007199254740993, 0.3, 1e100, 1e-100, 9999999999999999.0, 0.09999999999999999):
    print(repr(x), '->', out(x), end=' | ')
print()
for x, n in ((1.4999999, 2), (1.4999999, 1), (9.9999, 3), (math.pi, 5), (2/3, 4), (1e21/3, 6), (0.999999, 3), (123456.789, 4)):
    print(repr(x), n, '->', out(x, n), end=' | ')
print()
bad = 0
for i in range(N * 4):
    x = U(-1, 1) * 10 ** U(-300, 300); s = out(x)
    q = Decimal(1).scaleb(Decimal(x).adjusted() - 15)          # sixteen digits, a half going up or to the even one
    if Decimal(s) not in (Decimal(x).quantize(q, ROUND_HALF_UP), Decimal(x).quantize(q, ROUND_HALF_EVEN)): bad += 1; print('OUT', repr(x), s, '%.15e' % x)
    if bad > 5: break
print('out bad', bad)
# decimal in
def inp(s):
    z.m[sy['FERR']] = 0
    b = s.encode() + b'\0'; z.m[sy['FBUF']:sy['FBUF'] + len(b)] = b
    z.sethl(sy['FBUF']); z.call(sy['FIN'], limit=50_000_000); z.sethl(sy['RES']); z.call(sy['FPACK']); return get(sy['RES']), z.m[sy['FERR']]
bad = 0
for s in ('0', '1', '-1', '3.14159265358979', '.5', '1.5E-3', '1E10', '6.02E23', '-2.5E-10', '299792458', '0.1', '123.456', '1E', '5.', '-', '', '1E308', '1E309', '1.8E308', '1E-307', '1E-320', '000.001', '9999999999999999', '1234567890123456', '0.3', '1E22', '1E23', '9007199254740993'):
    g, e = inp(s)
    try: w = float(s if s not in ('1E', '-', '') else (s + '0'))
    except Exception: w = None
    print(s, g, e, '' if w is None or math.isinf(w) or abs(w) < 2.3e-308 or g == w else 'WANT %r' % w, end=' | ')
print()
off = 0
for i in range(N * 4):
    x = U(-1, 1) * 10 ** U(-300, 300)
    m, e = ('%.15e' % x).split('e'); s = m + 'E' + str(int(e))
    g, er = inp(s); w = float(s)
    if g != w: off += 1
    if ulps(g, w) > 1 or er: bad += 1; print('IN', s, g, w)
    if bad > 5: break
print('in bad', bad, 'not the same', off, 'of', N * 4)
