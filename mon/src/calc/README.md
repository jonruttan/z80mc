# calc

**To use it, read [the user's guide](../../../docs/calc-guide.md)**, or
[the card](../../../docs/calc-card.md) for the keys at a glance. This
file is about the source: its files and how to build and run them.
[DESIGN.md](DESIGN.md) has why it is the way it is and how it works
inside.

The programmer's calculator on
its own: the keypad and the seven digits, run from the v1.5 monitor. It
takes the keys and the display from the firmware (`VLED_UPDATE` with
A = 0) and draws every digit itself.

It has a 16-deep stack that holds words (8 or 16 bits) and reals (IEEE
754 double precision) side by side, the tree of operations with the
Z80's own flags, the scientific functions, constants and conversions,
undo, again, recording, LooK and help. `real.asm` is the floating
point, written here. The `inSt` line reads X's bytes as an instruction,
with the panel's disassembler (`roms/src/v15jrp/panel/dis.asm`).

## The files

| File | |
|---|---|
| `calc.asm` | the calculator whole: includes the rest |
| `core.asm` | the part meant for a ROM: the stack, typing, the lines, the integer operations, the tree, undo, LooK, the help reader. 7.6 KB, and nothing in it is written to as it runs |
| `realmod.asm`, `real.asm` | reals: typing and showing them, the scientific functions, constants, conversions, and the arithmetic. 7.2 KB |
| `help.asm` | the help text and the manual. 4.5 KB |
| `term.asm` | the terminal, a line at a time. 2.3 KB |
| `vars.asm` | every variable, in one block: 1.9 KB of RAM with the reals, 1.0 without |
| `calccore.asm` | the core alone, with `noreal.asm` and `nohelp.asm` standing in: no reals, and help says it is on the SD card |
| `calcrom.asm` | the core as a block of the firmware's EPROM at `CALC_ORG`, a view of the panel: below |

The core calls the reals through a few names (`RITEM`, `DOOPR`, `RDIGIT`,
`DPOINT`, `RRUB`, `QCONV`, `DLR1`, `LOOKR`) and the lists `M_SCI`,
`M_CONV`, `M_CONST`, `M_SET`; the help is the `H_`, `HL_` and `HT_`
texts and `M_HELP`. Whatever supplies those names is the module.

## Build

    x -l asm -- -C Z80 -o calc.hex calc.asm

`CALCROM` says which: 0 in `calc.asm` and `calccore.asm`, 1 in
`calcrom.asm`. The few places they differ are `IF CALCROM` in
`core.asm` and `vars.asm`. `REALS` is 1 in `calc.asm` only: with it a
place on the stack is nine bytes, a type and a double's eight; without
it, five.

## Run

On the card, or in x-z80mc: send `calc.hex` with the monitor's `H`, then
`G8000`.

    x -l z80mc -- -B resources/roms/v15/ZMCV15.HEX

From an SD card: put it on the card as `CALC.HEX` and type that name at
the firmware's SD menu (`? >`). Run that way the ROM is switched out,
and the program switches it back in, as the panel does.

Do not name it `Z80MC_GO.HEX`: that is the file the card runs at reset,
and on a CP/M card it is CP/M's loader (`resources/sdcard/Z80MC_GO.HEX`).

F+E goes back to the monitor, and `G8000` again comes back to the same
stack.

## In the firmware

`calcrom.asm` is the core as the third block of the firmware's image,
meeting the panel at the addresses in `roms/src/v15jrp/api.inc`. Built
from this folder:

    asmx -e -C Z80 -o calcrom.hex calcrom.asm

and joined after the firmware and the panel with `hexjoin.awk`; for
the bank-15 image, `-b` from `CALC_ORG` to 7FFFH makes the binary that
goes in at `CALC_ORG`. `roms/src/v15jrp/build.sh` builds it and joins it into both images.

Where it lies is `CALC_ORG` and `CALC_VARS` in `api.inc`, which the
panel moves as it grows; in the listing, `CALC_END` is where the block
ends, and `CALC_VEND` where its variables do. The block refuses to build past
8000, and its variables past FA00, the monitor's stack. It begins `ZC`, so the panel finds it:
C goes round to it after the debug view (`cALc`), and F+C goes on to
the byte view. The panel gives it every key and shows what it draws,
on the display and on a terminal, so it has no loop or serial line of
its own. It has words only: there is room from `CALC_ORG` to 7FFF for the core and
not the reals. F+7 opens the panel's HELP at the page `CALC`
(`docs/handbook/08-panel.md`), and `inSt` uses the panel's
disassembler. The panel calls its start
each time the panel is opened, and that keeps the stack, as `G8000`
does on its own.

## Keys

Plain keys are digits in the line's base. F can stay down across
several keys, as in the panel. F+keys are the commands:

| Keys | |
|---|---|
| F+D | enter |
| F+5 | the tree of operations, open where it was left: 8 / 2 up and down, 6 or D in, 4 or B out, D does it |
| F+8 / F+2 | the base: `HEX` `dEC` `CHAr` `bin` `SiGnEd` `inSt` `oct` `FLAGS` `FiXEd` `rEAL`, round and round, the most used nearest `HEX` (`LORDER` in `core.asm`). Also `F+5 > bASE`. A real has `rEAL`, `HEX` (its four bytes) and `FLAGS` |
| F+4 / F+6 | slide a real's digits; the binary line's nibble to the left / right. While typing, F+4 rubs out |
| F+A | again: the last operation, or the recording |
| F+C | in the firmware, the panel's next view; on its own, nothing. Swap is `F+5 > StAC > SuAP` |
| F+3 | undo (8 are kept) |
| F+B | clear: drops a number being typed, else clears X; twice running, clears the stack |
| F+7 | help on what is in front of you (plain 7 in the tree). In help: 2 / 8 lines, 6 / 4 slide a window (with F, one character), 4 at the start, 5 or B back, F leaves, D goes to the manual (`F+5 > HELP`) |
| F+9 | record keys; F+9 again stops, F+A plays |
| F+E | back to the monitor |

## Help

F+7 is help on what is in front of you: the line, the tree's item, LooK.
`F+5 > HELP` is the manual: `StArt hEYS tYPinG bASES StACh trEE rEALS
FLAGS rECord`. D in any help goes to it.

A key that means nothing where it is says `no hEY`; a number that does
not fit says `too biG`.

## The decimal lines

On `dEC`, `SiGnEd` and `rEAL` the keys A to F are not digits:

| Key | |
|---|---|
| A B C D | add, subtract, multiply, divide |
| F | the point. On `dEC` and `SiGnEd` it makes the number a real, typed on on the `rEAL` line |
| E | the sign, of the number being typed or of one already there |
| E E | the exponent: `1 F 5 E E 3` is 1.5E3. On `SiGnEd`, a power of ten: `5 E E 2` is 500 |
| E in the exponent | its sign: `1 F 5 E E E 3` is 1.5E-3 |

`dEC` has no sign, so one E there is the power of ten: `1 E 4` is 10000.
On `HEX` they are all digits. In the exponent E goes round the signs:
the exponent's, the number's, both, neither.

On `FiXEd`, at 16 bits, a number is typed the same way and becomes 8.8
fixed point: `1 F 5` is 0180. Sums on that line are fixed point too:
1.5 times 2.5 is 3.75. On `FLAGS` C flips the carry. A digit on
`FLAGS` or `CHAr` starts a number on the line last typed on. `CHAr`
shows the low byte's code and its character, `c41 'A'`.

A real too long to show beside its exponent is first shown rounded to
what fits (`r 2E-19`); F+6 then slides over every digit.

## Instructions

On the `inSt` line X's bytes are read as an instruction: `3E05` is
`LD A,05`, `C9` in 8 bits is `RET`. A long one slides with F+4 / F+6. A
`JR` or `DJNZ` is read as if it stood at the address in Y, and shows
where it would go from there: `8000` Enter `18FE` is `JR 8000`. Only X's
two bytes are there, so a longer instruction's last bytes read as 00.

## Binary

`b4 0110` is the nibble whose lowest bit is 4. 0 and 1 are the digits.
4 and 6 move to the nibble above and below, typing or not, and bits go
in at the nibble shown: those above move along, those below stay. F+4
rubs out the bit there.

## Reals

A word on the `rEAL` line shows as it counts, and the first digit starts
a real. A word that meets a real in a sum becomes one; the logic and
shift operations say `no rEAL`. `F+5 > SCi` has the functions, `ConSt`
the constants and `Conv` the conversions; `SEt > AnGLE` chooses degrees
or radians.

There is no cursor here, so memory goes by addresses on the stack:
`PEEh > bYtE` and `PAir` read at X, `Put bY` and `Put PA` write X at Y.

## The serial line

A terminal types lines (`term.asm`, in `calc.asm` only, where `TERM` is
1): numbers and words, done in turn at Return, and X written out in
every reading. `12 34 +` gives `h 002E  u 46  d 46  b 0000 0000 0010
1110  c 2E '.'  F ------`. The words are the tree's own names, found by
walking the tree, so a new item is a new word; `term.asm`'s start and
the guide have the rest.

Tab changes to the keys, and back. With the keys, and always where
there is no `term.asm`, the display is printed on the serial line each
time it changes,
a line that slides on the display being printed whole
(`r3.141592653589793`), and the terminal's keys work: `0`-`9` `a`-`f` are the keys, `/` then a
key is F+key, Return is F+D, the arrows are F+8 F+2 F+4 F+6, Backspace
is F+4, Esc is F+B and `?` is help.
