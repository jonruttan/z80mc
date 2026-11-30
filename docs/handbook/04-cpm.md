# CP/M 2.2 {CP22}

With the SIO board the card runs Digital Research's CP/M 2.2 in 61K of
RAM. Four disk drives, A to D, are files on the SD card. The BIOS, which
is the machine-dependent part, comes from `Z80MC_GO.HEX` on the card and
does its console and disk work by calling the firmware (GO 1-9, 341-353;
MAN p.20-21).

This domain covers what is particular to this card, and the parts of
CP/M 2.2 a programmer uses: the BDOS calls, page zero, the FCB, and the
disk tables. What is said about CP/M in general is not cited.

```panel
61K
4 DISKS
NEEDS SIO
```

## Booting {BOOT}

The firmware's auto boot, or the S menu, loads `Z80MC_GO.HEX` from the
SD card and runs it at F400. That is the CP/M loader; it sets up the four
disk files, then jumps into the BIOS's cold boot (ASM 866-875; GO 21-25;
MAN p.20).

```panel
Z80MC_GO
RUNS AT F400
```

### Loader {LOADER}

<!-- ops: aF400 -->

The loader prints "Z80MC CP/M LOADER." with its date and then
(GO 21-192):

1. reads the first four lines of `CPMDISKS.TXT`, which name the files
   for drives A to D;
2. prints its menu, then opens each file, prints its name and size, and
   looks the size up in the rest of `CPMDISKS.TXT`; when it is found, it
   copies that line's disk parameters into the drive's DPB and prints the
   description; when not, it prints "- DISK SIZE NOT LISTED"
   (GO 67-151);
3. waits at its `>` prompt. After an auto boot it prints ten dots and
   boots unless a key is pressed (GO 159-170).

The loader stays in RAM at F400-F65A, and the BIOS still uses it: both
boots print through its `PRINTI`, and CONST calls its `RX_COUNT`
(GO 267-279, 478, 497, 557; GOL 278, 288, 318).

```panel
AT F400
READS CPMDISKS
OPENS A-D
SETS DPB
10 DOTS: BOOT
KEY: NO BOOT
STAYS IN RAM
```

### Loader keys {OPTION}

| Key | Does |
|---|---|
| C | boot CP/M |
| L | list the SD card's files |
| 1-4 | type a new file name for drive A-D, then check the disks again |

(GO 67-75, 172-192; MAN p.21.) A new name lasts until the next reset;
to change the default, edit the first four lines of `CPMDISKS.TXT`.

```panel
C BOOT
L LIST
1-4 NEW FILE
TILL RESET
```

### Disk list {CONFIG}

`CPMDISKS.TXT` is plain text (DISKS 1-30):

- lines 1-4: `>` and a file name in 8 + 3 form with spaces, such as
  `>DISK-A  BIN`, one for each drive;
- then one line per disk size: the file size, eight hex digits, low
  byte first; a space; the fifteen bytes of a DPB in hex, multi-byte
  values low byte first; then `=` and a description.

So `00E90300` is 0003E900, 256,256 bytes, the 8-inch single-density
size, and the line goes on with that format's DPB (DISKS 17). All the
numbers are low byte first, as the file itself says (DISKS 19). See
Disk tables › Formats.

```panel
LINES 1-4 A-D
NAME 8+3
THEN SIZES
SIZE 8 HEX
DPB 15B HEX
LOW BYTE 1ST
```

### Cold boot {CBOOT}

<!-- ops: aEEAF -->

`CBOOT`, at EEAF and reached through the first entry of the BIOS, sets
the stack to F940, prints "Z80MC 61K CP/M 2.2", sets the IOBYTE and the
current drive to 0, and falls into the warm boot (GO 373, 477-486;
CONST 13; MAN p.21).

```panel
AT EEAF
FROM EE00
SP=F940
IOBYTE=0
DRIVE=A
THEN WARM BOOT
```

### Warm boot {RELOAD}

<!-- ops: aEE03 -->

`WBOOT` prints "WBOOT", switches the low 32K to RAM, and reads the CCP
and BDOS again from drive A: 44 records of 128 bytes, records 1 to 44 of
the file, into D800-EDFF (GO 490-519, 349-353). It then sets the DMA
address to 0080, writes `JP EE03` at 0000 and `JP E006` at 0005, clears
the IOBYTE, and enters the CCP with the drive in C (GO 523-540). Record
0 is a boot record the BIOS never reads; the BIOS itself is not reloaded
from the disk, so a damaged BIOS needs a reset (MAN p.20).

```panel
FROM EE03
CCP+BDOS READ
44 RECORDS
D800-EDFF
DMA=0080
0000 JP EE03
0005 JP E006
BIOS KEPT
```

### Leaving {RESET}

The manual says there is no way from CP/M back to the monitor but a
reset (MAN p.21); the code has two. The firmware's SD boot turns run
mode on, so F and E together make a soft restart (ASM 4273-4283,
5055-5058). F and 0 together make an F-0 reset. Both go to the
monitor's menu, as only a cold start or a hard reset auto boots
(ASM 631-667, 842-846). The reset line gives a hard reset; the firmware
then offers "Press M for Monitor", and boots CP/M again if M is not
pressed (ASM 850-875). Ctrl-C is not taken, because the SD boot turns
its check off (ASM 5061).

