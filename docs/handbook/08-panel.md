# The panel {PANEL}

The panel is the program in `roms/src/v15jrp/panel`: a hex editor, a
disassembler and a debugger worked from the keypad and the seven
digits. This domain is its own instructions, a page for each view, so
they can be read on the card. In any view, 7 (F+7 where the digits are
data) opens the page for that view. `roms/src/v15jrp/panel/README.md` says the
same things at more length.

```panel
HEX EDITOR
AND DEBUGGER
IN FIRMWARE:
C OPENS IT
SYS END
LEAVES IT
7 = HELP ON
THIS VIEW
F7 WHERE
KEYS ARE HEX
FC NEXT ONE
F5 MENU
```

## Byte view {BYTE}

The address and the byte there. The digits are data: two of them store
a byte and move on. Commands are a key with F.

```panel
8600 3E =
ADDR, BYTE
0-F TYPE IT
F6 NEXT
F4 BACK
F2 16 ON
F8 16 BACK
F1 GO TO
F3 UNDO
F5 MENU
F7 HELP
F9 BREAKPT
FA FIND AGN
FB GO BACK
FC NEXT ONE
FD FOLLOW
A JP OR CALL
```

## Text view {ASCII}

Memory as seven characters from the address. Its keys are the byte
view's, but F+2 and F+8 move seven. A byte that is no character shows
as a low bar. It shows no address: hold F for a second and it does.

```panel
7 CHARS FROM
THE ADDRESS
_ = NOT A
CHARACTER
KEYS AS BYTE
F2 F8 = 7
HOLD F: SEE
THE ADDRESS
```

## Line view {LINES}

The text view for a block of text with line ends, opened from the menu
(Edit, LinES) at the block's start. It shows from the address to the
end of the line.

```panel
LINES OF TXT
MENU: EDIT,
LINES
F2 LINE ON
F8 LINE UP
F6 F4 CHAR
TOP BAR =
LINE'S END
TWO BARS =
TEXT'S END
HOLD F: SEE
THE ADDRESS
```

## Code view {CODE}

The address and the instruction there. Every key is a command, with F
or without. Between the address and the instruction a bar marks a
breakpoint and a low bar marks PC.

```panel
8000 LD A,05
ALL KEYS ARE
COMMANDS
2 NEXT
8 BACK
6 4 SLIDE
D FOLLOW
B COME BACK
E SET POINT
0 TO POINT
9 BREAKPOINT
A FIND NEXT
1 GO TO
3 UNDO
5 MENU
7 HELP
C NEXT ONE
F WRITE INST
- BREAKPOINT
_ PC
```

## Writing an instruction {INST}

The chooser: pick an instruction and it is written at the address. F in
the code view opens it. There are two ways through it; A goes between
them.

```panel
F IN CODE
VIEW OPENS IT
A: BY NAME
OR BY OCTAL
0 HL IX IY
D 5 TAKE IT
B F CANCEL
THEN IT ASKS
N D NN OR AD
```

### By name {NAMES}

```panel
8 2 GROUP
4 6 NAME IN
THE GROUP
D 5 INTO IT
8 2 1ST OPND
4 6 2ND OPND
9 NEXT SORT
D 5 TAKE IT
B BACK
```

### By octal {OCTAL}

```panel
176 LD A,(HL)
OPCODE = XYZ
8 2 CHANGE Y
4 6 CHANGE Z
1 3 QUARTER,
CB AND ED
```

## Debug view {DEBUG}

The instruction at PC. A step is timed against the 1 ms interrupt, so
it works in ROM as well as RAM; a breakpoint is written into the
program while it runs, so breakpoints are for RAM.

```panel
INSTR AT PC
6 STEP INTO
2 STEP OVER
4 STEP OUT
D RUN
A TRACE
A KEY STOPS
8 REGISTERS
9 BREAKPOINT
1 SET PC
5 MENU
B CODE VIEW
C NEXT ONE
F4 F6 MOVE
A STEP SKIPS
DI
BREAKPOINTS:
RAM ONLY, 8
```

## Registers {REGS}

A list, opened with 8 in the debug view, on the first register the last
step changed. After the registers come the flags and the top four words
of the stack. The breakpoint list (run, bPtS) works the same way.

```panel
8 2 MOVE
D 5 CHANGE
6 LOOK WHERE
IT POINTS
B 4 BACK
FSZHPNC =
FLAGS SET
S0-S3 = TOP
OF STACK
BPTS: D 5
CLEARS ONE
```

