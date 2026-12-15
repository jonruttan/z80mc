# Getting it on the machine

How the programs and the firmware built here get onto the Z80MC. The
SD card does it; nothing here needs a cable or an EPROM burner.

## On the Mac

Put the SD card in, then from the top of the repository:

    sh tools/src/sdcard/sdcard.sh

It builds everything, copies it to the card, ejects the card, and
prints what to type on the Z80MC. It finds the card itself: the one
removable FAT volume mounted. With two cards in, name one:
`sh tools/src/sdcard/sdcard.sh /Volumes/Z80-SIO`.

| | |
|---|---|
| `-n` | build and list what would be copied, but copy nothing |
| `-k` | keep the card mounted afterwards |

It copies these, replacing files of the same name, and touches nothing
else on the card. It never writes `Z80MC_GO.HEX`, the card's own
loader.

| File | |
|---|---|
| `CALC.HEX` | the calculator: [guide](calc-guide.md), [card](calc-card.md) |
| `RAIL.HEX` | the railway: [card](rail-card.md) |
| `DIM.HEX` | sixteen levels of brightness on the display |
| `PANEL.HEX` | the panel as a program: [guide](panel-guide.md), [card](panel-card.md) |
| `V15JRP.BIN` | the firmware with the panel and the calculator, to run from RAM bank 15 |
| `*.HLP` `*.HIX` `HELP.IDX` | the handbook, for the panel's HELP |

## On the Z80MC

**A program.** At the firmware's SD menu (`? >`), type its name:
`CALC.HEX`, `RAIL.HEX`, `DIM.HEX` or `PANEL.HEX`. It loads and starts.

To run a second program, press Esc and S before choosing it. The SD
menu takes the start address from the first file loaded after S only,
so a second file chosen without S starts at the first one's address
(handbook, *SD menu*).

**The firmware.** Start the SD tools and type `fw V15JRP.BIN`. The
serial line says `RAM BANK 15`; C opens the panel, and the calculator
is one of its views, `cALc` ([panel guide](panel-guide.md)). It runs
until reset, which brings the EPROM's firmware back. While it runs,
loading anything below 8000 overwrites it, and CP/M does not boot from
it ([layout](layout.md)).

## For good

To keep the firmware without the SD card, burn
`roms/src/v15jrp/out/v15jrp.hex` into the EPROM. `sdcard.sh` builds it
too, but the burning is done by hand.
