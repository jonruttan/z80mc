# ref.py - the functions to 60 digits, with Python's decimal, to test against: the
# C library's own are not always right to the last place.  Each takes and gives a
# float, the answer rounded once.
from decimal import Decimal as D, getcontext
getcontext().prec = 70

def _atan_inv(n):
    x = D(1) / n; s = x; t = x; k = 1
    while abs(t) > D(10) ** -68:
        t = -t / (n * n); k += 2; s += t / k
    return s
PI = 16 * _atan_inv(5) - 4 * _atan_inv(239)

def _sincos(x):
    x = D(x) % (2 * PI)
    s = D(0); c = D(0); t = D(1); k = 0
    while abs(t) > D(10) ** -66 or k < 4:
        if k % 2 == 0: c += t if k % 4 == 0 else -t
        else: s += t if k % 4 == 1 else -t
        k += 1; t = t * x / k
    return s, c
def _atan(x):
    x = D(x)
    if x < 0: return -_atan(-x)
    if x > 1: return PI / 2 - _atan(1 / x)
    n = 0
    while x > D('0.1'):                       # halve the angle
        x = x / (1 + (1 + x * x).sqrt()); n += 1
    s = x; t = x; k = 1
    while abs(t) > D(10) ** -68:
        t = -t * x * x; k += 2; s += t / k
    return s * 2 ** n
def sqrt(x): return float(D(x).sqrt())
def ln(x): return float(D(x).ln())
def log10(x): return float(D(x).log10())
def exp(x): return float(D(x).exp())
def alog(x): return float((D(x) * D(10).ln()).exp())
def sin(x): return float(_sincos(x)[0])
def cos(x): return float(_sincos(x)[1])
def tan(x): s, c = _sincos(x); return float(s / c)
def atan(x): return float(_atan(x))
def asin(x):
    x = D(x)
    if abs(x) == 1: return float(x * PI / 2)
    return float(_atan(x / (1 - x * x).sqrt()))
def acos(x):
    x = D(x)
    if abs(x) == 1: return float(PI / 2 - x * PI / 2)
    return float(PI / 2 - _atan(x / (1 - x * x).sqrt()))
def pow(y, x):
    if x == int(x) and abs(x) < 2000: return float(D(y) ** int(x))
    return float((D(x) * D(y).ln()).exp())