```panel
F+E SOFT
F+0 RESET
RESET, THEN M
NO CTRL-C
```

## Memory {ADDR}

CP/M has the whole 64K as RAM. The loader selects RAM in place of the
EPROM for 0000-7FFF, and CP/M runs in bank 0 of the SIO RAM (GO 977-982;
MAN p.18).

```panel
ALL RAM
BANK 0
```

### Map {LAYOUT}

| Range | What |
|---|---|
| 0000-00FF | page zero |
| 0100-D7FF | transient program area (TPA) |
| D800-DFFF | CCP (GO 349) |
| E000-EDFF | BDOS, entered at E006 (GO 350) |
| EE00-F142 | BIOS: jump table, disk tables, code (GO 364-989; GOL 1011; CONST 49, 91-92) |
| F400-F65A | the loader; the BIOS still calls its `PRINTI` and `RX_COUNT` (GO 21-307; GOL 278, 288, 318) |
| F65B-F8FF | not used |
| F900-F97F | BIOS stacks (GO 997-1002) |
| F980-F9FF | directory buffer (GO 1004) |
| FA00-FABB | allocation and check vectors, drives A-D (GO 1005-1012; CONST 3-6, 27-30) |
| FAEB-FAFB | BIOS variables (GO 1021-1035) |
| FB00-FFFF | the firmware's RAM: file blocks, SD buffer, RX buffer, variables (GO 1045-1261) |

MSIZE is 61, so the CCP is at (61 − 7) × 1024 = D800 and the BIOS 1600h
bytes (5.5K) above it (GO 341-351).

```panel
0100 TPA
D800 CCP
E000 BDOS
EE00 BIOS
F400 LOADER
F900 STACKS
FA00 ALLOC
FB00 SYS RAM
```

### TPA {TPA}

<!-- ops: a0100 a0006 -->

A program loads at 0100 and may use memory up to D7FF with the CCP left
in place, or up to E005 if it does not mind the CCP being reloaded. The
address at 0006, E006 here, is the BDOS entry and so the first byte it
must keep; read it rather than assume it (GO 530-531).

A program that keeps the CCP can end with `RET` on the CCP's stack. One
that overwrote it ends with `JP 0000`, a warm boot, which reloads the
CCP and BDOS.

```panel
0100-D7FF
E005 IF NO CCP
(0006)=LIMIT
END RET
OR JP 0000
```

### Page zero {PAGE 0}

<!-- ops: a0003 a0004 -->

| Address | Contents |
|---|---|
| 0000 | `JP EE03`: warm boot (GO 525-529) |
| 0003 | IOBYTE, set to 0 (GO 485, 532-533) |
| 0004 | current drive, 0 = A, in the low four bits; user number in the high four |
| 0005 | `JP E006`: the BDOS (GO 527-531) |
| 0008-0037 | RST 1 to RST 6, free |
| 0038-003D | the interrupt entry, copied from the EPROM; keep it (ASM 5045-5048, 382-393) |
| 005C | default FCB, filled from the first command argument |
| 006C | second FCB, from the second argument |
| 0080 | default DMA buffer: the command tail, a count byte then the text |
| 0100 | TPA |

The firmware's timer and serial interrupts keep running under CP/M, and
they enter through 0038 in RAM. A program that writes there stops the
machine at the next tic. DDT, which is on disk A, plants RST 38 for its
breakpoints, which here is that interrupt entry (MAN p.21).

```panel
0000 WBOOT
0003 IOBYTE
0004 DRIVE
0005 BDOS
0038 INT
005C FCB
006C FCB 2
0080 DMA
```

### Keep out {NO GO}

- 0038-003D, the interrupt entry (ASM 5045-5048).
- EE00-FFFF: the BIOS; the loader at F400-F65A, whose PRINTI and
  RX_COUNT the BIOS still calls; the BIOS's stacks and tables; and the
  firmware's RAM (GO 267-279, 364, 478, 557, 997-1261).
- Port C1 and port CC: they map the memory CP/M is running in
  (ASM 277, 309-314).
- Bit 7 of anything written to port 40 must be 1, or the serial line
  sees a start bit (ASM 258).

```panel
0038-003D
EE00-FFFF
PORT C1
PORT CC
OUT 40 BIT 7=1
```

## BIOS {BIOS}

<!-- ops: aEE00 -->

The BIOS is at EE00 (GO 351, 364). Programs normally go through the
BDOS; the BIOS can be called directly through its jump table, whose
address is the word at 0001 less 3.

```panel
AT EE00
TABLE=(0001)-3
```

### Jump table {TABLE}

| Address | Entry | Here |
|---|---|---|
| EE00 | BOOT | cold boot (GO 477) |
| EE03 | WBOOT | warm boot (GO 490) |
| EE06 | CONST | A = FF if a character is waiting, else 00 |
| EE09 | CONIN | A = next character, bit 7 cleared |
| EE0C | CONOUT | C = character |
| EE0F | LIST | does nothing |
| EE12 | PUNCH | does nothing |
| EE15 | READER | does nothing; A is not set |
| EE18 | HOME | track 0; it clears C only, so B must be 0 (GO 681-689) |
| EE1B | SELDSK | C = drive 0-3; HL = DPH, or 0 for no such drive or no open file (GO 652-665, 881-885) |
| EE1E | SETTRK | BC = track |
| EE21 | SETSEC | BC = sector |
| EE24 | SETDMA | BC = address |
| EE27 | READ | A = 0, or 1 on error |
| EE2A | WRITE | A = 0, or 1 on error (GO 771-772) |
| EE2D | LISTST | does nothing; A is not set |
| EE30 | SECTRAN | HL = BC: no translation |

