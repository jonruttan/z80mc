#!/usr/bin/env python3
"""Write docs/handbook/07-opcodes.md: every documented Z80 opcode.

Nothing in the table is typed in. Each opcode byte is split into its
octal fields and decoded the way the Z80 itself is laid out:

    bits  7 6 | 5 4 3 | 2 1 0
          x   |   y   |   z        y = p q  (p = bits 5-4, q = bit 3)

x picks one of four quarters of the page, and within a quarter y and z
pick the operation and its operands from the small tables below. The
CB, ED, DD and FD prefixes open further pages decoded the same way.
Only documented instructions are listed. Undocumented opcodes are shown
as a dash in the grids and left out of the lists.

    opcodes.py [-o FILE] [--check]
"""

import argparse
import re
import sys
import textwrap
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
OUT = REPO / "docs/handbook/07-opcodes.md"

R = ["B", "C", "D", "E", "H", "L", "(HL)", "A"]          # r[y], r[z]
RP = ["BC", "DE", "HL", "SP"]                            # rp[p]
RP2 = ["BC", "DE", "HL", "AF"]                           # rp2[p], PUSH/POP
CC = ["NZ", "Z", "NC", "C", "PO", "PE", "P", "M"]        # cc[y]
ALU = ["ADD A,", "ADC A,", "SUB ", "SBC A,", "AND ", "XOR ", "OR ", "CP "]
ROT = ["RLC", "RRC", "RL", "RR", "SLA", "SRA", None, "SRL"]  # y=6 (SLL) is undocumented
ACC = ["RLCA", "RRCA", "RLA", "RRA", "DAA", "CPL", "SCF", "CCF"]
BLOCK = [["LDI", "CPI", "INI", "OUTI"],
         ["LDD", "CPD", "IND", "OUTD"],
         ["LDIR", "CPIR", "INIR", "OTIR"],
         ["LDDR", "CPDR", "INDR", "OTDR"]]


class Op:
    """One instruction: mnemonic (operands in lower case), T-states, size."""

    def __init__(self, mn, t, prefix=0, note=""):
        self.mn = mn
        self.t = str(t)
        self.size = prefix + 1 + operand_bytes(mn)
        self.note = note


def operand_bytes(mn):
    n = 2 * mn.count("nn")
    rest = mn.replace("nn", "")
    n += len(re.findall(r"(?<![A-Za-z])[nde](?![A-Za-z])", rest))
    return n


def fields(op):
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    return x, y, z, y >> 1, y & 1


# ---------------------------------------------------------------- base page

def base(op):
    """Decode an unprefixed opcode. Prefix bytes come back as strings."""
    x, y, z, p, q = fields(op)
    if x == 0:
        if z == 0:
            if y == 0:
                return Op("NOP", 4)
            if y == 1:
                return Op("EX AF,AF'", 4)
            if y == 2:
                return Op("DJNZ e", "13/8")
            if y == 3:
                return Op("JR e", 12)
            return Op(f"JR {CC[y - 4]},e", "12/7")
        if z == 1:
            return Op(f"LD {RP[p]},nn", 10) if q == 0 else Op(f"ADD HL,{RP[p]}", 11)
        if z == 2:
            if q == 0:
                return [Op("LD (BC),A", 7), Op("LD (DE),A", 7),
                        Op("LD (nn),HL", 16), Op("LD (nn),A", 13)][p]
            return [Op("LD A,(BC)", 7), Op("LD A,(DE)", 7),
                    Op("LD HL,(nn)", 16), Op("LD A,(nn)", 13)][p]
        if z == 3:
            return Op(f"{'INC' if q == 0 else 'DEC'} {RP[p]}", 6)
        if z in (4, 5):
            return Op(f"{'INC' if z == 4 else 'DEC'} {R[y]}", 11 if y == 6 else 4)
        if z == 6:
            return Op(f"LD {R[y]},n", 10 if y == 6 else 7)
        return Op(ACC[y], 4)
    if x == 1:
        if y == 6 and z == 6:
            return Op("HALT", 4)
        return Op(f"LD {R[y]},{R[z]}", 7 if 6 in (y, z) else 4)
    if x == 2:
        return Op(ALU[y] + R[z], 7 if z == 6 else 4)
    # x == 3
    if z == 0:
        return Op(f"RET {CC[y]}", "11/5")
    if z == 1:
        if q == 0:
            return Op(f"POP {RP2[p]}", 10)
        return [Op("RET", 10), Op("EXX", 4), Op("JP (HL)", 4), Op("LD SP,HL", 6)][p]
    if z == 2:
        return Op(f"JP {CC[y]},nn", 10)
    if z == 3:
        return [Op("JP nn", 10), "CB", Op("OUT (n),A", 11), Op("IN A,(n)", 11),
                Op("EX (SP),HL", 19), Op("EX DE,HL", 4), Op("DI", 4), Op("EI", 4)][y]
    if z == 4:
        return Op(f"CALL {CC[y]},nn", "17/10")
    if z == 5:
        if q == 0:
            return Op(f"PUSH {RP2[p]}", 11)
        return [Op("CALL nn", 17), "DD", "ED", "FD"][p]
    if z == 6:
        return Op(ALU[y] + "n", 7)
    return Op(f"RST {y * 8:02X}H", 11)


