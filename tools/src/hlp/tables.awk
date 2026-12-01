# tables.awk: fill the generated parts of docs/handbook/06-tables.md.
#
# The ASCII table and the seven-segment font tables are computed here, the font straight from the
# firmware source (resources/roms/v15/ZMCV15.ASM), so none of them is
# typed by hand. Each part sits between two markers in the handbook file:
#
#     <!-- begin tables.awk NAME -->
#     ...
#     <!-- end tables.awk NAME -->
#
# and this script replaces what is between them. The text outside the
# markers is the handbook's own and is left alone.
#
# Run it from the top of the repository:
#
#     awk -f tools/src/hlp/tables.awk             rewrite the file if it changed
#     awk -v check=1 -f tools/src/hlp/tables.awk  report whether it is current
#
# With check=1 nothing is written: if the file is out of date it says so
# on standard error and exits 1, otherwise it exits 0. For testing,
# -v doc=FILE names another handbook file and -v asm=FILE another
# firmware source.
#
# The front panel reads a page one line at a time, so a page holds eight
# codes: each run of 32 codes (16 for the hex digits) is a heading with
# its pages under it, one table and one panel block to a page. A panel
# line of a page is a row, the code first, then what it is: "41 A",
# "0D CR ^M", and in the font "41 A FE", the byte last. The panel text of
# a heading over a run is not rows but a paragraph or two of whole
# sentences in capitals, each paragraph one line of any length, which the
# panel slides along.
#
# It is plain POSIX awk, so the BSD awk on macOS and gawk --posix give the
# same result. All the work is done in BEGIN; there is no input.

# Append one line to the part being built.
function emit(s) { body = body s "\n" }

# Collect one line for the next panel block: a row of a table, or a
# whole paragraph of a heading's text.
function pline(s) { panel = panel s "\n" }

# A heading depth levels down, with its id in braces, and the blank line
# after it.
function heading(depth, name, title) {
  emit(substr("######", 1, depth) " " title " {" name "}")
  emit("")
}

# The name of a run of codes: "00-07".
function range(lo, hi) { return sprintf("%02X-%02X", lo, hi) }

# Close a table or a heading's text: a blank line, then the collected
# panel lines in a block.
function emit_panel() {
  emit("")
  emit("```panel")
  body = body panel
  panel = ""
  emit("```")
  emit("")
}

# n in binary, padded with zeros to at least width digits.
function bin(n, width,    s) {
  s = ""
  while (n > 0 || length(s) < width) {
    s = (n % 2) s
    n = int(n / 2)
  }
  return s
}

# The value of a string of binary digits.
function frombin(s,    v, i) {
  v = 0
  for (i = 1; i <= length(s); i++)
    v = v * 2 + (substr(s, i, 1) == "1")
  return v
}

# The character with code n (20-7E here, so plain ASCII).
function chr(n) { return sprintf("%c", n) }

# A control code as its Ctrl key, ^@ to ^_.
function caret(code) { return "^" chr(code + 64) }

# A printable character as a Markdown code span that survives a table.
function md_char(c) {
  if (c == "|") return "`\\|`"
  if (c == "`") return "`` ` ``"
  if (c == " ") return "space"
  return "`" c "`"
}

# The segments a font byte lights, in the order A to G, or "none".
function segs(byte,    s, i, seg) {
  s = ""
  for (i = 1; i <= 7; i++) {
    seg = substr("ABCDEFG", i, 1)
    if (int(byte / 2 ^ seg_bit[seg]) % 2)
      s = s seg
  }
  return s == "" ? "none" : s
}

# Print a message on standard error and stop.
function die(msg) {
  print msg > "/dev/stderr"
  exit 1
}

# Record the name and meaning of the next control code.
function control(name, meaning) {
  ctl_name[nctl] = name
  ctl_meaning[nctl] = meaning
  nctl++
}

# The heading over a run of 32 codes: its text and its panel paragraphs,
# which are in panel already.
function ascii_group(lo, title, text) {
  heading(3, range(lo, lo + 31), title)
  emit(text)
  emit_panel()
}

