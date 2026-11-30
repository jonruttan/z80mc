# calc

The programmer's calculator of [docs/calc.md](../../../docs/calc.md), on
its own: the keypad and the seven digits, run from the v1.5 monitor. It
takes the keys and the display from the firmware (`VLED_UPDATE` with
A = 0) and draws every digit itself.

It has a 16-deep stack that holds words (8 or 16 bits) and reals (IEEE
754 single precision) side by side, the tree of operations with the
Z80's own flags, the scientific functions, constants and conversions,
undo, again, recording, LooK and help. `real.asm` is the floating
point, written here. The instruction line comes next.

## Build

    x -l asm -- -C Z80 -o calc.hex calc.asm

## Run

On the card, or in x-z80mc: send `calc.hex` with the monitor's `H`, then
`G8000`.

    x -l z80mc -- -B resources/roms/v15/ZMCV15.HEX

From an SD card: put `calc.hex` on it and run it from the SD menu (`L`,
then its name), or name it `Z80MC_GO.HEX` and the card runs it at reset.
Run that way the ROM is switched out, and the program switches it back
in, as the panel does.

F+E goes back to the monitor, and `G8000` again comes back to the same
stack.

## Keys

Plain keys are digits in the line's base. F can stay down across
several keys, as in the panel. F+keys are the commands:

| Keys | |
|---|---|
| F+D | enter |
| F+5 | the tree of operations, open where it was left: 8 / 2 up and down, 6 or D in, 4 or B out, D does it |
| F+8 / F+2 | the base: `HEX` `dEC` `SiGnEd` `bin` `oct` `rEAL` `FLAGS` `CHAr` `FiXEd`, round and round. Also `F+5 > bASE`. A real has `rEAL`, `HEX` (its four bytes) and `FLAGS` |
| F+4 / F+6 | slide a real's digits; the binary line's nibble to the left / right. While typing, F+4 rubs out |
| F+A | again: the last operation, or the recording |
| F+C | nothing yet: it switches view across the app. Swap is `F+5 > StAC > SuAP` |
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

## Sums

On the `dEC`, `SiGnEd` and `rEAL` lines A adds, B takes away and F
multiplies, with no trip to the tree: `1 2 F+D 3 A` is 15. On `HEX`
they are digits.

## Signs

On the `d` line (`SiGnEd`) C is the sign: `1 2 3 C` is -123. C on a
number already there, on the `d` or the `r` line, changes its sign.

On the `dEC` and `SiGnEd` lines E, then a digit, puts that many 0s after
the number: `1 E 4` is 10000. D there is the point: the number becomes
a real, typed on on the `r` line. A digit on `FLAGS`, `CHAr` or `FiXEd`
starts a number on the line last typed on.

## Reals

Go to the `r` line (`rEAL`) and type: 0-9, D for the point, E for the
exponent, C for the sign (the exponent's once E is typed). `1 D 5 E C 3`
is 1.5E-3. A word on the `r` line shows as it counts, and the first
digit starts a real. A word that meets a real in `Add`, `Sub`, `Prod`,
`div`, `rESt` or `CP` becomes one; the logic and shift operations say
`no rEAL`. `F+5 > SCi` has the functions, `ConSt` the constants and
`Conv` the conversions; `SEt > AnGLE` chooses degrees or radians.

There is no cursor here, so memory goes by addresses on the stack:
`PEEh > bYtE` and `PAir` read at X, `Put bY` and `Put PA` write X at Y.

## The serial line

The display is also printed on the serial line each time it changes,
and the terminal's keys work: `0`-`9` `a`-`f` are the keys, `/` then a
key is F+key, Return is F+D, the arrows are F+8 F+2 F+4 F+6, Backspace
is F+4, Esc is F+B and `?` is help.