# ---------------------------------------------------------------- CB page

def cb(op):
    x, y, z, _, _ = fields(op)
    mem = z == 6
    if x == 0:
        if ROT[y] is None:
            return None
        return Op(f"{ROT[y]} {R[z]}", 15 if mem else 8, prefix=1)
    name = ["", "BIT", "RES", "SET"][x]
    t = (12 if x == 1 else 15) if mem else 8
    return Op(f"{name} {y},{R[z]}", t, prefix=1)


# ---------------------------------------------------------------- ED page

def ed(op):
    x, y, z, p, q = fields(op)
    if x == 1:
        if z == 0:
            return None if y == 6 else Op(f"IN {R[y]},(C)", 12, prefix=1)
        if z == 1:
            return None if y == 6 else Op(f"OUT (C),{R[y]}", 12, prefix=1)
        if z == 2:
            return Op(f"{'SBC' if q == 0 else 'ADC'} HL,{RP[p]}", 15, prefix=1)
        if z == 3:
            note = f"same as {0x22 if q == 0 else 0x2A:02X}, slower" if p == 2 else ""
            if q == 0:
                return Op(f"LD (nn),{RP[p]}", 20, prefix=1, note=note)
            return Op(f"LD {RP[p]},(nn)", 20, prefix=1, note=note)
        if z == 4:
            return Op("NEG", 8, prefix=1) if y == 0 else None
        if z == 5:
            return {0: Op("RETN", 14, prefix=1), 1: Op("RETI", 14, prefix=1)}.get(y)
        if z == 6:
            return {0: Op("IM 0", 8, prefix=1), 2: Op("IM 1", 8, prefix=1),
                    3: Op("IM 2", 8, prefix=1)}.get(y)
        return {0: Op("LD I,A", 9, prefix=1), 1: Op("LD R,A", 9, prefix=1),
                2: Op("LD A,I", 9, prefix=1), 3: Op("LD A,R", 9, prefix=1),
                4: Op("RRD", 18, prefix=1), 5: Op("RLD", 18, prefix=1)}.get(y)
    if x == 2 and z <= 3 and y >= 4:
        return Op(BLOCK[y - 4][z], 16 if y < 6 else "21/16", prefix=1)
    return None


# ---------------------------------------------------------------- DD / FD pages

def index(op, reg):
    """The IX or IY form of an unprefixed opcode, if it is a documented one."""
    b = base(op)
    if not isinstance(b, Op) or op in (0xEB, 0x76):     # EX DE,HL and HALT ignore the prefix
        return None
    x, y, z, _, _ = fields(op)
    mn = b.mn
    if mn == "JP (HL)":
        return Op(f"JP ({reg})", 8, prefix=1)
    if "(HL)" in mn:
        mn = mn.replace("(HL)", f"({reg}+d)")
        if x == 0 and z in (4, 5):
            t = 23
        else:
            t = 19
        return Op(mn, t, prefix=1)
    if re.search(r"(?<![A-Z(])[HL](?![A-Z)])", mn):    # H or L alone: undocumented halves
        return None
    if re.search(r"\bHL\b", mn):
        return Op(re.sub(r"\bHL\b", reg, mn), int(b.t) + 4, prefix=1)
    return None


