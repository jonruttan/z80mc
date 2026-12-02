# panel

`docs/panel-guide.md` is the user's guide: how to start the panel, a first
session, and every view, message and key. `docs/panel-card.md` is a
quick-reference card of the keys. This file is the short reference.

The front panel as a hex editor: the keypad and the seven digits, run
from the v1.5 monitor. It takes the keys and the display from the
firmware (`VLED_UPDATE` with A = 0) and draws every digit itself.

It has the byte, text and code views (with a disassembler, `dis.asm`),
address entry, undo, finding bytes and strings (`find.asm`), the menu
tree, HELP from the SD card (`help.asm`), the machine's settings
(`sys.asm`), filling, copying and comparing a range (`range.asm`), a chooser for
writing instructions (`choose.asm`), and a debugger (`debug.asm`): stepping, breakpoints, the
registers, tracing. Notes and the extra lines come next.

## Build

    sh ../../../roms/src/v15jrp/build.sh

builds everything into `roms/src/v15jrp/out/` (the README there has
the whole image); what goes on the SD card is in `out/card/`. `main.asm` is the
panel; `panel.asm` builds it as a program for RAM at 8000, `PANEL.HEX`,
which runs under any v1.5 firmware and searches the ROM for the three
things of the firmware's it needs. `panelrom.asm` builds the same code
as a block for this fork's EPROM, where it takes the place of BASIC and
is handed those by the firmware; `panelrom-bank15.asm` is that block
for a firmware run from RAM bank 15. To build the program alone:

    x -l asm -- -C Z80 -o panel.hex panel.asm

