# test_calc.py - the calculator whole: keys in on the serial line, the display out.
# It prints what the display said; read it against what the sums should be.
from runcalc import run
TOP = ['AritH', 'LoGiC', 'SHiFt', 'bit', 'StAC', 'bASE', 'Conv', 'PEEh', 'CArrY', 'dbL', 'bLoc', 'ConSt', 'SCi', 'SEt', 'HELP']
def nav(*path):
    k = ['/5', '4', '4', '4'] + ['8'] * 14        # the tree opens where it was left: back to its top
    for i, p in enumerate(path):
        n = TOP.index(p) if i == 0 else p
        k += ['2'] * n + ['\r']
    return k
REAL = ['/8']               # from h to the r line: one back
# the reals' keys: F the point, E the sign, E twice the exponent.  The sums below
# are written with . for the point, - for the sign and e for the exponent.
NEW = {'d': ['f'], 'c': ['e'], 'e': ['e', 'e']}
def t(name, keys, show=3):
    keys = [n for k in keys for n in NEW.get(k, [k])]
    out = run('../calc.hex', keys)
    # a line is what shows, then the six lamps; one that slides is there whole
    print('%-22s %s' % (name, ' | '.join(l[:-7].rstrip() + (l[-7:] if '*' in l[-6:] else '') for l in out[-show:])))
SCI = lambda i: nav('SCi', i)
t('sin 30', REAL + ['3', '0'] + SCI(0))
t('cos 60', REAL + ['6', '0'] + SCI(1))
t('tan 45', REAL + ['4', '5'] + SCI(2))
t('asin .5', REAL + ['d', '5'] + SCI(3))
t('root 2 + slide', REAL + ['2'] + SCI(6) + ['/6', '/6', '/6'], 4)
t('2 raise 10', REAL + ['2', '\r', '1', '0'] + SCI(9))
t('e to 1, ln', REAL + ['1'] + SCI(12) + SCI(10), 4)
t('log 1000', REAL + ['1', '0', '0', '0'] + SCI(11))
t('10 to 3', REAL + ['3'] + SCI(13))
t('5 fact', REAL + ['5'] + SCI(14))
t('frac 2.75', REAL + ['2', 'd', '7', '5'] + SCI(15))
t('recip 8', REAL + ['8'] + SCI(8))
t('pi', nav('ConSt', 0, 0) + ['/6'])
t('c light', nav('ConSt', 1, 0) + ['/6', '/6', '/6'], 2)
t('e chg', nav('ConSt', 1, 2) + ['/6', '/6'], 3)
t('word 10h + .5', ['1', '0', '\r'] + REAL + ['d', '5'] + nav('AritH', 0))
t('16.5 int, real', REAL + ['1', '6', 'd', '5'] + nav('Conv', 0) + nav('Conv', 1), 6)
t('1.5E-3', REAL + ['1', 'd', '5', 'e', 'c', '3', '\r'], 3)
t('2.5E10', REAL + ['2', 'd', '5', 'e', '1', '0', '\r'], 2)
t('1 / 0', REAL + ['1', '\r', '0'] + nav('AritH', 3))
t('real And', REAL + ['1', '\r', '2'] + nav('LoGiC', 0))
t('100 C to F', REAL + ['1', '0', '0'] + nav('Conv', 3, 0))
t('rad: sin 1', nav('SEt', 1, 1) + REAL + ['1'] + SCI(0))
t('1 bits / float', REAL + ['1'] + nav('Conv', 7, 0) + ['/2'] + nav('Conv', 7, 1), 5)
t('-5 abs neg', REAL + ['5', 'c', '\r'] + nav('AritH', 6) + nav('AritH', 5), 4)
t('12345678', REAL + list('12345678') + ['\r', '/6', '/6', '/6'], 4)
t('rub', REAL + ['1', 'd', '5', '/4', '/4', '/4', '7', '\r'], 6)
t('look', REAL + ['1', 'd', '5', '\r', '2'] + nav('StAC', 0) + ['2', '2', '\r'], 4)
t('undo', REAL + ['9'] + SCI(6) + ['/3'], 3)
t('enter dup + add', REAL + ['2', 'd', '5', '\r'] + nav('AritH', 0))
t('typing on real h', REAL + ['7', '\r', '/8', 'a', 'b', '\r'], 4)
t('cp 1 2', REAL + ['1', '\r', '2'] + nav('CArrY', 2) + ['/8', '/8'], 2)
t('baud 9600', REAL + list('9600') + nav('Conv', 5, 2))
t('8 bit + real', nav('SEt', 0, 1) + REAL + ['1', 'd', '5', '\r', '2'] + nav('AritH', 2))
t('300 int in 8 bit', nav('SEt', 0, 1) + REAL + list('300') + nav('Conv', 0))
t('-1 int', REAL + ['1', 'c'] + nav('Conv', 0), 2)
t('word d -2 to real', ['/2'] * 4 + ['2'] + nav('AritH', 5) + nav('Conv', 1), 2)
t('17 rest 5', REAL + ['1', '7', '\r', '5'] + nav('AritH', 4))
t('help on r', REAL + ['?', '2', '2'], 3)
print('----')
t('tan 45, 135, 60', REAL + ['4', '5'] + SCI(2) + list('135') + SCI(2) + list('60') + SCI(2), 9)
t('hex on real h', REAL + ['7', '\r', '/2', 'a', 'b', '\r', '/2'], 5)
t('word root', ['1', '0'] + SCI(6))
t('last, roll, swap, drop', REAL + ['1', 'd', '5', '\r', '4'] + nav('AritH', 0) + nav('StAC', 4) + nav('StAC', 3) + nav('StAC', 1) + nav('StAC', 2), 12)
t('record x2', REAL + ['3', '/9'] + SCI(7) + ['/9', '/a', '/a'], 5)
t('again root', REAL + list('65536') + SCI(6) + ['/a', '/a', '/a'], 4)
t('size 8 keeps reals', REAL + ['1', 'd', '5', '\r'] + nav('SEt', 0, 1) + nav('SEt', 0, 0), 2)
t('E limits', REAL + list('1e309') + ['\r'], 4)
t('sixteen digits', REAL + list('12345678901234567') + ['\r', '/6', '/6'], 5)
t('-0.5 typed', REAL + ['d', 'c', '5', '\r'], 4)
t('sqrt -1', REAL + ['1', 'c'] + SCI(6), 2)
t('deg menu opens', nav('SEt', 1, 1) + ['/5'] + ['2'] * 13 + ['\r', '2', '\r'], 2)
t('F+B clears real', REAL + ['5', '\r', '/b', '/b'], 4)
t('7 digits small', REAL + list('d000123') + ['\r'], 2)
t('1e6 x 1e6', REAL + list('1e6') + ['\r'] + nav('AritH', 2), 2)
t('0.1 + 0.2', REAL + list('d1') + ['\r'] + list('d2') + ['a'], 2)
t('1 / 3, slid', REAL + ['1', '\r', '3'] + nav('AritH', 3) + ['/6'] * 12, 4)
t('1 as bytes', REAL + ['1', '\r', '/2'] + ['/6'] * 11, 4)
t('1e12, slid', REAL + list('1e12') + ['\r', '/6', '/6', '/4', '/4'], 5)
t('170 fact', REAL + list('170') + SCI(14) + ['/6'] * 3, 4)
t('pi as a single', nav('ConSt', 0, 0) + nav('Conv', 7, 0) + nav('Conv', 7, 1) + ['/6'] * 4, 6)
