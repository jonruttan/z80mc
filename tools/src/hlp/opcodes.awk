# opcodes.awk: write docs/handbook/07-opcodes.md, every documented Z80 opcode.
#
# Nothing in the tables is typed in. Each opcode byte is split into its
# octal fields and decoded the way the Z80 itself is laid out:
#
#     bits  7 6 | 5 4 3 | 2 1 0
#           x   |   y   |   z        y = p q  (p = bits 5-4, q = bit 3)
#
# x picks one of four quarters of the page, and within a quarter y and z
# pick the operation and its operands from the small tables below. The
# CB, ED, DD and FD prefixes open further pages decoded the same way.
# Only documented instructions are listed. Undocumented opcodes are shown
# as a dash in the grids and left out of the lists.
#
# Run it from the top of the repository. It reads no input: all the work
# is done in BEGIN.
#
#     awk -f tools/src/hlp/opcodes.awk              write docs/handbook/07-opcodes.md
#     awk -v out=FILE -f tools/src/hlp/opcodes.awk  write FILE instead
#     awk -v check=1 -f tools/src/hlp/opcodes.awk   write nothing; if the file is out
#                                                   of date, say so and exit 1
#     awk -v list=1 -f tools/src/hlp/opcodes.awk    print the documented opcodes and
#                                                   write nothing
#
# The list is for other tools to read, one opcode per line, the fields
# separated by tabs: the page ("-" for unprefixed, or cb ed dd fd ddcb
# fdcb), x, y, z and the mnemonic. The pages come in that order, and the
# opcodes 00 to FF within each page.
#
# Portable awk only: the output is the same under the BSD awk in macOS and
# under gawk --posix, so the bit fields are taken with int() and %.

BEGIN {
    table(R, "B|C|D|E|H|L|(HL)|A")                    # r[y], r[z]
    table(RP, "BC|DE|HL|SP")                          # rp[p]
    table(RP2, "BC|DE|HL|AF")                         # rp2[p], PUSH and POP
    table(CC, "NZ|Z|NC|C|PO|PE|P|M")                  # cc[y]
    table(ALU, "ADD A,|ADC A,|SUB |SBC A,|AND |XOR |OR |CP ")
    table(ROT, "RLC|RRC|RL|RR|SLA|SRA||SRL")          # y = 6 (SLL) is undocumented
    table(ACC, "RLCA|RRCA|RLA|RRA|DAA|CPL|SCF|CCF")
    table(BITOP, "|BIT|RES|SET")                      # CB page, x = 1 to 3
    # The ED block instructions, four rows for y = 4 to 7, each with
    # four columns for z = 0 to 3.
    table(BLOCK, "LDI|CPI|INI|OUTI|LDD|CPD|IND|OUTD|" \
                 "LDIR|CPIR|INIR|OTIR|LDDR|CPDR|INDR|OTDR")

    if (out == "")
        out = "docs/handbook/07-opcodes.md"

    decode_all()

    if (list) {
        print_list()
        exit 0
    }

    build()
    doc = document()

    if (check) {
        if (slurp(out) != doc) {
            print out " is out of date; run opcodes.awk" > "/dev/stderr"
            exit 1
        }
        exit 0
    }
    printf "%s", doc > out
    close(out)
    exit 0
}

# Split s at each "|" into arr[0], arr[1], ...
function table(arr, s,    n, i, f) {
    n = split(s, f, "|")
    for (i = 1; i <= n; i++)
        arr[i - 1] = f[i]
}

# ---------------------------------------------------------------- decoding
#
# Each decoder takes an opcode byte, 0 to 255, and returns its type:
# "ins" for a documented instruction, "prefix" for a prefix byte, or ""
# for an undocumented opcode. For an instruction it also sets MN (the
# mnemonic, with the operands in lower case), T (T-states), SIZE (bytes,
# prefixes included) and NOTE. For a prefix byte MN is the prefix.

function ins(mn, t, prefix, note) {
    MN = mn
    T = t ""
    SIZE = prefix + 1 + operand_bytes(mn)
    NOTE = note
    return "ins"
}

function prefix_byte(name) {
    MN = name
    T = SIZE = NOTE = ""
    return "prefix"
}

function undoc() {
    MN = T = SIZE = NOTE = ""
    return ""
}

# The bytes after the opcode: two for nn, and one for each n, d or e that
# stands alone rather than in a register name.
function operand_bytes(mn,    n, s, i) {
    n = 2 * gsub(/nn/, "", mn)
    s = " " mn " "
    for (i = 2; i < length(s); i++)
        if (substr(s, i, 1) ~ /[nde]/ &&
            substr(s, i - 1, 1) !~ /[A-Za-z]/ && substr(s, i + 1, 1) !~ /[A-Za-z]/)
            n++
    return n
}

