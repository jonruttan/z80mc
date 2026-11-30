# test_core.py - add, subtract, multiply, divide, compare, whole part, against Python's single precision
import struct, random, math
from rig import machine, sy, f32, ulps, put as _put, get as _get
z = machine()
def put(a, x): _put(z, a, x)
def get(a): return _get(z, a)
def op2(name, x, y):
    z.m[sy['FERR']] = 0
    put(sy['ARG1'], x); put(sy['ARG2'], y)
    z.sethl(sy['ARG1']); z.call(sy['FLDA'])
    z.sethl(sy['ARG2']); z.call(sy['FLDB'])
    z.call(sy[name])
    z.sethl(sy['RES']); z.call(sy['FSTA'])
    return get(sy['RES']), z.m[sy['FERR']]
random.seed(1)
def rnd():
    k = random.random()
    if k < .1: return float(random.randint(-1000, 1000))
    if k < .2: return 0.0
    return f32(random.uniform(-1, 1) * 10 ** random.uniform(-12, 12))
bad = {}; worst = {}
for name, fn in (('FADD', lambda a, b: a + b), ('FSUB', lambda a, b: a - b), ('FMUL', lambda a, b: a * b), ('FDIV', lambda a, b: a / b if b else None)):
    for i in range(3000):
        x, y = rnd(), rnd()
        if i % 7 == 0 and y: y = f32(x * random.choice([1, -1, 1.0000001, -0.9999999, 2, 0.5]))
        got, err = op2(name, x, y)
        want = fn(x, y)
        if want is None:
            if not err: bad.setdefault(name, []).append((x, y, got, 'no err'))
            continue
        want = f32(want)
        u = ulps(got, want)
        worst[name] = max(worst.get(name, 0), u)
        if u > 1 or err: bad.setdefault(name, []).append((x, y, got, want, err))
print('worst ulps', worst)
for k, v in bad.items(): print(k, len(v), v[:4])
# compare
for i in range(2000):
    x, y = rnd(), rnd()
    if i % 5 == 0: y = x
    put(sy['ARG1'], x); put(sy['ARG2'], y)
    z.sethl(sy['ARG1']); z.call(sy['FLDA']); z.sethl(sy['ARG2']); z.call(sy['FLDB']); z.call(sy['FCMP'])
    zf, cf = bool(z.f & 0x40), bool(z.f & 1)
    if zf != (x == y) or (x != y and cf != (x < y)): print('FCMP bad', x, y, zf, cf); break
else: print('FCMP ok')
# int
for i in range(2000):
    x = rnd()
    put(sy['ARG1'], x); z.sethl(sy['ARG1']); z.call(sy['FLDA']); z.call(sy['FINT']); z.sethl(sy['RES']); z.call(sy['FSTA'])
    if get(sy['RES']) != float(math.trunc(x)) and abs(x) < 2**31: print('FINT bad', x, get(sy['RES'])); break
else: print('FINT ok')
for v in (0, 1, 2, 255, 256, 12345, 65535):
    z.sethl(v); z.call(sy['FLT16']); z.sethl(sy['RES']); z.call(sy['FSTA'])
    assert get(sy['RES']) == float(v), (v, get(sy['RES']))
print('FLT16 ok')