with [x-asm](https://github.com/jonruttan/x-asm), or with ASMX, which
makes the same file and a listing:

    asmx -e -w -C Z80 -o panel.hex -l panel.lst panel.asm

`roms/src/v15jrp/api.inc` is what the blocks of the firmware's image know of each other:
the table of jumps the panel's block begins with (its three entries for
the firmware, then routines another block may call: the hex writers,
messages, an entry prompt, memory as the views see it, the
disassembler), the panel's variables that others use, at fixed places
(the display's text and lamps, the address, the view), and the start of
the calculator's block. It is EQUs only, so any block may INCLUDE it,
and the panel checks them against itself when it is assembled. A block
at 6300 that begins `ZC` is the calculator: C then goes round to it
after the debug view (`cALc`), its keys and its display go to that
block, and F+C there comes back to the byte view. With no such block
the views go round as before.

## Run

On the card, or in x-z80mc: send `panel.hex` with the monitor's `H`, then
`G8000`; or put it on the SD card and name it at the firmware's SD menu.

    x -l z80mc -- -B resources/roms/v15/ZMCV15.HEX

In x-z80mc, Ctrl-P then `0`-`f` presses a panel key, and Ctrl-P `f`
Ctrl-P `8` is F+8.

## Keys

Byte view, `8600 3E`: the address and the byte there.

| Keys | |
|---|---|
| 0-F | type a byte: two digits store it and move on |
| F+6, F+4 | next byte, previous byte |
| F+2, F+8 | 16 bytes on, 16 back |
| F+A | find again |
| F+7 | help on this view |
| F+9 | set or clear a breakpoint here |
| F+1 | go to an address |
| F+3 | undo the last change (64 are kept); it says how many are left |
| F+5 | the menu |
| F+B | drop a half-typed byte, or come back from a jump followed |
| F+C | the next view: byte, text, code, debug, and round; it says which |
| F+D | follow a jump, call or restart |

Code view, `8000 LD SP,9047`: the address and the instruction there.
Every key is a command, with F or without.

| Keys | |
|---|---|
| 2 | the next instruction |
| A | find again |
| 9 | set or clear a breakpoint here |
| 8 | the one before: the one come down from, or else a guess |
| 6, 4 | slide the line; it stops at its end, and moving on keeps the slide but no further than the instruction's start |
| D | follow a jump, call or restart; it says `-> 0010` |
| B | come back from it; 16 are kept |
| E | mark this place; 0 goes to the mark |
| C | the next view |
| 1, 3, 5, 7 | go to, undo, the menu, help on this view |
| F | write an instruction here: the chooser |

The disassembler writes Zilog mnemonics with hex numbers and no suffix,
and JR and DJNZ with where they go. O and I are drawn o and i so they
don't read as 0 and 1. A DD or FD prefix on an instruction that does not
use HL shows as a one-byte `NOP*`.

Between the address and the instruction, a bar marks a breakpoint, a low
bar marks PC, and both mark both: `b004-CALL b017`.

Text view, `Hello t`: memory as seven characters from the address, with
the byte view's keys, but F+2 and F+8 move 7; the entry and code lamps
are both lit. A byte that is no character shows as a low bar, and half a
byte typed shows as the byte view shows it.

Line view, `Hello t`: the text view for a block of text with line ends,
opened from the menu at the block's start; the entry, code and menu
lamps are lit. It shows from the address to the end of the line. F+2 and
F+8 go to the next line and the one before (or this one's start), F+6
and F+4 along it, and typing changes the text as in the byte view. A
line ends at a line feed, shown as an upper bar; the block ends at a 00
or 1A, shown as an upper and a lower bar.

The text and line views show no address: hold F for a second, or after a
shifted key, and it shows, `Ad 8600`, while F stays down. Letting go
then is not an F.

The chooser, `LD A,b`: writing an instruction by choosing it, opened
with F in the code view or Edit, inSt in the menu. The entry and menu
lamps are lit. There are two ways through it, and A goes between them,
staying on the same instruction:

- By name. 8 and 2 move through ten groups of mnemonics (it says the
  group: `LoAd`, `brAnch`, `Arith`, `LoGic`, `bit`, `rot`, `ShiFt`,
  `bLoc`, `in out`, `CPU`), and 4 and 6 through a group's mnemonics. D
  or 5 goes into one, which shows a whole instruction, `LD A,b`. 8 and
  2 change its first operand and 4 and 6 its second, both in one order:
  the registers A B C D E H L, the pairs HL BC DE SP, I and R, then
  memory (HL) (BC) (DE) (nn), then a number; conditions NZ Z NC C PO PE
  P M. Changing the first keeps the second where it can. 9 goes to the
  next sort of second operand (a register, memory, a number), or of the
  first where the second has but one. A value shows as `n`, `nn`, `d`
  or `Ad`. D or 5 takes the instruction showing; B goes back to the
  mnemonics.
- By octal, `176 LD A,(HL)`: the opcode as x y z. 8 and 2 change y, 4
  and 6 change z, 1 and 3 go round the quarters of the table and the CB
  and ED tables (`cb106`, `Ed260`).

0 swaps HL for IX and then IY where the instruction has one. F+4 and F+6
slide a long line, 7 is help, B or F cancels.

Taking an instruction asks for the values it needs (`n`, `d`, `nn`, or
`Ad` for where a jump goes, which a JR or DJNZ turns into a distance,
saying `too FAr` if it is), writes it over what is at the address, with
NOPs after it if what was there was longer, and moves on to the next
address. Undo takes it back a byte at a time.

Address entry, `Ad 8600`: 0-F type it, F+4 rubs out a digit, F+D takes
it, F+B cancels.

The menu is a tree. 8 and 2 move up and down the list, 6 goes into a
sub-menu and 4 comes back out, D or 5 does it, B backs out and leaves
from the top. F leaves it as it is, and it opens there again; backing
out of the top, or doing an item, starts it afresh. The left digit marks
where the item is:

| | |
|---|---|
| `-` | an item of the top list |
| `┌` | the first of a sub-menu |
| `├` | one in the middle |
| `└` | the last |

with the lower-right segment lit when the item has a sub-menu.

- Edit: bYtE, AScii, LinES and diS (the views), Goto, undo, inSt (the
  chooser), and rAnGE:
  - From, to: set an end of the range to the address being looked at;
    both ends are in it
  - FiLL: `by 00`, a byte to fill it with
  - coPY: copy it to the address being looked at; the two may overlap
  - diFF: compare it with the bytes from the address being looked at;
    it goes to the first that differs, or says `SAME`
  - SuM: its bytes added up, `Su 0AA0`

  A fill or a copy cannot be undone, so it writes only above the panel
  and below the firmware's RAM (FB00), or in the low RAM when the views
  are set to it; otherwise it says why (`PAnEL`, `SYS rAM`, `in roM`).
- Find:
  - bYtE: `by 00`, a byte to look for
  - StrinG: a string, typed as its bytes, two digits each, which show as
    text as they go in; F+4 rubs one out, F+D looks for it, F+B cancels.
    With nothing typed, F+D looks for the next string there is: four or
    more characters in a row
  - AGAin: the next one, as A does

  A search runs from the byte after the address round to the address
  again, and says `nonE` when there is none. A string found shows in the
  text view.
- run: Go (runs the code at the address under the debugger, on a fresh
  stack: a key stops it, a RET comes back), dEbuG (the debug view, with
  PC at the address), HErE (run to the address), trAcE, SPY (trace until
  the byte at the address changes), bPtS (the breakpoints; D or 5 clears
  one, 6 shows its code)
- SYS: the machine's settings. A setting opens on the value it has now;
  D or 5 on another value sets it.
  - Lo: what the views see at 0000-7FFF, the ROM or the RAM under it
  - PAGE: which of the SIO board's 16 pages of RAM that is
  - Port: the console: bit (the bit-banged line), AcE, or both
  - bAud: the ACE's speed, 1200 to 115200
  - bEEP: the key beep, on or oFF
  - LoAd: every `NAME.HEX` in the SD card's root directory (`load.asm`).
    D or 5 on one loads it, then asks: `run` starts it as the firmware's
    SD menu does, with the RAM at 0000 and the panel left behind; `Look`
    goes to where it starts, in the code view. It is written as the
    views see memory and only where a fill may write, so a file for low
    memory wants Lo on rAM; otherwise it says why (`in roM`, `PAnEL`,
    `SYS rAM`). `HEX Err` is a record that does not add up.
  - boot: start the SD card, as the monitor's S does
  - rESEt: a hard reset
  - End: back to the monitor, as F+E does

  Lo and PAGE are the monitor's own settings and stay in step with it.
  They change what the byte, text, line and code views read and write
  and what Find searches; in the byte view an `r` after the address,
  `0100r3E`, marks the RAM. The debugger, and a program it runs, stay on
  the ROM.

- HELP: every `NAME.HLP` in the SD card's root directory (the handbook
  makes them, `docs/handbook/README.md`). A `NAME.HIX` beside one is its
  index of headings, ready made, which the panel takes when it is that
  file's (it holds the `.HLP`'s size); without one, or with a stale
  one, the panel reads the file through to index it. `PANEL.HLP` is the panel's own
  instructions, a page for each view: 7 in any view (F+7 where the
  digits are data) opens the page for that view. The menu walks the headings; D
  or 5 on a heading reads its text, and 6 does too when there are no
  headings under it.