# The unprefixed page.
function base(op,    x, y, z, p, q) {
    # The octal fields, as drawn at the top: bits 7-6, 5-3 and 2-0, and
    # y split again into bits 5-4 and bit 3.
    x = int(op / 64); y = int(op / 8) % 8; z = op % 8
    p = int(y / 2); q = y % 2
    if (x == 0) {
        if (z == 0) {
            if (y == 0) return ins("NOP", 4)
            if (y == 1) return ins("EX AF,AF'", 4)
            if (y == 2) return ins("DJNZ e", "13/8")
            if (y == 3) return ins("JR e", 12)
            return ins("JR " CC[y - 4] ",e", "12/7")
        }
        if (z == 1) {
            if (q == 0) return ins("LD " RP[p] ",nn", 10)
            return ins("ADD HL," RP[p], 11)
        }
        if (z == 2) {
            if (q == 0) {
                if (p == 0) return ins("LD (BC),A", 7)
                if (p == 1) return ins("LD (DE),A", 7)
                if (p == 2) return ins("LD (nn),HL", 16)
                return ins("LD (nn),A", 13)
            }
            if (p == 0) return ins("LD A,(BC)", 7)
            if (p == 1) return ins("LD A,(DE)", 7)
            if (p == 2) return ins("LD HL,(nn)", 16)
            return ins("LD A,(nn)", 13)
        }
        if (z == 3)
            return ins((q == 0 ? "INC " : "DEC ") RP[p], 6)
        if (z == 4 || z == 5)
            return ins((z == 4 ? "INC " : "DEC ") R[y], (y == 6 ? 11 : 4))
        if (z == 6)
            return ins("LD " R[y] ",n", (y == 6 ? 10 : 7))
        return ins(ACC[y], 4)
    }
    if (x == 1) {
        if (y == 6 && z == 6)               # the slot of LD (HL),(HL)
            return ins("HALT", 4)
        return ins("LD " R[y] "," R[z], (y == 6 || z == 6 ? 7 : 4))
    }
    if (x == 2)
        return ins(ALU[y] R[z], (z == 6 ? 7 : 4))
    # x = 3
    if (z == 0)
        return ins("RET " CC[y], "11/5")
    if (z == 1) {
        if (q == 0) return ins("POP " RP2[p], 10)
        if (p == 0) return ins("RET", 10)
        if (p == 1) return ins("EXX", 4)
        if (p == 2) return ins("JP (HL)", 4)
        return ins("LD SP,HL", 6)
    }
    if (z == 2)
        return ins("JP " CC[y] ",nn", 10)
    if (z == 3) {
        if (y == 0) return ins("JP nn", 10)
        if (y == 1) return prefix_byte("CB")
        if (y == 2) return ins("OUT (n),A", 11)
        if (y == 3) return ins("IN A,(n)", 11)
        if (y == 4) return ins("EX (SP),HL", 19)
        if (y == 5) return ins("EX DE,HL", 4)
        if (y == 6) return ins("DI", 4)
        return ins("EI", 4)
    }
    if (z == 4)
        return ins("CALL " CC[y] ",nn", "17/10")
    if (z == 5) {
        if (q == 0) return ins("PUSH " RP2[p], 11)
        if (p == 0) return ins("CALL nn", 17)
        if (p == 1) return prefix_byte("DD")
        if (p == 2) return prefix_byte("ED")
        return prefix_byte("FD")
    }
    if (z == 6)
        return ins(ALU[y] "n", 7)
    return ins(sprintf("RST %02XH", y * 8), 11)
}

# The CB page: rotates and shifts, then BIT, RES and SET.
function cb(op,    x, y, z) {
    x = int(op / 64); y = int(op / 8) % 8; z = op % 8
    if (x == 0) {
        if (ROT[y] == "")
            return undoc()
        return ins(ROT[y] " " R[z], (z == 6 ? 15 : 8), 1)
    }
    if (z != 6)
        return ins(BITOP[x] " " y "," R[z], 8, 1)
    return ins(BITOP[x] " " y "," R[z], (x == 1 ? 12 : 15), 1)
}

