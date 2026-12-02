# The calculator: design notes

For someone changing the calculator: why it is the way it is, and how
it works inside. To use it, read [the user's guide](../../../docs/calc-guide.md);
for the files and how to build them, the [README](README.md).

This began as the design written before any code. What it said about
keys and behaviour is now in the guide, which describes the program as
built; what is kept here is the reasoning, the rules the code follows,
and the ideas not yet built.

## What it set out to be

It started from the HP-16C: RPN, the four bases, a word size, bit
operations and the CPU's flags. It goes further where the Z80MC can,
because this is a computer and not a calculator:

- a **16-deep stack** that can be walked, where the 16C has four
  registers;
- **words and reals on one stack**, with no mode to switch: Z80 words
  with the Z80's flags, and double-precision reals with the scientific
  functions;
- **constants and conversions**, the card's own addresses among them;
- **help on whatever is in front of you**, one key away;
- things later than the 16C: 8.8
  fixed point, leading and trailing zeros, CRC-16, undo, and keys
  recorded and played back.

The names, the flags and the word sizes are the Z80's, and a word
result is exactly what the Z80 instruction would give.

## Against the HP-16C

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
| RLn, SLn ... | F+A, again | repeats the last operation |
| SB CB B? | SEt rES bit | X is the bit number and Y the value |
| #B | onES | |
| MASKL MASKR | LEFt riGht | |
| DBLx DBL/ DBLR | d Prod, d div, d rESt | high word in X, as on the 16C |
| float mode | reals on the same stack | no mode to switch |
| programs | F+9 records keys, F+A plays them | no tests or loops |
| storage registers | the stack, and memory | `PEEh` |

Beyond it:

| | |
|---|---|
| `AdC SbC CP dAA SCF CCF inC dEC` | the Z80 instructions the 16C has no need of |
| `LEAd tAiL` | leading and trailing zero bits |
| `FLiP` | the bits in reverse order |
| `hiLo nibS` | swap the bytes, or the low byte's nibbles |
| `SiGn` | sign-extend the low byte to 16 bits |
| `JrEL` | Y the JR's address, X where it goes: the offset byte |
| `SuM`, `Cr16` | a block's byte sum, or the CRC-16 that XMODEM-CRC checks |
| the `q` line | X as 8.8 fixed point, as games use it |
| reals | the scientific functions, constants and conversions |

## Why these choices

**One number, a line per base.** The 16C has a base mode. Here the
number is one thing and the lines are ways of reading it, so the same
value can be looked at in hex, decimal and binary without converting
anything. The line shown is also the base typed in, so there is no
separate "input base".

**A tree for the operations.** There are over a hundred operations and
constants and only sixteen keys. A tree is walked with the same four
keys as every list on the panel, groups things as the handbook does,
and costs nothing to grow. What a tree makes slow is doing the same
thing twice, so F+A repeats the last operation, F+9 records anything
longer, the tree opens where it was left, and the four sums have keys
of their own on the decimal lines.

**The letters on the decimal lines.** In decimal, A to F are not
digits, so they do the rest: A B C D are the four sums, F the point,
and E the sign of whatever part is being typed, doubled to start the
exponent. That leaves no key without a job and needs no shift. On the
hex line all six are digits, which is why the sums there go through the
tree.

**Split octal.** Octal shows three digits a byte, `076 005` for 3E05,
because that is how a Z80 opcode divides into its fields.

**Binary a nibble at a time.** Sixteen bits do not fit on seven digits.
A page of four bits with the number of its lowest bit keeps the place
in view, and 4 and 6, which are no digits there, move between pages.

**A real shows every digit.** Sixteen digits and an exponent do not fit
either. The line slides over the digits with the exponent held at the
right; and when the digits cannot all show beside the exponent, the
first view is rounded to fit, so that what shows is always a true
reading of the number.

**Messages that say why.** `no hEY`, `too biG` and `no rEAL` are kept
apart from `Err`, which is left for a sum that cannot be done.

**A terminal is not a display.** The serial line first copied the
keypad, a character a key, and wrote out the seven characters. But a
terminal has a line to type on and eighty columns to read, so
`term.asm` takes a line of numbers and words, as a Forth does, and
writes X in every reading at once: nothing to slide, and no line to
choose. The words are the tree's names, found by walking the tree with
the letters compared as the display draws them (W and V as U, K as H),
so `swap` finds `SuAP` and the tree stays the one list of what the
calculator does. Numbers say their base (`$1F`, `%101`, plain decimal),
since a bare `add` would otherwise be a hex number on the hex line. The
keys are still there, behind Tab.

## The flags

The flags are part of the state, as F is part of the Z80's. An
operation sets what its instruction sets and leaves the rest. `AdC`,
`SbC`, `rL`, `rr`, `CCF` and `dAA` read them. Typing never changes
them.

The code gets them by **running the instruction itself**: it loads A or
HL, puts the saved flags back with `POP AF`, does the instruction, and
keeps F with `PUSH AF`. So they are exact, down to DAA's H and N, and
there is no flag logic to get wrong.

In **8 bits** each operation is the Z80 instruction on A, with Y in A
and X as the operand: `Add` is `ADD A,X`, `rLC` is the CB `RLC A`
(which sets S Z P, unlike RLCA), `bit` is `BIT n,A`.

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

Operations that are not Z80 instructions (`Prod`, `div`, the bit
counts) set S and Z from the result and C when it did not fit. A real
result sets S and Z; a real `CP` sets Z when equal and C when Y is
less. Dividing by 0, a root or log of a negative, or a result out of
range says `Err` and changes nothing.

`div` and `rESt` are unsigned, except on the signed line, where they
take the signs and go toward 0, and on the fixed point line, where
`Prod` and `div` work in 8.8.

## The reals

`mon/src/calc/real.asm` is IEEE 754 double precision, written here:
4.9 KB with its constants. The firmware's BASIC is an integer BASIC, so
there was no floating point in ROM to borrow, and others' published
routines stay out of this repo, as `docs/layout.md` says. It was single
precision first; seven digits were too few for a calculator, and the
double replaced it outright, so there is one type of real.

A real is unpacked into a 64-bit mantissa, eleven bits more than it
keeps, with a 16-bit exponent and the sign beside it. Everything is
done at those 64 bits: the functions' constants and the places they
keep their workings are 64-bit too, so a function loses nothing until
its answer is stored. A result is rounded once, then, to 53 bits: to
the nearest, and to the even one of two as near, with a note kept of
anything a sum lost below the 64. That makes add, subtract, multiply
and divide the same as IEEE's to the last bit.

There is no alternate register set in it (the card's interrupt uses
that), and no number smaller than 2.2E-308: IEEE's smallest ones are 0
here.

| | how |
|---|---|
| add, subtract, multiply, divide, compare, whole part | shift and add over 64 bits, a byte of 0s skipped at once; restoring division |
| root | Newton's rule from half the exponent, 7 rounds |
| Ln, LoG | x = m 2^k, z = (m-1)/(m+1), a series in z² |
| E to, 10 to, rAiSE | x = k ln 2 + r, ln 2 taken away in two parts, a series in r. A whole power is squared and multiplied out, so 2 to the 10 is 1024 exactly; a power of ten comes from nine kept ones, 10 to the 1, 2, 4 ... 256 |
| Sin CoS tAn | the nearest multiple of a right angle taken away, then a series. In degrees that is done in degrees, where it is exact: sin 180 is 0, cos 90 is 0 and tan 90 is `Err` |
| AtAn ASin ACoS | two reductions, then a series |
| decimal out | scaled by those powers of ten to a whole number of sixteen digits; fewer digits are rounded from those, as decimal, so that a short reading agrees with the long one. The digits are kept until X changes: the display is drawn over and over |
| decimal in | the digits make a 64-bit whole number, which goes up or down by those powers of ten |

The tests (`mon/src/calc/test`) compare with Python's doubles for the
four sums, 11 696 of them, all the same; and for the functions with
values worked out to 60 digits, since the C library's own are not
always right to the last place. Of 2400 function results 2 were one
place out. Decimal in agreed with Python on all 600 numbers tried, and
decimal out on 599: with a big exponent, a number whose seventeenth
digit on is 5000... can have its sixteenth one too low, the powers of
ten being cut short at 64 bits and not rounded.

## Sizes

| | |
|---|---|
| the core: stack, typing, lines, integer operations, tree, undo, LooK, reader | 7.6 KB |
| reals and the scientific side | 7.2 KB |
| help text and the manual | 4.5 KB |
| the terminal's lines (`term.asm`) | 2.3 KB |
| variables | 1.9 KB of RAM; a place on the stack is nine bytes, and undo keeps eight stacks |
| in the firmware (`calcrom.asm`): the core, no reals, the panel's HELP | 7.0 KB from `CALC_ORG`; variables 1.0 KB from `CALC_VARS` |

The core is in the firmware's ROM (`calcrom.asm`), a view of the
panel. The reals and the help could be loaded from the SD card into
banked RAM when the SIO board is there; for now the ROM has words only,
and its help is the panel's.
Nothing in the code is written to as it runs.

## Taken out

**The instruction line.** There was an `inSt` line that read X's two
bytes as a Z80 instruction, with the panel's disassembler. It went:
two bytes are not most instructions, the panel's code view reads
memory as instructions properly, and the calculator is about numbers.
On its own the calculator no longer carries a disassembler, 2 KB.

## Ideas not built

- **The stack as the panel's clipboard.** When the calculator is a view
  in the panel: every prompt there (an address, a length) could walk
  the calculator's stack with F+8 and F+2, as a shell walks its
  history, so a number worked out here reaches Goto or Fill without
  being typed again. F+1 would send the panel's cursor to X, and the
  calculator would open with the cursor's address in X.
- **Every number in HELP a constant.** In the handbook's HELP text, D
  on a line that starts with a number would push it, so the firmware's
  entry points and the BDOS functions become constant libraries with
  nothing added.
- **Help from the handbook.** The calculator's help is built in. It
  could come from HELP files on the card instead, a `CALC` heading
  with a topic per tree item named as the item is.
- **Programs with tests.** F+9 records straight-line keys. A step that
  skips the next key when Z is set would give loops and tests. On this
  machine a real program is Z80 code, so this waits until it is asked
  for.
- **Exact 32-bit integers** for the double operations.
