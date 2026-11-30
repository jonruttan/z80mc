# panel

The front panel as a hex editor: the keypad and the seven digits, run
from the v1.5 monitor. It takes the keys and the display from the
firmware (`VLED_UPDATE` with A = 0) and draws every digit itself.

So far it has the byte view, the code view with its disassembler
(`dis.asm`), address entry, undo and the menu tree. The chooser, notes,
the extra lines and HELP come next, after the design worked out in the
browser mock.

## Build

    asmx -e -w -C Z80 -o panel.hex panel.asm

## Run

On the card, or in x-z80mc: send `panel.hex` with the monitor's `H`, then
`G8000`.

    x -l z80mc -- -B resources/roms/v15/ZMCV15.HEX

In x-z80mc, Ctrl-P then `0`-`f` presses a panel key, and Ctrl-P `f`
Ctrl-P `8` is F+8.

## Keys

Byte view, `8600 3E`: the address and the byte there.

| Keys | |
|---|---|
| 0-F | type a byte: two digits store it and move on |
| F+2, F+6, F+A | next byte |
| F+8, F+4 | previous byte |
| F+1 | go to an address |
| F+3 | undo the last change (64 are kept); it says how many are left |
| F+5 | follow a jump, call or restart |
| F+B | drop a half-typed byte, or come back from a jump followed |
| F+C | the code view |
| F+D | the menu |

Code view, `8000 LD SP,9047`: the address and the instruction there.
Every key is a command, with F or without.

| Keys | |
|---|---|
| 2, A | the next instruction |
| 8 | the one before: the one come down from, or else a guess |
| 6, 4 | slide the line; it stops at its end, and moving on keeps the slide but no further than the instruction's start |
| 5 | follow a jump, call or restart; it says `-> 0010` |
| B | come back from it; 16 are kept |
| E | mark this place; 0 goes to the mark |
| C | the byte view |
| 1, 3, D | go to, undo, the menu |

The disassembler writes Zilog mnemonics with hex numbers and no suffix,
and JR and DJNZ with where they go. O and I are drawn o and i so they
don't read as 0 and 1. A DD or FD prefix on an instruction that does not
use HL shows as a one-byte `NOP*`.

Address entry, `Ad 8600`: 0-F type it, F+4 rubs out a digit, F+D takes
it, F+B cancels.

The menu is a tree. 8 and 2 move up and down the list, 6 goes into a
sub-menu and 4 comes back out, D or 5 does it, B backs out and leaves
from the top, F leaves. The left digit marks where the item is:

| | |
|---|---|
| `-` | an item of the top list |
| `┌` | the first of a sub-menu |
| `├` | one in the middle |
| `└` | the last |

with the lower-right segment lit when the item has a sub-menu.

- Edit: bYtE (the byte view), diS (the code view), Goto, undo
- run: Go (calls the code at the address; a RET comes back), SYS (back
  to the monitor, as F+E does)

The lamps, left to right: F held, entry, half a byte typed, code view,
menu, running, and the firmware's beep.

F+0 is the card's reset and F+E the firmware's soft reset.