# The ED page. Only x = 1 and the block instructions in x = 2 are
# documented, and not every slot of x = 1.
function ed(op,    x, y, z, p, q, note) {
    x = int(op / 64); y = int(op / 8) % 8; z = op % 8
    p = int(y / 2); q = y % 2
    if (x == 1) {
        if (z == 0) {
            if (y == 6) return undoc()
            return ins("IN " R[y] ",(C)", 12, 1)
        }
        if (z == 1) {
            if (y == 6) return undoc()
            return ins("OUT (C)," R[y], 12, 1)
        }
        if (z == 2)
            return ins((q == 0 ? "SBC" : "ADC") " HL," RP[p], 15, 1)
        if (z == 3) {
            # For HL (p = 2) these repeat the base page's 22 and 2A.
            note = ""
            if (p == 2)
                note = "same as " (q == 0 ? "22" : "2A") ", slower"
            if (q == 0) return ins("LD (nn)," RP[p], 20, 1, note)
            return ins("LD " RP[p] ",(nn)", 20, 1, note)
        }
        if (z == 4) {
            if (y == 0) return ins("NEG", 8, 1)
            return undoc()
        }
        if (z == 5) {
            if (y == 0) return ins("RETN", 14, 1)
            if (y == 1) return ins("RETI", 14, 1)
            return undoc()
        }
        if (z == 6) {
            if (y == 0) return ins("IM 0", 8, 1)
            if (y == 2) return ins("IM 1", 8, 1)
            if (y == 3) return ins("IM 2", 8, 1)
            return undoc()
        }
        if (y == 0) return ins("LD I,A", 9, 1)
        if (y == 1) return ins("LD R,A", 9, 1)
        if (y == 2) return ins("LD A,I", 9, 1)
        if (y == 3) return ins("LD A,R", 9, 1)
        if (y == 4) return ins("RRD", 18, 1)
        if (y == 5) return ins("RLD", 18, 1)
        return undoc()
    }
    if (x == 2 && z <= 3 && y >= 4)
        return ins(BLOCK[(y - 4) * 4 + z], (y < 6 ? 16 : "21/16"), 1)
    return undoc()
}

# The DD and FD pages: the IX or IY form of an unprefixed opcode, if it
# is a documented one. reg is IX or IY.
function index_form(op, reg,    x, z, mn, t, s) {
    # EX DE,HL (EB) and HALT (76) ignore the prefix.
    if (base(op) != "ins" || op == 235 || op == 118)
        return undoc()
    x = int(op / 64); z = op % 8
    mn = MN; t = T
    if (mn == "JP (HL)")
        return ins("JP (" reg ")", 8, 1)
    if (index(mn, "(HL)")) {
        gsub(/\(HL\)/, "(" reg "+d)", mn)
        return ins(mn, (x == 0 && (z == 4 || z == 5) ? 23 : 19), 1)
    }
    # Pad with spaces so that the patterns below also match at the ends.
    s = " " mn " "
    # H or L alone, not in HL: the undocumented halves of IX and IY.
    if (match(s, /[^A-Z(][HL][^A-Z)]/))
        return undoc()
    # No HL as a word of its own: the prefix does nothing documented.
    if (!match(s, /[^A-Za-z0-9_]HL[^A-Za-z0-9_]/))
        return undoc()
    while (match(s, /[^A-Za-z0-9_]HL[^A-Za-z0-9_]/))
        s = substr(s, 1, RSTART) reg substr(s, RSTART + 3)
    return ins(substr(s, 2, length(s) - 2), t + 4, 1)
}

# DD CB d op and FD CB d op. Only the (IX+d) forms, z = 6, are documented.
function index_cb(op, reg,    x, y, z) {
    x = int(op / 64); y = int(op / 8) % 8; z = op % 8
    if (z != 6)
        return undoc()
    if (x == 0) {
        if (ROT[y] == "")
            return undoc()
        return ins(ROT[y] " (" reg "+d)", 23, 2)
    }
    return ins(BITOP[x] " " y ",(" reg "+d)", (x == 1 ? 20 : 23), 2)
}

# Decode every page once, into TYPE, MNEM, TSTATES, BYTES and NOTES,
# each indexed by the page name and the opcode.
function decode_all(    op) {
    for (op = 0; op < 256; op++) {
        keep("-", op, base(op))
        keep("cb", op, cb(op))
        keep("ed", op, ed(op))
        keep("dd", op, index_form(op, "IX"))
        keep("fd", op, index_form(op, "IY"))
        keep("ddcb", op, index_cb(op, "IX"))
        keep("fdcb", op, index_cb(op, "IY"))
    }
}

function keep(page, op, type) {
    TYPE[page, op] = type
    MNEM[page, op] = MN
    TSTATES[page, op] = T
    BYTES[page, op] = SIZE
    NOTES[page, op] = NOTE
}

function print_list(    pages, n, i, op) {
    n = split("- cb ed dd fd ddcb fdcb", pages, " ")
    for (i = 1; i <= n; i++)
        for (op = 0; op < 256; op++)
            if (TYPE[pages[i], op] == "ins")
                printf "%s\t%d\t%d\t%d\t%s\n", pages[i],
                    int(op / 64), int(op / 8) % 8, op % 8, MNEM[pages[i], op]
}

# ---------------------------------------------------------------- output

# Add a line to the file.
function w(s) {
    LINE[++NLINE] = s
}

