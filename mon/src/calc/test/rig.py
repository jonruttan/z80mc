# rig.py - what the tests share: real.asm's routines and variables as float.asm
# lays them out, and reals in and out of the simulated machine.
import struct
from z80sim import Z80

NAMES = ['FLDA', 'FLDB', 'FSTA', 'FADD', 'FSUB', 'FMUL', 'FDIV', 'FCMP', 'FINT', 'FLT16', 'FSQRT', 'FLN', 'FLOG', 'FEXP', 'FALOG', 'FPOW', 'FFACT', 'FFRAC', 'FREM', 'FSIN', 'FCOS', 'FTAN', 'FATAN', 'FASIN', 'FACOS', 'FOUT', 'FIN', 'FOUTN']
VARS = [('FA', 6), ('FB', 6), ('FPR', 5), ('FE16', 2), ('FERR', 1), ('FT1', 4), ('FT2', 4), ('FT3', 4), ('FT4', 4), ('FT5', 4), ('FK', 2), ('FFLG', 1), ('FDEXP', 1), ('FDIG', 10), ('FDEG', 1), ('FND', 1), ('FBUF', 24), ('ARG1', 4), ('ARG2', 4), ('RES', 4)]

sy = {n: 0x8000 + 3 * i for i, n in enumerate(NAMES)}
a = 0xC000
for n, l in VARS:
    sy[n] = a
    a += l


def machine(hexfile='float.hex'):
    z = Z80()
    z.load_hex(hexfile)
    return z


def f32(x): return struct.unpack('<f', struct.pack('<f', x))[0]
def put(z, a, x): z.m[a:a + 4] = struct.pack('<f', x)
def get(z, a): return struct.unpack('<f', bytes(z.m[a:a + 4]))[0]


def ulps(a, b):
    """how many last places apart two singles are"""
    if a == b: return 0
    ia = struct.unpack('<i', struct.pack('<f', a))[0]; ib = struct.unpack('<i', struct.pack('<f', b))[0]
    if (ia < 0) != (ib < 0): return 9999 if abs(a - b) > 1e-30 else 0
    return abs(ia - ib)
