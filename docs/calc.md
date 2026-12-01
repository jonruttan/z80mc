# The calculator

This is the design: what it is and why. To use the calculator, read
[the user's guide](calc-guide.md).

A design sketch for the front panel's calculator. No Z80 code has been
written for it yet. It started from the HP-16C: RPN, the four bases, word
size, bit operations and the CPU's flags. It goes further where the
Z80MC can, because it is a computer, not a calculator:

- a **16-deep stack** you can walk, instead of four registers;
- **words and reals** on the same stack: Z80 words with the Z80's flags,
  and single-precision reals with the scientific functions;
- **constants and conversions**: maths, physics and the card's own
  addresses, plus every number in HELP;
- **help on whatever is in front of you**, one key away, in every view;
- the stack as the **machine's clipboard**: prompts in the editor can
  take numbers from it, and it takes numbers from memory and from HELP;
- things later than the 16C: a key per bit, the instruction X would be,
  8.8 fixed point, leading and trailing zeros, CRC-16, and keystroke
  recording.

The names, the flags and the word sizes are the Z80's, and a word result
shows exactly what the Z80 instruction would do.

A mock you can try is in [`calc-mock/`](calc-mock/index.html): open
`index.html` in a browser. It behaves as if it was opened from the byte
view at 8101, where a JR sits at 8100.

## Where it lives

`CALC` is an item in the top menu. F+1 leaves it with the cursor at X,
and `out > bACh` leaves without moving the cursor. The stack is kept
between visits. It also runs on its own: see `mon/src/calc/`, where F+E,
the firmware's soft reset, goes back to the monitor and G8000 comes back
to the same stack.

When it opens, **the cursor's address is pushed into X**, so opening it
from the byte view at 8123 shows `h  8123` at once. F+3 takes it back
off if it wasn't wanted.

## The stack

X is the number shown. Y is above it, and so on, **16 deep**. Below the
last number there are only zeros, so an operation never runs short. When
all 16 are full, the oldest falls off the bottom and it says `FuLL`. L
holds X as it was before the last operation (the 16C's LSTx).

- Typing a number after an operation pushes the stack: the result goes
  to Y, and the new number goes into X (the 16C's stack lift).
- **F+D, Enter**, copies X into Y and ends the number. The next digit
  starts a new X. F+D with nothing typed duplicates X.
- A two-number operation works out `Y op X`, takes both off, and pushes
  the result. A one-number operation changes only X. CP and bit test Y
  against X, and only the flags change.
- `StAC > LooK` walks the stack: `3  1234` is level 3 (X is 0, Y is 1).
  8/2 go up and down, D copies the one shown into X, and B comes back.
  The 16C needed this less, because all four of its levels fit in your
  head. Sixteen don't.

Example: `1A F+D 0F And` gives `h  000A`.

## Words and reals

Each place on the stack holds a **word** (8 or 16 bits, as set) or a
**real** (IEEE 754 single precision). Single precision has about 7
significant digits, which is what the display can show, and it is what
SDCC and most Z80 C compilers use for `float`.

- **The line you type on decides which you get.** The `r` line types a
  real, and h u d o type a word.
- A word meets a real, as in `Add` with one of each: the word becomes a
  real, read unsigned, so an address stays an address.
- `Conv > rEAL` turns a word into a real, read the way the line you were
  last typing words on reads it. On the `d` line it is signed, and
  otherwise unsigned. `Conv > int` turns a real into a word, toward 0,
  and says `Err` if the result doesn't fit.
- Word-only operations (logic, shifts, bits, carry, block, double) on a
  real say `no rEAL`. The scientific functions take a word as a real.

## What it computes

Integer operations act at the word size: **16 bits** (HL, DE, an
address) or **8 bits** (A, a byte, a JR offset). In 8 bits, every word
is cut to its low byte, and the 8-bit Z80 instruction does the work.

| from the 16C | here | |
|---|---|---|
| RPN, ENTER, LSTx | yes | 16 deep, and you can walk it |
| HEX DEC OCT BIN | lines `h u d o b` | one number, shown a line per base |
| WSIZE 1-64 | 8 or 16 | the Z80's two sizes. Double operations give 32 bits in X and Y |
| UNSGN 2'S 1'S | no modes | `u` and `d` always show both readings, and C and P/V give both overflows |
| C and G flags | S Z H P/V N C | the Z80's own. P/V is the 16C's G |
| AND OR XOR NOT | And or Xor CPL | |
| SL SR ASR | SLA SrL SrA | |
| RL RR, RLC RRC | rLC rrC, rL rr | **the names are swapped**: the 16C's RL is the Z80's RLC. We use the Z80's |
| RLn, SLn ... | F+A, Again | repeats the last operation |
| SB CB B? | SEt rES bit | X is the bit number and Y the value |
| #B | onES | |
| MASKL MASKR | LEFt riGht | |
| DBLx DBL/ DBLR | d Prod, d div, d rESt | high word in X, as on the 16C |
| float mode | reals on the same stack | no mode to switch |
| programs | F+9 records keys, F+A plays them | |
| storage registers | the stack, and memory | `in`, `out` |

Beyond the 16C:

| | |
|---|---|
| `AdC SbC CP dAA SCF CCF inC dEC` | the Z80 instructions the 16C has no need of |
| `LEAd tAiL` | leading and trailing zero bits (CLZ, CTZ) |
| `FLiP` | the bits in reverse order |
| `hiLo nibS` | swap the bytes, or the low byte's nibbles |
| `SiGn` | sign-extend the low byte to 16 bits |
| `JrEL` | Y the JR's address, X where it goes: the offset byte, or `Err` if it is out of reach |
| `bLoc > SuM, Cr16` | Y the start, X the length: the byte sum, or the CRC-16/XMODEM that XMODEM-CRC checks |
| the `i` line | X read as an instruction's bytes |
| the `q` line | X as 8.8 fixed point, as games use it |

### The scientific functions

Under `SCi`. They work on reals. A word is taken as a real.

```
Sin CoS tAn ASin ACoS AtAn      angles in the set unit (SEt > AnGLE: dEG, rAd)
root SQuArE rECiP rAiSE         sqrt x, x², 1/x, y to the x
Ln LoG  E to  10 to             ln, log10, e^x, 10^x
FACt FrAC                       x!, the part after the point
```

`Add Sub Prod div rESt nEG AbS` work on reals too. `CP` compares reals:
Z when equal, C (and S) when Y is less.

### Constants

Under `ConSt`. Each pushes its value.

| | |
|---|---|
| MAtH | Pi, E, root 2, Ln 2, PHi |
| PHYS | C LiGt (light, m/s), GrAv (g, m/s²), E CHG (the electron's charge, C) |
| CArd | CLoC 4000000, tiC MS 1.024 (ms per timer tick), bAud 9600, LEd FFE0, AnbAr FFE7, tiCS FFF0, tPA 0100, bdoS 0005 |

Single precision rounds the big ones. `C LiGt` is 299792448, not
299792458, and its help says so.

**Every number in HELP is a constant too.** In HELP, D or 5 on a line of
text that starts with a number pushes that number and says `PuSh`. The
handbook's tables already start their lines that way (`00BC TAKE`,
`00B9 KEY` in the firmware's entry points), so the firmware entry
points, the BDOS functions, the ASCII chart and the opcode table all
work as constant libraries, with nothing added. A number is taken the
way the handbook writes it: four hex digits, `nnh`, or a decimal with a
point.

### Conversions

Under `Conv`:

| | |
|---|---|
| int, rEAL | real to word, word to real |
| AnGLE | to rAd, to dEG |
| tEMP | C to F, F to C |
| LEn | in Cm, Cm in |
| tiME | t uS (T-states to µs at 4 MHz), uS t, bAud (baud to µs per bit) |
| bCd | to bCd (1234 to 1234h), bCd to (back) |
| iEEE | bitS (a real's four bytes, high word in X), FLoAt (two words back to a real) |

`tiME` uses the card's 4 MHz clock. It is a constant and, if the clock
is ever changed, a setting. Converting T-states is what a delay loop
needs. The handbook's `DELAY_C` note gives about 107 ms per count.

## How it looks on seven digits

One number, seen as a line per way of reading it, the way the code view
shows an instruction's extra lines. **F+8 / F+2 change the base: they go
up and down the lines, round and round, and the line you are on is what
you type in.** A line says its name as it comes, `HEX`, `dEC`, `SiGnEd`,
`bin`, `oct`, so the letter at the left is learned by using it. The same
list is the first thing in the tree, `F+5 > bASE`, open on the line you
are on. The left digit names the line, and the number is right-aligned
in the other six. Each type of number remembers its line.

A word has ten lines:

| line | 16 bits | 8 bits | typing |
|---|---|---|---|
| h hex | `h  3E05` | `h    F6` | 0-F |
| u unsigned | `u 15877` | `u   246` | 0-9, and the letters below |
| d signed | `d 15877` | `d   -10` | 0-9, and the letters below |
| b binary, a nibble at a time | `bC 0011` | `b4 1111` | 0 and 1 |
| o octal, byte by byte | `o076005` | `o   366` | 0-7 |
| r as a real | `r 15877` | `r   246` | a real: starts a new number |
| F the flags | `F-Zh-n-` | the same | none |
| c the low byte as a character | `c  'A'` | the same | none |
| i the bytes as an instruction | `iLD A,05` | `i   rEt` | none, slides |
| q 8.8 fixed point | `q62.019` | `q    --` | none |

A real has three:

| line | | typing |
|---|---|---|
| r the value | `r3.1415` (slides), `r-0.001`, `r1.5E-3` | 0-9, and the letters below |
| h its IEEE bytes | `h40490FdB` (slides) | a word: starts a new number |
| F the flags | `F------` | none |

`u` and `d` are printf's `%u` and `%d`. The sign of `d` sits against the
digits: `d    -1`, `d-32768`.

**The decimal lines' letters.** On `u`, `d` and `r` the keys A to F
are not digits, so they do the rest:

| key | on `u` `d` `r` |
|---|---|
| A B C D | add, subtract, multiply, divide: `1 2 F+D 3 A` is 15, with no trip to the tree |
| F | the decimal point. On `u` and `d` the digits typed so far become a real's and the typing goes on on the `r` line: `1 2 F 5` is 12.5 |
| E | the sign: of the number being typed, or of one already there (as `nEG`) |
| E E | twice running, the exponent instead: `1 F 5 E E 3` is 1.5E3. On `d` it is a power of ten, one digit: `5 E E 2` is 500 |
| E in the exponent | goes round the signs: the exponent's (`1 F 5 E E E 3` is 1.5E-3), then the number's (-1.5E3), then both, then neither |
| E after E E, on `d` | the number's sign again, a power of ten having none: `3 E E E 4` is -30000 |

So the sign needs no key of its own: E means "the sign of the part I am
in", and doubling it moves on to the exponent. The `u` line has no
sign, so there one E is the power of ten (`1 E 4` is 10000) and a second
is let pass. On `HEX` all six are digits still, and the tree has the
sums.

**Dividing on the signed line** takes the two with their signs, as C
does: toward 0, and what is left has the sign of what was divided. -17
divided by 5 is -3, and `rESt` is -2. On every other line a word
divides without a sign.

A power of ten that doesn't fit the word says `too biG`, so `1 E 5`
does in 16 bits; on the `r` line it is a real, and fits. The display has
no decimal point, so the font's `.`, a low bar, is the point. **A real
shows every digit it has, and F+4 / F+6 slide them**: `r3.1415`, then
`r.14159`, on to `r415927`. The letter stays put, and so does the
exponent, at the right: `r1.2E-5`, `r.23E-5`. When the digits don't fit
beside the exponent, the line first shows the number **rounded to what
fits**, so that what shows is true: 1.602177E-19 is `r 2E-19`, and the
first slide starts on its digits, `r1.E-19`, `r.6E-19`.
At either end the slide just stops, as the panel's do.

**A digit on a line that takes none** (`FLAGS`, `CHAr`) starts a number
on the line last typed on, so there is no going back first. On `FLAGS`,
C flips the carry. `CHAr` shows the low byte's code beside its
character, `c41 'A'`.

**Fixed point is typed in decimal**: on the `q` line, at 16 bits, a
number is typed as a real is (F the point, E the sign) and becomes 8.8
fixed point when it ends: `1 F 5` is 0180, shown `q1.5000`. Outside
-128 to 127.996 it is `too biG`.

**Sums on the `q` line are fixed point.** Adding and taking away are
the words' own. `Prod` keeps the middle of the 16.16 product, and `div`
moves the top one up eight places first, both with their signs: 1.5
times 2.5 is 3.75, and 7.5 over 2.5 is 3. `rESt` is signed there too.
The carry says the answer did not fit. On every other line the same
words multiply and divide as whole numbers.

**Octal** takes three digits a byte and no more; a seventh says `too
biG`, and so does a byte over 377 at Enter. The signed line takes
-32768 (and -128): the sign has to be there before the last digit.

**Why not**: a key that means nothing where it is says `no hEY`, and a
number that does not fit says `too biG`. `Err` is left for sums that
can't be done.

**The instruction line** reads X's bytes as an instruction, with the
panel's own disassembler. Only X's two bytes are there, so the last
bytes of a longer one read as 00. On its own, with no cursor, a `JR` or
`DJNZ` is read as if it stood at the address in Y, as `JrEL` takes it:
`8000` Enter `18FE` is `JR 8000`.

**Octal** is split octal, three digits per byte, as the opcode chooser
thinks. `3E05` is `076 005`: x 0, y 7, z 6, which is `LD A,n`. Plain
16-bit octal runs across the byte boundary, so its digits mean nothing
to the opcodes, and it is left out. Digits shift in from the right, and
a byte over 377 can't be taken: Enter says `Err`.

**Binary** doesn't fit on 7 digits, even a byte. The line shows one
nibble: `b`, the number of the nibble's lowest bit (0 4 8 C), and its
four bits. F+4 / F+6 page to the higher and lower nibble, like the
16C's WINDOW. **0 and 1 are its digits**, and **4 and 6 are its
cursor**, typing or not: they move to the nibble above and below, and
the nibble shown is where bits go in. A bit typed comes in at that
nibble's right; the bits from there up move along, and the ones below
stay. At `b0`, where a new number starts, that is typing as in any
base. F+4 rubs out the bit at the cursor.

So `1 0 1 1`, then 4, then `1 1 0` is 0110 1011: the second three went
in above the first four. One bit is set or cleared with `bit > SEt` and
`rES`.

```
3E05:   bC 0011    b8 1110    b4 0000    b0 0101
        F+4 <------------------------------ opens here
```

**Flags**: S Z H P/V N C in the F register's order, the letter when set
and `-` when clear. Z is the firmware's `Z`, a 2 without its middle bar,
so it doesn't read as 2.

**Character**: the low byte in quotes as the font draws it, or a name
for the common control codes: `Cr LF tAb SP ESC nuL dEL bS`, and `^E`
for the rest. Above 7F it shows `--`.

**Instruction**: the bytes of X, high first as typed, decoded by the
editor's own disassembler at the cursor's address. Any further bytes it
needs are read as 00. `3E05` is `Ld A,05`, and `C9` in 8 bits is
`rEt`. On this line, F+7 opens that instruction's page in HELP > oPS.

**8.8 fixed point**: X as a signed number of 256ths, as Z80 games keep
positions and speeds. `3E05` is 62.019.

While a number is being typed, the line shows it as it grows, the typing
lamp is lit, and F+4 rubs out the last digit, as in the `Ad` prompt.
Hex digits past the fourth push the top one off, as in `Ad`. A decimal
digit that would make it too big is refused (`u` 0-65535, `d` 0-32767,
or 255 and 127 in 8 bits).

## Keys

Plain keys are digits, in the line's base. A key that isn't one says
`Err`. F alone is the digit F: pressed and let go on its own. F can stay
down across several keys, as in the panel, and types nothing then.
F+keys are the commands:

```
 7 help      8 base up     9 record     A again
 4 slide <   5 the tree    6 slide >    B clear
 1 goto X    2 base down   3 undo       C (view)
 0 (reset)   F             E (soft rst) D enter
```

| keys | |
|---|---|
| F+D | **Enter**: copy X into Y, and end the number |
| F+5 | **the tree** of operations. Walk it as the menu: D or 5 does it and comes back |
| F+A | **Again**: the last operation, or the recording, once more |
| F+C | switches view everywhere in the app, so it is not the calculator's: `Err` for now. Swap is `StAC > SuAP` |
| F+3 | undo: the stack, L, the flags and the size as they were (8 kept). While typing, it drops the number |
| F+8 / F+2 | the base: the line above or below, round and round; it says its name |
| F+4 / F+6 | slide a number longer than six places, or page the binary line; it stops at either end. While typing, F+4 rubs out a digit |
| F+7 | **help** on what is in front of you |
| F+9 | **record** keys. F+9 again stops, and the recording becomes what F+A plays |
| F+1 | leave, with the cursor at X |
| F+B | **clear**: while typing, drop the number; otherwise clear X; twice running, clear the whole stack. F+3 undoes it |
| F+0, F+E | the card's resets, as everywhere |

In the tree, LooK and help, the plain keys walk as in the menu: 8/2,
6/4, D or 5, B, and F leaves. 7 is help there too.

On a serial terminal, Enter is F+D, Esc is F+B, Backspace rubs out, the
arrows are F+8 F+2 F+4 F+6, `.` is the point and `?` is help.

### Why a tree, with these direct keys

There are about 110 operations and constants, and 9 free F+keys. A
tree:

- is walked exactly like the D menu, with the same marks on the left
  digit, so there is nothing new to learn;
- groups them as the handbook does;
- costs nothing to grow: a constant is one more item.

What a tree makes slow is doing the same thing again, so **F+A** repeats
the last thing done, and F+9 records anything longer. Enter, undo,
goto and help are used all the time, so they get keys of their own.

The keys follow the app's rules: D does it (Enter takes the number, as
F+D takes it in `Ad`). 5, the middle of the 8/4/6/2 cross, opens the
list you then walk with that cross. B backs out. 8/2 go up and down. 4/6
slide. 3 undoes and 1 goes to an address, as in the byte view. F+0 and
F+E are never commands.

### The tree

Each list opens on its first item, and a setting on its current value.
**F+5 opens the tree where it was left**, so the next sum is a key or
two from the last: after `Add`, `Sub` is `F+5 2 D`. A setting's list
shuts first, to open again on what is set. 4 or B goes back out to the
top.

```
-bASE    HEX dEC SiGnEd bin oct rEAL FLAGS CHAr inSt FiXEd
-AritH   Add Sub Prod div rESt nEG AbS inC dEC JrEL
-StAC    LooK SuAP droP roLL LASt CLr CLEAr
-LoGiC   And or Xor CPL
-SHiFt   SLA SrA SrL rLC rrC rL rr
-bit     bit SEt rES onES LEAd tAiL LEFt riGht FLiP hiLo nibS SiGn
-SCi     Sin CoS tAn ASin ACoS AtAn root SQuArE rECiP rAiSE Ln LoG E to 10 to FACt FrAC
-ConSt   MAtH > ...   PHYS > ...   CArd > ...
-Conv    int rEAL   AnGLE >  tEMP >  LEn >  tiME >  bCd >  iEEE >
-CArrY   AdC SbC CP dAA SCF CCF
-bLoc    SuM Cr16
-dbL     d Prod   d div   d rESt
-in      Ad bYtE PAir
-out     Goto bYtE PAir bACh
-SEt     SizE > 16 bit, 8 bit     AnGLE > dEG, rAd
-HELP    StArt hEYS tYPinG bASES StACh trEE rEALS FLAGS rECord
```

`Xor` keeps the hard X, as the handbook does, because it is the
instruction's name. `Prod` and `rESt` stand in for MUL and MOD, which
need an M.

## Help, everywhere

**The manual is in the tree**: `F+5 > HELP` lists `StArt hEYS tYPinG
bASES StACh trEE rEALS FLAGS rECord`, each a page or two of lines read
like any help. From any help, D goes there, so F+7 then D reaches it
from anywhere. Every line's help ends `d MorE HELP`.

**F+7 is help on whatever is in front of you**, and it should be that
in every view of the app, not only here. In the menus and the tree,
where plain keys walk, it is plain 7. Help is a few lines of text,
read with the panel's reader keys: 2/8 the next and the last line, 6/4
slide a long line a window (with F, one character). 4 at a line's start,
5, B or 7 comes back to exactly where you were, with nothing changed,
and F leaves for the number.

| in front of you | F+7 shows |
|---|---|
| a tree item | what it does (`y and x`), the Z80 instruction in 8 and 16 bits, the flags it sets |
| a line | what it shows and what typing on it does |
| the `i` line | that instruction's page in HELP > oPS: T-states, flags, octal |
| LooK | how to walk the stack |
| elsewhere in the app | the byte view: its keys. The code view: the instruction under the cursor, from HELP > oPS. A prompt: what it wants. A menu item: its help lines |

The text is the handbook's. Each calculator item has a topic under a
`CALC` heading in the .HLP outline, named as the item is (`CALC > LoGiC
> And`), so F+7 finds it by walking the same names. There is one source
for HELP, F+7 and the printed handbook. Context help costs only the
lookup, about 60 bytes, because the help viewer is HELP's.

## The stack as the machine's clipboard

The calculator is one view of a machine, so its stack is open to the
others:

- **In every prompt** (`Ad`, `Fr`, `to`, `Ln`, `bY`), F+8 and F+2 walk
  the calculator's stack, like a shell's history, and fill the prompt
  with X, Y, ... in turn. F+D takes it as usual. An address worked out
  here reaches Goto, Fill or Copy without being typed again.
- **In HELP**, D on a line that starts with a number pushes it (see
  Constants).
- **In the editor**, `in` and `out` move words between the stack and
  the cursor. F+1 sends the cursor to X.

| | |
|---|---|
| on opening | the cursor's address into X |
| in > Ad, bYtE, PAir | the cursor's address, the byte there, or the two bytes there, low first as `LD HL,(nn)` reads them |
| F+1, out > Goto | the cursor to X |
| out > bYtE, PAir | store X's low byte, or X low byte first, at the cursor. The byte view's F+3 undoes it |

## Flags

The flags are part of the state, as F is part of the Z80's. An
operation sets what its instruction sets and leaves the rest. AdC, SbC,
rL, rr, CCF and dAA read them. Typing never changes them.

The Z80 code gets them by **running the instruction itself**: it loads A
or HL, puts the saved flags back with `POP AF`, does the instruction,
and keeps F with `PUSH AF`. So the flags are exact, down to DAA's H and
N, and there is no flag logic to get wrong.

In **8 bits** each operation is the Z80 instruction on A, with Y in A
and X as the operand: `Add` is `ADD A,X`, `rLC` is the CB `RLC A` (which
sets S Z P, unlike RLCA), `bit` is `BIT n,A`.

In **16 bits** each is the Z80 instruction where there is one, and
otherwise the 8-bit rule widened:

| op | as | flags |
|---|---|---|
| Add, Sub, nEG | `OR A` then `ADC HL,DE` / `SBC HL,DE` | all. H and C are what `ADD HL` gives too |
| AdC, SbC, CP | `ADC HL,DE`, `SBC HL,DE` | all. CP keeps HL |
| inC, dEC | `INC HL`, `DEC HL` | **none**, which is why INC HL can't be tested with JR Z |
| And or Xor | the byte instruction on H and on L | S from bit 15, Z and P from all 16, H as the byte op |
| CPL | | H, N set |
| shifts, rotates | `SLA L / RL H` and the like | C the bit out, S Z P from the word |
| bit SEt rES | on H or L | BIT: Z when the bit is 0, H set |

Operations that aren't Z80 instructions (Prod, div, the bit counts, the
reals) set S and Z from the result and C when it didn't fit. A real
`CP` sets Z and C as a compare would. Dividing by 0, a root or log of a
negative number, or a result out of range says `Err` and changes
nothing.

## Lamps

| lamp, `panel.asm`'s name | in the calculator |
|---|---|
| bit 6, AN_SHIFT | F held, as everywhere |
| bit 5, AN_ENTRY | a number is being typed |
| bit 4, AN_ALTER | **C**, the carry flag |
| bit 3, AN_CODE | **Z**, the zero flag |
| bit 2, AN_MENU | the tree, LooK or help is open. Help lights bit 3 with it and no flags, the panel's reader pair |
| bit 1, AN_RUN | recording keys |
| bit 0 | the firmware's beeper |

Bit 6 is the leftmost. C and Z are on lamps, like the 16C's C and G
annunciators, because they are the flags tested most.

## Worked examples

16 bits, on the h line:

| keys | shows | |
|---|---|---|
| `1 2 3 4 F+D 5 6` | `h  0056` | Y is 1234 |
| `F+5 D D` | `h  128A` | AritH > Add |
| `1 0 F+A` | `h  129A` | Again |
| `F+2` | `u  4762` | the same number in decimal |
| `F+3` | `u    16` | undo: back to before that Add |

A JR offset. The JR is at 8100 and jumps to 80F0, and the byte view's
cursor is on the offset byte, 8101:

| keys | shows | |
|---|---|---|
| `F+D` … `CALC` | `h  8101` | the cursor's address |
| `8 1 0 0 F+D 8 0 F 0` | `h  80F0` | where the JR is, and where it goes |
| `F+5`, AritH > JrEL | `h  00EE` | the offset: -18 on the `d` line |
| `F+5`, `out`, `bYtE` | | EE is written at 8101. F+1 goes back to the byte view, at X |

Flags, 8 bits: `7F F+D 1 Add` gives `h    80`, and the F line shows
`FS-hP--`: S, H and P/V (overflow) set, because 127 + 1 does not fit in
a signed byte, and C clear, because it fits unsigned.

Reals: on the r line, `2 D 5 F+D 4`, then `SCi > rAiSE`, gives
`r39.063` (2.5⁴). `3 0`, `SCi > Sin` gives `r   0.5` in degrees.

A delay: how many T-states is 5 ms? On the r line, `5 0 0 0` (µs), then
`Conv > tiME > uS t` gives `r 20000`. `Conv > int` makes it the word
4E20 to load into a counter.

A 32-bit product: `1234 F+D 5678 dbL > d Prod` gives X `0626` (high)
and Y `0060` (low).

## The Z80 side

The calculator is another view, `V_CALC`, in `panel.asm`, with
`CALCKEY` and `DRAWCALC` in its tables. Its tree uses the menu code
unchanged, except that `OPENMENU` takes the list to open and the view to
go back to.

**State**, about 1 KB, most of it undo:

```
CSTACK   DS 16*5      a type byte (word, real) and 4 bytes each
CDEPTH   DS 1
CL       DS 5         LSTx
CF CSIZE CANGLE  DS 1 each
CLINE    DS 2         the line each type is on
CPAGE CSLIDE CTYPING CLIFT  DS 1 each
CBUF     DS 12        the digits being typed (octal, reals)
CLAST    DS 2         the last operation, for Again
CREC     DS 1+64      the recorded keys
CUNDO    DS 8*(16*5+8)  8 snapshots of the stack, L, the flags and the size
```

**The integer part**, about 1.9 KB:

| routine | does | bytes |
|---|---|---|
| CALCKEY, typing, lines | keys, lift and drop, the ten lines | 450 |
| PUSH DROP SWAP ROLL, snapshots, LooK | | 120 |
| OP stubs | per operation: load A or HL and DE, `POP AF`, the instruction, `PUSH AF`, `RET`. 4-8 bytes each, about 45 | 280 |
| BITOP | BIT/SET/RES n: writes the CB opcode `CB 40+8n+r` into RAM before running it | 30 |
| MUL16, DIV32 | shift and add, 16 rounds; restoring division, 32 rounds | 85 |
| the bit counts, FLiP, masks, CRC-16, SuM, JrEL | | 120 |
| UDEC SDEC SOCT BINPAGE FIXQ | the number formats | 160 |
| the i line | calls the editor's `DIS` on a 4-byte buffer | 30 |
| the tree, integer half | about 70 items of 9 bytes | 640 |

**The real part**, about 3 KB, could be a separate module (`SCI`)
loaded from the SD card, so the editor stays small when it isn't
wanted:

| routine | does | bytes |
|---|---|---|
| FADD FSUB FMUL FDIV | IEEE single, round to nearest, unpack, normalise and pack shared | 650 |
| FCMP, FINT, FFLOAT | compare, to and from words | 150 |
| FIN, FOUT | decimal in from CBUF, out fitted to 6 with the exponent showing | 450 |
| FSQRT | Newton, 4 rounds | 80 |
| FLN FEXP | range reduction and a short polynomial; LOG, 10^x, y^x, x! from them | 350 |
| FSIN FCOS FTAN FATAN | reduction to ±π/4 and polynomials; ASIN and ACOS from ATAN and SQRT | 450 |
| constants | 4 bytes each, about 12 | 50 |
| conversions | factors, and BCD | 100 |
| the tree, real half | about 40 items | 360 |

**As built**, in `mon/src/calc/real.asm`: 3.1 KB, the constants
included. A real is unpacked into a 32-bit mantissa, eight bits more
than it keeps, with the exponent and sign beside it; a result is rounded
once, when it is stored.

| | how | bytes |
|---|---|---|
| load, store, add, subtract, multiply, divide, compare, whole part | shift and add over 32 bits; restoring division | 840 |
| root | Newton's rule from half the exponent, 5 rounds | |
| Ln, LoG | x = m 2^k, z = (m-1)/(m+1), a series in z² | |
| E to, 10 to, rAiSE | x = k ln 2 + r, ln 2 taken away in two parts, a series in r. A whole power is multiplied out, so 2 to the 10 is 1024 exactly | |
| Sin CoS tAn | the nearest multiple of a right angle taken away, then a series. In degrees that is done in degrees, where it is exact: sin 180 is 0, cos 90 is 0 and tan 90 is `Err` | |
| AtAn ASin ACoS | two reductions, then a series | 1370 for all of these |
| decimal out and in | 7 digits, or every digit of a whole number; in, the digits make a whole number that is multiplied or divided once by a power of ten | 660 |
| constants | | 270 |

Against a PC's own single precision the functions are within 3 units in
the last place, most within 1, over 400 random arguments each.

The firmware's BASIC is Dave Dunfield's integer BASIC, so there is no
floating point in ROM to borrow. Others' published routines (Andre
Adrian's CORDIC, for one) stay out of this public repo, as
`docs/layout.md` says, so the real part is written here.

Shared with the editor: `HEX4`, `SAY`, `STORE`, `DIS`, `JUMPTAB`, the
menu, and HELP's viewer for F+7.

## For the handbook

F+7 and the constants need the handbook to have:

- a `CALC` heading with a topic per tree item, named exactly as the item
  (`And`, `rLC`, `E to`), each a few lines: what it does, the instruction
  in 8 and 16 bits, the flags;
- lines that hold a constant starting with the number, as the entry
  point tables already do.

## Not yet

- **Programs with tests.** F+9 records straight-line keys. A step that
  skips the next key when Z is set would give loops and tests, for
  about 150 bytes more. On this machine a real program is Z80 code, and
  the editor writes it, so this waits until it is asked for.
- **A terminal REPL.** On the serial port, the tree's names could be
  typed as words (`1234 56 add`), and each result printed on one line
  with every base. That reuses the tree's names, for about 300 bytes.
- **Exact 32-bit integers** for the double operations, and a 40-bit
  real, if 7 digits turn out to be too few.