Reading, `A = ACC`: a heading's text, a line on all seven digits, with
the menu and code lamps both lit.

| Keys | |
|---|---|
| 2, 8 | the next line, the one before; 2 at the last line goes on into the headings under this one, when it has some |
| D | into the headings under this one |
| 6, 4 | slide a long line a window; with F, a character |
| 4 at the line's start, 5, B | back to the heading |
| F | leave the menu, to open here again |

A line may be any length, a whole paragraph: the reader keeps 64
characters of it and reads on from the card, or back, as it slides.

Holding F for a second shows which line of how many, `03 - 14`, or,
once slid into a line, which window of how many, `2 oF 18`.

## Debugging

Debug view, `b004 CALL b017`: the instruction at PC, with the run and
code lamps lit. The program's registers are the ones the monitor shows.

| Keys | |
|---|---|
| 6 | step into: one instruction |
| 2 | step over: a call, restart or repeating instruction runs to its end |
| 4 | step out: trace until this routine returns, running the calls it makes in RAM at full speed |
| D | run, until a breakpoint, a key, or the program returns |
| A | trace: step after step, showing each, until a key or a breakpoint |
| 8 | the registers |
| 9 | set or clear a breakpoint at PC |
| 1 | set PC |
| F+4, F+6 | slide the line |
| 5, 7, B, C | the menu, help, the code view at PC, the next view (the byte view) |

