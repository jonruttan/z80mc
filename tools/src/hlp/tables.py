#!/usr/bin/env python3
"""Fill the generated parts of docs/handbook/06-tables.md.

The ASCII table, the number-base tables, the byte table and the
seven-segment font tables are computed here, the font straight from the
firmware source, so none of them is typed by hand. Each part sits between two markers in the
handbook file:

    <!-- begin tables.py NAME -->
    ...
    <!-- end tables.py NAME -->

and this script replaces what is between them. The text outside the
markers is the handbook's own and is left alone.

    tables.py [--check]     (--check: report whether the file is current)
"""

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
ASM = REPO / "resources/roms/v15/ZMCV15.ASM"
DOC = REPO / "docs/handbook/06-tables.md"

# Segment of each bit, as the firmware wires port 40 (ASM 251-257).
BIT_SEG = {0: "D", 1: "E", 2: "F", 3: "B", 4: "A", 5: "G", 6: "C"}

CONTROL = [
    ("NUL", "null, the firmware's end of string"),
    ("SOH", "start of heading; starts an XMODEM block"),
    ("STX", "start of text"),
    ("ETX", "end of text; Ctrl-C, break"),
    ("EOT", "end of transmission; ends an XMODEM transfer"),
    ("ENQ", "enquiry"),
    ("ACK", "acknowledge; XMODEM block received"),
    ("BEL", "bell"),
    ("BS", "backspace"),
    ("HT", "horizontal tab"),
    ("LF", "line feed"),
    ("VT", "vertical tab"),
    ("FF", "form feed, new page; clears the LED line"),
    ("CR", "carriage return"),
    ("SO", "shift out"),
    ("SI", "shift in"),
    ("DLE", "data link escape"),
    ("DC1", "device control 1, XON: resume sending"),
    ("DC2", "device control 2"),
    ("DC3", "device control 3, XOFF: pause sending"),
    ("DC4", "device control 4"),
    ("NAK", "negative acknowledge; XMODEM resend"),
    ("SYN", "synchronous idle"),
    ("ETB", "end of transmission block"),
    ("CAN", "cancel; aborts XMODEM"),
    ("EM", "end of medium"),
    ("SUB", "substitute; Ctrl-Z, CP/M's end of a text file"),
    ("ESC", "escape; leaves monitor commands"),
    ("FS", "file separator"),
    ("GS", "group separator"),
    ("RS", "record separator"),
    ("US", "unit separator"),
]


def md_char(c):
    """A printable character as a Markdown code span that survives a table."""
    if c == "|":
        return "`\\|`"
    if c == "`":
        return "`` ` ``"
    if c == " ":
        return "space"
    return f"`{c}`"


def caret(code):
    return "^" + chr(code + 0x40)


def ascii_part():
    out = []
    for block in range(0, 128, 16):
        last = block + 15
        name = f"{block:02X}-{last:02X}"
        if block < 0x20:
            title = f"Codes {name}, control"
        else:
            title = f"Codes {name}"
        out.append(f"### {title} {{{name}}}")
        out.append("")
        panel = []
        if block < 0x20:
            out.append("| Hex | Dec | Binary | Name | Key | Meaning |")
            out.append("|---|---|---|---|---|---|")
            for c in range(block, last + 1):
                nm, meaning = CONTROL[c]
                out.append(f"| {c:02X} | {c} | {c:07b} | {nm} | `{caret(c)}` | {meaning} |")
                panel.append(f"{c:02X} {nm} {caret(c)} {c}")
        else:
            out.append("| Hex | Dec | Binary | Char |")
            out.append("|---|---|---|---|")
            for c in range(block, last + 1):
                if c == 0x7F:
                    out.append(f"| 7F | 127 | 1111111 | DEL, delete (rubout), `^?` |")
                    panel.append("7F DEL 127")
                    continue
                out.append(f"| {c:02X} | {c} | {c:07b} | {md_char(chr(c))} |")
                shown = "SP" if c == 0x20 else chr(c)
                panel.append(f"{c:02X} {shown} {c}")
        out.append("")
        out.append("```panel")
        out.extend(panel)
        out.append("```")
        out.append("")
    return out