def index_cb(op, reg):
    """DD CB d op / FD CB d op. Only the (IX+d) forms (z = 6) are documented."""
    x, y, z, _, _ = fields(op)
    if z != 6:
        return None
    if x == 0:
        if ROT[y] is None:
            return None
        return Op(f"{ROT[y]} ({reg}+d)", 23, prefix=2)
    name = ["", "BIT", "RES", "SET"][x]
    return Op(f"{name} {y},({reg}+d)", 20 if x == 1 else 23, prefix=2)


# ---------------------------------------------------------------- output

def panel_line(op, ins):
    return f"{op:02X} {ins.mn.upper()}"


def cell(ins):
    if isinstance(ins, Op):
        return f"`{ins.mn}`"
    if isinstance(ins, str):
        return f"*{ins} prefix*"
    return "—"


def octal_grid(decode, x):
    """Rows y, columns z, for one quarter of a page."""
    out = ["| y \\ z | " + " | ".join(str(z) for z in range(8)) + " |",
           "|---" * 9 + "|"]
    for y in range(8):
        cells = [cell(decode((x << 6) | (y << 3) | z)) for z in range(8)]
        out.append(f"| **{y}** | " + " | ".join(cells) + " |")
    return out


def listing(entries, prefix_text):
    out = ["| Opcode | Octal | Instruction | Bytes | T-states |", "|---|---|---|---|---|"]
    for op, ins in entries:
        if isinstance(ins, str):
            out.append(f"| {prefix_text}{op:02X} | {op:03o} | *{ins} prefix* | | |")
            continue
        mn = f"`{ins.mn}`" + (f" ({ins.note})" if ins.note else "")
        out.append(f"| {prefix_text}{op:02X} | {op:03o} | {mn} | {ins.size} | {ins.t} |")
    return out


def panel(entries, head=()):
    out = ["```panel"] + list(head)
    for op, ins in entries:
        if isinstance(ins, str):
            out.append(f"{op:02X} PREFIX")
        else:
            out.append(panel_line(op, ins))
    return out + ["```"]


def full_grid():
    out = ["| | " + " | ".join(f"x{lo:X}" for lo in range(16)) + " |",
           "|---" * 17 + "|"]
    for hi in range(16):
        cells = []
        for lo in range(16):
            ins = base(hi * 16 + lo)
            cells.append(cell(ins))
        out.append(f"| **{hi:X}x** | " + " | ".join(cells) + " |")
    return out


BASE_TOPICS = [
    (0, "00-3F", "x = 0: relative jumps, 16-bit loads and adds, indirect loads, "
                 "INC and DEC, 8-bit immediate loads, and the accumulator rotates and "
                 "flag operations. z picks the type of operation and y (or p and q) its "
                 "operands."),
    (1, "40-7F", "x = 1: `LD r[y],r[z]`, every register to every register. The one "
                 "slot that would be `LD (HL),(HL)`, 76, is `HALT`. Octal makes this "
                 "page easy: 1yz copies register z into register y, with "
                 "B C D E H L (HL) A numbered 0 to 7."),
    (2, "80-BF", "x = 2: the eight arithmetic and logic operations on A, with y the "
                 "operation (ADD ADC SUB SBC AND XOR OR CP) and z the register (B C D "
                 "E H L (HL) A)."),
    (3, "C0-FF", "x = 3: conditional and plain returns, jumps and calls, PUSH and POP, "
                 "the immediate forms of the eight ALU operations, the RST restarts, "
                 "and the four prefix bytes."),
]

CB_TOPICS = [
    (0, "CB ROT", "CB 00-3F", "rotates and shifts", "x = 0: rotate or shift r[z]; y is "
     "the operation (RLC RRC RL RR SLA SRA, -, SRL). y = 6 is the undocumented SLL."),
    (1, "CB BIT", "CB 40-7F", "bit tests", "x = 1: `BIT y,r[z]` sets Z when bit y of the "
     "register is 0."),
    (2, "CB RES", "CB 80-BF", "bit resets", "x = 2: `RES y,r[z]` clears bit y."),
    (3, "CB SET", "CB C0-FF", "bit sets", "x = 3: `SET y,r[z]` sets bit y."),
]


