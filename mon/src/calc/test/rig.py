# rig.py - what the tests share: real.asm's routines and variables as float.asm
# lays them out, and reals in and out of the simulated machine.
import struct
from z80sim import Z80

NAMES = ['FUNPA', 'FUNPB', 'FPACK', 'FADD', 'FSUB', 'FMUL', 'FDIV', 'FCMP', 'FINT', 'FLT16', 'FSQRT', 'FLN', 'FLOG', 'FEXP', 'FALOG', 'FPOW', 'FFACT', 'FFRAC', 'FREM', 'FSIN', 'FCOS', 'FTAN', 'FATAN', 'FASIN', 'FACOS', 'FOUT', 'FIN', 'FOUTN', 'FUNPS', 'FPACKS']
VARS = [('FA', 11), ('FB', 11), ('FPR', 9), ('FE16', 2), ('FERR', 1), ('FSTK', 1), ('FCNT', 1), ('FSCF', 1), ('FT1', 11), ('FT2', 11), ('FT3', 11), ('FT4', 11), ('FT5', 11), ('FK', 2), ('FFLG', 1), ('FDEXP', 2), ('FDP', 2), ('FDIG', 17), ('FDW', 17), ('FDEG', 1), ('FND', 1), ('FSGN', 1), ('FFE', 1), ('FBUF', 32), ('ARG1', 8), ('ARG2', 8), ('RES', 8)]

sy = {n: 0x8000 + 3 * i for i, n in enumerate(NAMES)}
a = 0xC000
for n, l in VARS:
    sy[n] = a
    a += l


def machine(hexfile='float.hex'):
    z = Z80()
    z.load_hex(hexfile)
    return z


def put(z, a, x): z.m[a:a + 8] = struct.pack('<d', x)
def get(z, a): return struct.unpack('<d', bytes(z.m[a:a + 8]))[0]
def put32(z, a, x): z.m[a:a + 4] = struct.pack('<f', x)
def get32(z, a): return struct.unpack('<f', bytes(z.m[a:a + 4]))[0]


def ulps(a, b):
    """how many last places apart two reals are"""
    if a == b: return 0
    ia = struct.unpack('<q', struct.pack('<d', a))[0]; ib = struct.unpack('<q', struct.pack('<d', b))[0]
    if (ia < 0) != (ib < 0): return 9999 if abs(a - b) > 1e-300 else 0
    return abs(ia - ib)