# One page of the ASCII table: the eight codes from lo.
function ascii_page(lo,    c) {
  heading(4, range(lo, lo + 7), "Codes " range(lo, lo + 7))
  if (lo < 32) {
    emit("| Hex | Dec | Binary | Name | Key | Meaning |")
    emit("|---|---|---|---|---|---|")
    for (c = lo; c < lo + 8; c++) {
      emit(sprintf("| %02X | %d | %s | %s | `%s` | %s |",
        c, c, bin(c, 7), ctl_name[c], caret(c), ctl_meaning[c]))
      pline(sprintf("%02X %s %s", c, ctl_name[c], caret(c)))
    }
  } else {
    emit("| Hex | Dec | Binary | Char |")
    emit("|---|---|---|---|")
    for (c = lo; c < lo + 8; c++) {
      if (c == 127) {
        emit("| 7F | 127 | 1111111 | DEL, delete (rubout), `^?` |")
        pline("7F DEL ^?")
      } else {
        emit(sprintf("| %02X | %d | %s | %s |", c, c, bin(c, 7), md_char(chr(c))))
        pline(sprintf("%02X %s", c, (c == 32) ? "SPACE" : chr(c)))
      }
    }
  }
  emit_panel()
}

function ascii_part(    block, c) {
  for (block = 0; block < 128; block += 32) {
    if (block == 0) {
      pline("CODES 00-1F, THE FIRST 32, ARE THE CONTROL CODES. EACH ROW IS THE " \
        "CODE, ITS NAME, THEN THE KEY TO PRESS WITH CTRL HELD, SO 0D CR ^M IS " \
        "CARRIAGE RETURN, TYPED AS CTRL AND M.")
      ascii_group(block, "Control codes 00-1F", \
        "The first 32 codes are the control codes. Key is the key to press with\n" \
        "Ctrl held.")
    } else if (block == 32) {
      pline("CODES 20-3F ARE THE SPACE, PUNCTUATION AND THE DIGITS. THE SPACE IS " \
        "20 AND THE DIGITS 0 TO 9 ARE 30-39.")
      ascii_group(block, "Codes 20-3F", "Space, punctuation and the digits.")
    } else if (block == 64) {
      pline("CODES 40-5F ARE THE CAPITALS, A TO Z AT 41-5A, WITH @ BEFORE THEM " \
        "AND PUNCTUATION AFTER.")
      ascii_group(block, "Codes 40-5F", "The capitals, with `@` before them and punctuation after.")
    } else {
      pline("CODES 60-7F ARE THE SMALL LETTERS, AT 61-7A, WITH ` BEFORE THEM AND " \
        "PUNCTUATION AND DEL AFTER. DEL IS 7F.")
      ascii_group(block, "Codes 60-7F", \
        "The small letters, with `` ` `` before them and punctuation and DEL\n" \
        "after.")
    }
    for (c = block; c < block + 32; c += 8)
      ascii_page(c)
  }
}

# Read the firmware source into asm_line[1..nasm], without the CR of its
# CRLF line ends.
function read_asm(    r, line) {
  nasm = 0
  while ((r = (getline line < asm)) > 0) {
    sub(/\r$/, "", line)
    asm_line[++nasm] = line
  }
  if (r < 0)
    die("tables.awk: cannot read " asm)
  close(asm)
}

# Find the line that starts "LABEL DB" in the firmware source, and read
# the eight %binary bytes on each of it and the rows-1 lines after it
# into values[0], values[1], ... The comment after ";" is skipped.
# Returns the label's line number.
function grab(label, rows, values,    start, i, k, n, code) {
  start = 0
  for (i = 1; i <= nasm; i++) {
    if (asm_line[i] ~ ("^" label "[ \t]+DB([^A-Za-z0-9_]|$)")) {
      start = i
      break
    }
  }
  if (!start)
    die(asm ": no " label " DB")
  k = 0
  for (i = start; i < start + rows; i++) {
    code = asm_line[i]
    if (index(code, ";"))
      code = substr(code, 1, index(code, ";") - 1)
    n = 0
    while (match(code, /%[01][01][01][01][01][01][01][01]/)) {
      values[k++] = frombin(substr(code, RSTART + 1, 8))
      code = substr(code, RSTART + RLENGTH)
      n++
    }
    if (n != 8)
      die(asm ":" i ": expected 8 bytes, found " n)
  }
  return start
}

