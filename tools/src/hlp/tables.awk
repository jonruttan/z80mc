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
# It is plain POSIX awk, so the BSD awk on macOS and gawk --posix give the
# same result. All the work is done in BEGIN; there is no input.

# Append one line to the part being built.
function emit(s) { body = body s "\n" }

# Collect one line for the panel block that follows a table.
function pline(s) { panel = panel s "\n" }

# A sub-topic heading, with its id in braces, and the blank line after it.
function heading(name, title) {
  emit("### " title " {" name "}")
  emit("")
}

# Close a table: a blank line, then the collected panel lines in a block.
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

function ascii_part(    block, last, name, c, shown) {
  for (block = 0; block < 128; block += 16) {
    last = block + 15
    name = sprintf("%02X-%02X", block, last)
    if (block < 32)
      heading(name, "Codes " name ", control")
    else
      heading(name, "Codes " name)
    if (block < 32) {
      emit("| Hex | Dec | Binary | Name | Key | Meaning |")
      emit("|---|---|---|---|---|---|")
      for (c = block; c <= last; c++) {
        emit(sprintf("| %02X | %d | %s | %s | `%s` | %s |",
          c, c, bin(c, 7), ctl_name[c], caret(c), ctl_meaning[c]))
        pline(sprintf("%02X %s %s %d", c, ctl_name[c], caret(c), c))
      }
    } else {
      emit("| Hex | Dec | Binary | Char |")
      emit("|---|---|---|---|")
      for (c = block; c <= last; c++) {
        if (c == 127) {
          emit("| 7F | 127 | 1111111 | DEL, delete (rubout), `^?` |")
          pline("7F DEL 127")
          continue
        }
        emit(sprintf("| %02X | %d | %s | %s |", c, c, bin(c, 7), md_char(chr(c))))
        shown = (c == 32) ? "SP" : chr(c)
        pline(sprintf("%02X %s %d", c, shown, c))
      }
    }
    emit_panel()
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

function font_part(    h0, f0, i, v, b, block, last, name, rows, c, ch, shown) {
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

  heading("DIGITS", "Hex digits")
  emit("The firmware's own table for hex digits, `LED_HEX` (ASM " h0 "-" (h0 + 1) "), assembled at")
  emit("2900 (LST 7259). The digit's value is the low byte of its address, so")
  emit("`LD H,29h : LD L,A : LD A,(HL)` turns a value 0-F in A into its pattern")
  emit("(ASM 4938-4942). These are the same bytes as the digits and capitals in")
  emit("the character font below.")
  emit("")
  emit("| Digit | Byte | Segments |")
  emit("|---|---|---|")
  for (v = 0; v < 16; v++) {
    b = hexd[v]
    emit(sprintf("| %X | %02X | %s |", v, b, segs(b)))
    pline(sprintf("%X %02X", v, b))
  }
  emit_panel()

  for (block = 32; block < 128; block += 16) {
    last = block + 15
    name = sprintf("%02X-%02X", block, last)
    # Each source line holds 8 codes, so a block of 16 is two lines.
    rows = "ASM " (f0 + int((block - 32) / 8)) "-" (f0 + int((block - 32) / 8) + 1)
    heading(name, "Font " name)
    emit(sprintf("From `LED_FONT` (%s), at %04X-%04X.", rows, 10496 + block, 10496 + last))
    emit("")
    emit("| Code | Char | Byte | Segments |")
    emit("|---|---|---|---|")
    for (c = block; c <= last; c++) {
      b = font[c - 32]
      if (c == 127) {
        ch = "DEL"; shown = "DEL"
      } else if (c == 32) {
        ch = "space"; shown = "SP"
      } else {
        ch = md_char(chr(c)); shown = chr(c)
      }
      emit(sprintf("| %02X | %s | %02X | %s |", c, ch, b, segs(b)))
      pline(sprintf("%02X %s %02X", c, shown, b))
    }
    emit_panel()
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