def bytes_part():
    out = []
    out.append("Unsigned value of every byte; the row is the high digit, the column the low.")
    out.append("")
    out.append("| | " + " | ".join(f"x{lo:X}" for lo in range(16)) + " |")
    out.append("|---" * 17 + "|")
    for hi in range(16):
        cells = [str(hi * 16 + lo) for lo in range(16)]
        out.append(f"| **{hi:X}x** | " + " | ".join(cells) + " |")
    out.append("")
    out.append("Read as signed (two's complement), rows 0 to 7 are the same and rows 8 to F are")
    out.append("negative:")
    out.append("")
    out.append("| | " + " | ".join(f"x{lo:X}" for lo in range(16)) + " |")
    out.append("|---" * 17 + "|")
    for hi in range(8, 16):
        cells = [str(hi * 16 + lo - 256) for lo in range(16)]
        out.append(f"| **{hi:X}x** | " + " | ".join(cells) + " |")
    out.append("")
    for block in range(0, 256, 32):
        last = block + 31
        name = f"{block:02X}-{last:02X}"
        out.append(f"### Bytes {name} {{{name}}}")
        out.append("")
        if block < 0x80:
            out.append(f"Hex and decimal; as signed bytes these are the same, {block} to {last}.")
        else:
            out.append(f"Hex, unsigned decimal, signed decimal ({block - 256} to {last - 256}).")
        out.append("")
        out.append("```panel")
        for b in range(block, last + 1):
            if b < 0x80:
                out.append(f"{b:02X} {b}")
            else:
                out.append(f"{b:02X} {b} {b - 256}")
        out.append("```")
        out.append("")
    return out


def read_font():
    """LED_HEX (16 bytes) and LED_FONT (codes 20-7F), with their source lines."""
    lines = ASM.read_text(encoding="latin-1").splitlines()

    def grab(label, rows):
        start = next(i for i, l in enumerate(lines) if re.match(label + r"\s+DB\b", l))
        values = []
        for i in range(start, start + rows):
            code = lines[i].split(";")[0]
            found = re.findall(r"%([01]{8})", code)
            if len(found) != 8:
                raise SystemExit(f"{ASM}:{i + 1}: expected 8 bytes, found {len(found)}")
            values += [int(v, 2) for v in found]
        return values, start + 1, start + rows

    hexd, h0, h1 = grab("LED_HEX", 2)
    font, f0, f1 = grab("LED_FONT", 12)
    return hexd, (h0, h1), font, (f0, f1)


def segs(byte):
    lit = {BIT_SEG[b] for b in range(7) if byte >> b & 1}
    return "".join(s for s in "ABCDEFG" if s in lit) or "none"


def font_part():
    hexd, (h0, h1), font, (f0, f1) = read_font()
    for b in hexd + font:
        if not b & 0x80:
            raise SystemExit(f"font byte {b:02X} has bit 7 clear")
    out = []
    out.append(f"### Hex digits {{DIGITS}}")
    out.append("")
    out.append(f"The firmware's own table for hex digits, `LED_HEX` (ASM {h0}-{h1}), assembled at")
    out.append("2900 (LST 7259). The digit's value is the low byte of its address, so")
    out.append("`LD H,29h : LD L,A : LD A,(HL)` turns a value 0-F in A into its pattern")
    out.append("(ASM 4938-4942). These are the same bytes as the digits and capitals in")
    out.append("the character font below.")
    out.append("")
    out.append("| Digit | Byte | Segments |")
    out.append("|---|---|---|")
    panel = []
    for v, b in enumerate(hexd):
        out.append(f"| {v:X} | {b:02X} | {segs(b)} |")
        panel.append(f"{v:X} {b:02X}")
    out.append("")
    out.append("```panel")
    out.extend(panel)
    out.append("```")
    out.append("")
    for block in range(0x20, 0x80, 16):
        last = block + 15
        name = f"{block:02X}-{last:02X}"
        rows = f"ASM {f0 + (block - 0x20) // 8}-{f0 + (block - 0x20) // 8 + 1}"
        out.append(f"### Font {name} {{{name}}}")
        out.append("")
        out.append(f"From `LED_FONT` ({rows}), at {0x2900 + block:04X}-{0x2900 + last:04X}.")
        out.append("")
        out.append("| Code | Char | Byte | Segments |")
        out.append("|---|---|---|---|")
        panel = []
        for c in range(block, last + 1):
            b = font[c - 0x20]
            if c == 0x7F:
                ch, shown = "DEL", "DEL"
            elif c == 0x20:
                ch, shown = "space", "SP"
            else:
                ch, shown = md_char(chr(c)), chr(c)
            out.append(f"| {c:02X} | {ch} | {b:02X} | {segs(b)} |")
            panel.append(f"{c:02X} {shown} {b:02X}")
        out.append("")
        out.append("```panel")
        out.extend(panel)
        out.append("```")
        out.append("")
    return out