(GO 373-389, 543-728.)

```panel
EE00 BOOT
EE03 WBOOT
3 APART
17 ENTRIES
```

#### CONST {CONST}

<!-- ops: aEE06 -->

CONST, at EE06, returns A = FF if a character is waiting, else 00
(GO 555-614).

```panel
AT EE06
A=FF CHAR
A=00 NONE
```

#### CONIN {CONIN}

<!-- ops: aEE09 -->

CONIN, at EE09, returns the next character in A, with bit 7 cleared
(GO 555-614).

```panel
AT EE09
A=CHAR
BIT 7=0
```

#### CONOUT {CONOUT}

<!-- ops: aEE0C -->

CONOUT, at EE0C, writes the character in C. A rubout written is not
printed (GO 579-611).

```panel
AT EE0C
C=CHAR
7F NOT SENT
```

#### LIST, PUNCH, READER, LISTST {UNUSED}

<!-- ops: aEE0F aEE12 aEE15 aEE2D -->

LIST at EE0F, PUNCH at EE12, READER at EE15 and LISTST at EE2D do
nothing: each is a bare `RET`, and READER and LISTST do not set A
(GO 623-639).

```panel
EE0F LIST
EE12 PUNCH
EE15 READER
EE2D LISTST
ALL BARE RET
A NOT SET
```

#### HOME {HOME}

<!-- ops: aEE18 -->

HOME, at EE18, selects track 0; it clears C only, so B must be 0
(GO 681-689).

```panel
AT EE18
TRACK 0
B=0 NEEDED
```

#### SELDSK {SELDSK}

<!-- ops: aEE1B -->

SELDSK, at EE1B, takes the drive, 0-3, in C and returns its DPH in HL,
or 0 for no such drive or no open file (GO 652-665, 881-885).

```panel
AT EE1B
C=DRIVE
C=0-3
HL=DPH
HL=0 NONE
```

#### SETTRK, SETSEC, SETDMA {SET}

<!-- ops: aEE1E aEE21 aEE24 -->

SETTRK at EE1E, SETSEC at EE21 and SETDMA at EE24 take the track, the
sector and the DMA address in BC (GO 373-389, 543-728).

```panel
EE1E SETTRK
BC=TRACK
EE21 SETSEC
BC=SECTOR
EE24 SETDMA
BC=ADDRESS
```

#### READ {READ}

<!-- ops: aEE27 -->

READ, at EE27, returns A = 0, or 1 on error (GO 771-772).

```panel
AT EE27
A=0 OK
A=1 BAD
```

#### WRITE {WRITE}

<!-- ops: aEE2A -->

WRITE, at EE2A, returns A = 0, or 1 on error (GO 771-772).

```panel
AT EE2A
A=0 OK
A=1 BAD
```

#### SECTRAN {SECTRN}

<!-- ops: aEE30 -->

SECTRAN, at EE30, returns HL = BC: there is no translation
(GO 722-728).

```panel
AT EE30
HL=BC
NO TRANSLATION
```

### Console {CONSOL}

CONST, CONIN and CONOUT call the firmware's `RX_COUNT`, `IN_CHAR` and
`PUT_CHAR`, on a stack of their own at F940-F97F, so the console is
whichever port the firmware's console is on: both the BIT port and the
ACE after a cold start (GO 555-614; ASM 615-618). CONIN clears bit 7.
A rubout (7F) typed is passed on and sets a flag; the next character
written, the BDOS's echo of the one deleted, is then replaced by
backspace, space, backspace. A rubout written is not printed
(GO 579-611).

The list, punch and reader devices do nothing: LIST, PUNCH, READER and
LISTST are each a bare `RET` (GO 623-639). The IOBYTE is ignored.

```panel
BIT AND ACE
CONIN BIT 7=0
7F RUBS OUT
NO IOBYTE
NO LIST
NO PUNCH
NO READER
```

### Disks {FILES}

Each drive is a file on the SD card. The BIOS turns the track and
sector CP/M asks for into a record number within that file, track ×
sectors per track + sector, using the sectors per track from the
drive's DPB (GO 796-819). Sectors are numbered from 0 and not translated
(GO 722-728). Four 128-byte records make one 512-byte SD sector, so READ
asks the firmware's `DISK_READ` for record ÷ 4 and copies the right
quarter of the buffer at FC00 to the DMA address (GO 734-747, 917-937).

WRITE reads the sector the same way, copies the record into the buffer
and sets `DIRTY_DATA`; the firmware writes the buffer back to the card
when a different sector is next read (GO 765-788; ASM 6336-6360). Wait
for the drive to be read again, for example with `DIR`, before a reset
or turning off, or the last write may be lost.

A file is a flat image: record 0 is track 0, sector 0. Files cannot
grow, so a drive's file must be the full size of its format before CP/M
uses it (MAN p.19).

