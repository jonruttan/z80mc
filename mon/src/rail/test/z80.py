# A small Z80 for testing rail.asm: the instructions it uses, flags S, Z and C only.
S, Z, C = 0x80, 0x40, 0x01

class Z80:
    def __init__(self):
        self.m = bytearray(65536)
        self.r = [0] * 8            # B C D E H L - A
        self.f = 0
        self.sp = 0; self.pc = 0; self.ix = 0; self.iy = 0
        self.inp = lambda port: 0xFF
        self.out = lambda port, v: None
        self.n = 0

    # ---- helpers
    def fetch(self):
        v = self.m[self.pc]; self.pc = (self.pc + 1) & 0xFFFF; return v
    def fetch16(self):
        lo = self.fetch(); return lo | (self.fetch() << 8)
    def rd16(self, a): return self.m[a] | (self.m[(a + 1) & 0xFFFF] << 8)
    def wr16(self, a, v): self.m[a] = v & 0xFF; self.m[(a + 1) & 0xFFFF] = (v >> 8) & 0xFF
    def push(self, v): self.sp = (self.sp - 2) & 0xFFFF; self.wr16(self.sp, v)
    def pop(self): v = self.rd16(self.sp); self.sp = (self.sp + 2) & 0xFFFF; return v
    def hl(self): return (self.r[4] << 8) | self.r[5]
    def sethl(self, v): self.r[4] = (v >> 8) & 0xFF; self.r[5] = v & 0xFF
    def getrr(self, i):
        if i == 0: return (self.r[0] << 8) | self.r[1]
        if i == 1: return (self.r[2] << 8) | self.r[3]
        if i == 2: return self.hl()
        return self.sp
    def setrr(self, i, v):
        v &= 0xFFFF
        if i == 0: self.r[0], self.r[1] = v >> 8, v & 0xFF
        elif i == 1: self.r[2], self.r[3] = v >> 8, v & 0xFF
        elif i == 2: self.sethl(v)
        else: self.sp = v
    def getr(self, i): return self.m[self.hl()] if i == 6 else self.r[i]
    def setr(self, i, v):
        if i == 6: self.m[self.hl()] = v & 0xFF
        else: self.r[i] = v & 0xFF
    def sz(self, v): return (S if v & 0x80 else 0) | (Z if v == 0 else 0)
    def cond(self, c):
        f = self.f
        return [not f & Z, f & Z, not f & C, f & C, True, False, not f & S, f & S][c] and True or False
    def alu(self, op, v):
        a = self.r[7]; c = self.f & C
        if op == 0: t = a + v
        elif op == 1: t = a + v + c
        elif op in (2, 7): t = a - v
        elif op == 3: t = a - v - c
        elif op == 4: t = a & v
        elif op == 5: t = a ^ v
        else: t = a | v
        res = t & 0xFF
        self.f = self.sz(res) | (C if (t < 0 or t > 0xFF) and op in (0, 1, 2, 3, 7) else 0)
        if op != 7: self.r[7] = res
    def rot(self, op, v):
        c = self.f & C
        if op == 0: co = v >> 7; v = ((v << 1) | co) & 0xFF
        elif op == 1: co = v & 1; v = (v >> 1) | (co << 7)
        elif op == 2: co = v >> 7; v = ((v << 1) | c) & 0xFF
        elif op == 3: co = v & 1; v = (v >> 1) | (c << 7)
        elif op == 4: co = v >> 7; v = (v << 1) & 0xFF
        elif op == 5: co = v & 1; v = (v >> 1) | (v & 0x80)
        elif op == 6: co = v >> 7; v = ((v << 1) | 1) & 0xFF
        else: co = v & 1; v = v >> 1
        self.f = self.sz(v) | co
        return v
    def cb(self, get=None, put=None):
        op = self.fetch(); x = op >> 6; y = (op >> 3) & 7
        if get is None:
            zz = op & 7
            get = lambda: self.getr(zz)
            put = lambda v: self.setr(zz, v)
        v = get()
        if x == 0: put(self.rot(y, v))
        elif x == 1: self.f = (self.f & C) | (0 if v & (1 << y) else Z) | (S if y == 7 and v & 0x80 else 0)
        elif x == 2: put(v & ~(1 << y) & 0xFF)
        else: put(v | (1 << y))

    def step(self):
        self.n += 1
        op = self.fetch(); r = self.r
        x = op >> 6; y = (op >> 3) & 7; z = op & 7
        if x == 1:
            if op == 0x76: raise Exception('HALT')
            self.setr(y, self.getr(z)); return
        if x == 2: self.alu(y, self.getr(z)); return
        if x == 0:
            if z == 0:
                if y == 0: return
                if y == 1: raise Exception("EX AF,AF'")
                d = self.fetch(); d = d - 256 if d > 127 else d
                if y == 2:
                    r[0] = (r[0] - 1) & 0xFF
                    if r[0]: self.pc = (self.pc + d) & 0xFFFF
                elif y == 3 or self.cond(y - 4): self.pc = (self.pc + d) & 0xFFFF
                return
            if z == 1:
                if y & 1:
                    t = self.hl() + self.getrr(y >> 1)
                    self.f = (self.f & ~C) | (C if t > 0xFFFF else 0); self.sethl(t & 0xFFFF)
                else: self.setrr(y >> 1, self.fetch16())
                return
            if z == 2:
                if y == 0: self.m[self.getrr(0)] = r[7]
                elif y == 1: r[7] = self.m[self.getrr(0)]
                elif y == 2: self.m[self.getrr(1)] = r[7]
                elif y == 3: r[7] = self.m[self.getrr(1)]
                elif y == 4: self.wr16(self.fetch16(), self.hl())
                elif y == 5: self.sethl(self.rd16(self.fetch16()))
                elif y == 6: self.m[self.fetch16()] = r[7]
                else: r[7] = self.m[self.fetch16()]
                return
            if z == 3:
                self.setrr(y >> 1, self.getrr(y >> 1) + (-1 if y & 1 else 1)); return
            if z in (4, 5):
                v = (self.getr(y) + (1 if z == 4 else -1)) & 0xFF
                self.setr(y, v); self.f = (self.f & C) | self.sz(v); return
            if z == 6: self.setr(y, self.fetch()); return
            a = r[7]; c = self.f & C
            if y == 0: co = a >> 7; r[7] = ((a << 1) | co) & 0xFF
            elif y == 1: co = a & 1; r[7] = (a >> 1) | (co << 7)
            elif y == 2: co = a >> 7; r[7] = ((a << 1) | c) & 0xFF
            elif y == 3: co = a & 1; r[7] = (a >> 1) | (c << 7)
            elif y == 5: r[7] = a ^ 0xFF; return
            elif y == 6: self.f |= C; return
            elif y == 7: self.f ^= C; return
            else: raise Exception('DAA')
            self.f = (self.f & ~C) | co; return
        # x == 3
        if z == 0:
            if self.cond(y): self.pc = self.pop()
            return
        if z == 1:
            if y & 1:
                if y == 1: self.pc = self.pop()
                elif y == 5: self.pc = self.hl()
                elif y == 7: self.sp = self.hl()
                else: raise Exception('EXX')
            else:
                v = self.pop()
                if y == 6: r[7] = v >> 8; self.f = v & 0xFF
                else: self.setrr(y >> 1, v)
            return
        if z == 2:
            a = self.fetch16()
            if self.cond(y): self.pc = a
            return
        if z == 3:
            if y == 0: self.pc = self.fetch16()
            elif y == 1: self.cb()
            elif y == 2: self.out(self.fetch(), r[7])
            elif y == 3: r[7] = self.inp(self.fetch()) & 0xFF
            elif y == 5: r[2], r[3], r[4], r[5] = r[4], r[5], r[2], r[3]
            elif y in (6, 7): pass
            else: raise Exception('EX (SP),HL')
            return
        if z == 4:
            a = self.fetch16()
            if self.cond(y): self.push(self.pc); self.pc = a
            return
        if z == 5:
            if y & 1:
                if y == 1: a = self.fetch16(); self.push(self.pc); self.pc = a
                elif y == 5: self.ed()
                else: self.index(y == 3)
            else:
                self.push((r[7] << 8) | self.f if y == 6 else self.getrr(y >> 1))
            return
        if z == 6: self.alu(y, self.fetch()); return
        raise Exception('RST')

    def ed(self):
        op = self.fetch(); r = self.r
        x = op >> 6; y = (op >> 3) & 7; z = op & 7
        if x == 1 and z == 2:
            c = self.f & C; h = self.hl(); v = self.getrr(y >> 1)
            t = h + v + c if y & 1 else h - v - c
            res = t & 0xFFFF
            self.f = (S if res & 0x8000 else 0) | (Z if res == 0 else 0) | (C if t < 0 or t > 0xFFFF else 0)
            self.sethl(res); return
        if x == 1 and z == 3:
            a = self.fetch16()
            if y & 1: self.setrr(y >> 1, self.rd16(a))
            else: self.wr16(a, self.getrr(y >> 1))
            return
        if op == 0x5F: r[7] = self.n & 0x7F; return
        if op == 0x44:
            a = r[7]; r[7] = (-a) & 0xFF; self.f = self.sz(r[7]) | (C if a else 0); return
        if op in (0xB0, 0xB8):
            d = 1 if op == 0xB0 else -1
            while True:
                self.m[self.getrr(1)] = self.m[self.hl()]
                self.sethl((self.hl() + d) & 0xFFFF); self.setrr(1, self.getrr(1) + d)
                bc = (self.getrr(0) - 1) & 0xFFFF; self.setrr(0, bc)
                if not bc: break
            return
        raise Exception('ED %02X' % op)

    def index(self, isiy):
        get = (lambda: self.iy) if isiy else (lambda: self.ix)
        def put(v):
            if isiy: self.iy = v & 0xFFFF
            else: self.ix = v & 0xFFFF
        op = self.fetch(); r = self.r
        x = op >> 6; y = (op >> 3) & 7; z = op & 7
        def addr():
            d = self.fetch(); d = d - 256 if d > 127 else d
            return (get() + d) & 0xFFFF
        if op == 0x21: put(self.fetch16()); return
        if op == 0xE5: self.push(get()); return
        if op == 0xE1: put(self.pop()); return
        if op == 0xE9: self.pc = get(); return
        if op == 0x23: put(get() + 1); return
        if op == 0x2B: put(get() - 1); return
        if x == 0 and z == 1 and y & 1:
            t = get() + (get() if y >> 1 == 2 else self.getrr(y >> 1))
            self.f = (self.f & ~C) | (C if t > 0xFFFF else 0); put(t); return
        if op in (0x34, 0x35):
            a = addr(); v = (self.m[a] + (1 if op == 0x34 else -1)) & 0xFF
            self.m[a] = v; self.f = (self.f & C) | self.sz(v); return
        if op == 0x36: a = addr(); self.m[a] = self.fetch(); return
        if x == 1 and z == 6 and y != 6: r[y] = self.m[addr()]; return
        if x == 1 and y == 6 and z != 6: self.m[addr()] = r[z]; return
        if x == 2 and z == 6: self.alu(y, self.m[addr()]); return
        if op == 0xCB:
            a = addr()
            def w(v): self.m[a] = v
            self.cb(lambda: self.m[a], w); return
        raise Exception('%s %02X' % ('FD' if isiy else 'DD', op))