def sub(name, title, prose, table, panel):
    """One generated sub-topic: heading, prose, a Markdown table, a panel block."""
    out = [f"### {title} {{{name}}}", ""] + prose + [""] + table + ["", "```panel"] + panel + ["```", ""]
    return out


def powers_part():
    out = []
    out += sub("NIBBLE", "Nibbles",
               ["A hex digit is four bits, a nibble; a byte is two of them."],
               ["| Hex | Dec | Binary |", "|---|---|---|"]
               + [f"| {v:X} | {v} | {v:04b} |" for v in range(16)],
               [f"{v:X} {v} {v:04b}" for v in range(16)])
    twos = list(range(17)) + [19, 20]
    out += sub("2^N", "Powers of two",
               ["2 to the power n is a 1 followed by n zero bits. The 2^n up to 2^16 cover",
                "every size in a 64K address space; 2^19 and 2^20 are 512K and 1M."],
               ["| n | 2^n | Hex |", "|---|---|---|"]
               + [f"| {n} | {2 ** n} | {2 ** n:X} |" for n in twos],
               [f"2^{n} {2 ** n}" for n in twos])
    out += sub("16^N", "Powers of sixteen",
               ["Each hex digit to the left is worth sixteen times the one to its right."],
               ["| n | 16^n | Hex |", "|---|---|---|"]
               + [f"| {n} | {16 ** n} | {16 ** n:X} |" for n in range(6)],
               [f"16^{n} {16 ** n}" for n in range(6)])
    return out


def convert_part():
    out = []
    places = [0x1000, 0x100, 0x10]
    out += sub("TO 10", "Hex to decimal",
               ["Look up each digit in its column and add. For example 1234h is",
                "1000h + 200h + 30h + 4 = 4096 + 512 + 48 + 4 = 4660. On the panel, each",
                "line is a hex digit in its place, then its decimal value."],
               ["| Digit | d000h | d00h | d0h |", "|---|---|---|---|"]
               + [f"| {d:X} | {d * 0x1000} | {d * 0x100} | {d * 0x10} |" for d in range(1, 16)],
               [f"{d * p:X} {d * p}" for p in places for d in range(1, 16)])
    dec = [(p, d) for p in (10, 100, 1000, 10000) for d in range(1, 10) if p * d <= 0xFFFF]
    out += sub("TO 16", "Decimal to hex",
               ["The other way round: split the number into its decimal digits, look up",
                "each in its column, and add in hex. For example 4660 is 4000 + 600 + 60,",
                "which is FA0h + 258h + 3Ch = 1234h. The d0000 column stops at 60000, the",
                "last that fits in 16 bits."],
               ["| Digit | d0000 | d000 | d00 | d0 |", "|---|---|---|---|---|"]
               + ["| {} | {} | {:X} | {:X} | {:X} |".format(
                   d, f"{d * 10000:X}" if d * 10000 <= 0xFFFF else "—",
                   d * 1000, d * 100, d * 10) for d in range(1, 10)],
               [f"{p * d} {p * d:X}" for p, d in sorted(dec)])
    return out


PARTS = {"ascii": ascii_part, "powers": powers_part, "convert": convert_part,
         "bytes": bytes_part, "font": font_part}


def fill(text):
    for name, make in PARTS.items():
        begin = f"<!-- begin tables.py {name} -->"
        end = f"<!-- end tables.py {name} -->"
        pat = re.compile(re.escape(begin) + r"\n.*?" + re.escape(end), re.S)
        if not pat.search(text):
            raise SystemExit(f"{DOC}: no {begin} ... {end}")
        body = "\n".join([begin, ""] + make() + [end])
        text = pat.sub(lambda m: body, text, count=1)
    return text


def main():
    old = DOC.read_text(encoding="utf-8")
    new = fill(old)
    if "--check" in sys.argv[1:]:
        if new != old:
            print(f"{DOC} is out of date; run {Path(__file__).name}", file=sys.stderr)
            return 1
        return 0
    if new != old:
        DOC.write_text(new, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