```panel
DISK=SD FILE
FLAT IMAGE
SECTOR FROM 0
4 REC=512B
DIR BEFORE OFF
FULL SIZE FILE
```

### BIOS RAM {DATA}

<!-- ops: aF980 aFAEB aFAEC aFAEE aFAF0 aFAF2 aFAF4 aFAF6 aFAF8 aFAFA -->

| Address | Name | Holds |
|---|---|---|
| F900-F93F | | BIOS stack, from F940 down (GO 998-999) |
| F940-F97F | | stack for BIOS calls, from F980 down (GO 1001-1002) |
| F980 | DIRBUF | 128-byte directory buffer, shared by all drives (GO 1004) |
| FAEB | CONOTF | rubout flag (GO 1022) |
| FAEC | TRK | track (GO 1026) |
| FAEE | SECT | sector (GO 1027) |
| FAF0 | SEC_PER_TRACK | of the selected drive (GO 1028) |
| FAF2 | DMAADD | DMA address (GO 1029) |
| FAF4 | DISKNO | drive (GO 1030) |
| FAF6 | DISK_LOG_SEC | record number in the file (GO 1032) |
| FAF8 | DPH_PTR | DPH of the selected drive (GO 1033) |
| FAFA | SP_SAVE | caller's stack (GO 1035) |

(Addresses CONST 22, 35, 38-51, 133-156.)

The firmware's line buffer is also at FA00, so the firmware's
`LINE_INPUT` must never be called while CP/M runs (GO 1037-1039).

```panel
F980 DIRBUF
FAEC TRACK
FAEE SECTOR
FAF2 DMA
FAF4 DRIVE
FAF6 RECORD
FAF8 DPH
NO LINE_INPUT
```

### Calling the ROM {F119}

<!-- ops: aF119 -->

A CP/M program runs in the RAM that replaces the EPROM, so it cannot
call the firmware's entry points directly. The BIOS has a routine for
this, `ROM_SUB` at F119 (GO 956-975; CONST 114):

```
        CALL  0F119h      ; ROM_SUB
        DW    0057h       ; the firmware entry to call: PRINT
        ...               ; carries on here
```

`ROM_SUB` reads the word after the call, selects the EPROM, calls that
entry with the registers as they were, and selects RAM again when it
returns (GO 960-982). The rules:

- the stack must be in 8000-FFFF, because it is used while the EPROM is
  selected (GO 959);
- anything the firmware reads or writes through a pointer must be in
  8000-FFFF too, so copy a string above 8000 before printing it
  (cpm/src/test/cpm-test.asmx 5-8, 38-55);
- `RRSTATE` (FFD9) must say what is selected, so that interrupts put
  the right memory back; `ROM_SUB` and the BIOS's `MAP_RAM` and
  `MAP_ROM` keep it (GO 968-988; ASM 6999-7001).

The CCP's own stack is above D800, but a program that sets SP inside the
TPA below 8000 must move it before calling `ROM_SUB`.

`ROM_SUB` is in the BIOS of this `Z80MC_GO.HEX`. Its address will move
if the BIOS is rebuilt.

```panel
CALL F119
DW ROM ENTRY
REGS PASSED
SP 8000-FFFF
DATA 8000-FFFF
FFD9 STATE
```

## BDOS {BDOS}

The BDOS gives a program the console, the disks and files, in a way that
is the same on every CP/M 2.2 machine.

```panel
CALL 0005
ENTRY E006
```

### Calling {CALL}

<!-- ops: a0005 -->

Put the function number in C and its argument in E or DE, then
`CALL 0005`. A byte result comes back in A, a word in HL; the BDOS also
copies them so that A = L and B = H. No other register is kept: save
what you need first. The BDOS uses its own stack for most calls, but a
program's stack still needs room for the call itself and about eight
levels more.

```panel
C=FUNCTION
E/DE=ARGUMENT
CALL 0005
A/HL=RESULT
A=L
B=H
REGS LOST
```

### 0-6 Console and devices {0-6}

| C | Function | Argument | Result |
|---|---|---|---|
| 0 | reset: warm boot | | does not return |
| 1 | console in | | A = character, echoed |
| 2 | console out | E = character | |
| 3 | reader in | | A = character |
| 4 | punch out | E = character | |
| 5 | list out | E = character | |
| 6 | direct console | E = FF to read, else E is written | A = character, or 0 if none |

Functions 1, 2, 9 and 10 handle Ctrl-S, Ctrl-P and Ctrl-C; function 6
handles none of them. On this card 3, 4 and 5 do nothing, because the
BIOS's devices do nothing (GO 623-637).

#### 0 Reset {0 BOOT}

Function 0 is a reset: a warm boot. It does not return.

```panel
C=0
WBOOT
NO RETURN
```

#### 1 Console in {1 IN}

Function 1 returns a character from the console in A, echoed. It handles
Ctrl-S, Ctrl-P and Ctrl-C.

```panel
C=1
A=CHAR
ECHOED
```

#### 2 Console out {2 OUT}

Function 2 writes the character in E to the console. It handles Ctrl-S,
Ctrl-P and Ctrl-C.

```panel
C=2
E=CHAR
TAKES CTRL-S
```

#### 3 Reader in {3 RDR}

Function 3 returns a character from the reader in A. On this card it
does nothing, because the BIOS's devices do nothing (GO 623-637).