The registers are a list: 8 and 2 move, D or 5 changes the one shown, 6
shows the bytes where it points (B comes back), B or 4 goes back. It opens on the first one the last step changed. After
the registers come the flags, `FSZ-P-C`, a letter for each one set, and
the top four words of the stack, `S0 b007`.

A step is timed against the card's 1 ms interrupt, as the monitor's own
is, so it works in ROM as well as RAM. The first time the debug view
opens it says `ALiGn` and times the step, to the clock cycle, on a row
of NOPs. A trace does about 500 instructions a second. What to know:

- The program's stack must be in RAM, since every interrupt uses it. It
  starts with one of the panel's, with a return to the panel on it.
- A step does not go through DI: a DI is stepped over without being run.
  A run does run it, and then no key can stop the program.
- A breakpoint is a CALL written over three bytes of the program while
  it runs, so breakpoints are for RAM; up to 8. Step over in ROM traces
  instead. If the program never comes back, the panel takes them out
  when it is next started.
- The card's interrupt uses HL', so HL' does not last, here or anywhere.
- If a program run from here has to be reset (F+0), the panel is still
  in memory but the monitor has the keys: start it again with `G8000`,
  or from the SD menu. Until then the first key pressed is taken by what
  is left of the panel's key hook, which lets go of it.

F can stay down between shifted keys: it only counts as F when it is
pressed and let go on its own.

The lamps, left to right: F held, entry, half a byte typed or more of
the line to the right, code view, menu, running, and the firmware's
beep.

F+0 is the card's reset and F+E the firmware's soft reset.

## From a terminal

The console works the panel too (`term.asm`). What the display shows is
written to it as a line whenever it changes, the seven characters and
then the lamps, `*` for one lit:

    D000 3E ......
    Ad D000 .*....

| Type | |
|---|---|
| 0-9, a-f | the keys |
| / then a key | F+key |
| Return | D: enter |
| Esc | B: back |
| Backspace | 4: left, or rub out |
| ? | 7: help |
| the arrows | 8, 2, 4, 6 |

Return, Esc, Backspace, ? and the arrows are the plain key where every
key is a command and the key with F where digits are data, so they mean
the same in every view. A mark of the menu is written `-`, or `>` when
the item has a list under it; the code view's marks are `-`, `_` and
`=` as on the display.

In the firmware, `B` at the monitor's menu opens the panel from the
terminal. While the panel is on, the console is the panel's: the
monitor reads nothing until SYS, End. A program the panel runs has the
console for itself while it runs. Opened from the keypad, the panel
writes nothing to the terminal until a key comes from it.

In HELP's reader a line is written whole, however long, each time one
is gone to; sliding it writes nothing.

A key from the terminal stops a trace, but not a run: only the keypad,
a breakpoint or the program's return does that.

Without the front panel board there is no keypad and no 1 ms interrupt,
so no clock. The panel then works from the terminal alone: a message
is written once and the view after it, and the editor, the
disassembler, the chooser, Find, the range tools and the settings work
as they do. The debugger does not: a step is timed against that
interrupt and a key stops a run through it, so every way of running
says `no FP`. The monitor's `G` runs a program. A card with no boards
at all starts in the panel, where it started in BASIC.
