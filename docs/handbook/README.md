# The z80mc handbook

A programmer's guide and reference for the Z80 Membership Card with the
v1.5 micro-SD firmware. It is written to be read here, on a computer, and
to be carried in the front panel's HELP menu, where it is walked with the
keypad on the seven-digit display.

| File | Domain | Menu |
|---|---|---|
| [01-machine.md](01-machine.md) | The machine: memory, ports, serial, SD card, front panel | `CARD` |
| [02-firmware.md](02-firmware.md) | Firmware v1.5: monitor, resets, entry points, its RAM | `SYS15` |
| [03-cpu.md](03-cpu.md) | The Z80: registers, flags, every documented instruction, interrupts | `CPU` |
| [04-cpm.md](04-cpm.md) | CP/M 2.2 on this card: BIOS, BDOS, page zero, FCB, DPH/DPB | `CP22` |
| [05-coding.md](05-coding.md) | Programming techniques | `CODING` |
| [06-tables.md](06-tables.md) | Tables: ASCII, notes on number bases, the seven-segment font | `TABLES` |
| [07-opcodes.md](07-opcodes.md) | Every opcode, by its hex digits; generated | `OPS` |
| [08-panel.md](08-panel.md) | The panel: its views and keys, a page each | `PANEL` |

`07-opcodes.md` is made by `tools/src/hlp/opcodes.awk`; change the
script, not the file. `tools/src/hlp/tables.awk` fills the marked
regions of `06-tables.md` (the ASCII and font tables, the font
decoded from the firmware source). Run them from the top of the repo:

```
awk -f tools/src/hlp/opcodes.awk
awk -f tools/src/hlp/tables.awk
```

With `-v check=1`, each writes nothing and only reports whether its file
is current.

## How a page is written

The files are read in name order as one outline:

- `#` is a domain, `##` a topic, `###` a sub-topic. `####` goes one
  level deeper where a sub-topic needs it. `#####` is the limit: the
  panel's menu has no room below it.
- Every heading ends with its menu name in braces: `## I/O ports {PORTS}`.
  The name is what the display shows beside the tree line, so it is at
  most six characters. Write it in capitals; the display draws each
  letter in whatever seven-segment shape it has, some of them lower
  case. K, M, V, W and X do not
  draw well and are kept out of names where another word will do.
- Under a heading, ordinary Markdown is the full text, for reading here.
  The converter ignores it.
- A fenced block with the info string `panel` is the short form for the
  display:

  ````
  ```panel
  FFE0-FFE6
  D1-D7
  FFE7 LEDS
  ```
  ````

  Each line becomes one line of HELP text. A panel line may not begin
  with `*` or `;`. Blank lines are dropped.
- Every heading without sub-headings has a panel block. A heading with
  sub-headings may have a short one, or none.
- Panel text is written for the reader described under "Writing for
  the panel" below.
- A page that explains instructions names their opcodes in one comment
  line under its heading, so the disassembler can link to it:

  ```
  ### LD r,r' {R,R}

  <!-- ops: 1.. -->
  ```

  A key is an optional prefix (`cb` `ed` `dd` `fd` `ddcb` `fdcb`) and the
  three octal digits x y z of the opcode byte. Each digit is 0-7, `.` for
  any, or a set such as `[0246]` or `[4-7]`; x is 0-3. Several keys go on
  one line, separated by spaces. The comment does not show when the
  Markdown is read.

  The same line takes two more forms of key: `aXXXX`, four hex digits,
  for an address the page explains (a ROM entry point or a firmware RAM
  cell), and `pXX`, two hex digits, for an I/O port. Give each of these
  to one page only.

## Writing for the panel

The panel shows headings as a menu, with six characters of the name,
and opens a heading's text in a reader seven characters wide. The reader
shows one line at a time; a longer line is slid with a key; each line
is one key press away from the last. It drops a line's indent. The font
has one case and no decimal point; V and W look like U; K, M and X draw
poorly; `<` and `>` draw badly.

- One fact a line, the most wanted first. No sentences, no line that
  continues the one above, no line that only introduces the next.
