# consts.py - prints real.asm's constants and series, as its last section has them
import struct, math
def R(x): return 'DB\t' + ','.join('0%02XH' % b for b in struct.pack('<f', x))
consts = [
 ('F_ONE', 1.0, '1'), ('F_HALF', 0.5, ''), ('F_TEN', 10.0, ''), ('F_1E6', 1e6, ''), ('F_1E7', 1e7, ''),
 ('F_88', 88.0, 'E to: past this is too big, or 0'),
 ('F_LN2', math.log(2), 'ln 2'), ('F_RLN2', 1/math.log(2), '1 / ln 2'),
 ('F_LN10', math.log(10), ''), ('F_RLN10', 1/math.log(10), ''),
 ('F_PI', math.pi, ''), ('F_PIH', math.pi/2, 'a right angle'), ('F_PI6', math.pi/6, ''), ('F_2PI', 2/math.pi, '2 / pi'),
 ('F_RT3', math.sqrt(3), ''), ('F_T15', math.tan(math.pi/12), 'tan 15 degrees'),
 ('F_D2R', math.pi/180, 'degrees to radians'), ('F_R2D', 180/math.pi, ''),
]
out = []
out.append(';----------------------------------------------------------------------\n; Constants.\n')
for n, v, c in consts:
    out.append('%s\t\t%s%s' % (n, R(v), ('\t;' + c) if c else ''))
out.append('; ln 2 and a right angle in two parts, the first exact in few bits, so\n; that taking a multiple away loses nothing.')
c1 = 0.693359375; out.append('F_LN2A\t\t%s\n\t\t%s' % (R(c1), R(math.log(2) - c1)))
out.append('F_R90\t\t%s\nF_90A\t\t%s\n\t\t%s' % (R(1/90), R(90.0), R(0.0)))
p1 = 1.5703125; out.append('F_PIHA\t\t%s\n\t\t%s' % (R(p1), R(math.pi/2 - p1)))
def poly(name, cs, note):
    out.append('; %s' % note)
    out.append('%s\t\tDB\t%d' % (name, len(cs)))
    for c in cs: out.append('\t\t' + R(c))
poly('P_LN', [1/9, 1/7, 1/5, 1/3, 1.0], 'ln: 2z(1 + z2/3 + z4/5 ...), in z squared')
poly('P_EXP', [1/math.factorial(k) for k in range(8, -1, -1)], 'e to the r, in r')
poly('P_SIN', [1/362880, -1/5040, 1/120, -1/6, 1.0], 'sin r / r, in r squared')
poly('P_COS', [-1/3628800, 1/40320, -1/720, 1/24, -0.5, 1.0], 'cos r, in r squared')
poly('P_ATAN', [1/13, -1/11, 1/9, -1/7, 1/5, -1/3, 1.0], 'atan x / x, in x squared')
out.append('; Powers of ten as reals, 1 to 10 000 000.\nF_P10\t\t' + '\n\t\t'.join(R(10.0 ** k) for k in range(8)))
out.append('; Powers of ten, four bytes each, for the digits.')
out.append('FPW10\t\t' + '\n\t\t'.join('DB\t' + ','.join('0%02XH' % b for b in struct.pack('<I', 10**k)) for k in range(9, -1, -1)))
print('\n'.join(out))
