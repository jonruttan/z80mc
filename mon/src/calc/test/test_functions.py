# test_functions.py - the functions and decimal in and out, against Python's
import struct, random, math
from rig import machine, sy, f32, ulps, put as _put, get as _get
z = machine()
def put(a, x): _put(z, a, x)
def get(a): return _get(z, a)
def fn(name, x, y=None):
    z.m[sy['FERR']] = 0
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FLDA'])
    if y is not None: put(sy['ARG2'], y); z.sethl(sy['ARG2']); z.call(sy['FLDB'])
    n = z.call(sy[name])
    z.sethl(sy['RES']); z.call(sy['FSTA'])
    return get(sy['RES']), z.m[sy['FERR']], n
random.seed(2)
tests = [
 ('FSQRT', math.sqrt, lambda: f32(10 ** random.uniform(-20, 20))),
 ('FLN', math.log, lambda: f32(10 ** random.uniform(-20, 20))),
 ('FLN', math.log, lambda: f32(random.uniform(0.5, 2))),
 ('FLOG', math.log10, lambda: f32(10 ** random.uniform(-20, 20))),
 ('FEXP', math.exp, lambda: f32(random.uniform(-80, 80))),
 ('FEXP', math.exp, lambda: f32(random.uniform(-1, 1))),
 ('FALOG', lambda x: 10 ** x, lambda: f32(random.uniform(-30, 30))),
 ('FSIN', math.sin, lambda: f32(random.uniform(-7, 7))),
 ('FCOS', math.cos, lambda: f32(random.uniform(-7, 7))),
 ('FSIN', math.sin, lambda: f32(random.uniform(-300, 300))),
 ('FTAN', math.tan, lambda: f32(random.uniform(-1.5, 1.5))),
 ('FATAN', math.atan, lambda: f32(random.uniform(-1, 1) * 10 ** random.uniform(-3, 4))),
 ('FASIN', math.asin, lambda: f32(random.uniform(-1, 1))),
 ('FACOS', math.acos, lambda: f32(random.uniform(-1, 1))),
 ('FFRAC', lambda x: math.fmod(x, 1), lambda: f32(random.uniform(-1000, 1000))),
]
for name, ref, gen in tests:
    worst = 0; wx = None; errs = 0; steps = 0
    for i in range(400):
        x = gen()
        got, err, n = fn(name, x); steps = max(steps, n)
        want = f32(ref(x))
        if err: errs += 1; continue
        if abs(want) < 1e-6 and abs(got - want) < 1e-7: u = 0     # near a zero crossing: absolute
        else: u = ulps(got, want)
        if u > worst: worst, wx = u, (x, got, want)
    print('%-6s worst %5d ulps %s errs %d, %d instr' % (name, worst, wx if worst > 2 else '', errs, steps))
for x in (0, 1, 2, 5, 10, 20, 34):
    got, err, n = fn('FFACT', float(x)); print('fact', x, got, f32(math.factorial(x)), err)
print('fact 35', fn('FFACT', 35.0)[1], 'fact 2.5', fn('FFACT', 2.5)[1], 'ln 0', fn('FLN', 0.0)[1], 'sqrt -1', fn('FSQRT', -1.0)[1], 'asin 2', fn('FASIN', 2.0)[1], 'exp 100', fn('FEXP', 100.0)[1], 'exp -100', fn('FEXP', -100.0)[:2])
for y, x in ((2, 10), (2.5, 4), (10, -3), (0, 0), (0, 2), (9, 0.5)):
    print('pow', y, x, fn('FPOW', float(y), float(x))[:2], f32(y ** x))
for y, x in ((17, 5), (-17, 5), (7.5, 2), (1e6, 7)):
    print('rem', y, x, fn('FREM', float(y), float(x))[:2], math.fmod(y, x))
print('asin 1', fn('FASIN', 1.0)[:2], 'asin -1', fn('FASIN', -1.0)[:2], 'sin 0', fn('FSIN', 0.0)[:2], 'cos 0', fn('FCOS', 0.0)[:2], 'exp 0', fn('FEXP', 0.0)[:2], 'ln 1', fn('FLN', 1.0)[:2])
# decimal out
def out(x):
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FLDA']); z.setde(sy['FBUF']); z.call(sy['FOUT'])
    b = bytes(z.m[sy['FBUF']:sy['FBUF'] + 20]); return b[:b.index(0)].decode()
for x in (0, 1, -1, 3.14159265, 100, 1234567, 12345678, 0.5, 0.001, 0.000123, 1.5e-3, 1e10, 6.02e23, -2.5e-10, 299792458, 0.1, 1/3, 9999999.5, 123.456, 65535, 1e-38, 3.4e38, 0.007, 1000000, 10000000):
    print(repr(x), '->', out(x), end=' | ')
print()
bad = 0
for i in range(3000):
    x = f32(random.uniform(-1, 1) * 10 ** random.uniform(-37, 38)); s = out(x)
    if abs(float(s) - x) > abs(x) * 6e-7: bad += 1; print('OUT', x, s)
    if bad > 5: break
print('out bad', bad)
# decimal in
def inp(s):
    z.m[sy['FERR']] = 0
    b = s.encode() + b'\0'; z.m[sy['FBUF']:sy['FBUF'] + len(b)] = b
    z.sethl(sy['FBUF']); z.call(sy['FIN']); z.sethl(sy['RES']); z.call(sy['FSTA']); return get(sy['RES']), z.m[sy['FERR']]
bad = 0
for s in ('0', '1', '-1', '3.14159265', '.5', '1.5E-3', '1E10', '6.02E23', '-2.5E-10', '299792458', '0.1', '123.456', '1E', '5.', '-', '', '1E38', '1E39', '1E-37', '000.001', '4294967295'.replace('4294967295', '999999999')):
    g, e = inp(s)
    try: w = f32(float(s if s not in ('1E', '-', '') else (s + '0')))
    except Exception: w = None
    print(s, g, e, '' if w is None or ulps(g, w) <= 1 else 'WANT %r' % w, end=' | ')
print()
for i in range(3000):
    x = f32(random.uniform(-1, 1) * 10 ** random.uniform(-30, 30))
    m, e = ('%.6e' % x).split('e'); s = m + 'E' + str(int(e))
    g, er = inp(s); w = f32(float(s))
    if ulps(g, w) > 1 or er: bad += 1; print('IN', s, g, w)
    if bad > 5: break
print('in bad', bad)