def build():
    L = []
    w = L.append
    w("<!-- Made by tools/src/hlp/opcodes.py. Edit opcodes.py, not this file. -->")
    w("")
    w("## Opcodes {OPCODE}")
    w("")
    w("Every documented Z80 instruction, by opcode, decoded by a script from the")
    w("octal structure of the opcode byte rather than copied from a table. Each")
    w("list gives the opcode in hex and octal, the instruction, its length in")
    w("bytes and its time in T-states. The card's Z80 runs at 4 MHz (ASM 67), so")
    w("one T-state is 0.25 µs and a 4-T instruction takes 1 µs. Flags and fuller")
    w("descriptions are with each instruction in the CPU domain.")
    w("")
    w("Undocumented opcodes are left out of the lists and shown as a dash in the")
    w("grids. Most of them do something repeatable, but they are not part of the")
    w("instruction set this handbook documents.")
    w("")
    w("```panel")
    w("HEX THEN OP")
    w("SEE LEGEND")
    w("```")
    w("")
    w("### Legend {LEGEND}")
    w("")
    w("- `n`: an 8-bit value, the byte after the opcode.")
    w("- `nn`: a 16-bit value, two bytes after the opcode, low byte first. So")
    w("  `LD HL,1234h` is `21 34 12`.")
    w("- `e`: a relative jump, one signed byte after the opcode, counted from")
    w("  the address of the next instruction. `18 FE` (`JR $`) jumps to itself.")
    w("- `d`: the signed offset in `(IX+d)` and `(IY+d)`, -128 to +127.")
    w("- T-states `a/b`: `a` when a jump, call or return is taken, a `DJNZ` loops")
    w("  or a repeating block instruction goes round again; `b` when it does not.")
    w("- Octal `xyz`: the opcode's three octal digits, bits 7-6, 5-3 and 2-0.")
    w("  y splits again into p (bits 5-4) and q (bit 3). Register fields count")
    w("  B C D E H L (HL) A as 0 to 7; register pairs BC DE HL SP (or AF for")
    w("  PUSH and POP) as 0 to 3; conditions NZ Z NC C PO PE P M as 0 to 7.")
    w("")
    w("On the panel each line is the opcode in hex, then the instruction, with")
    w("the operand letters in capitals: `NN`, `N`, `E`, `D`.")
    w("")
    w("```panel")
    w("N 8 BIT")
    w("NN 16 BIT")
    w("NN LO BYTE 1")
    w("E JR OFFSET")
    w("D IX/IY OFFS")
    w("T: GO/NO GO")
    w("```")
    w("")

    w("### The unprefixed page {BASE}")
    w("")
    w("All 256 single-byte opcodes at a glance; row is the high hex digit, column")
    w("the low. Instructions with operands take more bytes after the opcode.")
    w("")
    L.extend(full_grid())
    w("")
    w("```panel")
    w("00-3F LOADS")
    w("40-7F LD R,R")
    w("80-BF ALU")
    w("C0-FF JUMPS")
    w("CB ED DD FD")
    w(" ARE PREFIX")
    w("```")
    w("")

    for x, name, text in BASE_TOPICS:
        entries = [(op, base(op)) for op in range(x << 6, (x + 1) << 6)]
        w(f"### Opcodes {name} {{{name}}}")
        w("")
        L.extend(textwrap.wrap(text, 74))
        w("")
        L.extend(octal_grid(base, x))
        w("")
        L.extend(listing(entries, ""))
        w("")
        L.extend(panel(entries))
        w("")

    for x, name, span, what, text in CB_TOPICS:
        entries = [(op, cb(op)) for op in range(x << 6, (x + 1) << 6)]
        shown = [(op, i) for op, i in entries if i]
        w(f"### {span}, {what} {{{name}}}")
        w("")
        L.extend(textwrap.wrap(f"Two bytes, `CB` then the opcode. {text}", 74))
        w("")
        L.extend(octal_grid(cb, x))
        w("")
        L.extend(listing(shown, "CB "))
        w("")
        L.extend(panel(shown, head=["AFTER CB"]))
        w("")

    ed40 = [(op, ed(op)) for op in range(0x40, 0x80)]
    ed40 = [(op, i) for op, i in ed40 if i]
    w("### ED 40-7F {ED 40}")
    w("")
    w("Two bytes or more, `ED` then the opcode: port I/O through C, 16-bit")
    w("arithmetic with carry, 16-bit loads to and from memory for every pair,")
    w("`NEG`, the interrupt returns and modes, the I and R registers, and the")
    w("decimal digit rotates. The other slots of x = 1, ED 70 and ED 71 among")
    w("them, mostly repeat these and are undocumented.")
    w("")
    L.extend(octal_grid(ed, 1))
    w("")
    L.extend(listing(ed40, "ED "))
    w("")
    L.extend(panel(ed40, head=["AFTER ED"]))
    w("")

    eda0 = [(op, ed(op)) for op in range(0xA0, 0xC0)]
    eda0 = [(op, i) for op, i in eda0 if i]
    w("### ED A0-BB, block {ED A0}")
    w("")
    w("The block instructions: x = 2, y from 4 to 7, z from 0 to 3. y = 4")
    w("steps up once, 5 steps down once, 6 repeats up, 7 repeats down; z = 0")
    w("moves memory to memory, 1 compares A with memory, 2 inputs from port C")
    w("to memory, 3 outputs from memory to port C. Every other ED opcode outside")
    w("40-7F and these sixteen is undocumented.")
    w("")
    grid = ["| y \\ z | 0 | 1 | 2 | 3 |", "|---|---|---|---|---|"]
    for y in range(4, 8):
        grid.append(f"| **{y}** | " + " | ".join(cell(ed(0x80 | y << 3 | z)) for z in range(4)) + " |")
    L.extend(grid)
    w("")
    L.extend(listing(eda0, "ED "))
    w("")
    L.extend(panel(eda0, head=["AFTER ED"]))
    w("")

    for pre, reg in (("DD", "IX"), ("FD", "IY")):
        entries = [(op, index(op, reg)) for op in range(256)]
        entries = [(op, i) for op, i in entries if i]
        w(f"### {pre}, the {reg} forms {{{pre}}}")
        w("")
        w(f"`{pre}` before an instruction that uses HL makes it use {reg} instead, and")
        w(f"turns `(HL)` into `({reg}+d)`, with the offset byte straight after the")
        w(f"opcode (before any `n`: `{pre} 36 d n` is `LD ({reg}+d),n`). In an")
        w(f"instruction with `({reg}+d)`, H and L still mean H and L: `{pre} 66 d` is")
        w(f"`LD H,({reg}+d)`. Using H or L alone as the halves of {reg}, and the prefix")
        w("before an instruction with no HL in it, are undocumented. `EX DE,HL` and")
        w("the block instructions ignore the prefix.")
        w("")
        L.extend(listing(entries, f"{pre} "))
        w("")
        L.extend(panel(entries, head=[f"AFTER {pre}"]))
        w("")

    for pre, reg in (("DD", "IX"), ("FD", "IY")):
        entries = [(op, index_cb(op, reg)) for op in range(256)]
        entries = [(op, i) for op, i in entries if i]
        w(f"### {pre} CB, {reg} bit operations {{{pre} CB}}")
        w("")
        w(f"Four bytes, and the offset comes before the opcode: `{pre} CB d op`. So")
        w(f"`BIT 0,({reg}+5)` is `{pre} CB 05 46`. Only the forms with z = 6 are")
        w("documented. In the others, undocumented, a rotate, RES or SET also copies")
        w("the result into register z; a BIT acts as its z = 6 form.")
        w("")
        L.extend(listing(entries, f"{pre} CB d "))
        w("")
        w(f"On the panel the operand, always `({reg}+d)`, is left off each line.")
        w("")
        w("```panel")
        w(f"{pre} CB D OP")
        w(f"ALL ({reg}+D)")
        for op, ins in entries:
            w(f"{op:02X} " + ins.mn.replace(f"({reg}+d)", "").rstrip(", ").upper())
        w("```")
        w("")

    return "\n".join(L).rstrip("\n") + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-o", "--output", default=str(OUT), help=f"default: {OUT.relative_to(REPO)}")
    ap.add_argument("--check", action="store_true", help="report whether the file is current; write nothing")
    args = ap.parse_args()
    text = build()
    path = Path(args.output)
    if args.check:
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            print(f"{path} is out of date; run {Path(__file__).name}", file=sys.stderr)
            return 1
        return 0
    path.write_text(text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
