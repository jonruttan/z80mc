# The panel: a user's guide

The panel turns the Z80 Membership Card's keypad and seven digits into a
hex editor, a disassembler and a debugger. This guide is for using it.
`docs/panel-card.md` is a quick-reference card of the keys, to print
or keep open. `roms/src/v15jrp/panel/README.md` is the short reference, and the
same information is on the card itself, under HELP, in `PANEL.HLP`.

Contents:

1. [The card's front panel](#1-the-cards-front-panel)
2. [Starting the panel](#2-starting-the-panel)
3. [The basics](#3-the-basics)
4. [A first session](#4-a-first-session)
5. [Looking at memory](#5-looking-at-memory)
6. [Changing memory](#6-changing-memory)
7. [The menu](#7-the-menu)
8. [Finding things](#8-finding-things)
9. [Writing instructions](#9-writing-instructions)
10. [Running and debugging](#10-running-and-debugging)
11. [The machine's settings](#11-the-machines-settings)
12. [HELP](#12-help)
13. [What the display says](#13-what-the-display-says)
14. [Limits, and getting out of trouble](#14-limits-and-getting-out-of-trouble)
15. [Every key](#15-every-key)
16. [From a terminal](#16-from-a-terminal)

Displays are written as they appear, for example `D000 3E`. The seven
digits draw each letter in whatever shape seven segments allow, so some
are lower case: `PAnEL`, `bYtE`, `diS`.

## 1. The card's front panel

The keypad has sixteen keys:

    7 8 9 A
    4 5 6 B
    1 2 3 C
    0 F E D

Above it are seven digits, and under them seven lamps.

**F is the shift key.** Held with another key, it gives that key's
second meaning, written `F+5` here. Pressed and let go on its own, it is
the digit F. It can stay down across several shifted keys.

**Two combinations belong to the card, not the panel:**

| Keys | |
|---|---|
| F+0 | the card's reset, wired in hardware |
| F+E | the firmware's soft reset |

**The lamps**, left to right:

| Lamp | Lit when |
|---|---|
| 1 | F is down |
| 2 | a value is being entered |
| 3 | half a byte is typed, or more of the line is off to the right |
| 4 | the code view |
| 5 | the menu |
| 6 | a program is running, or the debug view |
| 7 | the firmware's key beep |

Some views light two or three together; each says which below.

## 2. Starting the panel

There are three ways to have it, depending on what is in the card.

**In the firmware** (`v15jrp`, in the EPROM or run from RAM bank 15).
The card comes up in the firmware's own front-panel monitor, as it
always has. Press **C** and the panel takes the keypad and the display.
SYS, End in the panel's menu gives them back.

From a terminal, `B` at the monitor's menu opens it there instead:
section 16.

To try that firmware without burning an EPROM, on a card with the SIO
board: put `V15JRP.BIN` on the SD card, start the SD tools, and type
`fw V15JRP.BIN`. The serial line says `RAM BANK 15`. Then press C.

**From the SD card, as a program.** Put `PANEL.HEX` on the card. At the
firmware's SD menu (`? >`), type `PANEL.HEX`. It loads and starts.

**Over the serial line.** Send `panel.hex` with the monitor's `H`
command, then `G8000`.

Either way it says `PAnEL` for a second and then shows the byte view.

**For HELP**, put the `.HLP` files, their `.HIX` files and `HELP.IDX` in
the SD card's root directory. A `.HIX` is its `.HLP`'s index, ready made:
with it a long help file opens at once, and without it the panel reads
the file through to find its headings, about ten seconds for the
longest. The panel works without them; HELP then says `no HLP`.

**Where your own work can go.** Run as a program, the panel and its
working memory occupy RAM from 8000, and the editor starts on the first
free page after them: C500 as it is built now, and later as the panel
grows. In the firmware it uses no RAM below E900, and the editor starts
at 8000. Memory from FB00 up is the firmware's own. The panel will not
let you type over itself: it says `PAnEL`. This guide's examples use
D000, which is free either way.

## 3. The basics

**Views.** The panel is always in one view. Four of them go round on
one key:

    byte  ->  ASCII  ->  code  ->  debug  ->  byte

The key is `F+C` in the byte and ASCII views, and `C` in the code and
debug views. Each time, the display says which view it went to: `bYtE`,
`AScii`, `codE`, `dEbuG`.

**Digits are data in some views and commands in others.** In the byte
and ASCII views a digit types a value, so every command there is F plus
a key. In the code and debug views nothing is typed, so every key is a
command, with F or without.

**The same keys mean the same things everywhere they can:**

| Key | Means |
|---|---|
| 8, 2 | up, down |
| 4, 6 | left or out, right or in |
| 5 | the menu (and "do it" inside a menu) |
| D | enter: take a value, follow a jump, do an item |
| B | back |
| C | the next view |
| 7 | help on this view |
| 1 | go to an address |
| 3 | undo |

**Nothing moves by itself.** A line longer than the display is cut, and
lamp 3 lights to say there is more. You slide it with 4 and 6 (F+4 and
F+6 where digits are data).

**Messages** are short words shown for about a second: `Err`, `bP on`,
`rEAd`. The next key clears one early. Section 13 lists them all.

**Where am I?** Views that show text have no room for an address. Hold
F for about a second and the display shows it, `Ad D01D`, for as long as
F stays down. Letting go then does not count as an F.

**Help on this view.** 7 (F+7 where digits are data) opens the HELP
page for whatever view you are in.

## 4. A first session

The monitor already lets you key bytes into memory. What it cannot do is
tell you what those bytes mean, or work them out for you: for that you
need the instruction chart and a sheet of paper. This session does both
without them. It reads code that is already in the machine as
instructions, writes a small program by choosing its instructions from
lists, and runs it under the debugger. You look up no opcode and type no
opcode.

### Read what is already there

The firmware's own code starts at 0000.

1. `F+1` asks for an address: `Ad` and the current one. Type `0` `0`
   `0` `0`, then `F+D` to take it. The byte view shows `0000 F3`: a
   byte, as the monitor would show it.
2. `F+C` twice: the display says `AScii`, then `codE`. The code view
   shows the same place as an instruction, `0000 di`, with lamp 4 lit.
   F3 is DI.
3. `2` moves to the next instruction: `0001 JP`. Lamp 3 says the line
   goes on. `6` slides it: five presses show `JP 0100`. `4` slides it
   back.
4. `D` follows the jump. It says `-> 0100` and shows what is there,
   `0100 iM`. `2` reads on down the firmware's start-up code, `0102 Ld`
   and so on. `8` goes back up.
5. `B` comes back to the jump you followed, `0001 JP`.

That is the disassembler: point it at any address, in ROM or RAM, and
read. `D` and `B` follow calls and jumps and come back, 16 deep.

### Write a program by choosing

The program doubles the number 1 three times:

    D000  LD   A,01
    D002  LD   B,03
    D004  ADD  A,A
    D005  DJNZ D004
    D007  RET

It goes at D000, which is free however the panel was started. `F` in
the code view opens the chooser, which writes an instruction at the
address and moves on to the next one. Section 9 is the full account;
this is enough to use it.

1. `1`, then `D` `0` `0` `0`, then `F+D`: the code view at D000.
2. **LD A,01.** `F` opens the chooser, on `Ld`. `D` goes into it; it
   says `LiSt` for a few seconds, then shows `Ld A,A`. The first
   operand is already A. `9` goes to the next sort of second operand:
   once for memory, `Ld A,(H`, and again for a number, `Ld A,n`. `D`
   takes it. It asks `n`: type `0` `1`, then `F+D`. The code view comes
   back at `D002`.
3. **LD B,03.** `F`, `D`, then `2` for the next first operand, `Ld b,A`,
   and `9` twice as before: `Ld b,n`. `D`, then `0` `3`, `F+D`. Now at
   `D004`.
4. **ADD A,A.** `F`. The chooser is on `Ld`, in the group `LoAd`; `2`
   twice moves down two groups, to `Arith`, and shows its first
   mnemonic, `Add`. `D` goes in and shows `Add A,A` at once. `D` takes
   it; it needs no value. Now at `D005`.
5. **DJNZ D004.** `F`, then `8` once, back up to the group `brAnch`,
   which shows `JP`. `6` twice: `dJnZ`. `D`: it has only one form, so
   it asks straight away where it goes, `Ad D005`. Type `D` `0` `0`
   `4`, then `F+D`. The chooser works out the distance. Now at `D007`.
6. **RET.** `F`: the chooser is still on `dJnZ`. `6` twice: `rEt`. `D`
   shows plain `rEt`, the first of its forms. `D` takes it.

To check it, `1`, `D000`, `F+D`, and read down with `2`: `D000 Ld`,
`D002 Ld`, `D004 Ad`, `D005 dJ`, `D007 rE`. Slide with `6` to see the
operands.

If you take the wrong instruction, `3` undoes it a byte at a time, and
`B` or `F` inside the chooser cancels without writing.

### Run it under the debugger

1. `1`, `D000`, `F+D` to go to the start.
2. `5` opens the menu at `-Edit`. `2` twice moves to `-run`. `6` goes
   in, to `Go`. `2` moves to `dEbuG`. `5` does it.
3. The first time, the display says `ALiGn` for a moment while the
   debugger times its step. Then the debug view shows `D000_Ld`, with
   lamps 4 and 6 lit. The low bar after the address marks PC.
4. `6` steps one instruction: `D002_Ld`. Again: `D004_Ad`. Again:
   `D005_dJ`. Again, and the DJNZ jumps back: `D004_Ad`.
5. `8` shows the registers. The list opens on the first one the last
   step changed: here `bC 0200`, since the DJNZ has just counted B down
   to 2. `8` moves up to `AF 0200`: A is 02 after the first doubling.
6. `B` goes back to the debug view.

### Use a breakpoint

1. `B` goes from the debug view to the code view, at PC.
2. `2` until the display shows `D007`, the RET.
3. `9` sets a breakpoint there. It says `bP on`, and the line now reads
   `D007-rE`: the bar marks the breakpoint.
4. `C` goes back to the debug view.
5. `D` runs. The program loops until B is zero and stops at the
   breakpoint: `bP D007`, then `D007=rE`, both marks together.
6. `8` shows `AF 0808`: A is 08, one doubled three times.
7. `B`, then `D` again. The RET returns to the panel, which says `rEt`.

Every display in this session was checked by running it in the
emulator.

## 5. Looking at memory

### The byte view

`D000 3E`: the address and the byte there.

| Keys | |
|---|---|
| F+6, F+4 | the next byte, the one before |
| F+2, F+8 | 16 bytes on, 16 back |
| F+1 | go to an address |
| F+D | follow: if the bytes here are a jump, call or restart, go where it goes |
| F+B | come back from a follow |
| F+C | the next view |

### The ASCII view

`Hello t`: seven characters of memory, starting at the address. Lamps 2
and 4 are lit. A byte that is not a character shows as a low bar.

Its keys are the byte view's, except that F+2 and F+8 move seven, one
display's worth. Hold F to see the address.

### The code view

`D000 Ld`: the address and the instruction there, `D000 LD A,01`, cut
to seven digits. Lamp 4 is lit. Every key is a command.

| Keys | |
|---|---|
| 2 | the next instruction |
| 8 | the one before |
| 6, 4 | slide the line |
| D | follow a jump, call or restart; it says `-> D004` |
| B | come back; up to 16 are remembered |
| E | set the point here; it says `Pt D004` |
| 0 | go to the point |
| 1 | go to an address |
| 9 | set or clear a breakpoint here |
| F | write an instruction here (section 9) |
| C | the next view |

**Going back up.** Instructions have different lengths, so the one
before an address is not always knowable. `8` goes back the way you came
down. Where it has no record, it guesses, taking the shortest
instruction that ends at the address.

**Sliding.** Moving to another instruction keeps the slide, but never
past the start of the instruction, so you can step down a listing
reading only the operands.

**How instructions are written.** Zilog mnemonics, numbers in hex with
no suffix. JR and DJNZ show the address they go to. O and I are drawn
`o` and `i` so they are not mistaken for 0 and 1. A DD or FD prefix on
an instruction that does not use HL shows as a one-byte `NOP*`.

**Marks.** Between the address and the instruction:

| Mark | |
|---|---|
| `-` | a breakpoint is set here |
| `_` | PC is here |
| `=` | both |

### The line view

For a block of text with line ends. Go to its first byte, then menu:
Edit, LinES. Lamps 2, 4 and 5 are lit.

It shows from the address to the end of the line.

| Keys | |
|---|---|
| F+2 | the next line |
| F+8 | the start of this line, or from there the line before |
| F+6, F+4 | along the line |

A line ends at a line feed (0A), drawn as an upper bar. The text ends at
a 00 or 1A, drawn as an upper and a lower bar. F+8 will not go above the
address the view was opened at.

## 6. Changing memory

**Typing.** In the byte, ASCII and line views, two digits store a byte
at the address and move on. In the ASCII and line views that is how text
is written: `4 8` for H, `6 5` for e.

**Undo.** `F+3` (`3` in the code view) takes back the last byte stored,
and says how many are left, `undo 12`. The last 64 are kept. It covers
bytes typed and instructions written with the chooser. It does not
cover a fill or a copy.

**A range.** Menu: Edit, rAnGE. A range runs from one address to
another, both included.

| Item | |
|---|---|
| From | the range starts at the address being looked at; `Fr D000` |
| to | it ends here; `to D00F` |
| FiLL | asks for a byte, `by 00`, and fills the range |
| coPY | copies the range to the address being looked at |
| diFF | compares the range with the bytes from here |
| SuM | adds up its bytes, `Su 0AA0` |

To fill D000 to D00F with zero: go to D000, do From; go to D00F, do to;
do FiLL, type `0 0`, `F+D`. It says `donE`.

A copy may overlap its own source; it is copied in the direction that
keeps it whole. `diFF` goes to the first byte that differs and says
`diFF`, or says `SAME`.

**Where a fill or copy may write.** They cannot be undone, so they are
held to memory that is safe: above the panel and below FB00, or the low
RAM when the views are set to it (section 11). Anywhere else is refused
with a reason:

| It says | Because |
|---|---|
| `PAnEL` | it would write on the panel itself |
| `SYS rAM` | it would write on the firmware's memory, FB00 up |
| `in roM` | the address is below 8000 and the views are on the ROM |
| `no rnGE` | From or to is not set, or to is before From |

## 7. The menu

`F+5` opens it (`5` where every key is a command). It is a tree.

| Keys | |
|---|---|
| 8, 2 | up and down the list; they stop at the ends |
| 6 | into an item's own list |
| 4 | back out |
| D, 5 | do the item |
| B | back out, and leave from the top |
| F | leave, keeping the place |
| 7 | help on the menu |
| F+4, F+6 | slide a name longer than six letters |

**The left digit shows where you are.** The other six are the item's
name.

| Left digit | |
|---|---|
| `-` | an item of the top list |
| `┌` | the first item of a list |
| `├` | one in the middle |
| `└` | the last |

Its lower-right segment is also lit when the item has a list of its own
to go into.

**It remembers.** Leave with F and it opens again where you were, even
deep in HELP. Back out of the top with B, or do an item, and it starts
again from `-Edit`.

**A setting** is an item whose list is its values. It opens on the
value it has now. D or 5 on another value sets it.

**The whole menu:**

    Edit
      bYtE  AScii  LinES  diS     the views
      Goto                        go to an address
      undo
      inSt                        write an instruction (section 9)
      rAnGE
        From  to  FiLL  coPY  diFF  SuM
    Find
      bYtE  StrinG  AGAin
    run
      Go  dEbuG  HErE  trAcE  SPY  bPtS
    SYS
      Lo  PAGE  Port  bAud  bEEP  LoAd  boot  rESEt  End
    HELP
      one item for each .HLP file on the card

## 8. Finding things

Menu: Find.

**A byte.** bYtE asks `by 00`. Type the byte and `F+D`.

**A string.** StrinG opens an entry that shows `St`. Type the string as
its bytes, two digits each; each shows as its character as it goes in.
`F+4` rubs out the last, `F+D` looks for it, `F+B` cancels. Up to 16
bytes. It need not be text: any run of bytes can be typed this way.

**The next string there is.** In the string entry, press `F+D` with
nothing typed. It goes to the next run of four or more characters in a
row, past the one you are in, and shows it in the ASCII view. This is
the way to look through a program for its messages.

**Again.** `F+A` in the byte and ASCII views, `A` in the code view, or
AGAin in the menu.

A search starts at the byte after the address and goes all the way
round memory to the address again. It says `Find` while it looks, which
can take a couple of seconds, and `nonE` if there is nothing. A string
found shows in the ASCII view.

## 9. Writing instructions

The chooser writes an instruction at the address without your knowing
its opcode. `F` in the code view opens it; so does Edit, inSt in the
menu. Lamps 2 and 5 are lit.

There are two ways through it. `A` switches between them and stays on
the same instruction.

### By name

The mnemonics are in ten groups.

| It says | Mnemonics |
|---|---|
| `LoAd` | LD PUSH POP EX EXX |
| `brAnch` | JP JR DJNZ CALL RET RST RETI RETN |
| `Arith` | ADD ADC SUB SBC INC DEC CP NEG DAA |
| `LoGic` | AND OR XOR CPL |
| `bit` | BIT SET RES |
| `rot` | RLCA RRCA RLA RRA RLC RRC RL RR |
| `ShiFt` | SLA SRA SRL RLD RRD |
| `bLoc` | LDI LDIR LDD LDDR CPI CPIR CPD CPDR |
| `in out` | IN OUT INI INIR IND INDR OUTI OTIR OUTD OTDR |
| `CPU` | NOP HALT DI EI IM SCF CCF |

1. `8` and `2` move through the groups; the display says the group's
   name and then shows its first mnemonic.
2. `4` and `6` move through the group's mnemonics.
3. `D` or `5` goes into a mnemonic. It says `LiSt` for a few seconds
   while it finds the forms. A mnemonic with only one form is taken
   straight away.

Inside a mnemonic the display shows a whole instruction, `Ld A,b`, and
the keys change its operands:

| Keys | |
|---|---|
| 8, 2 | the first operand: `Ld A,` `Ld b,` `Ld C,` ... |
| 4, 6 | the second operand: `Ld A,b` `Ld A,C` `Ld A,d` ... |
| 9 | the next sort of operand: a register, memory, a number |
| D, 5 | take the instruction showing |
| B | back to the mnemonics |

**The order is the same for both operands:** the registers `A b C d E H
L`, then the pairs `HL bC dE SP`, then `i` and `r`; then memory, `(HL)
(bC) (dE) (nn)`; then a number. Conditions go `nZ Z nC C Po PE P M`. A
form with no operand, like plain `rEt`, comes first.

**Changing the first operand keeps the second** where there is such an
instruction: from `Ld A,b`, `2` gives `Ld b,b`.

**9 is the short way.** From `Ld A,A`, `9` goes to `Ld A,(HL)` and `9`
again to `Ld A,n`, instead of stepping through every register. Where
the second operand has only one sort, 9 does the same for the first.

**A value shows as a letter, not a number:** `n` for a byte, `nn` for
16 bits, `d` for the distance in `(IX+d)`, and `Ad` for where a jump or
call goes. You type the value after taking the instruction.

### By octal

`176 Ld A,(HL)`: the opcode as three octal digits, then what it is. An
opcode byte is built as x, y, z: two bits, three bits, three bits. That
is how the Z80's instruction set is laid out, so neighbours in octal are
related instructions.

| Keys | |
|---|---|
| 8, 2 | change the middle digit, y |
| 4, 6 | change the last digit, z |
| 1, 3 | the quarter before or after: main 0 to 3, then the CB table, then ED |
| D, 5 | take it |

The CB and ED tables show their prefix first: `cb106`, `Ed260`.

### In both

| Keys | |
|---|---|
| 0 | swap HL for IX, then IY, then back, where the instruction has one |
| F+4, F+6 | slide a long line |
| 7 | help |
| B, F | cancel |

With IX or IY the octal way shows `dd` or `Fd` first: `dd176`.

### Taking an instruction

It asks for whatever values the instruction needs. Each is an entry like
the address one: type it, `F+D` takes it, `F+B` cancels.

| It asks | For |
|---|---|
| `n` | a byte |
| `d` | the distance in `(IX+d)` |
| `nn` | a 16-bit number |
| `Ad` | where a jump or call goes |

For a JR or DJNZ you give the address and the chooser works out the
distance. If it is out of reach it says `too FAr` and writes nothing.

Then it writes the instruction over what is at the address and moves to
the next address, ready for another. If what was there was a longer
instruction, the bytes left over are filled with NOPs so the code after
it still lines up. If it was shorter, the new one runs into the
instruction that followed: check what comes next.

Undo takes a written instruction back a byte at a time.

**Not in this version:** inserting an instruction and moving the code
after it. The chooser only replaces.

## 10. Running and debugging

### The debug view

`D004_Ad`: the instruction at PC, cut to seven digits. Lamps 4 and 6 are lit. Reach it with
`C` from the code view, or with run, dEbuG in the menu, which also sets
PC to the address being looked at.

| Keys | |
|---|---|
| 6 | step into: run one instruction |
| 2 | step over: a call, restart or repeating instruction runs to its end |
| 4 | step out: go on until this routine returns |
| D | run, until a breakpoint, a key, or the program returns |
| A | trace: step after step, showing each, until a key or a breakpoint |
| 8 | the registers |
| 9 | set or clear a breakpoint at PC |
| 1 | set PC to an address |
| F+4, F+6 | slide the line |
| B | the code view, at PC |
| C | the next view: the byte view |

The first time the debug view opens it says `ALiGn` while it times the
step. That takes a moment, once.

### The registers

`8` in the debug view. A list:

    PC  SP  AF  bC  dE  HL  iX  iY  AF' bC' dE' HL' ir
    the flags
    S0 S1 S2 S3

| Keys | |
|---|---|
| 8, 2 | up and down |
| D, 5 | change the one shown: type the new value, `F+D` |
| 6 | look at the memory it points to, in the byte view; `F+B` comes back |
| B, 4 | back to the debug view |

It opens on the first register the last step changed, so after a step
`8` usually shows you what that instruction did.

**The flags line** reads `FSZHPnC`, with a letter for each flag that is
set and a dash for each that is clear: sign, zero, half carry,
parity/overflow, subtract, carry. To change a flag, change AF.

**S0 to S3** are the top four words of the stack, S0 the one a RET
would take.

### Breakpoints

A breakpoint stops a run when the program reaches it. Set or clear one
with `9` in the code or debug view, or `F+9` in the byte view. Up to
eight.

Menu: run, bPtS lists them, `b1 D007`. In the list, D or 5 clears one,
and 6 shows the code there.

### The other ways to run

Menu: run.

| Item | |
|---|---|
| Go | run the code at the address, on a fresh stack |
| dEbuG | the debug view, with PC at the address |
| HErE | run until the program reaches the address being looked at |
| trAcE | as `A` in the debug view |
| SPY | trace until the byte at the address changes; it says `chAnGEd` |

SPY answers "what writes to this byte?". Go to the byte, do SPY, and it
stops just after the instruction that changed it.

### When a run stops

| It says | Because |
|---|---|
| `bP D007` | it reached a breakpoint |
| `StoP` | you pressed a key |
| `rEt` | the program returned; PC goes back to where it was started |

### What to know

- **The registers are the monitor's.** The panel keeps the program's
  registers where the firmware keeps them, so the monitor's own register
  display shows the same values.
- **A step works anywhere; a breakpoint only in RAM.** A step is timed
  against the card's 1 ms interrupt, so it works in the ROM. A
  breakpoint is a three-byte call written over the program while it
  runs, and put back when it stops. `9` on a ROM address says `in roM`.
- **Step over in the ROM** traces to the next instruction instead of
  using a breakpoint. It is slower.
- **A trace runs about 500 instructions a second.** Step out traces
  too, but runs any calls the routine makes in RAM at full speed.
- **DI.** A step does not go through a DI: it steps over it without
  running it, since a program with interrupts off could not be stepped.
  A run does execute it, and from then on no key can stop the program.
- **The stack must be in RAM**, since every interrupt uses it. The
  program starts on a small stack of the panel's, with a return to the
  panel at the bottom. `SP Err` means SP points somewhere it cannot.
- **HL' does not last.** The card's interrupt uses it, in the debugger
  or out of it.
- **Without the front panel board there is no stepping.** The 1 ms
  interrupt is on that board.

## 11. The machine's settings

Menu: SYS. A setting opens on the value it has now.

| Item | |
|---|---|
| Lo | what the views see at 0000-7FFF: `roM`, or `rAM`, the RAM under it |
| PAGE | which of the 16 pages of that RAM, `PAGE 0` to `PAGE F` |
| Port | the console: `bit` (the bit-banged line), `AcE`, or `both` |
| bAud | the ACE's speed, `1200` to `115200` |
| bEEP | the key beep, `on` or `oFF` |
| LoAd | load a program from the SD card: see below |
| boot | start the SD card, as the monitor's S command does |
| rESEt | a hard reset |
| End | back to the monitor, as F+E does |

**Lo and PAGE** are for a card with the SIO board, which has 512K of
RAM in 16 pages of 32K. One page at a time can stand in for the ROM at
0000-7FFF; CP/M runs that way. With Lo on `rAM`, the byte, ASCII, line
and code views read and write that RAM instead of the ROM, and Find
searches it. In the byte view an `r` after the address marks it:
`0100r5A`.

They are the monitor's own settings and stay in step with it.

The debugger, and any program it runs, stay on the ROM: Lo changes what
you look at, not what runs.

Without the SIO board, Lo, PAGE and bAud say `no Sio`.

**In a firmware run from RAM bank 15**, page 15 is the firmware itself.
There, Lo on `roM` shows the EPROM in the socket, not the firmware that
is running.

**bEEP off** cuts each beep short; it may still click.

**LoAd** lists every `.HEX` file in the SD card's root directory, by
name. `8` and `2` move through them; `D` or `5` loads the one showing.
It says `LoAd` while it reads and `LoAdEd` when it is in memory, and
then offers two things:

| | |
|---|---|
| `run` | start the program, as typing its name at the firmware's SD menu does. The panel is left behind |
| `Look` | stay in the panel, in the code view at the program's first address, to read it or debug it |

`B` instead goes back to the list with the program still loaded.

The file is written into memory as the views see it, and only where a
fill may write. So a program for low memory needs Lo set to `rAM`
first; otherwise the load stops and says `in roM`. A file that would
land on the panel says `PAnEL`, one on the firmware's memory `SYS rAM`,
and a damaged file `HEX Err`. A load that stops part way leaves what
it had already written.

This is the panel's own reader, so it works in the firmware build and
in `PANEL.HEX` on the stock firmware alike.

## 12. HELP

HELP is the programmer's handbook, on the card. Each `.HLP` file in the
SD card's root directory is one subject:

| File | |
|---|---|
| PANEL | this panel: a page for each view |
| CPU | the Z80: registers, flags, every instruction |
| OPS | every opcode, found by its hex digits |
| CARD | the card's hardware: memory, ports |
| SYS15 | the firmware: its entry points and memory |
| CP22 | CP/M 2.2 on this card |
| CODING | programming techniques |
| TABLES | ASCII, the seven-segment font |

Menu: HELP. It says `rEAd` while it reads the card.

**The menu shows headings.** Walk them like any menu. `6` goes into a
heading's sub-headings; if it has none, `6` opens its text.

**D or 5 on a heading reads its text**, in the reader. A heading that
has sub-headings often has only a line or two of its own, an
introduction: OPS has two. The rest is under its sub-headings. From the
reader, `2` at the last line, or `D` anywhere, goes on into them.

### The reader

A heading's text, one line at a time, on all seven digits. Lamps 4 and 5
are lit, and lamp 3 when the line goes on to the right.

| Keys | |
|---|---|
| 2, 8 | the next line, the one before |
| 2 at the last line, D | on into the headings under this one |
| 6, 4 | slide a long line by a display's worth |
| F+6, F+4 | slide it by one character |
| 4 at the start of a line, 5, B | back to the heading |
| F | leave, keeping the place |

A line can be a whole paragraph: 6 and 4 slide through it a display at
a time, and lamp 3 stays lit until its end shows.

Hold F for a second to see which line of how many, `03 - 14`. Once you
have slid into a line it shows which window of how many instead,
`2 oF 18`.

### Help on this view

`7` in any view opens PANEL's page for that view, straight into the
reader. Where digits are data it is `F+7`. `B` then goes to PANEL's
list, so the other pages are one step away.

## 13. What the display says

| Message | Meaning |
|---|---|
| `PAnEL` | the panel has started; also: a fill or copy would write on the panel |
| `Err` | that key does nothing here |
| `Cancel` | an entry or a half-typed byte was dropped |
| `bYtE` `AScii` `codE` `dEbuG` | the view just switched to |
| `Ad D000` | entering an address; or, with F held, where you are |
| `-> D004` | followed a jump to there |
| `<- D000` | came back to there |
| `Pt D004` | the point is set, or gone to |
| `no JP` | nothing here to follow |
| `no bAck` | nowhere to come back to |
| `no Pt` | no point is set |
| `undo 12` | undone; that many are left |
| `no undo` | nothing to undo |
| `Find` | searching |
| `nonE` | not found |
| `Fr D000` `to D00F` | the range's start, its end |
| `donE` | a fill or copy finished |
| `SAME` `diFF` | the result of a compare |
| `Su 0AA0` | the range's sum |
| `no rnGE` | the range is not set, or is backwards |
| `SYS rAM` | a fill or copy would write on the firmware's memory |
| `in roM` | that address is in the ROM: no breakpoint, fill or copy there |
| `LiSt` | the chooser is finding a mnemonic's forms |
| `octAL` `nAnES` | the chooser's way just switched to |
| `too FAr` | a JR or DJNZ cannot reach that address |
| `ALiGn` | the debugger is timing its step |
| `run` | a program is running |
| `bP on` `bP oFF` | a breakpoint set, cleared |
| `bP D007` | a run stopped at that breakpoint |
| `no bP` | no breakpoints are set |
| `FuLL` | eight breakpoints already |
| `StoP` | a key stopped the program |
| `rEt` | the program returned |
| `chAnGEd` | SPY: the byte changed |
| `SP Err` | the program's stack is not in RAM |
| `LoAd` `LoAdEd` | reading a .HEX file; it is in memory |
| `HEX Err` | a .HEX file's record is damaged, or it has none |
| `no HEX` | no .HEX files on the card |
| `no FP` | no front panel board: the debugger cannot step or run |
| `no StEP` | the step could not be timed |
| `rEAd` | reading the SD card |
| `no Sd` | no SIO board, or no card |
| `no HLP` | no .HLP files on the card |
| `no FiLE` | the file is gone |
| `EnptY` | the file has no headings |
| `no Sio` | that setting needs the SIO board |
| `not FIt` | that is not fitted, or not in this firmware |
| `03 - 14` | with F held in the reader: line 3 of 14 |
| `2 oF 18` | with F held in the reader, slid into a line: the second display's worth of 18 |

## 14. Limits, and getting out of trouble

**A program that will not stop.** A key stops a run unless the program
has turned interrupts off. Then only F+0 will. After that:

- The panel is still in memory. Start it again: `G8000` from the serial
  monitor, the SD menu, or C in the `v15jrp` firmware.
- Breakpoints that were written into the program are taken out when the
  panel next starts.
- Until it starts, the first key you press is swallowed by what is left
  of the panel's key hook, which then lets go.

**The first step is slow.** The debugger times itself when the debug
view first opens. Keys pressed while it says `ALiGn` are lost.

**F then a shifted key, quickly.** Once, in testing, a shifted key
pressed less than a second after a plain F was lost. If a key seems to
be ignored straight after an F, press it again.

**No insert.** Neither the byte view nor the chooser makes room; both
replace.

**The line view only overwrites.** It has no way to add or remove a
character or a line.

**Undo is 64 single bytes.** It does not cover fills, copies, register
changes or breakpoints, and it does not record whether a byte was in
the ROM's place or the RAM's.

**No terminal yet.** The panel is for the keypad. On a card with no
front panel board, the firmware gives the serial monitor only.

**Not yet proven on a card.** As this is written, most of the panel has
run only in the emulator. The step's timing is the part most likely to
behave differently on real hardware.

## 15. Every key

### Byte and ASCII views

| Key | |
|---|---|
| 0-F | type a byte, two digits |
| F+1 | go to an address |
| F+2, F+8 | a row on, a row back (16 bytes; 7 in the ASCII view) |
| F+3 | undo |
| F+4, F+6 | the byte before, the next byte |
| F+5 | the menu |
| F+7 | help on this view |
| F+9 | set or clear a breakpoint here |
| F+A | find again |
| F+B | drop a half-typed byte, or come back from a follow |
| F+C | the next view |
| F+D | follow a jump, call or restart |

### Line view

As the byte view, except:

| Key | |
|---|---|
| F+2 | the next line |
| F+8 | this line's start, then the line before |

### Code view

| Key | |
|---|---|
| 0 | go to the point |
| 1 | go to an address |
| 2, 8 | the next instruction, the one before |
| 3 | undo |
| 4, 6 | slide the line |
| 5 | the menu |
| 7 | help on this view |
| 9 | set or clear a breakpoint here |
| A | find again |
| B | come back from a follow |
| C | the next view |
| D | follow a jump, call or restart |
| E | set the point here |
| F | write an instruction here |

### Debug view

| Key | |
|---|---|
| 1 | set PC |
| 2 | step over |
| 4 | step out |
| 5 | the menu |
| 6 | step into |
| 7 | help on this view |
| 8 | the registers |
| 9 | set or clear a breakpoint at PC |
| A | trace |
| B | the code view, at PC |
| C | the next view: the byte view |
| D | run |
| F+4, F+6 | slide the line |

### Registers and breakpoint lists

| Key | |
|---|---|
| 2, 8 | down, up |
| 5, D | change the register; clear the breakpoint |
| 6 | look at what it points to |
| 4, B, F | back |
| 7 | help |

### Menu

| Key | |
|---|---|
| 2, 8 | down, up |
| 4 | out |
| 5, D | do it |
| 6 | in |
| 7 | help on the menu |
| B | back out; leave from the top |
| F | leave, keeping the place |
| F+4, F+6 | slide a long name |

### Reader

| Key | |
|---|---|
| 2, 8 | the next line, the one before |
| 2 at the last line, D | into the headings under this one |
| 4, 6 | slide by a display's worth |
| F+4, F+6 | slide by one character |
| 5, B | back to the heading |
| 7 | help on the reader |
| F | leave, keeping the place |

### An entry (address, byte, value)

| Key | |
|---|---|
| 0-F | type it |
| F+4 | rub out a digit |
| F+7 | help |
| F+B | cancel |
| F+D | take it |

### The chooser

| Key | By name | By octal |
|---|---|---|
| 0 | swap HL, IX, IY | the same |
| 1, 3 | | the quarter before, after |
| 2, 8 | the next group, or first operand | change y |
| 4, 6 | along the mnemonics, or the second operand | change z |
| 9 | the next sort of operand | |
| 5, D | go in; take it | take it |
| 7 | help | help |
| A | to octal | to names |
| B | back; cancel | cancel |
| F | cancel | cancel |
| F+4, F+6 | slide the line | slide the line |

## 16. From a terminal

Everything the keypad does can be done from the serial console.

**The display** is written to the terminal as a line each time it
changes: the seven characters, then the six lamps, `*` for one that is
lit.

    D000 3E ......
    Ad D000 .*....
    D000 LD ..**..

A mark at the left of a menu line is written `-`, or `>` when the item
has a list under it. The code view's marks are as on the display: `-`
a breakpoint, `_` PC, `=` both.

**The keys:**

| Type | For |
|---|---|
| 0-9, a-f | the keys 0-F |
| / then a key | F+key: `/1` is F+1 |
| Return | D: enter |
| Esc | B: back |
| Backspace | 4: left, back one, or rub out a digit |
| ? | 7: help on this view |
| the arrows | 8, 2, 4, 6: up, down, left, right |

Return, Esc, Backspace, ? and the arrows do the same thing in every
view. Where every key is a command they are the plain key; where digits
are data they are the key with F. So Return follows a jump in the byte
view and in the code view, and takes an address in an entry, without
your thinking about F.

**Reading HELP.** The reader writes each line whole, a paragraph at a
time, since a terminal has the room. Down and up go to the next and the
previous; sliding with left and right is not needed and writes nothing.

**Starting.** In the firmware, type `B` at the monitor's menu (`Main
Menu >`). If the card started in the SD menu (`? >`), Esc goes to the
monitor first. The panel run as a program (`PANEL.HEX`, or `G8000`)
answers the terminal as soon as you type a key.

**While the panel is on, the console is the panel's.** The monitor
reads nothing you type until you leave with the menu's SYS, End. A
program you run from the panel has the console for itself while it
runs.

**If you opened the panel with the keypad's C**, it writes nothing to
the terminal until you type a key there.

**Stopping a program.** A key typed at the terminal stops a trace. It
does not stop a run at full speed: that takes a key on the keypad, a
breakpoint, or the program's own return.

**A card without the front panel board** has no keypad and no clock,
and the panel works from the terminal alone. Messages are written once,
with the view on the next line. Everything works except the debugger:
stepping, running and tracing all need the board's 1 ms interrupt, and
say `no FP`. Write and read your program in the panel, leave with SYS,
End, and run it with the monitor's `G`. A card with no boards at all
starts in the panel.

A session at the terminal, going to D000 and typing a byte:

    Main Menu >B
    PAnEL   ......
    8000 00 ......        /1
    Ad 8000 .*....        d000, Return
    D000 00 ......        3
    D000 3_ ..*...        e
    D001 00 ......