# Fill a paragraph into lines of at most width characters. This is what
# Python's textwrap.wrap did for the generator before it: greedy, a word
# at a time. Unlike textwrap it never breaks a word, at a hyphen or
# otherwise, and the paragraphs here need neither.
function wrap(text, width,    n, word, i, line) {
    n = split(text, word, " ")
    line = ""
    for (i = 1; i <= n; i++) {
        if (line == "")
            line = word[i]
        else if (length(line) + 1 + length(word[i]) <= width)
            line = line " " word[i]
        else {
            w(line)
            line = word[i]
        }
    }
    if (line != "")
        w(line)
}

# A table rule with n columns.
function dashes(n,    s) {
    s = ""
    while (n-- > 0)
        s = s "|---"
    return s "|"
}

function cell(page, op) {
    if (TYPE[page, op] == "ins")
        return "`" MNEM[page, op] "`"
    if (TYPE[page, op] == "prefix")
        return "*" MNEM[page, op] " prefix*"
    return "—"
}

# One quarter of a page as a grid: rows y from first_y to 7, columns z
# from 0 to ncols - 1.
function octal_grid(page, x, first_y, ncols,    y, z, row) {
    row = "| y \\ z |"
    for (z = 0; z < ncols; z++)
        row = row " " z " |"
    w(row)
    w(dashes(ncols + 1))
    for (y = first_y; y < 8; y++) {
        row = "| **" y "** |"
        for (z = 0; z < ncols; z++)
            row = row " " cell(page, x * 64 + y * 8 + z) " |"
        w(row)
    }
}

# The documented opcodes from lo to hi, pre before each opcode in hex.
function listing(page, lo, hi, pre,    op, mn) {
    w("| Opcode | Octal | Instruction | Bytes | T-states |")
    w("|---|---|---|---|---|")
    for (op = lo; op <= hi; op++) {
        if (TYPE[page, op] == "prefix")
            w(sprintf("| %s%02X | %03o | *%s prefix* | | |", pre, op, op, MNEM[page, op]))
        else if (TYPE[page, op] == "ins") {
            mn = "`" MNEM[page, op] "`"
            if (NOTES[page, op] != "")
                mn = mn " (" NOTES[page, op] ")"
            w(sprintf("| %s%02X | %03o | %s | %s | %s |", pre, op, op, mn,
                BYTES[page, op], TSTATES[page, op]))
        }
    }
}

# A panel block of the given paragraphs, split at "|". The panel shows a
# line of any length and slides along it, so each paragraph is one line
# of the block: whole sentences in capitals, with no "|" in them. With
# no text there is no block: a heading with sub-headings need not have
# one.
function hint(lines,    n, i, f) {
    if (lines == "")
        return
    n = split(lines, f, "|")
    w("```panel")
    for (i = 1; i <= n; i++)
        w(f[i])
    w("```")
    w("")
}

# One opcode as the panel shows it: the opcode, then the instruction, in
# 14 characters at most. The DD CB and FD CB pages leave off the operand,
# always (IX+d) or (IY+d), and a line that would still be too long loses
# the "A," of ADD, ADC and SBC.
function panel_line(page, op,    mn) {
    if (TYPE[page, op] == "prefix")
        return sprintf("%02X PREFIX", op)
    mn = toupper(MNEM[page, op])
    if (page == "ddcb" || page == "fdcb") {
        sub(/\(I[XY]\+D\)/, "", mn)         # drop the operand,
        sub(/[, ]+$/, "", mn)               # and the comma or space before it
    }
    if (length(mn) > 11)
        sub(/ A,/, " ", mn)
    return sprintf("%02X %s", op, mn)
}

# How many opcodes of the row of eight starting at op the lists show.
function row_count(page, op,    i, n) {
    n = 0
    for (i = op; i < op + 8; i++)
        if (TYPE[page, i] != "")
            n++
    return n
}

# One panel page: a heading named for its span of opcodes, and the
# opcodes one to a line.
function leaf(page, lo, hi, hashes, lead,    op, span) {
    span = sprintf("%02X-%02X", lo, hi)
    w(hashes " " lead " " span " {" span "}")
    w("")
    w("```panel")
    for (op = lo; op <= hi; op++)
        if (TYPE[page, op] != "")
            w(panel_line(page, op))
    w("```")
    w("")
}

# The panel pages for the opcodes from lo to hi, a multiple of eight
# opcodes. The display reads a page of up to eight lines well, so a page
# is one row of eight opcodes, or several rows that follow one another
# where they are sparse and still fit. A row with nothing documented gets
# no page, and a page is named from its first row to its last.
function leaves(page, lo, hi, hashes, lead,    r, c, n, first, last) {
    n = 0
    for (r = lo; r <= hi; r += 8) {
        c = row_count(page, r)
        if (c == 0)
            continue
        if (n > 0 && n + c > 8) {
            leaf(page, first, last, hashes, lead)
            n = 0
        }
        if (n == 0)
            first = r
        last = r + 7
        n += c
    }
    if (n > 0)
        leaf(page, first, last, hashes, lead)
}