- Seven characters or fewer when the fact fits plainly; otherwise up to
  fourteen, said plainly. No abbreviation the reader has to guess.
- A page about one thing (one instruction, routine, port or cell) leaves
  that thing's name out of its rows, since the heading just opened names
  it: `BC C5`, `1B 11T`, `C=1 NONE`. A page that mixes subjects names
  the subject on each line.
- A page is three to eight lines. A longer subject gets a further level
  of headings.
- A heading with sub-headings does not list them; the menu does that.
- A menu has ten entries or fewer: it does not wrap.
- A domain has 255 headings or fewer: the panel indexes no more.

## Citations

Every fact about this machine, its firmware or its CP/M names the file
and line it comes from, in parentheses, with these short names:

| Short | File |
|---|---|
| ASM | `resources/roms/v15/ZMCV15.ASM` |
| LST | `resources/roms/v15/ZMCV15.LST` (assembled addresses) |
| JR | `roms/src/v15jr/ZMCV15.ASM` (v1.5.1, built here) |
| GO | `resources/sdcard/Z80MC_GO.ASM` (the SD card's CP/M loader and BIOS) |
| GOL | `resources/sdcard/Z80MC_GO.LST` |
| DISKS | `resources/sdcard/CPMDISKS.TXT` |
| CONST | `cpm/src/include/constants.inc` |
| MAN | `resources/docs/Z80MC-2017.pdf`, the v1.5 operating manual, by page |
| LAYOUT | `docs/layout.md` |

So `(ASM 7355)` is line 7355 of `ZMCV15.ASM`, `(LST 9683-9747)` a
range of the listing, and `(MAN p.18)` page 18 of the manual. Facts that hold for every Z80, or for every CP/M
2.2, are not cited.

Where the firmware's comments and its code disagree, the code is taken,
and the text says so.

## The device outline (.HLP)

`tools/src/hlp/md2hlp.awk` turns these files into the outline the panel
reads, the same format it reads from `.HLP` files on the SD card:

- a line starting `*` is a heading; it nests under the nearest heading
  above it that is indented less;
- any other line is text under the heading above it;
- blank lines and lines starting `;` are skipped;
- a line `;@ KEY KEY ...` straight after a heading gives the link keys
  of that page, with sets written out in full (`[4567]`, not `[4-7]`).
  A reader that does not know keys skips it as a comment.

A disassembler picks the page for an opcode by its keys: the key covering
the fewest opcodes (counting the values its digits allow) wins, and on a
tie the first in file order. A `dd` or `fd` form with no key of its own
uses the page for its HL form (`dd176` goes to `176`), and a `ddcb` or
`fdcb` form the page for its `cb` form.

```
awk -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md > HELP.HLP
awk -v splitdir=out -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md
awk -v check=1 -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md
```

The scripts are plain POSIX awk: the awk that comes with macOS and gawk
give the same output.

- `-v splitdir=DIR` writes one file per domain (`CARD.HLP`, `CPU.HLP`,
  ...), which is what the card takes, and `HELP.IDX`: a line `KEY
  DOMAIN N` for every link key, N being the heading's number in that
  domain's file, counted from 0. The panel finds a page through it
  without opening every file. Beside each `NAME.HLP` it writes
  `NAME.HIX`, the index of that file's headings (where each starts, its
  indent, its count of text lines), so the panel can open a domain
  without reading all of it; the panel ignores an index whose recorded
  file size does not match. The name is `splitdir` because `split` is
  one of awk's own functions.
- `-v check=1` writes nothing and reports names over six characters or
  with hard letters, headings with neither text nor sub-headings, panel
  lines over fourteen characters or indented, pages over eight lines,
  menus over ten entries and domains over 255 headings. It also says how
  many lines are over seven characters. Where any page has opcode keys, it
  also reports documented opcodes no page covers, keys that match no
  documented opcode, and ties. The list of documented opcodes comes from
  `awk -v list=1 -f tools/src/hlp/opcodes.awk`; another command can be
  given with `-v opcmd=...`.
- `-v strict=1` counts warnings as errors.
- `-v opmap=1` prints every documented opcode with the page its keys
  choose.

Text lines are written without indentation; only headings are indented.
