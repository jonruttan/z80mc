# test_core.py - add, subtract, multiply, divide, compare, whole part, against Python's
# double precision.  The four sums are to be the same to the last bit.
import struct, random, math
from rig import machine, sy, ulps, put as _put, get as _get, put32, get32
z = machine()
def put(a, x): _put(z, a, x)
def get(a): return _get(z, a)
def op2(name, x, y):
    z.m[sy['FERR']] = 0
    put(sy['ARG1'], x); put(sy['ARG2'], y)
    z.sethl(sy['ARG1']); z.call(sy['FUNPA'])
    z.sethl(sy['ARG2']); z.call(sy['FUNPB'])
    z.call(sy[name])
    z.sethl(sy['RES']); z.call(sy['FPACK'])
    return get(sy['RES']), z.m[sy['FERR']]
random.seed(1)
TINY = 2.2250738585072014e-308
def rnd():
    k = random.random()
    if k < .1: return float(random.randint(-1000, 1000))
    if k < .2: return 0.0
    if k < .3: return struct.unpack('<d', struct.pack('<Q', random.getrandbits(64)))[0]     # any bits at all
    return random.uniform(-1, 1) * 10 ** random.uniform(-12, 12)
def ok(x): return x == 0 or (math.isfinite(x) and abs(x) >= TINY)
def arg():
    while True:
        x = rnd()
        if ok(x): return x
bad = {}; worst = {}; n = {}
for name, fn in (('FADD', lambda a, b: a + b), ('FSUB', lambda a, b: a - b), ('FMUL', lambda a, b: a * b), ('FDIV', lambda a, b: a / b if b else None)):
    for i in range(3000):
        x, y = arg(), arg()
        if i % 7 == 0 and y:
            y = x * random.choice([1, -1, 1.0000000000000002, -0.9999999999999999, 2, 0.5])     # nearly alike
            if not ok(y): continue
        if i % 11 == 0: x = float(random.getrandbits(53)); y = float(random.getrandbits(53)) * random.choice([1, -1, 0.5, 2 ** -53])    # halves to round
        got, err = op2(name, x, y)
        try: want = fn(x, y)
        except OverflowError: want = math.inf
        if want is None or math.isinf(want):
            if not err: bad.setdefault(name, []).append((x, y, got, 'no err'))
            continue
        if want != 0 and abs(want) < TINY:        # under the smallest: 0 here
            if got != 0: bad.setdefault(name, []).append((x, y, got, 'not 0'))
            continue
        n[name] = n.get(name, 0) + 1
        u = ulps(got, want)
        worst[name] = max(worst.get(name, 0), u)
        if u or err: bad.setdefault(name, []).append((x, y, got, want, err))
print('sums', n, 'worst ulps', worst)
for k, v in bad.items(): print(k, len(v), v[:4])
# compare
for i in range(2000):
    x, y = arg(), arg()
    if i % 5 == 0: y = x
    put(sy['ARG1'], x); put(sy['ARG2'], y)
    z.sethl(sy['ARG1']); z.call(sy['FUNPA']); z.sethl(sy['ARG2']); z.call(sy['FUNPB']); z.call(sy['FCMP'])
    zf, cf = bool(z.f & 0x40), bool(z.f & 1)
    if zf != (x == y) or (x != y and cf != (x < y)): print('FCMP bad', x, y, zf, cf); break
else: print('FCMP ok')
# int
for i in range(2000):
    x = arg()
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FUNPA']); z.call(sy['FINT']); z.sethl(sy['RES']); z.call(sy['FPACK'])
    if get(sy['RES']) != float(math.trunc(x)): print('FINT bad', x, get(sy['RES'])); break
else: print('FINT ok')
for v in (0, 1, 2, 255, 256, 12345, 65535):
    z.sethl(v); z.call(sy['FLT16']); z.sethl(sy['RES']); z.call(sy['FPACK'])
    assert get(sy['RES']) == float(v), (v, get(sy['RES']))
print('FLT16 ok')
# to a single and back
f32 = lambda x: struct.unpack('<f', struct.pack('<f', x))[0]
nb = 0
for i in range(3000):
    x = random.uniform(-1, 1) * 10 ** random.uniform(-30, 30)
    if i % 9 == 0: x = float(random.getrandbits(24) * 2 + 1) * 2.0 ** random.randint(-60, 60)     # a half to round
    z.m[sy['FERR']] = 0
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FUNPA']); z.sethl(sy['RES']); z.call(sy['FPACKS'])
    g = get32(z, sy['RES'])
    if g != f32(x): nb += 1; print('FPACKS', x, g, f32(x))
    z.sethl(sy['RES']); z.call(sy['FUNPS']); z.sethl(sy['ARG2']); z.call(sy['FPACK'])
    if get(sy['ARG2']) != g: nb += 1; print('FUNPS', g, get(sy['ARG2']))
    if nb > 5: break
for x, e in ((1e39, 1), (-1e39, 1), (1e-46, 0), (0.0, 0), (3.4028234e38, 0), (3.4028236e38, 1)):
    z.m[sy['FERR']] = 0
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FUNPA']); z.sethl(sy['RES']); z.call(sy['FPACKS'])
    if z.m[sy['FERR']] != e: nb += 1; print('FPACKS err', x, z.m[sy['FERR']], get32(z, sy['RES']))
print('single bad', nb)
