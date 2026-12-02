# The calculator: a user's guide

A programmer's and scientific calculator for the Z80 Membership Card's
front panel: sixteen keys, seven digits and seven lamps. This guide is
for using it. The keys on one page are [the card](calc-card.md). The
source, and the notes on why it is the way it is, are in
[mon/src/calc](../mon/src/calc/README.md).

- [Starting it](#starting-it)
- [The panel](#the-panel)
- [A first sum](#a-first-sum)
- [The stack](#the-stack)
- [The bases](#the-bases)
- [Typing numbers](#typing-numbers)
- [Reals](#reals)
- [The tree of operations](#the-tree-of-operations)
- [Every operation](#every-operation)
- [The flags](#the-flags)
- [Eight bits and sixteen](#eight-bits-and-sixteen)
- [Again, undo and recording](#again-undo-and-recording)
- [Help on the panel](#help-on-the-panel)
- [What it says](#what-it-says)
- [From a terminal](#from-a-terminal)
- [Worked examples](#worked-examples)
- [Limits](#limits)
- [The keys on one page](#the-keys-on-one-page)

## Starting it

The calculator is a program for the v1.5 firmware, loaded at 8000.

- **From an SD card.** Copy `calc.hex` to the card as `CALC.HEX`. At
  the firmware's SD menu (`? >`), type `CALC.HEX`. It loads and starts.
  From the monitor, `S` gets to that menu.
- **Over the serial line.** At the monitor press `H`, send `calc.hex`
  as text with CR LF line ends, then type `G8000`.

**Do not name it `Z80MC_GO.HEX`.** That is the file the card runs by
itself at reset, and on a CP/M card it is CP/M's loader: writing the
calculator over it leaves the card unable to start CP/M. The card's own
copy is `resources/sdcard/Z80MC_GO.HEX` if it has to be put back.

It says `CALC` and shows `h  0000`.

F+E, the firmware's soft reset, goes back to the monitor. `G8000` comes
back to the calculator with the stack as it was.

## The panel

```
 7  8  9  A
 4  5  6  B
 1  2  3  C
 0  F  E  D
```

**F is the shift.** Hold F and press a key for that key's command;
this guide writes it F+5. F can stay down across several keys. Pressed
and let go on its own, F is the key F.

The seven digits show one number. **The left digit is a letter that
says how it is being read**, `h` for hex, `u` for decimal and so on;
the number is in the other six.

The seven lamps, from the left:

| Lamp | Lit when |
|---|---|
| 1 | F is held |
| 2 | a number is being typed |
| 3 | the carry flag is set |
| 4 | the zero flag is set |
| 5 | the tree, LooK or help is open |
| 6 | keys are being recorded |
| 7 | the firmware's beeper |

In help, lamps 4 and 5 are lit together and the flags are not shown.

## A first sum

The calculator is RPN: the numbers go in first and the operation comes
last. To add 12 and 34 in hex:

| Press | Shows | |
|---|---|---|
| `1` `2` | `h  0012` | the first number |
| F+D | `h  0012` | Enter: it is kept, and the next number starts afresh |
| `3` `4` | `h  0034` | the second |
| F+5 | `AritH` | the tree of operations, at its first list |
| `D` | `Add` | into the list; `Add` is first |
| `D` | `Add`, then `h  0046` | do it |

In decimal the same sum needs no tree, because there A is add. Hold F
and press 2 until it says `dEC`, then:

| Press | Shows |
|---|---|
| `1` `2` F+D `3` `4` `A` | `u    46` |

**Only the first number needs Enter.** The operation ends the second
one. Pressing Enter after the second as well makes a copy of it, so
`2` `2` F+D `7` F+D then divide gives 7 / 7.

## The stack

Numbers live on a stack sixteen deep. **X** is the one shown and **Y**
is the one under it. An operation on two numbers takes Y and X and
leaves the answer in X; what was under them moves up.

| Key | Does |
|---|---|
| F+D | Enter: X is copied, so the next number typed replaces the copy |
| F+B | Clear: drops a number being typed; otherwise X becomes 0. Pressed twice running, it empties the stack |
| F+3 | Undo. Eight steps back are kept. While typing, it drops the number |
| F+A | Again: the last operation once more |

A seventeenth number pushes the oldest off the bottom and says `FuLL`.

The rest is in the tree under `StAC`:

| Item | Does |
|---|---|
| `LooK` | walk the stack: `0  0012` is place 0, which is X; `1` is Y. 8 and 2 move, D or 5 copies the one shown into X, B or 4 or F goes back |
| `SuAP` | X and Y change places |
| `droP` | X goes; Y becomes X |
| `roLL` | X goes to the bottom, and the rest move up |
| `LASt` | brings back what X was before the last operation |
| `CLr` | X becomes 0 |
| `CLEAr` | the stack is emptied |

## The bases

One number is shown a line at a time, each line a way of reading it.
**F+8 and F+2 go round the lines**, and each says its name as it comes.
F+2 goes down this table and F+8 up it, round and round, so the lines
used most are nearest `HEX`: `CHAr` is F+2 twice, and `rEAL` is F+8
once. F+5, `bASE` lists the same lines by name, in the same order, and
opens on the one in use.

| Says | Letter | Shows | Example for 3E05 |
|---|---|---|---|
| `HEX` | `h` | hexadecimal | `h  3E05` |
| `dEC` | `u` | decimal, without a sign | `u 15877` |
| `CHAr` | `c` | the low byte's code and its character | `c05  ^E` |
| `bin` | `b` | binary, four bits at a time | `b0 0101` |
| `SiGnEd` | `d` | decimal, with its sign | `d 15877` |
| `inSt` | `i` | the bytes read as a Z80 instruction | `iLD A,0` |
| `oct` | `o` | octal, three digits a byte | `o076005` |
| `FLAGS` | `F` | the Z80's flags | `F------` |
| `FiXEd` | `q` | 8.8 fixed point | `q62.019` |
| `rEAL` | `r` | the number as it counts; a real is typed here | `r 15877` |

**The line you are on is the base you type in.** A real number has only
three lines: `rEAL`, `HEX` (its eight IEEE bytes) and `FLAGS`.

### Binary

`b4 0110` is the four bits whose lowest is bit 4. The four pages of a
16-bit number are `bC`, `b8`, `b4` and `b0`.

**4 and 6 are a cursor**, whether or not you are typing: 4 moves to the
four bits above, 6 to the four below. F+4 and F+6 do the same when you
are not typing.

### Octal

Three digits for each byte, so 3E05 is `076 005`, shown `o076005`. This
is how Z80 opcodes divide into fields.

### Characters

`c41 'A'` is the code and the character. Control codes show by name
(`nuL` `bS` `tAb` `LF` `Cr` `ESC` `SP` `dEL`) or as `^A`; codes over 7F
show `--`.

### Instructions

X's bytes are read as an instruction: `3E05` is `LD A,05`. A long one
slides with F+4 and F+6. A `JR` or `DJNZ` is read as if it stood at the
address in Y, so it shows where it would go: `8000` F+D `18FE` is
`JR 8000`. Only X's two bytes are there, so the last bytes of a longer
instruction read as 00. In 8 bits it reads the one byte: `76` is `HALT`.

### Fixed point

The high byte is the whole part and the low byte is 256ths, with a
sign: 0180 is `q1.5000`. It needs 16 bits; at 8 it shows `q    --`.

## Typing numbers

Plain keys are digits. A key that is no digit where it is says
`no hEY`; a number that will not fit says `too biG`. F+4 rubs out the
last key.

| Line | Digits | Notes |
|---|---|---|
| `HEX` | 0-F | a fifth digit pushes the first off |
| `dEC` | 0-9 | up to 65535, or 255 in 8 bits |
| `SiGnEd` | 0-9 | -32768 to 32767, or -128 to 127 |
| `bin` | 0 and 1 | a bit goes in at the right of the four shown; the bits from there up move along and those below stay. F+4 rubs out the bit there |
| `oct` | 0-7 | six digits, three a byte. A byte over 377 says `too biG` at Enter |
| `rEAL` | 0-9 | up to sixteen digits; see below |
| `FiXEd` | 0-9 | typed as a decimal number, kept as 8.8: `1` `F` `5` is 0180 |
| `FLAGS` `CHAr` `inSt` | none | a digit starts a number on the line last typed on |

### The letters on the decimal lines

On `dEC`, `SiGnEd`, `rEAL` and `FiXEd` the keys A to F are not digits,
so they do the rest.

| Key | Does |
|---|---|
| A | add |
| B | subtract |
| C | multiply |
| D | divide |
| F | the decimal point |
| E | the sign |
| E E | the exponent |

- **F, the point.** On `dEC` and `SiGnEd` a point turns the number into
  a real, and the typing goes on on the `rEAL` line: `1` `2` `F` `5`
  is 12.5.
- **E, the sign**, of the number being typed. On a number already
  there it changes its sign, as `nEG` does.
- **E twice running** starts the exponent instead: `1` `F` `5` `E` `E`
  `3` is 1.5E3. On `SiGnEd` it is a power of ten, one digit: `5` `E`
  `E` `2` is 500.
- **E in the exponent** goes round the signs: the exponent's, then the
  number's, then both, then neither. So `1` `F` `5` `E` `E` `E` `3` is
  1.5E-3.
- **`dEC` has no sign**, so one E there is the power of ten: `1` `E`
  `4` is 10000. A second E says `no hEY`.
- On `SiGnEd`, E after the power of ten is begun is the number's sign
  again: `3` `E` `E` `E` `4` is -30000.
- To type -32768, the sign must be there before the last digit:
  `3` `2` `7` `6` `E` `8`.

On `HEX` all six letters are digits, and the sums are in the tree.

## Reals

A real is a double-precision number, as a PC's are: sixteen digits,
from about 2E-308 to 1.8E308. Type one on the `rEAL` line, or on a
decimal line by pressing the point: up to sixteen digits, and three in
the exponent.

**How one shows.** `r   0.5`. A real shows every digit it has, and when
they are more than six, **F+6 and F+4 slide them**: `r3.1415`,
`r.14159`, `r141592`, on to the sixteenth. Any other key brings it back
to its start.

With an exponent, the exponent stays at the right: `r1.5E20`. When the
digits do not fit beside it, the number is first shown rounded to what
fits, and the slide then has every digit: 1.602176634E-19 is
`r 2E-19`, then `r1.E-19`, `r.6E-19`.

A number with more than six places before the point is shown that way
too, so that its first six are not taken for the whole of it:
299792458 is `r   3E8`, and F+6 then slides over `299792458`. Past
sixteen places before the point, and below 0.001, a number has an
exponent however it is slid.

Add, subtract, multiply and divide give what a PC's doubles give, to
the last bit. 0.1 and 0.2 make 0.3 here because sixteen digits are
shown, not seventeen.

**Words and reals together.** Both live on the same stack. A word that
meets a real in `Add`, `Sub`, `Prod`, `div`, `rESt` or `CP` becomes a
real first, read without a sign. The scientific functions take a word
as a real. Logic, shifts and the other word operations on a real say
`no rEAL`.

| To go | Use |
|---|---|
| real to word | `Conv`, `int`: toward 0; `Err` if it does not fit |
| word to real | `Conv`, `rEAL`: on the `SiGnEd` line it keeps its sign |
| see a real's bytes | its `HEX` line, `h400921` and slide: all eight |
| see it as a single-precision real | `Conv`, `iEEE`, `bitS` |

**Angles** are in degrees until `SEt`, `AnGLE` says `rAd`. In degrees
sin 180 is 0 and tan 90 is `Err`.

## The tree of operations

F+5 opens it. **It opens where it was left**, so the next sum is a key
or two from the last.

| Key | Does |
|---|---|
| 8, 2 | up and down the list; it stops at the ends |
| 6 or D | into a list |
| 4 or B | back out; from the top, B leaves |
| D or 5 | do the item, and back to the number |
| 7 | help on the item |
| F | leave |

The left digit shows where you are: a single bar for the top list, and
a corner, a tee or a foot for the first, middle and last of a list
inside it. A small mark beside it means the item has a list of its own.

A list of settings (`bASE`, `SizE`, `AnGLE`) opens on what is set.

```
AritH   Add Sub Prod div rESt nEG AbS inC dEC JrEL
LoGiC   And or Xor CPL
SHiFt   SLA SrA SrL rLC rrC rL rr
bit     bit SEt rES onES LEAd tAiL LEFt riGht FLiP hiLo nibS SiGn
StAC    LooK SuAP droP roLL LASt CLr CLEAr
bASE    HEX dEC CHAr bin SiGnEd inSt oct FLAGS FiXEd rEAL
Conv    int rEAL  AnGLE  tEMP  LEn  tiME  bCd  iEEE
PEEh    bYtE PAir  Put bY  Put PA
CArrY   AdC SbC CP dAA SCF CCF
dbL     d Prod  d div  d rESt
bLoc    SuM Cr16
ConSt   MAtH  PHYS  CArd
SCi     Sin CoS tAn ASin ACoS AtAn root SQuArE rECiP rAiSE Ln LoG E to 10 to FACt FrAC
SEt     SizE  AnGLE
HELP    StArt hEYS tYPinG bASES StACh trEE rEALS FLAGS rECord
```

## Every operation

"Y and X" means both are taken and the answer is left in X.

### AritH

| Item | Does | Notes |
|---|---|---|
| `Add` | Y + X | the Z80's own ADD, with its flags |
| `Sub` | Y - X | |
| `Prod` | Y times X | the low word; carry says it did not fit. On `FiXEd` it is an 8.8 product |
| `div` | Y over X | whole numbers. On `SiGnEd` with signs, toward 0. On `FiXEd` in 8.8. By 0 is `Err` |
| `rESt` | what `div` leaves | on `SiGnEd` and `FiXEd` it has the sign of Y |
| `nEG` | 0 - X | |
| `AbS` | X without its sign | |
| `inC` | X + 1 | at 16 bits it sets no flags, as `INC HL` does not |
| `dEC` | X - 1 | the same |
| `JrEL` | the offset byte of a JR at Y that goes to X | `8000` F+D `8010` gives 000E. `Err` when it is too far |

### LoGiC

| Item | Does |
|---|---|
| `And` | Y and X |
| `or` | Y or X |
| `Xor` | Y exclusive-or X |
| `CPL` | every bit of X turned over |

### SHiFt

Each moves X one place. The carry takes the bit that leaves.

| Item | Does |
|---|---|
| `SLA` | left; 0 comes in |
| `SrA` | right; the sign bit stays |
| `SrL` | right; 0 comes in at the top |
| `rLC` | round to the left |
| `rrC` | round to the right |
| `rL` | round to the left through the carry |
| `rr` | round to the right through the carry |

F+A repeats a shift, so `SLA` then F+A three times is four places.

### bit

| Item | Does | Example |
|---|---|---|
| `bit` | tests bit X of Y: the zero flag is set when the bit is 0. The stack is not changed | |
| `SEt` | Y with bit X set | `F0` F+D `0` gives 00F1 |
| `rES` | Y with bit X cleared | |
| `onES` | how many bits of X are 1 | F0F1 gives 9 |
| `LEAd` | how many 0 bits are above the top 1 | 00F0 gives 8 |
| `tAiL` | how many 0 bits are below the lowest 1 | 00F0 gives 4 |
| `LEFt` | X ones at the left | 3 gives E000 |
| `riGht` | X ones at the right | 3 gives 0007 |
| `FLiP` | the bits in the other order | 0001 gives 8000 |
| `hiLo` | the two bytes change places | 1234 gives 3412 |
| `nibS` | the low byte's halves change places | 1234 gives 1243 |
| `SiGn` | the low byte's sign carried up | 0080 gives FF80 |

### SCi

These work on reals; a word is taken as one.

| Item | Does | |
|---|---|---|
| `Sin` `CoS` `tAn` | sine, cosine, tangent of X | in the unit set |
| `ASin` `ACoS` `AtAn` | the angle whose sine, cosine, tangent is X | |
| `root` | square root | of a negative: `Err` |
| `SQuArE` | X times X | |
| `rECiP` | 1 over X | |
| `rAiSE` | Y to the power X | a whole power up to 255 is multiplied out, so 2 to the 10 is 1024 exactly; 10 to any whole power is exact too |
| `Ln` | natural logarithm | of 0 or less: `Err` |
| `LoG` | logarithm to base 10 | |
| `E to` | e to the X | |
| `10 to` | 10 to the X | |
| `FACt` | X factorial | whole numbers 0 to 170 |
| `FrAC` | the part of X after the point | |

### CArrY

| Item | Does |
|---|---|
| `AdC` | Y + X + carry |
| `SbC` | Y - X - carry |
| `CP` | Y - X for the flags only; the stack is not changed. For reals: zero when equal, carry when Y is less |
| `dAA` | the Z80's decimal adjust, after an `Add` of two BCD bytes. It is for 8 bits: at `8 bit`, `19` F+D `19` `Add` `dAA` gives 38. At 16 bits it gives 32, as a 16-bit add leaves the half carry of bit 11, not bit 3 |
| `SCF` | sets the carry |
| `CCF` | turns the carry over |

On the `FLAGS` line the key C is `CCF`.

### bLoc

| Item | Does |
|---|---|
| `SuM` | the sum of X bytes of memory from address Y |
| `Cr16` | their CRC-16, as XMODEM reckons it |

### dbL

Sums wider than a word.

| Item | Does |
|---|---|
| `d Prod` | Y times X as two words: the high one in X, the low in Y |
| `d div` | a two-word number, its high word in Y and its low under that, over X |
| `d rESt` | what that leaves |

### Conv

| Item | Does |
|---|---|
| `int` | a real to a word, toward 0 |
| `rEAL` | a word to a real |
| `AnGLE` | `to rAd`, `to dEG` |
| `tEMP` | `C to F`, `F to C` |
| `LEn` | `in Cm` (inches to centimetres), `Cm in` |
| `tiME` | `t uS` (T states to microseconds at 4 MHz), `uS t`, `bAud` (baud to microseconds a bit) |
| `bCd` | `to bCd` (1234 becomes 1234 in hex digits), `bCd to` |
| `iEEE` | `bitS` (the real as a single-precision one, its four bytes as two words, the high in X; `Err` if a single cannot hold it), `FLoAt` (back again) |

### ConSt

Each pushes its number.

| List | Items |
|---|---|
| `MAtH` | `Pi` 3.141592653589793, `E` 2.718281828459045, `root 2` 1.414213562373095, `Ln 2` 0.6931471805599453, `PHi` 1.618033988749895 |
| `PHYS` | `C LiGt` 299792458 m/s, `GrAv` 9.80665, `E CHG` 1.602176634E-19 |
| `CArd` | `CLoC` 4000000, `tiC MS` 1.024, `bAud` 9600, `LEd` FFE0, `AnbAr` FFE7, `tiCS` FFF0, `tPA` 0100, `bdoS` 0005 |

### PEEh

| Item | Does |
|---|---|
| `bYtE` | the byte at address X |
| `PAir` | the two bytes at X, low first |
| `Put bY` | stores X's low byte at address Y; both come off |
| `Put PA` | stores X at address Y, low first; both come off |

### SEt

| Item | Does |
|---|---|
| `SizE` | `16 bit` or `8 bit` |
| `AnGLE` | `dEG` or `rAd` |

## The flags

Each integer operation is done by the Z80 instruction itself, and the
flags it leaves are kept. Carry and zero are on lamps 3 and 4. The
`FLAGS` line shows all six, a letter when set and a dash when not:

```
F S Z h P n C
```

| Flag | Is |
|---|---|
| S | sign: the top bit of the answer |
| Z | zero (drawn as the firmware draws Z) |
| h | half carry |
| P | parity, or overflow |
| n | the last operation was a subtraction |
| C | carry |

At 16 bits, S, Z and P are taken from the whole word. `AdC`, `SbC`,
`rL` and `rr` take the carry in.

## Eight bits and sixteen

`SEt`, `SizE` chooses. At 8 bits every word is its low byte, the 8-bit
Z80 instruction does the work, hex shows two digits and binary has two
pages. Reals are not changed. Changing size cuts each word on the stack
to its low byte.

## Again, undo and recording

- **F+A, again**, repeats the last operation. A clear, F+B, is not one.
- **F+3, undo**, takes back the last change and says how many more are
  kept. Eight are kept.
- **F+9 records keys.** It says `rEC` and lamp 6 lights. F+9 again
  stops and says `PLAY`; from then F+A plays the keys back. Up to 64
  keys are kept. An error stops the playing.

## Help on the panel

- **F+7** is help on what is in front of you: the line you are on, or
  in the tree and in LooK the plain key 7 for the item shown.
- **F+5, `HELP`** is the manual: `StArt` `hEYS` `tYPinG` `bASES`
  `StACh` `trEE` `rEALS` `FLAGS` `rECord`. D on one opens it.
- From any help, D goes to the manual.

Help is lines of text:

| Key | Does |
|---|---|
| 2, 8 | the next line, the one before |
| 6, 4 | slide a long line by a window; with F, by one character |
| 4 at a line's start, 5, B or 7 | back to where you were |
| F | back to the number |

In the help, F4 means F+4.

## What it says

| It says | Means |
|---|---|
| `CALC` | it has started |
| `Err` | the sum cannot be done: a divide by 0, a root of a negative, an answer too big |
| `no hEY` | that key means nothing here |
| `too biG` | the number does not fit |
| `no rEAL` | that operation is for words, and a real is there |
| `FuLL` | the stack was full; the oldest number has gone |
| `undo 3` | undone; three more are kept |
| `no undo` | there is nothing to undo |
| `Cancel` | the number being typed was dropped |
| `PiCh` | LooK copied the number into X |
| `rEC`, `PLAY` | recording has started; it has stopped and F+A will play |
| a line's name | the base has changed |
| an operation's name | it has been done |

A message goes after a moment, or at the next key.

## From a terminal

A terminal on the serial line works beside the keypad, on the same
stack. It has a whole line to type on and to read, so there the
calculator takes **a line of numbers and words**, does them in turn at
Return, and writes X out in full:

```
0> 12 34 +
h 002E  u 46  d 46  b 0000 0000 0010 1110  c 2E '.'  F ------
1> 2 sqrt
r 1.414213562373095  h 3FF6A09E667F3BCD  F ------
```

The number before `>` is how many numbers the stack has. A word shows
as its `HEX`, `dEC`, `SiGnEd`, `bin`, `CHAr` and `FLAGS` lines have it,
and as the line in use has it when that is `oct`, `inSt` or `FiXEd`. A
real shows as its `rEAL`, `HEX` and `FLAGS` lines. (This is `CALC.HEX`;
in the firmware's ROM the terminal has the keys only, below.)

**A number pushes.** Every one goes on the stack; there is no Enter
between two.

| Type | For |
|---|---|
| `12` `-5` | a decimal word |
| `$1F` `0x1F` `1Fh` | hex |
| `%101` `0b101` | binary |
| `0o17` | octal |
| `'A` | a character's code |
| `1.5` `2e10` `-.5` | a real; and a whole number too big for a word, as `70000` is |

**A word is an operation**, by the name the tree shows it under, in
capitals or not. Type W and V where the display has `u`, and K where it
has `h`: `swap` is `SuAP`, `look` is `LooK`. A name's spaces are left
out: `10to`, `16bit`, `putby`.

| Type | For |
|---|---|
| `+` `-` `*` `/` | `Add` `Sub` `Prod` `div` |
| `sqrt` `sqr` `exp` `pow` `inv` `mod` `not` `shl` `shr` | `root` `SQuArE` `E to` `rAiSE` `rECiP` `rESt` `CPL` `SLA` `SrL` |
| `peek` `poke` | `PEEh`'s `bYtE` and `Put bY` |
| `enter` or `dup`, `undo`, `again` | the keys F+D, F+3, F+A |
| `unsigned` | the `dEC` line (`dec` is the tree's `dEC`, one less) |
| `.s` or `look` | the stack, the deepest first and X, place 0, last |
| `?` | how a line is written, and the lists |
| a list's name and a point: `arith.` | the names in it |
| `help` and a name: `help sin` | what it does. `help.` lists the manual's pages, and `help.start` is the first |
| `keys`, or Tab | the keys, below |

Where two things have one name, the first in the tree is meant, and
`list.name` says which: `real` is the `rEAL` line, and `conv.real` the
conversion.

A line stops at the first thing that cannot be done and says why:
`? Err`, `? no rEAL`, `? too biG`, or `?` and the word it did not know.
What came before it is done. Backspace rubs out; Esc drops the line.

### The keys, from a terminal

Tab changes the terminal to the keypad's keys, a character a key, and
Tab again comes back to lines. The display is then written as a line
whenever it changes, with the lamps after it as dots and stars, and a
line that has to slide on the display is written whole:
`r0.3333333333333333`. In the firmware's ROM this is all the terminal
has: the panel reads the keys and writes the display's seven
characters.

| Type | For |
|---|---|
| `0`-`9` `a`-`f` | the keys |
| `/` then a key | F and that key: `/5` is F+5 |
| Return | F+D |
| Esc | F+B |
| Backspace | F+4 |
| `?` | F+7 |
| the arrow keys | F+8, F+2, F+4, F+6 |

## Worked examples

**Sixteen KB, less a header, in hex and decimal.** On `HEX`:

| Press | Shows |
|---|---|
| `4` `0` `0` `0` F+D | `h  4000` |
| `1` `0` `0` | `h  0100` |
| F+5 `D` `2` `D` | `Sub`, `h  3F00` |
| F+2 | `dEC`, `u 16128` |

**How many 256ths is 1.5?** F+8 twice from `HEX`, past `rEAL`, to
`FiXEd`, then `1` `F` `5` F+D shows `q1.5000`. F+2 twice back to
`HEX`: `h  0180`.

**A JR from 8000 back to itself.** `8` `0` `0` `0` F+D F+D, then
F+5, `AritH`, `JrEL`: `h  00FE`. The byte to store is FE.

**The sine of 30 degrees.** On `rEAL`: `3` `0`, F+5, `SCi`, D, `Sin`
is first, D: `r   0.5`.

**The hypotenuse of 3 and 4.** On `rEAL`: `3` F+D `C` gives 9; `4` F+D
`C` gives 16; `A` gives 25; then `SCi`, `root`: `r     5`.

**Which bits are set in C5?** On `HEX` type `C` `5`, then F+2 to `bin`:
`b0 0101`. Press 4: `b4 1100`.

**A checksum.** `8` `0` `0` `0` F+D `1` `0` `0`, then `bLoc`, `SuM`:
the sum of the 256 bytes from 8000.

**A delay in microseconds.** A loop of 1000 T states: on `rEAL` type
`1` `0` `0` `0`, then `Conv`, `tiME`, `t uS`: `r   250`.

## Limits

- Reals are double precision: sixteen digits. 0.1 is not exactly 0.1,
  as on a PC.
- The functions are right to the last digit nearly always, and within
  one of it otherwise. `rAiSE` to a big answer, by a power that is not
  whole, can be two out.
- Numbers below 2.2E-308 are 0: there are none of the smaller ones a PC
  has.
- In the firmware's ROM there are no reals: they are in `CALC.HEX`.
- `AbS` of -32768 is -32768: there is no 32768 in 16 bits.
- On `FiXEd`, the `SCi` functions take the word as a whole number. Use
  `Conv` first.
- `dAA` is for 8 bits.
- The `inSt` line has only two bytes to read.
- An octal byte over 377 is not refused until Enter.

## The keys on one page

**With F held:**

```
 7 help        8 base up      9 record      A again
 4 slide left  5 the tree     6 slide right B clear
 1 -           2 base down    3 undo        C -
 0 (reset)     F              E (monitor)   D enter
```

F+4 rubs out while typing. F+0 is the card's reset and F+E the
firmware's soft reset.

**Plain keys:**

| Line | 0-9 | A B C D | E | F |
|---|---|---|---|---|
| `HEX` | digits | digits | digit | digit |
| `dEC` | digits | + - x / | power of ten | point |
| `SiGnEd` | digits | + - x / | sign; twice, power of ten | point |
| `rEAL` | digits | + - x / | sign; twice, exponent | point |
| `FiXEd` | digits | + - x / | sign | point |
| `bin` | 0 1; 4 6 move | | | |
| `oct` | 0-7 | | | |
| `FLAGS` | start a number | C: carry | | |
| `CHAr`, `inSt` | start a number | | | |

**In the tree:** 8 2 move, 6 or D in, 4 or B out, D or 5 do, 7 help,
F leave.
