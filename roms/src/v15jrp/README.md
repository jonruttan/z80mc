# v15jrp: the firmware with the panel and the calculator

This is the fork of v15jr (`roms/src/v15jr/`, v1.5.1) that has the panel
in place of BASIC: a hex editor, disassembler and debugger for the
keypad and the seven digits, worked from the terminal too, and with it
the programmer's calculator (`mon/src/calc`) as one of its views.
Everything else of v1.5.1 is here unchanged. `docs/panel-guide.md` is the user's
guide.

## Build

    sh build.sh

makes, in `out/` (which is not committed):

| File | |
|---|---|
| `v15jrp.hex` | the EPROM |
| `V15JRP.BIN` | the same to run from RAM bank 15, for sdtools' `fw V15JRP.BIN`, to try it without burning one |
| `card/` | what goes on the SD card, and nothing else: copy all of it to the card's root directory |
| `card/PANEL.HEX` | the panel as a program for RAM at 8000, for a card with any v1.5 firmware |
| `card/*.HLP`, `*.HIX`, `HELP.IDX` | the handbook, for HELP |

The rest of `out/` is pieces of the build and their listings.

It prints where each part lies and the room that is left. It needs
asmx and awk. `ASM=...` names another assembler that takes asmx's
options.

## The parts

| Folder | |
|---|---|
| `firmware/` | `ZMCV15.ASM`, the fork's own copy of the firmware, and its two build files. A change to v15jr that the fork should have is made in both |
| `api.inc` | the addresses the parts meet at, and nothing else: every part INCLUDEs it |

The panel and the calculator are programs, and their source is with the
other programs: `mon/src/panel/` and `mon/src/calc/`. Each builds two
ways from one source: as a program for RAM (`panel.asm`, `calc.asm`),
and as a block of this image (`panelrom.asm`, `calcrom.asm`). `build.sh`
builds the blocks from there.

The parts are assembled apart, because their names would clash, and
joined by `tools/src/hex/hexjoin.awk`, which refuses parts that overlap.
None uses another's names: they meet only at the addresses in
`api.inc`, and each checks itself against that file when it is
assembled, so a table that has moved or a block that has grown into the
next stops the build.

## The map

| Where | What |
|---|---|
| 0000-29F5 | the firmware |
| 29F6-29FF | its table for the panel: where the interrupt keeps the stack pointer, its font, and jumps to the SD card's start and boot |
| 2A00- | the panel's block. It begins with a table of jumps: three for the firmware, then what another block may call |
| 6300-7FFF | the calculator's block (`mon/src/calc`); `CALC_ORG` in `api.inc` |
| E900-F4FF | the panel's variables |
| F500-F9FF | the calculator's variables |
| FA00-FAFE | the monitor's stack |
| FB00-FFFF | the firmware's RAM |

`build.sh` prints the sizes as they are now.

How the firmware uses the panel: it calls 2A00 after a reset (the
panel is off); 2A03 before it reads a character (one turn of the panel
if it is on, and while it is the console is the panel's); 2A06 from the
C key of its front-panel monitor; and 2A3F from B at the terminal's
menu, where BASIC was. A card with no boards at all starts in the
panel. SYS, End in the panel goes back to the monitor by a soft reset.

Run from a bank, the panel's views reach other memory as the firmware's
`GET_MEM` does: SYS, Lo on rAM is another page of the RAM, and on roM it
is the EPROM in the socket, not the firmware that is running.