# One page of the font: the eight codes from lo, which are one line of
# the firmware source, line f0 being the one for 20-27.
function font_page(lo, f0,    c, b, ch, shown) {
  heading(4, range(lo, lo + 7), "Font " range(lo, lo + 7))
  emit(sprintf("From `LED_FONT` (ASM %d), at %04X-%04X.",
    f0 + int((lo - 32) / 8), 10496 + lo, 10496 + lo + 7))
  emit("")
  emit("| Code | Char | Byte | Segments |")
  emit("|---|---|---|---|")
  for (c = lo; c < lo + 8; c++) {
    b = font[c - 32]
    if (c == 127) {
      ch = "DEL"; shown = "DEL"
    } else if (c == 32) {
      ch = "space"; shown = "SPACE"
    } else {
      ch = md_char(chr(c)); shown = chr(c)
    }
    emit(sprintf("| %02X | %s | %02X | %s |", c, ch, b, segs(b)))
    pline(sprintf("%02X %s %02X", c, shown, b))
  }
  emit_panel()
}

function font_part(    h0, f0, i, v, b, block, c, what) {
  # LED_HEX is 16 bytes on 2 lines; LED_FONT is codes 20-7F on 12.
  read_asm()
  h0 = grab("LED_HEX", 2, hexd)
  f0 = grab("LED_FONT", 12, font)
  for (i = 0; i < 16; i++)
    if (hexd[i] < 128)
      die(sprintf("font byte %02X has bit 7 clear", hexd[i]))
  for (i = 0; i < 96; i++)
    if (font[i] < 128)
      die(sprintf("font byte %02X has bit 7 clear", font[i]))

  heading(3, "DIGITS", "Hex digits")
  emit("The firmware's own table for hex digits, `LED_HEX` (ASM " h0 "-" (h0 + 1) "), assembled at")
  emit("2900 (LST 7259). The digit's value is the low byte of its address, so")
  emit("`LD H,29h : LD L,A : LD A,(HL)` turns a value 0-F in A into its pattern")
  emit("(ASM 4938-4942). These are the same bytes as the digits and capitals in")
  emit("the character font below.")
  pline("LED_HEX AT 2900-290F IS THE ROM'S OWN TABLE OF PATTERNS FOR THE HEX " \
    "DIGITS 0 TO F. EACH ROW IS THE DIGIT, THEN ITS PATTERN BYTE. THEY ARE THE " \
    "SAME BYTES AS THE DIGITS AND CAPITALS IN THE CHARACTER FONT.")
  pline("THE DIGIT IS THE LOW BYTE OF ITS PATTERN'S ADDRESS, SO LD H,29 THEN " \
    "LD L,A THEN LD A,(HL) TURNS A VALUE 0 TO F IN A INTO ITS PATTERN.")
  emit_panel()
  for (block = 0; block < 16; block += 8) {
    heading(4, sprintf("%X-%X", block, block + 7), sprintf("Digits %X-%X", block, block + 7))
    emit(sprintf("From `LED_HEX` (ASM %d), at %04X-%04X.",
      h0 + block / 8, 10496 + block, 10496 + block + 7))
    emit("")
    emit("| Digit | Byte | Segments |")
    emit("|---|---|---|")
    for (v = block; v < block + 8; v++) {
      b = hexd[v]
      emit(sprintf("| %X | %02X | %s |", v, b, segs(b)))
      pline(sprintf("%X %02X", v, b))
    }
    emit_panel()
  }

  for (block = 32; block < 128; block += 32) {
    if (block == 32) what = "Space, punctuation and the digits"
    else if (block == 64) what = "The capitals and the punctuation around them"
    else what = "The small letters, the punctuation around them and DEL"
    heading(3, range(block, block + 31), "Font " range(block, block + 31))
    # Each source line holds 8 codes, so a run of 32 is four lines.
    emit(sprintf("%s, from `LED_FONT` (ASM %d-%d), at %04X-%04X.", what,
      f0 + (block - 32) / 8, f0 + (block - 32) / 8 + 3, 10496 + block, 10496 + block + 31))
    pline(sprintf("THE FONT FOR CODES %s, %s, IS AT %04X-%04X IN LED_FONT. EACH " \
      "ROW IS THE CODE, THE CHARACTER, THEN ITS PATTERN BYTE.",
      range(block, block + 31), (block == 32 ? "THE " : "") toupper(what),
      10496 + block, 10496 + block + 31))
    emit_panel()
    for (c = block; c < block + 32; c += 8)
      font_page(c, f0)
  }
}