# All 256 unprefixed opcodes, by high and low hex digit.
function full_grid(    hi, lo, row) {
    row = "| |"
    for (lo = 0; lo < 16; lo++)
        row = row sprintf(" x%X |", lo)
    w(row)
    w(dashes(17))
    for (hi = 0; hi < 16; hi++) {
        row = sprintf("| **%Xx** |", hi)
        for (lo = 0; lo < 16; lo++)
            row = row " " cell("-", hi * 16 + lo) " |"
        w(row)
    }
}

# One quarter of the unprefixed page. lines is its panel text, one or
# two paragraphs for hint().
function base_topic(x, name, text, lines) {
    w("### Opcodes " name " {" name "}")
    w("")
    wrap(text, 74)
    w("")
    octal_grid("-", x, 0, 8)
    w("")
    listing("-", x * 64, x * 64 + 63, "")
    w("")
    hint(lines)
    leaves("-", x * 64, x * 64 + 63, "####", "Opcodes")
}

# One quarter of the CB page.
function cb_topic(x, name, what, text, lines) {
    w("### CB " name ", " what " {" name "}")
    w("")
    wrap("Two bytes, `CB` then the opcode. " text, 74)
    w("")
    octal_grid("cb", x, 0, 8)
    w("")
    listing("cb", x * 64, x * 64 + 63, "CB ")
    w("")
    hint(lines)
    leaves("cb", x * 64, x * 64 + 63, "####", "CB")
}

# The DD or FD page.
function index_topic(pre, reg,    page, x) {
    page = tolower(pre)
    w("## " pre ", the " reg " forms {" pre "}")
    w("")
    w("`" pre "` before an instruction that uses HL makes it use " reg " instead, and")
    w("turns `(HL)` into `(" reg "+d)`, with the offset byte straight after the")
    w("opcode (before any `n`: `" pre " 36 d n` is `LD (" reg "+d),n`). In an")
    w("instruction with `(" reg "+d)`, H and L still mean H and L: `" pre " 66 d` is")
    w("`LD H,(" reg "+d)`. Using H or L alone as the halves of " reg ", and the prefix")
    w("before an instruction with no HL in it, are undocumented. `EX DE,HL` and")
    w("the block instructions ignore the prefix.")
    w("")
    listing(page, 0, 255, pre " ")
    w("")
    w("The panel lists only these opcodes, the ones the prefix changes, a few")
    w("rows of eight to a page. To fit the display's 14 characters it writes")
    w("`ADD A,(" reg "+d)`, `ADC A,(" reg "+d)` and `SBC A,(" reg "+d)` without the `A,`:")
    w("`86 ADD (" reg "+D)`.")
    w("")
    hint(pre " BEFORE AN INSTRUCTION THAT USES HL MAKES IT USE " reg " INSTEAD, AND " \
         "TURNS (HL) INTO (" reg "+D). THE OFFSET BYTE D COMES STRAIGHT AFTER THE " \
         "OPCODE, BEFORE ANY N: " pre " 36 D N IS LD (" reg "+D),N." \
         "|H AND L STILL MEAN H AND L BESIDE (" reg "+D): " pre " 66 D IS " \
         "LD H,(" reg "+D). EX DE,HL AND THE BLOCK INSTRUCTIONS IGNORE THE PREFIX. " \
         "ONLY THE OPCODES THE PREFIX CHANGES ARE LISTED, AND ADD, ADC AND SBC " \
         "ARE WRITTEN WITHOUT THE A, AS IN 86 ADD (" reg "+D).")
    for (x = 0; x < 4; x++)
        leaves(page, x * 64, x * 64 + 63, "###", pre)
}

# The DD CB or FD CB page. On the panel the operand is left off.
function index_cb_topic(pre, reg,    page, x) {
    page = tolower(pre) "cb"
    w("## " pre " CB, " reg " bit operations {" pre " CB}")
    w("")
    w("Four bytes, and the offset comes before the opcode: `" pre " CB d op`. So")
    w("`BIT 0,(" reg "+5)` is `" pre " CB 05 46`. Only the forms with z = 6 are")
    w("documented. In the others, undocumented, a rotate, RES or SET also copies")
    w("the result into register z; a BIT acts as its z = 6 form.")
    w("")
    listing(page, 0, 255, pre " CB d ")
    w("")
    w("On the panel the operand, always `(" reg "+d)`, is left off each line.")
    w("")
    hint(pre " CB OPCODES ARE FOUR BYTES, AND THE OFFSET COMES BEFORE THE OPCODE: " \
         pre " CB, THEN D, THEN THE OPCODE. SO BIT 0,(" reg "+5) IS " pre " CB 05 46." \
         "|EVERY ROW ACTS ON (" reg "+D), SO THE OPERAND IS LEFT OFF: 06 RLC IS " \
         "RLC (" reg "+D). ONLY THESE FORMS ARE DOCUMENTED.")
    for (x = 0; x < 4; x++)
        leaves(page, x * 64, x * 64 + 63, "###", pre " CB")
}

