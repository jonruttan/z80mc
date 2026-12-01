# Layout

Everything for the Z80 Membership Card goes in this repo: what others
published, and what is made here. The top level says whose a thing is,
and then what type of thing it is.

```
README.md
docs/                our own writing: this, notes, how things build
resources/           others' work, exactly as published
  archive/           the downloads themselves, byte for byte
  docs/              manuals, schematics, application notes
  roms/v15/          ZMCv15.zip unpacked
  sdcard/            SD-CARD.zip unpacked
roms/src/NAME/       firmware for the card's ROM
cpm/src/NAME/        CP/M programs
  include/           includes the CP/M programs share
mon/src/NAME/        programs run from the v1.5 monitor, loaded at 8000
tools/src/NAME/      programs that run on the host
lib/src/NAME/        Z80 routines for any program to include
```

## resources/

Others' work, kept as they published it, so there is always a copy of
the original.

- A file in `resources/` is never edited, not even to fix it.
- `archive/` holds each download as it came: ZMCv15.zip, SD-CARD.zip,
  SD-CARD-BIGBOOT.zip and CPMDEv13.zip.
- An unpacked folder holds exactly what its archive does, with nothing
  added and nothing built from it: `roms/v15` is ZMCv15.zip, and
  `sdcard` is SD-CARD.zip.
- A new download goes in `archive/`. Unpack it beside the others only
  when its files are used.
- The repo is public, so it holds only what the card's own community
  published for it. Other programs (CP/M tools such as ZDE, DDT, M80,
  L80 and ZSM, and others' code such as Andre Adrian's CORDIC routine)
  stay out of it.

## Our work: TYPE/src/NAME

- `TYPE` is the type of thing: `roms`, `cpm`, `mon`, `tools` or `lib`.
  A new type gets a new top-level folder in the same shape.
- `NAME` is one program, or one firmware line, with all its sources in
  its own folder.
- To change something from `resources/`, copy it to `TYPE/src/NAME`
  first, under a name of its own, and list it under Origins below.
- Built files (`.hex`, `.lst`, `.bin`, `.com`, `.rel`, `.prn`) are not
  committed. Each `NAME` is built from its folder; `.gitignore` keeps
  the outputs out.

## Origins

What here started as someone else's file:

| Here | From |
|---|---|
| `roms/src/v15jr/` | `resources/roms/v15/`: v1.5 with INITFAT taking partition type 0Eh (v1.5.1), FWBANK for a build that runs from a RAM bank, and the C key of the front panel's monitor booting the SD card as S does; `BASICZ80.ASM` is unchanged, copied for the INCLUDE |
| `roms/src/v15jrp/` | `roms/src/v15jr/`: the fork with the panel in place of BASIC; the C key opens the panel |
| `cpm/src/sdtest/sdtest.asm` | `resources/sdcard/Z80MC_GO.ASM`, changed |

## Building

From the program's folder, with asmx:

    cd roms/src/v15jr && asmx -e -C Z80 -o v15jr.hex v15jr.asm
    cd roms/src/v15jr && asmx -e -C Z80 -b 0-7FFFH -o v15jr-bank15.bin v15jr-bank15.asm
    cd roms/src/v15jrp && asmx -e -C Z80 -o v15jrp-fw.hex v15jrp.asm
    cd mon/src/panel && asmx -e -C Z80 -o panelrom.hex panelrom.asm
    awk -f tools/src/hex/hexjoin.awk roms/src/v15jrp/v15jrp-fw.hex mon/src/panel/panelrom.hex > roms/src/v15jrp/v15jrp.hex
    cd roms/src/v15jrp && asmx -e -C Z80 -b 0-7FFFH -o v15jrp-bank15.bin v15jrp-bank15.asm
    cd mon/src/panel && asmx -e -C Z80 -b 2A00H-7FFFH -o panelrom-bank15.bin panelrom-bank15.asm
    dd if=mon/src/panel/panelrom-bank15.bin of=roms/src/v15jrp/v15jrp-bank15.bin bs=1 seek=10752 conv=notrunc
    cd cpm/src/sd && asmx -e -C Z80 -b 0x100 -o cpm-sd.bin cpm-sd.asmx

`v15jrp.hex` is v15jr with the panel (`mon/src/panel`) in place of
BASIC, in two parts joined by `hexjoin.awk`, which refuses parts that
overlap. Its firmware is a fork, `roms/src/v15jrp/`, with its own copy
of `ZMCV15.ASM`: a change to v15jr that the fork should have is made in
both. `v15jrp.asm` is the firmware's part:
BASIC is left out, and the C key of the firmware's front-panel monitor,
which did nothing, opens the panel. The firmware's monitor still has the
keypad after a reset; the panel's SYS, End goes back to it by a soft
reset. The firmware calls the panel at four addresses: 2A00 after a
reset (the panel is off), 2A03 before it reads a character (one turn of
the panel, if it is on; while it is, the console's characters are the
panel's and the monitor reads none), 2A06 from the C key, and 2A3F from
B at the monitor's menu, where BASIC was (the panel, worked from the
terminal). `panelrom.asm` is the panel's part, assembled on
its own at 2A00 so that its names and the firmware's cannot collide; its
variables are in RAM at E900-F4FF. Those addresses, the rest of the
table of jumps at 2A00, and where a third block (the calculator, at
6000) begins are in `mon/src/panel/api.inc`, which any of the parts may
INCLUDE.

`v15jrp-bank15.bin` is the same pair built to run from RAM bank 15,
for sdtools' `fw`: asmx writes each part's binary without padding, so
`dd` puts the panel's at 2A00 (10752) in the firmware's. Run from a
bank, the panel's views reach other memory as the firmware's `GET_MEM`
does: SYS, Lo on rAM is another page of the RAM, and on roM it is the
EPROM in the socket, not the firmware that is running.

`v15jr.asm` is the EPROM. `v15jr-bank15.asm` is the same firmware built
to run from RAM bank 15 (`OUT CC,15` with port C1 bit 0 set), for
trying a firmware without burning an EPROM: sdtools' `fw` loads the
binary into bank 15 and starts it, from a cold start. Run from a bank,
the firmware is in the RAM that writes to 0000-7FFF go to, so memory
edits and HEX loads below 8000 overwrite it. CP/M does not boot from it:
the loader's BIOS calls the EPROM's routines, and the bank firmware's
interrupt return selects RAM under them. Press M before the dots end,
or the SD card's loader starts. The reset button brings the EPROM back.

`cpm/src/cd/Makefile` builds with M80 and L80 under a CP/M emulator.

The handbook in `docs/handbook/` becomes the front panel's HELP outline
with awk; `docs/handbook/README.md` says more:

    awk -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md > HELP.HLP

## Outside this repo

Whole projects with their own history stay as their own clones, beside
this repo:

- asmx, the assembler: `../asmx`
- z80pack and z80ex, emulators: `../../z80pack`, `../../z80ex`
- the Z80MC I/O board: `../../z80mc-io-board`