# The whole handbook file as one string. Every line gets its newline
# back, so the file is taken to end with one.
function read_doc(    s, r, line) {
  s = ""
  while ((r = (getline line < doc)) > 0)
    s = s line "\n"
  if (r < 0)
    die("tables.awk: cannot read " doc)
  close(doc)
  return s
}

# Build the named part into body.
function make(name) {
  body = ""
  panel = ""
  if (name == "ascii") ascii_part()
  else if (name == "font") font_part()
}

# Replace what lies between the first "begin" marker for name (with a
# newline after it) and the next "end" marker for name.
function fill(text, name,    begin, end, b, after, e) {
  begin = "<!-- begin tables.awk " name " -->"
  end = "<!-- end tables.awk " name " -->"
  b = index(text, begin "\n")
  if (b) {
    after = substr(text, b + length(begin) + 1)
    e = index(after, end)
  }
  if (!b || !e)
    die(doc ": no " begin " ... " end)
  make(name)
  return substr(text, 1, b - 1) begin "\n\n" body end substr(after, e + length(end))
}

BEGIN {
  if (doc == "") doc = "docs/handbook/06-tables.md"
  if (asm == "") asm = "resources/roms/v15/ZMCV15.ASM"

  # Bit of each segment, as the firmware wires port 40 (ASM 251-257).
  seg_bit["D"] = 0; seg_bit["E"] = 1; seg_bit["F"] = 2; seg_bit["B"] = 3
  seg_bit["A"] = 4; seg_bit["G"] = 5; seg_bit["C"] = 6

  nctl = 0
  control("NUL", "null, the firmware's end of string")
  control("SOH", "start of heading; starts an XMODEM block")
  control("STX", "start of text")
  control("ETX", "end of text; Ctrl-C, break")
  control("EOT", "end of transmission; ends an XMODEM transfer")
  control("ENQ", "enquiry")
  control("ACK", "acknowledge; XMODEM block received")
  control("BEL", "bell")
  control("BS", "backspace")
  control("HT", "horizontal tab")
  control("LF", "line feed")
  control("VT", "vertical tab")
  control("FF", "form feed, new page; clears the LED line")
  control("CR", "carriage return")
  control("SO", "shift out")
  control("SI", "shift in")
  control("DLE", "data link escape")
  control("DC1", "device control 1, XON: resume sending")
  control("DC2", "device control 2")
  control("DC3", "device control 3, XOFF: pause sending")
  control("DC4", "device control 4")
  control("NAK", "negative acknowledge; XMODEM resend")
  control("SYN", "synchronous idle")
  control("ETB", "end of transmission block")
  control("CAN", "cancel; aborts XMODEM")
  control("EM", "end of medium")
  control("SUB", "substitute; Ctrl-Z, CP/M's end of a text file")
  control("ESC", "escape; leaves monitor commands")
  control("FS", "file separator")
  control("GS", "group separator")
  control("RS", "record separator")
  control("US", "unit separator")

  # Read the whole file before writing, since it is both input and output.
  old = read_doc()
  new = old
  new = fill(new, "ascii")
  new = fill(new, "font")

  if (new == old)
    exit 0
  if (check)
    die(doc " is out of date; run tables.awk")
  printf "%s", new > doc
  close(doc)
  exit 0
}