```panel
C=3
A=CHAR
UNUSED
```

#### 4 Punch out {4 PUN}

Function 4 sends the character in E to the punch. On this card it does
nothing, because the BIOS's devices do nothing (GO 623-637).

```panel
C=4
E=CHAR
UNUSED
```

#### 5 List out {5 LST}

Function 5 sends the character in E to the list device. On this card it
does nothing, because the BIOS's devices do nothing (GO 623-637).

```panel
C=5
E=CHAR
UNUSED
```

#### 6 Direct console {6 IO}

Function 6 is direct console I/O. With E = FF it reads: A is the
character, or 0 if there is none. With any other E, E is written. It
handles none of Ctrl-S, Ctrl-P and Ctrl-C.

```panel
C=6
E=FF IN
A=CHAR
A=0 NONE
ELSE E SENT
NO CTRL-C
```

### 7-12 Console {7-12}

| C | Function | Argument | Result |
|---|---|---|---|
| 7 | get IOBYTE | | A = IOBYTE |
| 8 | set IOBYTE | E = IOBYTE | |
| 9 | print string | DE = text ending in `$` | |
| 10 | read line | DE = buffer: byte 0 = size, byte 1 gets the count, text from byte 2 | |
| 11 | console status | | A = 00 if no key is waiting, else non-zero (01 in DR's BDOS) |
| 12 | version | | HL = 0022 |

#### 7 Get IOBYTE {7 GET}

Function 7 returns the IOBYTE in A. The BIOS here ignores the IOBYTE
(see BIOS › Console).

```panel
C=7
A=IOBYTE
IGNORED
```

#### 8 Set IOBYTE {8 SET}

Function 8 sets the IOBYTE from E. The BIOS here ignores the IOBYTE (see
BIOS › Console).

```panel
C=8
E=IOBYTE
IGNORED
```

#### 9 Print string {9 STR}

Function 9 prints the text DE points to, which ends in `$`. It handles
Ctrl-S, Ctrl-P and Ctrl-C.

```panel
C=9
DE=TEXT
ENDS IN $
```

#### 10 Read line {10 BUF}

Function 10 reads a line into the buffer DE points to: byte 0 is its
size, byte 1 gets the count, and the text starts at byte 2. It handles
Ctrl-S, Ctrl-P and Ctrl-C.

```panel
C=0AH
DE=BUFFER
+0 SIZE
+1 COUNT
+2 TEXT
```

#### 11 Console status {11 RDY}

Function 11 returns A = 00 if no key is waiting, else non-zero (01 in
DR's BDOS).

```panel
C=0BH
A=00 NONE
ELSE A KEY
```

#### 12 Version {12 ID}

Function 12 returns the version, HL = 0022; A = L, so A is 22.

```panel
C=0CH
HL=0022
A=22
```

### 13-19 Files {13-19}

| C | Function | Argument | Result |
|---|---|---|---|
| 13 | reset disks | | all drives read/write; A selected; DMA 0080 |
| 14 | select drive | E = 0-15 | |
| 15 | open | DE = FCB | A = 0-3, or FF if not found |
| 16 | close | DE = FCB | A = FF on error |
| 17 | search first | DE = FCB, `?` matches anything | A = 0-3, the entry at DMA + 32 × A; FF if none |
| 18 | search next | | as 17 |
| 19 | delete | DE = FCB | A = FF if none |

#### 13 Reset disks {13 RES}

Function 13 resets the disks: all drives are read/write, A is selected,
and the DMA address is 0080.

```panel
C=0DH
ALL READ/WRITE
DRIVE A
DMA=0080
```

#### 14 Select drive {14 SEL}

Function 14 selects the drive in E, 0-15; 0 is A.

```panel
C=0EH
E=DRIVE
E=0-15
0 IS A
```

#### 15 Open {15 OPN}

Function 15 opens the file of the FCB at DE. A = 0-3, or FF if it is not
found.

```panel
C=0FH
DE=FCB
A=0-3 OK
A=FF NO FILE
```

#### 16 Close {16 CLS}

Function 16 closes the file of the FCB at DE. A = FF on error.

```panel
C=10H
DE=FCB
A=FF ERROR
```

#### 17 Search first {17 1ST}

Function 17 searches for the first entry that matches the FCB at DE,
where `?` matches anything. A = 0-3, and the entry is at DMA + 32 × A;
FF if there is none.

```panel
C=11H
DE=FCB
A=0-3 ENTRY
AT DMA+32*A
A=FF NONE
```

#### 18 Search next {18 2ND}

Function 18 searches for the next entry. It takes no argument, and its
result is as function 17's.

```panel
C=12H
NO ARGUMENT
A AS 17
```

#### 19 Delete {19 DEL}

Function 19 deletes the file of the FCB at DE. A = FF if there is none.

```panel
C=13H
DE=FCB
A=FF NONE
```

### 20-24 Files {20-24}

| C | Function | Argument | Result |
|---|---|---|---|
| 20 | read next | DE = FCB | A = 0, or non-zero at end of file |
| 21 | write next | DE = FCB | A = 0, or non-zero if the disk is full |
| 22 | make | DE = FCB | A = FF if the directory is full |
| 23 | rename | DE = FCB, new name at FCB + 16 | A = FF if not found |
| 24 | logged drives | | HL = bit per drive, bit 0 = A |

#### 20 Read next {20 GET}

Function 20 reads the next record of the file of the FCB at DE. A = 0,
or non-zero at the end of the file.

```panel
C=14H
DE=FCB
A=0 OK
ELSE END
```

#### 21 Write next {21 PUT}

Function 21 writes the next record of the file of the FCB at DE. A = 0,
or non-zero if the disk is full.

```panel
C=15H
DE=FCB
A=0 OK
ELSE FULL
```

#### 22 Make {22 CRE}

Function 22 makes the file of the FCB at DE. A = FF if the directory is
full.

```panel
C=16H
DE=FCB
A=FF DIR FULL
```

#### 23 Rename {23 REN}

Function 23 renames the file of the FCB at DE to the new name at FCB +
16. A = FF if it is not found.

```panel
C=17H
DE=FCB
NEW AT FCB+16
A=FF NO FILE
```

#### 24 Logged drives {24 LOG}

Function 24 returns the logged drives in HL, a bit per drive, bit 0 = A.

```panel
C=18H
HL=DRIVES
1 BIT EACH
BIT 0 A
```

### 25-32 Drives {25-32}

| C | Function | Argument | Result |
|---|---|---|---|
| 25 | current drive | | A = 0-15 |
| 26 | set DMA | DE = address of a 128-byte buffer | |
| 27 | allocation vector | | HL = its address |
| 28 | write-protect drive | | the current drive becomes read-only |
| 29 | read-only drives | | HL = bit per drive |
| 30 | set attributes | DE = FCB with bit 7 of the type bytes set as wanted | A = FF if not found |
| 31 | DPB address | | HL = the current drive's DPB |
| 32 | user number | E = FF to get, else 0-15 to set | A = user number |

#### 25 Current drive {25 CUR}

Function 25 returns the current drive in A, 0-15; 0 is A.

```panel
C=19H
A=DRIVE
A=0-15
0 IS A
```

#### 26 Set DMA {26 DMA}

Function 26 sets the DMA address to DE, the address of a 128-byte
buffer.

```panel
C=1AH
DE=BUFFER
128B
```

#### 27 Allocation vector {27 ALC}

Function 27 returns the address of the allocation vector in HL. Drive
A's is at FA00 (see Disk tables › DPH).

```panel
C=1BH
HL=ADDRESS
A IS AT FA00
```

#### 28 Write-protect drive {28 PRO}

Function 28 write-protects: the current drive becomes read-only.

```panel
C=1CH
CURRENT DRIVE
READ-ONLY
```

#### 29 Read-only drives {29 RO}

Function 29 returns the read-only drives in HL, a bit per drive.

```panel
C=1DH
HL=READ-ONLY
1 BIT EACH
```

#### 30 Set attributes {30 ATT}

Function 30 sets the attributes of the file of the FCB at DE, which has
bit 7 of the type bytes set as wanted. A = FF if it is not found.

```panel
C=1EH
DE=FCB
TYPE BIT 7
A=FF NO FILE
```

#### 31 DPB address {31 DPB}

Function 31 returns the address of the current drive's DPB in HL.

```panel
C=1FH
HL=DPB
CURRENT DRIVE
```

#### 32 User number {32 USR}

Function 32 gets the user number with E = FF, or sets it with E = 0-15.
A = user number.

```panel
C=20H
E=FF GET
E=0-15 SET
A=USER
```

### 33-40 Random access {33-40}

| C | Function | Argument | Result |
|---|---|---|---|
| 33 | read random | DE = FCB with r0-r2 set | A = 0, or an error code |
| 34 | write random | DE = FCB with r0-r2 set | A = 0, or an error code |
| 35 | file size | DE = FCB | r0-r2 = size in records |
| 36 | set random record | DE = FCB | r0-r2 = the sequential position |
| 37 | reset drives | DE = bit per drive | A = 0 |
| 40 | write random, zero fill | as 34 | as 34 |

#### 33 Read random {33 GET}

Function 33 reads the record whose number is in r0-r2 of the FCB at DE.
A = 0, or an error code (see Random errors).

```panel
C=21H
DE=FCB
R0-R2 SET
A=0 OK
ELSE ERROR
```

#### 34 Write random {34 PUT}

Function 34 writes the record whose number is in r0-r2 of the FCB at DE.
A = 0, or an error code (see Random errors).

```panel
C=22H
DE=FCB
R0-R2 SET
A=0 OK
ELSE ERROR
```

#### 35 File size {35 LEN}

Function 35 puts the size in records of the file of the FCB at DE into
r0-r2.

```panel
C=23H
DE=FCB
R0-R2=SIZE
IN RECORDS
```

#### 36 Set random record {36 POS}

Function 36 sets r0-r2 of the FCB at DE to the sequential position.

```panel
C=24H
DE=FCB
R0-R2=PLACE
```

#### 37 Reset drives {37 RES}

Function 37 resets the drives whose bits are set in DE, a bit per drive.
A = 0.

```panel
C=25H
DE=DRIVES
1 BIT EACH
A=0
```

#### 40 Write random, zero fill {40 FIL}

Function 40 writes a random record with zero fill; its argument and
result are as function 34's.

```panel
C=28H
AS 34
ZERO FILL
```

#### Random errors {ERRORS}

Random errors: 1 reading data never written, 2 disk full (write),
3 cannot close the extent,
4 seek to an extent never written, 5 directory full, 6 past the end of
the disk.

```panel
1 NO DATA
2 DISK FULL
3 NO CLOSE
4 NO EXTENT
5 DIR FULL
6 PAST END
```

## FCB {FCB}

A file control block is how a program names a file to the BDOS and
keeps its place in it. It is 33 bytes for sequential access and 36 for
random access. Do not confuse it with the firmware's own 32-byte file
blocks for SD files (ASM 7168-7177).

```panel
33B
36B RANDOM
EX=0 TO OPEN
S2=0 TO OPEN
```

### Layout {LAYOUT}

| Offset | Name | Meaning |
|---|---|---|
| 0 | dr | drive: 0 = current, 1 = A ... 16 = P |
| 1-8 | f1-f8 | name, capitals, padded with spaces |
| 9-11 | t1-t3 | type; bit 7 of t1 = read-only, of t2 = system file |
| 12 | ex | extent, set to 0 before opening |
| 13 | s1 | reserved |
| 14 | s2 | reserved; set to 0 before opening |
| 15 | rc | records used in this extent |
| 16-31 | d0-d15 | blocks of this extent, for the BDOS |
| 32 | cr | next record for read or write next; set to 0 after opening |
| 33-35 | r0-r2 | random record number, r0 low; r2 is overflow |

```panel
0 DRIVE
1-8 NAME
9-11 TYPE
12 EX
14 S2
15 RC
32 CR
33 R0
```

### Defaults {5C 80}

<!-- ops: a005C a006C -->

The CCP fills the FCB at 005C from the first argument of the command and
the one at 006C from the second, drive and name and type, with `?` for
`*`. The second sits inside the first's block area, so copy it before
opening the first. The command tail goes to 0080: a count, then the
text in capitals, starting with a space. 0080 is also the DMA address
until the program changes it.

```panel
005C FCB 1
006C FCB 2
COPY 2 FIRST
0080 COUNT
0081 TEXT
0080 IS DMA
```

### Records {RECS}

Files are read and written 128 bytes at a time. An extent is 128 records,
16K; a file has as many directory entries as it needs extents (more
than one extent per entry on large disks). For random access, put the
record number in r0-r1 and use function 33 or 34; function 36 turns the
sequential position into a random one. The file's length is in records;
text files end at the first Ctrl-Z (1A).

```panel
128B
EXTENT 16K
R0-R1=RECORD
TEXT END 1A
```

### Directory {DIR}

Each directory entry is 32 bytes, four to a record. Byte 0 is the user
number 0-15, or E5 for an empty entry; bytes 1-15 are as in the FCB; the
last sixteen hold the block numbers, one byte each when DSM is 255 or
less, else two. Function 17 and 18 return the entry in
the DMA buffer.

```panel
32B
4 A RECORD
BYTE 0 USER
E5 FREE
1-15 AS FCB
16-31 BLOCKS
```

## Disk tables {DPB}

For each drive the BIOS keeps a disk parameter header (DPH), and the
DPH points to a disk parameter block (DPB) that describes the format.

```panel
SELDSK HL=DPH
DPH+10 DPB
```

### DPH {DPH}

<!-- ops: aEE33 aEE43 aEE53 aEE63 -->

| Offset | Holds | Here |
|---|---|---|
| 0 | sector translate table | 0: none |
| 2-7 | three words for the BDOS | |
| 8 | directory buffer | F980 for every drive |
| 10 | DPB | EE73, EE82, EEA0, EE91 for A-D |
| 12 | check vector | FA1F, FA4E, FA7D, FAAC |
| 14 | allocation vector | FA00, FA2F, FA5E, FA8D |

The four DPHs are at EE33, EE43, EE53 and EE63 (GO 393-396; CONST 3-6,
27-30, 35, 45-49). The DPBs for C and D are in the opposite order in
memory, left from debugging, but each DPH points at its own (GO 424;
CONST 47-48).

```panel
A EE33
B EE43
C EE53
D EE63
+8 DIRBUF
+10 DPB
+12 CHECK
+14 ALLOC
```

### DPB {DPB}

<!-- ops: aEE73 aEE82 aEEA0 aEE91 -->

| Offset | Name | Meaning | Default here |
|---|---|---|---|
| 0 | SPT | 128-byte records per track | 26 |
| 2 | BSH | block shift: a block is 128 × 2^BSH | 3: 1K |
| 3 | BLM | block mask, 2^BSH − 1 | 7 |
| 4 | EXM | extent mask | 0 |
| 5 | DSM | blocks on the disk, less 1 | 242 |
| 7 | DRM | directory entries, less 1 | 63 |
| 9 | AL0, AL1 | one bit for each block the directory takes | C0 00: 2 blocks |
| 11 | CKS | directory check bytes | 16 |
| 13 | OFF | reserved tracks before the directory | 2 |

(GO 402-445.) That is the 8-inch single-sided single-density format,
77 tracks of 26 records, 256,256 bytes: 243 blocks of 1K, two of them
the directory, so 241K for files (GO 902). The
loader replaces it with the line of `CPMDISKS.TXT` that matches each
file's size (GO 98-145).

```panel
A EE73
B EE82
C EEA0
D EE91
```

#### Size fields {SIZE}

SPT, at offset 0, is the 128-byte records per track. BSH at 2 is the
block shift, 3 for 1K blocks, and BLM at 3 the block mask. EXM at 4 is
the extent mask, and DSM at 5 the blocks on the disk, less 1 (GO 402-445).

```panel
0 SPT
SPT=REC/TRACK
2 BSH
BSH 3=1K
3 BLM
4 EXM
5 DSM
DSM=BLOCKS-1
```

#### Directory fields {DIR}

DRM, at offset 7, is the directory entries, less 1. AL0 and AL1 at 9
have one bit for each block the directory takes. CKS at 11 is the
directory check bytes, and OFF at 13 the reserved tracks before the
directory (GO 402-445).

```panel
7 DRM
DRM=ENTRIES-1
9 AL0 AL1
11 CKS
13 OFF
OFF=RESERVED
```

#### The default {PRESET}

The default DPB is the 8-inch single-sided single-density format, 77
tracks of 26 records, 256,256 bytes (GO 402-445, 902).

```panel
SPT 26
BSH 3
EXM 0
DSM 242
DRM 63
AL0 C0
CKS 16
OFF 2
```

### Formats {SIZES}

The sizes `CPMDISKS.TXT` knows (DISKS 5-17):

| Description | File size | SPT | Block | DSM | DRM | OFF |
|---|---|---|---|---|---|---|
| Very big disk | 8,519,680 | 416 | 4K | 2066 | 1023 | 1 |
| 3.5" DSDD 1.44M | 1,474,560 | 144 | 4K | 354 | 255 | 1 |
| 5" DSHD 1.2M | 1,228,800 | 120 | 4K | 291 | 255 | 2 |
| (labelled 5" DSHD 1.2M) | 512,512 | 52 | 2K | 246 | 255 | 1 |
| 5" DSDD 320K | 327,680 | 64 | 2K | 151 | 127 | 2 |
| 5" DSDD 360K | 368,640 | 72 | 2K | 170 | 127 | 2 |
| 5" DSDD 400K | 409,600 | 80 | 2K | 189 | 63 | 2 |
| 5" DSSD 180K | 184,320 | 36 | 1K | 170 | 63 | 2 |
| 8" DSHD 1232K | 1,261,568 | 128 | 2K | 607 | 255 | 1 |
| 8" SSHD 616K | 630,784 | 64 | 2K | 303 | 255 | 1 |
| 8" DSQD 1155K | 1,182,720 | 120 | 2K | 561 | 255 | 2 |
| 8" DSDD 1001K | 1,025,024 | 104 | 4K | 242 | 255 | 2 |
| 8" SSSD 250K | 256,256 | 26 | 1K | 242 | 63 | 2 |

The fourth line has the same description as the third, though its size
and parameters differ (DISKS 7-8). The disk files on the card as
shipped are all the 250K size (MAN p.21).

```panel
13 SIZES
8M 8519680
CARD HAS 250K
```

#### 3.5 and 5 inch {5 INCH}

The 3.5-inch and 5-inch sizes, by file size: 1,474,560 for 1.44M;
1,228,800 for 1.2M, and 512,512 under the same description; 327,680 for
320K; 368,640 for 360K; 409,600 for 400K; and 184,320 for 180K
(DISKS 5-17).

```panel
1440K 1474560
1200K 1228800
1200K 512512
320K 327680
360K 368640
400K 409600
180K 184320
```

#### 8 inch {8 INCH}

The 8-inch sizes, by file size: 1,261,568 for 1232K; 630,784 for 616K;
1,182,720 for 1155K; 1,025,024 for 1001K; and 256,256 for 250K
(DISKS 5-17).

```panel
1232K 1261568
616K 630784
1155K 1182720
1001K 1025024
250K 256256
```

### Room for tables {SPACE}

The BDOS needs DSM ÷ 8 + 1 bytes of allocation vector and CKS bytes of
check vector for each drive. The BIOS sets aside 31 and 16 (GO
1005-1012), which is exactly what the 250K format needs (DSM 242, CKS
16). Every other format in `CPMDISKS.TXT` has a CKS of 64, and some
need more allocation vector too, the 1.44M one 45 bytes, so their
vectors run into the next drive's, and drive D's into the BIOS's
variables. The loader's notes mention a "band-aid" for errors on large
disks on D: (GO 9, 1021).

So keep to 250K images, or make the vectors in the BIOS large enough
for the largest format in use before using a bigger one.

```panel
ALLOC 31B
CHECK 16B
FITS 250K ONLY
USE 250K
```

## A first program {HELLO}

A CP/M program is assembled to run at 0100 and saved as a `.COM` file.
This one prints a line through the BDOS and returns to the CCP:

```
        ORG   0100h
BDOS    EQU   0005h
        LD    DE,TEXT     ; the string, ending in $
        LD    C,9         ; print string
        CALL  BDOS
        RET               ; back to the CCP, whose stack we are on
TEXT:   DB    'Hello from the Z80MC',13,10,'$'
```

The repository builds its own CP/M programs from `cpm/src/`; see
`docs/layout.md` for where sources and builds go (LAYOUT).

```panel
ORG 0100
LD DE,TEXT
LD C,9
CALL 0005
RET
TEXT ENDS IN $
```