def load_hex(cpu, path):
    for line in open(path):
        line = line.strip()
        if not line.startswith(':'): continue
        n = int(line[1:3], 16); a = int(line[3:7], 16); t = int(line[7:9], 16)
        if t == 0:
            for i in range(n): cpu.m[a + i] = int(line[9 + 2 * i:11 + 2 * i], 16)

# ---- T states, for measuring how long the game's work takes.  A Z80
# that counts them in .t; slower, so the tests use the plain one.
_T = [4,10,7,6,4,4,7,4, 4,11,7,6,4,4,7,4,  0,10,7,6,4,4,7,4, 12,11,7,6,4,4,7,4,
      0,10,16,6,4,4,7,4, 0,11,16,6,4,4,7,4, 0,10,13,6,11,11,10,4, 0,11,13,6,4,4,7,4]
_T += [7 if (o & 7) == 6 or ((o >> 3) & 7) == 6 else 4 for o in range(0x40, 0x80)]
_T += [7 if (o & 7) == 6 else 4 for o in range(0x80, 0xC0)]
_T += [0,10,10,10,0,11,7,11, 0,10,10,0,0,17,7,11, 0,10,10,11,0,11,7,11, 0,4,10,11,0,0,7,11,
       0,10,10,19,0,11,7,11, 0,4,10,4,0,0,7,11, 0,10,10,4,0,11,7,11, 0,6,10,4,0,0,7,11]
