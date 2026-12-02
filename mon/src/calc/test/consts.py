# consts.py - prints real.asm's constants and series, as its last section has
# them, and realmod.asm's (with "mod").  A constant is an accumulator: a 64-bit
# mantissa low byte first, the exponent as IEEE has it (two bytes), the sign.
import sys
from fractions import Fraction as Fr
from decimal import Decimal as D, getcontext
from math import factorial
getcontext().prec = 60

def pi():
    # Machin: pi = 16 atan(1/5) - 4 atan(1/239)
    def atan_inv(n):
        x = D(1) / n; s = x; t = x; k = 1
        while abs(t) > D(10) ** -58:
            t = -t / (n * n); k += 2; s += t / k
        return s
    return 16 * atan_inv(5) - 4 * atan_inv(239)

PI = pi(); LN2 = D(2).ln(); LN10 = D(10).ln(); RT3 = D(3).sqrt(); E = D(1).exp()

def X(v):
    """the eleven bytes of v"""
    v = Fr(v)
    if v == 0: return 'DB\t' + ','.join(['000H'] * 11)
    s = 0x80 if v < 0 else 0; v = abs(v)
    e = v.numerator.bit_length() - v.denominator.bit_length()
    if Fr(2) ** e > v: e -= 1
    m = round(v / Fr(2) ** (e - 63))
    if m == 1 << 64: m >>= 1; e += 1
    b = list(m.to_bytes(8, 'little')) + list((e + 1023).to_bytes(2, 'little')) + [s]
    return 'DB\t' + ','.join('0%02XH' % x for x in b)

def top(v, bits):
    """v cut to its first so many bits"""
    v = Fr(v); e = v.numerator.bit_length() - v.denominator.bit_length()
    if Fr(2) ** e > v: e -= 1
    q = Fr(2) ** (e - bits + 1)
    return (v // q) * q

out = []
def const(n, v, c=''): out.append('%s\t%s%s%s' % (n, '' if len(n) > 7 else '\t', X(v), ('\t;' + c) if c else ''))
def poly(name, cs, note):
    out.append('; %s' % note)
    out.append('%s\t\tDB\t%d' % (name, len(cs)))
    for c in cs: out.append('\t\t' + X(c))

if len(sys.argv) > 1 and sys.argv[1] == 'mod':
    out.append('; Reals the lists above push, and the conversions use.')
    for n, v in (('RC_E', E), ('RC_RT2', D(2).sqrt()), ('RC_PHI', (1 + D(5).sqrt()) / 2),
                 ('RC_C', 299792458), ('RC_G', Fr('9.80665')), ('RC_Q', Fr('1.602176634e-19')),
                 ('RC_CLOC', 4000000), ('RC_TICMS', Fr('1.024')), ('RC_1P8', Fr('1.8')), ('RC_32', 32),
                 ('RC_2P54', Fr('2.54')), ('RC_QTR', Fr(1, 4))):
        const(n, v)
    print('\n'.join(out)); sys.exit()

out.append(';----------------------------------------------------------------------\n; Constants.  consts.py (test/) prints these.\n')
const('F_ONE', 1, '1'); const('F_HALF', Fr(1, 2)); const('F_TEN', 10); const('F_1E6', 10 ** 6)
const('F_EMAX', D(2).ln() * 1024, 'E to: past this is too big, or 0')
const('F_LN2', LN2, 'ln 2'); const('F_RLN2', 1 / LN2, '1 / ln 2')
const('F_LN10', LN10); const('F_RLN10', 1 / LN10)
const('F_PI', PI); const('F_PIH', PI / 2, 'a right angle'); const('F_PI6', PI / 6); const('F_2PI', 2 / PI, '2 / pi')
const('F_RT3', RT3); const('F_T15', 2 - RT3, 'tan 15 degrees')
const('F_D2R', PI / 180, 'degrees to radians'); const('F_R2D', 180 / PI)
out.append('; ln 2 and a right angle in two parts, the first exact in 32 bits, so\n; that taking a multiple away loses nothing.')
c1 = top(LN2, 32); out.append('F_LN2A\t\t%s\n\t\t%s' % (X(c1), X(Fr(LN2) - c1)))
out.append('F_R90\t\t%s\nF_90A\t\t%s\n\t\t%s' % (X(Fr(1, 90)), X(90), X(0)))
p1 = top(PI / 2, 32); out.append('F_PIHA\t\t%s\n\t\t%s' % (X(p1), X(Fr(PI / 2) - p1)))
poly('P_LN', [Fr(1, 2 * i + 1) for i in range(12, -1, -1)], 'ln: 2z(1 + z2/3 + z4/5 ...), in z squared')
poly('P_EXP', [Fr(1, factorial(k)) for k in range(16, -1, -1)], 'e to the r, in r')
poly('P_SIN', [Fr((-1) ** n, factorial(2 * n + 1)) for n in range(10, -1, -1)], 'sin r / r, in r squared')
poly('P_COS', [Fr((-1) ** n, factorial(2 * n)) for n in range(11, -1, -1)], 'cos r, in r squared')
poly('P_ATAN', [Fr((-1) ** n, 2 * n + 1) for n in range(18, -1, -1)], 'atan x / x, in x squared')
out.append('; Ten to the 1, 2, 4, 8 ... 256, for going up or down by any power.')
out.append('X_P10\t\t' + '\n\t\t'.join(X(10 ** (2 ** k)) for k in range(9)))
out.append('; What sixteen digits lie between.')
const('X_1E15', 10 ** 15); const('X_1E16', 10 ** 16)
out.append('; Powers of ten, eight bytes each, for the digits: 10 to the 16 down to 1.')
out.append('FPW10\t\t' + '\n\t\t'.join('DB\t' + ','.join('0%02XH' % b for b in (10 ** k).to_bytes(8, 'little')) for k in range(16, -1, -1)))
print('\n'.join(out))
