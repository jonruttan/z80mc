# A small Z80 simulator: enough of the processor to run calc.asm on the host.
# Documented instructions only; unknown opcodes raise.
import sys

FS, FZ, FH, FP, FN, FC = 0x80, 0x40, 0x10, 0x04, 0x02, 0x01
PAR = [(bin(i).count('1') % 2 == 0) for i in range(256)]


class Z80:
    def __init__(self):
        self.m = bytearray(65536)
        self.a = self.f = self.b = self.c = self.d = self.e = self.h = self.l = 0
        self.ix = self.iy = 0
        self.sp = 0xF000
        self.pc = 0
        self.alt = (0, 0, 0, 0, 0, 0, 0, 0)
        self.traps = {}
        self.steps = 0
        self.outs = []

    # ---- registers ----
    def r(self, i):
        if i == 6:
            return self.m[self.hl()]
        return (self.b, self.c, self.d, self.e, self.h, self.l, 0, self.a)[i]

    def w(self, i, v):
        v &= 255
        if i == 0: self.b = v
        elif i == 1: self.c = v
        elif i == 2: self.d = v
        elif i == 3: self.e = v
        elif i == 4: self.h = v
        elif i == 5: self.l = v
        elif i == 6: self.m[self.hl()] = v
        else: self.a = v

    def hl(self): return self.h << 8 | self.l
    def bc(self): return self.b << 8 | self.c
    def de(self): return self.d << 8 | self.e
    def sethl(self, v): self.h, self.l = (v >> 8) & 255, v & 255
    def setbc(self, v): self.b, self.c = (v >> 8) & 255, v & 255
    def setde(self, v): self.d, self.e = (v >> 8) & 255, v & 255

    def rp(self, i):
        return (self.bc(), self.de(), self.hl(), self.sp)[i]

    def setrp(self, i, v):
        v &= 0xFFFF
        if i == 0: self.setbc(v)
        elif i == 1: self.setde(v)
        elif i == 2: self.sethl(v)
        else: self.sp = v

    def fetch(self):
        v = self.m[self.pc]
        self.pc = (self.pc + 1) & 0xFFFF
        return v

    def fetch16(self):
        lo = self.fetch()
        return lo | self.fetch() << 8

    def rd16(self, a): return self.m[a & 0xFFFF] | self.m[(a + 1) & 0xFFFF] << 8

    def wr16(self, a, v):
        self.m[a & 0xFFFF] = v & 255
        self.m[(a + 1) & 0xFFFF] = (v >> 8) & 255

    def push(self, v):
        self.sp = (self.sp - 2) & 0xFFFF
        self.wr16(self.sp, v)

    def pop(self):
        v = self.rd16(self.sp)
        self.sp = (self.sp + 2) & 0xFFFF
        return v

    # ---- arithmetic ----
    def szp(self, v):
        return (v & 0x80) | (FZ if v == 0 else 0) | (FP if PAR[v] else 0)

    def add8(self, v, cy=0):
        a = self.a
        r = a + v + cy
        self.f = ((r & 0x80) | (FZ if (r & 255) == 0 else 0) | ((a ^ v ^ r) & FH)
                  | (FP if ((a ^ r) & (v ^ r) & 0x80) else 0) | (FC if r > 255 else 0))
        self.a = r & 255

    def sub8(self, v, cy=0, store=True):
        a = self.a
        r = a - v - cy
        self.f = ((r & 0x80) | (FZ if (r & 255) == 0 else 0) | ((a ^ v ^ r) & FH)
                  | (FP if ((a ^ v) & (a ^ r) & 0x80) else 0) | FN | (FC if r < 0 else 0))
        if store:
            self.a = r & 255

    def alu(self, op, v):
        if op == 0: self.add8(v)
        elif op == 1: self.add8(v, self.f & 1)
        elif op == 2: self.sub8(v)
        elif op == 3: self.sub8(v, self.f & 1)
        elif op == 4:
            self.a &= v; self.f = self.szp(self.a) | FH
        elif op == 5:
            self.a ^= v; self.f = self.szp(self.a)
        elif op == 6:
            self.a |= v; self.f = self.szp(self.a)
        else: self.sub8(v, 0, False)

    def inc8(self, v):
        r = (v + 1) & 255
        self.f = (self.f & FC) | (r & 0x80) | (FZ if r == 0 else 0) | (FH if (r & 15) == 0 else 0) | (FP if r == 0x80 else 0)
        return r

    def dec8(self, v):
        r = (v - 1) & 255
        self.f = (self.f & FC) | (r & 0x80) | (FZ if r == 0 else 0) | (FH if (r & 15) == 15 else 0) | (FP if r == 0x7F else 0) | FN
        return r

    def rot(self, op, v):
        c = self.f & 1
        if op == 0: co = v >> 7; r = (v << 1 | co) & 255
        elif op == 1: co = v & 1; r = v >> 1 | co << 7
        elif op == 2: co = v >> 7; r = (v << 1 | c) & 255
        elif op == 3: co = v & 1; r = v >> 1 | c << 7
        elif op == 4: co = v >> 7; r = (v << 1) & 255
        elif op == 5: co = v & 1; r = v >> 1 | (v & 0x80)
        elif op == 6: co = v >> 7; r = (v << 1 | 1) & 255
        else: co = v & 1; r = v >> 1
        self.f = self.szp(r) | co
        return r

    def cond(self, i):
        f = self.f
        return (not f & FZ, f & FZ, not f & FC, f & FC, not f & FP, f & FP, not f & FS, f & FS)[i]

    def addhl(self, hl, v):
        r = hl + v
        self.f = (self.f & (FS | FZ | FP)) | ((hl ^ v ^ r) >> 8 & FH) | (FC if r > 0xFFFF else 0)
        return r & 0xFFFF

    def adchl(self, v):
        hl = self.hl(); c = self.f & 1
        r = hl + v + c
        self.f = ((r >> 8) & 0x80) | (FZ if (r & 0xFFFF) == 0 else 0) | ((hl ^ v ^ r) >> 8 & FH) \
            | (FP if ((hl ^ r) & (v ^ r) & 0x8000) else 0) | (FC if r > 0xFFFF else 0)
        self.sethl(r)

    def sbchl(self, v):
        hl = self.hl(); c = self.f & 1
        r = hl - v - c
        self.f = ((r >> 8) & 0x80) | (FZ if (r & 0xFFFF) == 0 else 0) | ((hl ^ v ^ r) >> 8 & FH) \
            | (FP if ((hl ^ v) & (hl ^ r) & 0x8000) else 0) | FN | (FC if r < 0 else 0)
        self.sethl(r)

    def daa(self):
        a = self.a; f = self.f; adj = 0; c = f & FC
        if (f & FH) or (a & 15) > 9: adj |= 6
        if c or a > 0x99: adj |= 0x60; c = 1
        if f & FN:
            h = FH if (f & FH) and (a & 15) < 6 else 0
            a = (a - adj) & 255
        else:
            h = FH if (a & 15) > 9 else 0
            a = (a + adj) & 255
        self.a = a
        self.f = self.szp(a) | h | (f & FN) | c

    # ---- one instruction ----
    def step(self):
        self.steps += 1
        if self.pc in self.traps:
            self.traps[self.pc](self)
            self.pc = self.pop()
            return
        op = self.fetch()
        x, y, z = op >> 6, (op >> 3) & 7, op & 7
        if x == 1:
            if op == 0x76: raise Exception('HALT at %04X' % (self.pc - 1))
            self.w(y, self.r(z)); return
        if x == 2:
            self.alu(y, self.r(z)); return
        if x == 0:
            if z == 0:
                if y == 0: return
                if y == 1:
                    t = (self.a, self.f); self.a, self.f = self.alt[0], self.alt[1]
                    self.alt = t + self.alt[2:]; return
                d = self.fetch(); d -= 256 if d > 127 else 0
                if y == 2:
                    self.b = (self.b - 1) & 255
                    if self.b: self.pc = (self.pc + d) & 0xFFFF
                elif y == 3 or self.cond(y - 4):
                    self.pc = (self.pc + d) & 0xFFFF
                return
            if z == 1:
                if y & 1: self.sethl(self.addhl(self.hl(), self.rp(y >> 1)))
                else: self.setrp(y >> 1, self.fetch16())
                return
            if z == 2:
                if y == 0: self.m[self.bc()] = self.a
                elif y == 1: self.a = self.m[self.bc()]
                elif y == 2: self.m[self.de()] = self.a
                elif y == 3: self.a = self.m[self.de()]
                elif y == 4: self.wr16(self.fetch16(), self.hl())
                elif y == 5: self.sethl(self.rd16(self.fetch16()))
                elif y == 6: self.m[self.fetch16()] = self.a
                else: self.a = self.m[self.fetch16()]
                return
            if z == 3:
                self.setrp(y >> 1, self.rp(y >> 1) + (-1 if y & 1 else 1)); return
            if z == 4: self.w(y, self.inc8(self.r(y))); return
            if z == 5: self.w(y, self.dec8(self.r(y))); return
            if z == 6: self.w(y, self.fetch()); return
            if y < 4:
                f = self.f
                self.a = self.rot(y, self.a)
                self.f = (f & (FS | FZ | FP)) | (self.f & FC)
            elif y == 4: self.daa()
            elif y == 5:
                self.a ^= 255; self.f |= FH | FN
            elif y == 6: self.f = (self.f & (FS | FZ | FP)) | FC
            else:
                self.f = (self.f & (FS | FZ | FP)) | (FH if self.f & FC else 0) | ((self.f ^ 1) & FC)
            return
        # x == 3
        if z == 0:
            if self.cond(y): self.pc = self.pop()
            return
        if z == 1:
            if not y & 1:
                v = self.pop()
                if y == 6: self.a, self.f = v >> 8, v & 255
                else: self.setrp(y >> 1, v)
            elif y == 1: self.pc = self.pop()
            elif y == 3:
                t = (self.b, self.c, self.d, self.e, self.h, self.l)
                self.b, self.c, self.d, self.e, self.h, self.l = self.alt[2:]
                self.alt = self.alt[:2] + t
            elif y == 5: self.pc = self.hl()
            else: self.sp = self.hl()
            return
        if z == 2:
            a = self.fetch16()
            if self.cond(y): self.pc = a
            return
        if z == 3:
            if y == 0: self.pc = self.fetch16()
            elif y == 1: self.cb()
            elif y == 2: self.outs.append((self.fetch(), self.a))
            elif y == 3: self.fetch(); self.a = 0xFF
            elif y == 4:
                v = self.rd16(self.sp); self.wr16(self.sp, self.hl()); self.sethl(v)
            elif y == 5:
                t = self.de(); self.setde(self.hl()); self.sethl(t)
            return                                        # DI, EI
        if z == 4:
            a = self.fetch16()
            if self.cond(y): self.push(self.pc); self.pc = a
            return
        if z == 5:
            if not y & 1:
                self.push(self.a << 8 | self.f if y == 6 else self.rp(y >> 1))
            elif y == 1:
                a = self.fetch16(); self.push(self.pc); self.pc = a
            elif y == 3: self.index('ix')
            elif y == 5: self.ed()
            else: self.index('iy')
            return
        if z == 6: self.alu(y, self.fetch()); return
        self.push(self.pc); self.pc = y * 8

    def cbop(self, op, v):
        """returns the new value, or None for BIT"""
        x, y = op >> 6, (op >> 3) & 7
        if x == 0: return self.rot(y, v)
        if x == 1:
            self.f = (self.f & FC) | FH | (0 if v & (1 << y) else FZ | FP) | (FS if y == 7 and v & 0x80 else 0)
            return None
        if x == 2: return v & ~(1 << y) & 255
        return v | 1 << y

    def cb(self):
        op = self.fetch()
        r = self.cbop(op, self.r(op & 7))
        if r is not None: self.w(op & 7, r)

    def ed(self):
        op = self.fetch()
        x, y, z = op >> 6, (op >> 3) & 7, op & 7
        if x == 1:
            if z == 2:
                if y & 1: self.adchl(self.rp(y >> 1))
                else: self.sbchl(self.rp(y >> 1))
                return
            if z == 3:
                a = self.fetch16()
                if y & 1: self.setrp(y >> 1, self.rd16(a))
                else: self.wr16(a, self.rp(y >> 1))
                return
            if z == 4:
                v = self.a; self.a = 0; self.sub8(v); return
            if z == 5: self.pc = self.pop(); return
            if z == 6: return
            if op == 0x67:                                # RRD
                v = self.m[self.hl()]
                self.m[self.hl()] = (self.a << 4 | v >> 4) & 255
                self.a = (self.a & 0xF0) | (v & 15); self.f = self.szp(self.a) | (self.f & FC); return
            if op == 0x6F:                                # RLD
                v = self.m[self.hl()]
                self.m[self.hl()] = (v << 4 | (self.a & 15)) & 255
                self.a = (self.a & 0xF0) | v >> 4; self.f = self.szp(self.a) | (self.f & FC); return
            if op in (0x47, 0x4F): return                 # LD I,A  LD R,A
            if op in (0x57, 0x5F): self.a = 0; return
        if op in (0xB0, 0xB8, 0xA0, 0xA8):
            d = 1 if op in (0xB0, 0xA0) else -1
            while True:
                self.m[self.de()] = self.m[self.hl()]
                self.sethl(self.hl() + d); self.setde(self.de() + d); self.setbc(self.bc() - 1)
                if op in (0xA0, 0xA8) or self.bc() == 0: break
            self.f = (self.f & (FS | FZ | FC)) | (FP if self.bc() else 0)
            return
        raise Exception('ED %02X at %04X' % (op, self.pc - 2))

    def index(self, name):
        op = self.fetch()
        ir = getattr(self, name)

        def disp():
            d = self.fetch()
            return (ir + (d - 256 if d > 127 else d)) & 0xFFFF
        x, y, z = op >> 6, (op >> 3) & 7, op & 7
        if op == 0x21: setattr(self, name, self.fetch16())
        elif op == 0x22: self.wr16(self.fetch16(), ir)
        elif op == 0x2A: setattr(self, name, self.rd16(self.fetch16()))
        elif op == 0x23: setattr(self, name, (ir + 1) & 0xFFFF)
        elif op == 0x2B: setattr(self, name, (ir - 1) & 0xFFFF)
        elif op in (0x09, 0x19, 0x29, 0x39):
            v = ir if op == 0x29 else self.rp(op >> 4)
            setattr(self, name, self.addhl(ir, v))
        elif op == 0x34: a = disp(); self.m[a] = self.inc8(self.m[a])
        elif op == 0x35: a = disp(); self.m[a] = self.dec8(self.m[a])
        elif op == 0x36: a = disp(); self.m[a] = self.fetch()
        elif x == 1 and z == 6 and y != 6: self.w(y, self.m[disp()])
        elif x == 1 and y == 6 and z != 6: self.m[disp()] = self.r(z)
        elif x == 2 and z == 6: self.alu(y, self.m[disp()])
        elif op == 0xCB:
            a = disp(); o = self.fetch()
            r = self.cbop(o, self.m[a])
            if r is not None: self.m[a] = r
        elif op == 0xE1: setattr(self, name, self.pop())
        elif op == 0xE5: self.push(ir)
        elif op == 0xE9: self.pc = ir
        elif op == 0xF9: self.sp = ir
        elif op == 0xE3:
            v = self.rd16(self.sp); self.wr16(self.sp, ir); setattr(self, name, v)
        else:
            raise Exception('%s %02X at %04X' % (name, op, self.pc - 2))

    # ---- loading and running ----
    def load_hex(self, path):
        start = None
        for line in open(path):
            line = line.strip()
            if not line.startswith(':'): continue
            n = int(line[1:3], 16); a = int(line[3:7], 16); t = int(line[7:9], 16)
            if t == 0:
                for i in range(n): self.m[a + i] = int(line[9 + 2 * i:11 + 2 * i], 16)
            elif t == 1:
                start = a
        return start

    def call(self, addr, limit=5_000_000):
        """call a routine and come back when it returns"""
        self.push(0xFFFF)
        self.pc = addr
        n = 0
        while self.pc != 0xFFFF:
            self.step(); n += 1
            if n > limit: raise Exception('runaway at %04X' % self.pc)
        return n


def symbols(lst):
    """labels from an asmx listing's symbol table"""
    syms = {}
    import re
    for line in open(lst, errors='replace'):
        for m in re.finditer(r'\b([A-Z_][A-Z0-9_]*)\s+([0-9A-F]{4})\b', line):
            syms.setdefault(m.group(1), int(m.group(2), 16))
    return syms