## The menu {TREE}

A tree, opened with F+5 (5 in the code and debug views). The left digit
marks the item's place in its list, and its lower-right segment is lit
when the item has a list of its own.

```panel
F5 OPENS IT
8 2 UP, DOWN
6 INTO
4 OUT
D 5 DO IT
B BACK OUT
F LEAVE, AND
OPEN HERE
AGAIN
LEFT DIGIT:
ITS PLACE
LOW RIGHT:
HAS A LIST
```

## Edit {EDIT}

```panel
BYTE ASCII
LINES DIS:
THE VIEWS
GOTO
UNDO
RANGE: FILL,
COPY, DIFF
```

## A range {RANGE}

A range of memory, from one address to another with both included, set
at the address being looked at. A fill or a copy cannot be undone, so it
writes only above the panel and below FB00, or in the low RAM when the
views are set to it.

```panel
MENU: EDIT,
RANGE
FROM: START
IS HERE
TO: END IS
HERE
FILL: BY 00
COPY: HERE
DIFF: WITH
HERE, GO TO
1ST THAT
DIFFERS
SUM: SU 1234
NO UNDO
```

## Find {FIND}

A search runs from the byte after the address round to the address
again. A string is typed as its bytes, two digits each, and shows as
text as it goes in.

```panel
BYTE: BY 00
STRING: TYPE
ITS BYTES
F4 RUB OUT
FD FIND IT
FB CANCEL
NONE TYPED:
NEXT STRING
THERE IS
AGAIN: AS A
OR FA
```

## Run {RUN}

```panel
GO: RUN FROM
THE ADDRESS
A KEY STOPS
DEBUG: PC =
THE ADDRESS
HERE: RUN TO
THE ADDRESS
TRACE
SPY: TRACE
TILL A BYTE
CHANGES
BPTS: THE
BREAKPOINTS
```

## Settings {SYS}

The machine's settings, in the menu under SYS. A setting opens on the
value it has now. Lo and PAGE change what the byte, text, line and code
views see at 0000-7FFF; the debugger stays on the ROM.

```panel
LO: SEE ROM
OR RAM AT
0000-7FFF
PAGE: 0-F,
THE RAM PAGE
R AFTER ADDR
= RAM
PORT: BIT,
ACE OR BOTH
BAUD: ACE
BEEP: ON OFF
LOAD: A HEX
FILE, THEN
RUN OR LOOK
BOOT: SD
RESET: HARD
END: TO THE
MONITOR
```

## Reading help {READER}

A heading's text, a line on all seven digits. A lamp says when the line
goes on to the right.

```panel
2 8 LINES
6 4 SLIDE
F6 F4 BY 1
5 B BACK
D SUBHEADS
F LEAVE
HOLD F: LINE
OF HOW MANY
```

## Entry {ENTRY}

```panel
AD 8600
0-F DIGITS
F4 RUB OUT
FD TAKE IT
FB CANCEL
```

## Lamps {LEDS}

Left to right.

```panel
1 F IS DOWN
2 ENTRY
3 HALF BYTE
OR MORE TO
THE RIGHT
4 CODE
5 MENU
6 RUN
7 BEEP
```

## The F key {F}

F shifts the key pressed with it, and is the digit F when pressed and
let go on its own. It can stay down across several shifted keys.

```panel
F AND A KEY
F ALONE = F
STAYS DOWN
ACROSS KEYS
F0 RESET
FE MONITOR
```

## The calculator {CALC}

When the firmware's image has the calculator (`mon/src/calc`), C goes
round to it after the debug view, and F+C leaves it. It is RPN on a
16-deep stack, with the Z80's flags; plain keys are digits in the base
of the line shown. F+7 there opens this page. In the ROM it has words
only, no reals. [The user's guide](../calc-guide.md) has the rest, and
[the card](../calc-card.md) every key.

```panel
F5 TREE
FD ENTER
FA AGAIN
F3 UNDO
F8 F2 BASE
FB CLEAR
F9 RECORD
FC NEXT VIEW
```

## From a terminal {TERM}

The console's keys work the panel, and the display is written to it as
a line. B at the monitor's menu opens the panel there.

```panel
0-9 A-F KEYS
/ KEY = F KEY
RETURN = D
ESC = B
BKSP = 4
? = HELP
ARROWS 8246
NO FP: NO RUN
```