function build() {
    w("<!-- Made by tools/src/hlp/opcodes.awk. Edit opcodes.awk, not this file. -->")
    w("")
    w("# Opcodes {OPS}")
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
    w("This is a domain of its own, with a topic for each page of opcodes: the")
    w("unprefixed page, then the pages the CB, ED, DD and FD prefixes open. On")
    w("the panel a page is walked by the hex digits of the opcode: first the")
    w("quarter of the page it is in (`00-3F`, `40-7F`, `80-BF` or `C0-FF`), then")
    w("its row of eight (`00-07`, `08-0F` and so on), which lists its opcodes one")
    w("to a line. Where a page has few documented opcodes, rows that follow one")
    w("another share a list and the quarters may be left out.")
    w("")
    hint("EVERY DOCUMENTED Z80 INSTRUCTION IS LISTED HERE BY OPCODE. EACH ROW IS " \
         "THE OPCODE IN HEX, THEN THE INSTRUCTION. FLAGS AND FULLER DESCRIPTIONS " \
         "ARE WITH EACH INSTRUCTION IN THE CPU DOMAIN." \
         "|TO FIND AN OPCODE, CHOOSE ITS PAGE, THEN THE QUARTER OF THE PAGE IT IS " \
         "IN, SUCH AS 40-7F, THEN ITS ROW OF EIGHT, SUCH AS 48-4F. WHERE A PAGE " \
         "HAS FEW DOCUMENTED OPCODES, ROWS SHARE A LIST AND THE QUARTERS MAY BE " \
         "LEFT OUT. UNDOCUMENTED OPCODES ARE NOT LISTED.")
    w("## Legend {LEGEND}")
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
    w("the operand letters in capitals: `NN`, `N`, `E`, `D`. The bytes, the")
    w("octal and the T-states are only in the lists here.")
    w("")
    hint("EACH ROW IS THE OPCODE IN HEX, THEN THE INSTRUCTION. THE LETTERS N, NN, " \
         "E AND D IN AN INSTRUCTION STAND FOR BYTES THAT FOLLOW THE OPCODE." \
         "|N IS AN 8 BIT VALUE, THE BYTE AFTER THE OPCODE. NN IS A 16 BIT VALUE, " \
         "TWO BYTES AFTER THE OPCODE, LOW BYTE FIRST, SO LD HL,1234 IS 21 34 12." \
         "|E IS A RELATIVE JUMP: ONE SIGNED BYTE AFTER THE OPCODE, COUNTED FROM " \
         "THE ADDRESS OF THE NEXT INSTRUCTION. 18 FE IS A JR THAT JUMPS TO " \
         "ITSELF. D IS THE SIGNED OFFSET IN (IX+D) AND (IY+D), FROM -128 TO +127." \
         "|R IN THE TEXT OF THESE PAGES STANDS FOR A REGISTER. THE OPCODES NUMBER " \
         "THE REGISTERS B C D E H L (HL) AND A AS 0 TO 7, SO A ROW OF EIGHT " \
         "OPCODES OFTEN RUNS THROUGH THEM IN THAT ORDER." \
         "|THE LENGTH IN BYTES, THE OCTAL FORM AND THE TIME IN T-STATES ARE NOT " \
         "ON THE PANEL. THEY ARE IN THE OPCODE LISTS OF THE HANDBOOK ITSELF.")

    w("## The unprefixed page {BASE}")
    w("")
    w("All 256 single-byte opcodes at a glance; row is the high hex digit, column")
    w("the low. Instructions with operands take more bytes after the opcode.")
    w("")
    full_grid()
    w("")
    hint("THE UNPREFIXED PAGE HOLDS THE 256 SINGLE BYTE OPCODES. AN INSTRUCTION " \
         "WITH OPERANDS TAKES MORE BYTES AFTER THE OPCODE." \
         "|FOUR OF THESE BYTES ARE PREFIXES THAT OPEN FURTHER PAGES: CB, DD, ED " \
         "AND FD. THE BYTE AFTER A PREFIX IS LOOKED UP ON THAT PREFIX'S PAGE.")

    # The paragraphs of the topics below are filled by wrap(), so where
    # their pieces are split here does not matter.
    base_topic(0, "00-3F",
        "x = 0: relative jumps, 16-bit loads and adds, indirect loads, " \
        "INC and DEC, 8-bit immediate loads, and the accumulator rotates and " \
        "flag operations. z picks the type of operation and y (or p and q) its " \
        "operands.",
        "OPCODES 00-3F ARE THE RELATIVE JUMPS, THE 16 BIT LOADS AND ADDS, THE " \
        "INDIRECT LOADS, INC AND DEC, THE 8 BIT IMMEDIATE LOADS, AND THE " \
        "ACCUMULATOR ROTATES AND FLAG OPERATIONS.")
    base_topic(1, "40-7F",
        "x = 1: `LD r[y],r[z]`, every register to every register. The one " \
        "slot that would be `LD (HL),(HL)`, 76, is `HALT`. Octal makes this " \
        "page easy: 1yz copies register z into register y, with " \
        "B C D E H L (HL) A numbered 0 to 7.",
        "OPCODES 40-7F ARE LD R,R, FROM EVERY REGISTER TO EVERY REGISTER. THE " \
        "ONE SLOT THAT WOULD BE LD (HL),(HL), 76, IS HALT." \
        "|EACH ROW OF EIGHT LOADS ONE REGISTER FROM B C D E H L (HL) AND A IN " \
        "TURN. THE ROWS THEMSELVES RUN THROUGH THE REGISTERS IN THE SAME ORDER, " \
        "FROM LD B AT 40-47 TO LD A AT 78-7F.")
    base_topic(2, "80-BF",
        "x = 2: the eight arithmetic and logic operations on A, with y the " \
        "operation (ADD ADC SUB SBC AND XOR OR CP) and z the register (B C D " \
        "E H L (HL) A).",
        "OPCODES 80-BF ARE THE EIGHT ARITHMETIC AND LOGIC OPERATIONS ON A. EACH " \
        "ROW OF EIGHT IS ONE OPERATION, IN THE ORDER ADD, ADC, SUB, SBC, AND, " \
        "XOR, OR, THEN CP." \
        "|WITHIN A ROW THE OPERAND IS B C D E H L (HL) AND A IN TURN.")
    base_topic(3, "C0-FF",
        "x = 3: conditional and plain returns, jumps and calls, PUSH and POP, " \
        "the immediate forms of the eight ALU operations, the RST restarts, " \
        "and the four prefix bytes.",
        "OPCODES C0-FF ARE THE CONDITIONAL AND PLAIN RETURNS, JUMPS AND CALLS, " \
        "PUSH AND POP, THE IMMEDIATE FORMS OF THE EIGHT ARITHMETIC AND LOGIC " \
        "OPERATIONS, THE RST RESTARTS, AND THE FOUR PREFIX BYTES.")

    w("## The CB page {CB}")
    w("")
    w("Two bytes, `CB` then the opcode: the rotates and shifts of any register,")
    w("and the test, reset and set of any bit of any register. z is the")
    w("register, B C D E H L (HL) A as 0 to 7, in every quarter of the page.")
    w("")
    hint("THE CB PAGE IS TWO BYTES, CB THEN THE OPCODE. IT HOLDS THE ROTATES AND " \
         "SHIFTS OF ANY REGISTER, AND THE TEST, RESET AND SET OF ANY BIT OF ANY " \
         "REGISTER." \
         "|IN EVERY QUARTER OF THE CB PAGE A ROW OF EIGHT RUNS THROUGH THE " \
         "REGISTERS B C D E H L (HL) AND A IN TURN.")
    cb_topic(0, "00-3F", "rotates and shifts",
        "x = 0: rotate or shift r[z]; y is the operation " \
        "(RLC RRC RL RR SLA SRA, -, SRL). y = 6 is the undocumented SLL.",
        "CB 00-3F ROTATE OR SHIFT A REGISTER. EACH ROW OF EIGHT IS ONE " \
        "OPERATION, IN THE ORDER RLC, RRC, RL, RR, SLA, SRA, THEN SRL AT 38-3F. " \
        "THE ROW 30-37 IS THE UNDOCUMENTED SLL AND IS NOT LISTED.")
    cb_topic(1, "40-7F", "bit tests",
        "x = 1: `BIT y,r[z]` sets Z when bit y of the register is 0.",
        "CB 40-7F ARE THE BIT TESTS. BIT WITH A BIT NUMBER AND A REGISTER SETS " \
        "THE Z FLAG WHEN THAT BIT OF THE REGISTER IS 0. EACH ROW OF EIGHT TESTS " \
        "ONE BIT, FROM BIT 0 AT 40-47 TO BIT 7 AT 78-7F.")
    cb_topic(2, "80-BF", "bit resets",
        "x = 2: `RES y,r[z]` clears bit y.",
        "CB 80-BF ARE THE BIT RESETS. RES WITH A BIT NUMBER AND A REGISTER " \
        "CLEARS THAT BIT OF THE REGISTER. EACH ROW OF EIGHT CLEARS ONE BIT, " \
        "FROM BIT 0 AT 80-87 TO BIT 7 AT B8-BF.")
    cb_topic(3, "C0-FF", "bit sets",
        "x = 3: `SET y,r[z]` sets bit y.",
        "CB C0-FF ARE THE BIT SETS. SET WITH A BIT NUMBER AND A REGISTER SETS " \
        "THAT BIT OF THE REGISTER. EACH ROW OF EIGHT SETS ONE BIT, FROM BIT 0 " \
        "AT C0-C7 TO BIT 7 AT F8-FF.")

    w("## The ED page {ED}")
    w("")
    w("Two bytes or more, `ED` then the opcode. Only two parts of the page are")
    w("documented: most of 40-7F, and the sixteen block instructions in A0-BB.")
    w("")
    hint("THE ED PAGE IS TWO BYTES OR MORE, ED THEN THE OPCODE. ONLY TWO PARTS OF " \
         "THE PAGE ARE DOCUMENTED: MOST OF 40-7F, AND THE SIXTEEN BLOCK " \
         "INSTRUCTIONS IN A0-BB.")
    w("### ED 40-7F {40-7F}")
    w("")
    w("Two bytes or more, `ED` then the opcode: port I/O through C, 16-bit")
    w("arithmetic with carry, 16-bit loads to and from memory for every pair,")
    w("`NEG`, the interrupt returns and modes, the I and R registers, and the")
    w("decimal digit rotates. The other slots of x = 1, ED 70 and ED 71 among")
    w("them, mostly repeat these and are undocumented.")
    w("")
    octal_grid("ed", 1, 0, 8)
    w("")
    listing("ed", 64, 127, "ED ")                  # 40-7F
    w("")
    hint("ED 40-7F HOLD PORT INPUT AND OUTPUT THROUGH C, 16 BIT ARITHMETIC WITH " \
         "CARRY, 16 BIT LOADS TO AND FROM MEMORY FOR EVERY PAIR, NEG, THE " \
         "INTERRUPT RETURNS AND MODES, THE I AND R REGISTERS, AND THE DECIMAL " \
         "DIGIT ROTATES." \
         "|ED 63 AND ED 6B, THE LOADS FOR HL, DO THE SAME AS 22 AND 2A BUT ARE " \
         "SLOWER. THE OTHER SLOTS OF ED 40-7F MOSTLY REPEAT THE LISTED ONES AND " \
         "ARE UNDOCUMENTED.")
    leaves("ed", 64, 127, "####", "ED")

    w("### ED A0-BB, block {A0-BB}")
    w("")
    w("The block instructions: x = 2, y from 4 to 7, z from 0 to 3. y = 4")
    w("steps up once, 5 steps down once, 6 repeats up, 7 repeats down; z = 0")
    w("moves memory to memory, 1 compares A with memory, 2 inputs from port C")
    w("to memory, 3 outputs from memory to port C. Every other ED opcode outside")
    w("40-7F and these sixteen is undocumented.")
    w("")
    octal_grid("ed", 2, 4, 4)
    w("")
    listing("ed", 160, 191, "ED ")                 # A0-BF
    w("")
    hint("ED A0-BB ARE THE SIXTEEN BLOCK INSTRUCTIONS. A0-A3 STEP UP ONCE AND " \
         "A8-AB STEP DOWN ONCE. B0-B3 REPEAT UPWARDS AND B8-BB REPEAT DOWNWARDS." \
         "|IN EACH OF THOSE FOUR GROUPS THE OPCODES COPY MEMORY TO MEMORY, " \
         "COMPARE A WITH MEMORY, INPUT FROM PORT C TO MEMORY, AND OUTPUT FROM " \
         "MEMORY TO PORT C, IN THAT ORDER.")
    leaves("ed", 160, 191, "####", "ED")

    index_topic("DD", "IX")
    index_topic("FD", "IY")
    index_cb_topic("DD", "IX")
    index_cb_topic("FD", "IY")
}

# The lines from build() as one string. Each line ends in a newline, and
# blank lines at the end are dropped.
function document(    s, n, i) {
    n = NLINE
    while (n > 0 && LINE[n] == "")
        n--
    s = ""
    for (i = 1; i <= n; i++)
        s = s LINE[i] "\n"
    return s
}

# The whole of a file as one string, or "" if it cannot be read. With RS
# set to a byte the file does not hold, one getline reads all of it,
# newlines included.
function slurp(file,    rs, s) {
    rs = RS
    RS = "\001"
    if ((getline s < file) <= 0)
        s = ""
    RS = rs
    close(file)
    return s
}