_T[0x76] = 4

class TZ80(Z80):
    def __init__(self):
        super().__init__(); self.t = 0
    def step(self):
        pc = self.pc; m = self.m; op = m[pc]; b = self.r[0]; bc = self.getrr(0)
        super().step()
        moved = self.pc != (pc + {0x10: 2, 0x20: 2, 0x28: 2, 0x30: 2, 0x38: 2}.get(op, 3 if (op & 0xC7) in (0xC2, 0xC4) else 1)) & 0xFFFF
        if op == 0x10: t = 13 if b != 1 else 8
        elif op in (0x20, 0x28, 0x30, 0x38): t = 12 if moved else 7
        elif (op & 0xC7) == 0xC0: t = 11 if moved else 5
        elif (op & 0xC7) == 0xC4: t = 17 if moved else 10
        elif op == 0xCB: t = 15 if m[(pc + 1) & 0xFFFF] & 7 == 6 else 8
        elif op == 0xED:
            o2 = m[(pc + 1) & 0xFFFF]
            if o2 in (0xB0, 0xB8): t = 21 * ((bc or 65536) - 1) + 16
            elif o2 & 0xC7 == 0x42: t = 15
            elif o2 & 0xC7 == 0x43: t = 20
            elif o2 == 0x5F: t = 9
            else: t = 8 if o2 == 0x44 else 12
        elif op in (0xDD, 0xFD):
            o2 = m[(pc + 1) & 0xFFFF]
            if o2 == 0xCB: t = 20 if (m[(pc + 3) & 0xFFFF] >> 6) == 1 else 23
            elif o2 in (0x34, 0x35): t = 23
            elif o2 == 0x36 or (o2 & 0xC7) == 0x46 or (o2 & 0xF8) == 0x70 or (o2 & 0xC7) == 0x86: t = 19
            elif o2 == 0x21: t = 14
            elif o2 == 0xE5: t = 15
            elif o2 == 0xE1: t = 14
            elif o2 == 0xE9: t = 8
            elif o2 in (0x23, 0x2B): t = 10
            else: t = 15
        else: t = _T[op]
        self.t += t
