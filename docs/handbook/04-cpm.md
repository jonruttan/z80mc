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
WITH THE SIO BOARD THE CARD RUNS DIGITAL RESEARCH'S CP/M 22 IN 61K OF RAM. FOUR DISK DRIVES, A TO D, ARE FILES ON THE SD CARD.
THE BIOS COMES FROM THE HEX FILE Z80MC_GO ON THE SD CARD, AND DOES ITS CONSOLE AND DISK INPUT AND OUTPUT BY CALLING THE ROM.
```

## Booting {BOOT}

The firmware's auto boot, or the S menu, loads `Z80MC_GO.HEX` from the
SD card and runs it at F400. That is the CP/M loader; it sets up the four
disk files, then jumps into the BIOS's cold boot (ASM 866-875; GO 21-25;
MAN p.20).

```panel
THE ROM'S AUTO BOOT, OR ITS S MENU, LOADS THE HEX FILE Z80MC_GO FROM THE SD CARD AND RUNS IT AT F400. THAT IS THE CP/M LOADER. IT SETS UP THE FOUR DISK FILES, THEN JUMPS INTO THE BIOS'S COLD BOOT.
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
THE LOADER AT F400 PRINTS ITS NAME AND DATE, THEN READS THE FIRST FOUR LINES OF THE TEXT FILE CPMDISKS, WHICH NAME THE FILES FOR DRIVES A TO D.
EACH DISK FILE IS OPENED AND ITS NAME AND SIZE PRINTED. THE SIZE IS LOOKED UP IN THE REST OF CPMDISKS. WHEN IT IS FOUND, THAT LINE'S DISK PARAMETERS ARE COPIED INTO THE DRIVE'S DPB. WHEN IT IS NOT, THE LOADER PRINTS - DISK SIZE NOT LISTED.
AFTER AN AUTO BOOT THE LOADER PRINTS TEN DOTS AND THEN BOOTS CP/M, UNLESS A KEY IS PRESSED. OTHERWISE IT WAITS AT ITS PROMPT.
STAYING IN RAM AT F400-F65A, THE LOADER IS STILL USED BY THE BIOS: BOTH BOOTS PRINT THROUGH ITS PRINTI, AND CONST CALLS ITS RX_COUNT.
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
AT THE LOADER'S PROMPT, C BOOTS CP/M AND L LISTS THE SD CARD'S FILES. THE KEYS 1 TO 4 TAKE A NEW FILE NAME FOR DRIVE A TO D, AND THEN THE DISKS ARE CHECKED AGAIN.
A NEW NAME LASTS UNTIL THE NEXT RESET. TO CHANGE THE DEFAULT, EDIT THE FIRST FOUR LINES OF THE TEXT FILE CPMDISKS.
C BOOT CP/M
L LIST THE FILES
1-4 NEW FILE FOR A-D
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
THE TEXT FILE CPMDISKS NAMES THE DISK FILES AND LISTS THE DISK SIZES. EACH OF LINES 1-4 IS A GREATER-THAN SIGN AND THEN A FILE NAME FOR ONE DRIVE, AS 8 CHARACTERS AND 3 PADDED WITH SPACES, SUCH AS DISK-A, TWO SPACES, BIN.
DISK SIZE LINES FOLLOW, ONE FOR EACH SIZE: THE FILE SIZE AS EIGHT HEX DIGITS, A SPACE, THE FIFTEEN BYTES OF A DPB IN HEX, THEN AN EQUALS SIGN AND A DESCRIPTION.
ALL THE NUMBERS ARE LOW BYTE FIRST. SO 00E90300 IS 0003E900, WHICH IS 256256 BYTES, THE 8 INCH SINGLE DENSITY SIZE.
```

### Cold boot {CBOOT}

<!-- ops: aEEAF -->

`CBOOT`, at EEAF and reached through the first entry of the BIOS, sets
the stack to F940, prints "Z80MC 61K CP/M 2.2", sets the IOBYTE and the
current drive to 0, and falls into the warm boot (GO 373, 477-486;
CONST 13; MAN p.21).

```panel
CBOOT AT EEAF IS THE COLD BOOT, REACHED THROUGH THE FIRST ENTRY OF THE BIOS. IT SETS THE STACK TO F940, PRINTS THE 61K CP/M BANNER, SETS THE IOBYTE AND THE CURRENT DRIVE TO 0, AND FALLS INTO THE WARM BOOT.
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
WBOOT AT EE03 IS THE WARM BOOT. IT PRINTS WBOOT, CHANGES THE LOW 32K TO RAM, AND READS THE CCP AND BDOS AGAIN FROM DRIVE A INTO D800-EDFF. THAT IS 44 RECORDS OF 128 BYTES, RECORDS 1 TO 44 OF THE FILE.
AFTER LOADING, WBOOT SETS THE DMA ADDRESS TO 0080, WRITES JP EE03 AT 0000 AND JP E006 AT 0005, CLEARS THE IOBYTE, AND ENTERS THE CCP WITH THE DRIVE IN C.
THE BIOS ITSELF IS NOT RELOADED FROM THE DISK, SO A DAMAGED BIOS NEEDS A RESET. RECORD 0 IS A BOOT RECORD THAT THE BIOS NEVER READS.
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
TO LEAVE CP/M FOR THE MONITOR, PRESS F AND E TOGETHER FOR A SOFT RESTART, OR F AND 0 TOGETHER FOR AN F-0 RESET. BOTH GO TO THE MONITOR'S MENU, BECAUSE ONLY A COLD START OR A HARD RESET AUTO BOOTS.
THE RESET LINE GIVES A HARD RESET. THE ROM THEN OFFERS PRESS M FOR MONITOR, AND BOOTS CP/M AGAIN IF M IS NOT PRESSED.
CTRL-C IS NOT TAKEN UNDER CP/M, BECAUSE THE SD BOOT TURNS ITS CHECK OFF.
```

## Memory {ADDR}

CP/M has the whole 64K as RAM. The loader selects RAM in place of the
EPROM for 0000-7FFF, and CP/M runs in bank 0 of the SIO RAM (GO 977-982;
MAN p.18).

```panel
CP/M HAS THE WHOLE 64K AS RAM. THE LOADER CHOOSES RAM IN PLACE OF THE ROM FOR 0000-7FFF, AND CP/M RUNS IN BANK 0 OF THE SIO RAM.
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
CP/M'S MEMORY RUNS FROM PAGE ZERO AT 0000-00FF, THROUGH THE PROGRAM AREA, CALLED THE TPA, AT 0100-D7FF, TO THE CCP, BDOS AND BIOS ABOVE IT. THE BDOS IS ENTERED AT E006.
ABOVE THE BIOS, THE LOADER IS AT F400-F65A AND F65B-F8FF IS NOT USED. THE BIOS STACKS ARE AT F900-F97F, THE DIRECTORY BUFFER AT F980-F9FF, THE ALLOCATION AND CHECK VECTORS FOR DRIVES A-D AT FA00-FABB, AND THE BIOS VARIABLES AT FAEB-FAFB.
0100 TPA
D800 CCP
E000 BDOS
EE00 BIOS
F400 LOADER
FB00 RAM THE ROM USES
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
A PROGRAM LOADS AT 0100 AND MAY USE MEMORY UP TO D7FF WITH THE CCP LEFT IN PLACE, OR UP TO E005 IF IT DOES NOT MIND THE CCP BEING RELOADED.
THE ADDRESS AT 0006 IS THE BDOS ENTRY, E006 HERE, AND SO THE FIRST BYTE A PROGRAM MUST KEEP. READ IT RATHER THAN ASSUME IT.
A PROGRAM THAT KEEPS THE CCP CAN END WITH RET ON THE CCP'S STACK. ONE THAT WROTE OVER THE CCP ENDS WITH JP 0000, A WARM BOOT, WHICH RELOADS THE CCP AND BDOS.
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
PAGE ZERO HOLDS THE JUMPS TO THE WARM BOOT AND THE BDOS, THE IOBYTE, THE CURRENT DRIVE AND THE DEFAULT FCBS. 0004 HOLDS THE DRIVE IN ITS LOW FOUR BITS, 0 FOR A, AND THE USER NUMBER IN ITS HIGH FOUR. 0080 HOLDS THE COMMAND TAIL: A COUNT BYTE, THEN THE TEXT. RST 1 TO RST 6 AT 0008-0037 ARE FREE.
0038-003D IS THE INTERRUPT ENTRY, COPIED FROM THE ROM, AND MUST BE KEPT. THE ROM'S TIMER AND SERIAL INTERRUPTS GO ON RUNNING UNDER CP/M AND ENTER THROUGH IT, SO A PROGRAM THAT WRITES THERE STOPS THE CARD AT THE NEXT TIC. DDT PLANTS RST 38 FOR ITS BREAKPOINTS, WHICH HERE IS THAT ENTRY.
0000 JP EE03, WARM BOOT
0003 IOBYTE
0004 DRIVE AND USER
0005 JP E006, BDOS
0038 INTERRUPT ENTRY
005C DEFAULT FCB
006C SECOND FCB
0080 DMA BUFFER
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
KEEP OUT OF 0038-003D, THE INTERRUPT ENTRY, AND OUT OF EE00-FFFF. THAT RANGE HOLDS THE BIOS, THE LOADER AT F400-F65A WHOSE PRINTI AND RX_COUNT THE BIOS STILL CALLS, THE BIOS'S STACKS AND TABLES, AND THE ROM'S RAM.
PORT C1 AND PORT CC MUST NOT BE WRITTEN, BECAUSE THEY CHOOSE THE MEMORY THAT CP/M IS RUNNING IN.
BIT 7 OF ANYTHING WRITTEN TO PORT 40 MUST BE 1, OR THE SERIAL LINE SEES A START BIT.
```

## BIOS {BIOS}

<!-- ops: aEE00 -->

The BIOS is at EE00 (GO 351, 364). Programs normally go through the
BDOS; the BIOS can be called directly through its jump table, whose
address is the word at 0001 less 3.

```panel
THE BIOS IS AT EE00. PROGRAMS NORMALLY GO THROUGH THE BDOS, BUT THE BIOS CAN BE CALLED DIRECTLY THROUGH ITS JUMP TABLE, WHOSE ADDRESS IS THE WORD AT 0001 LESS 3.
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
THE BIOS JUMP TABLE HAS 17 ENTRIES OF THREE BYTES EACH, FROM BOOT AT EE00 AND WBOOT AT EE03 UP TO SECTRAN AT EE30. BOOT IS THE COLD BOOT AND WBOOT IS THE WARM BOOT.
```

#### CONST {CONST}

<!-- ops: aEE06 -->

CONST, at EE06, returns A = FF if a character is waiting, else 00
(GO 555-614).

```panel
CONST AT EE06 RETURNS A=FF IF A CHARACTER IS WAITING AT THE CONSOLE, OR A=00 IF NONE IS.
```

#### CONIN {CONIN}

<!-- ops: aEE09 -->

CONIN, at EE09, returns the next character in A, with bit 7 cleared
(GO 555-614).

```panel
CONIN AT EE09 RETURNS THE NEXT CONSOLE CHARACTER IN A, WITH BIT 7 CLEARED. A RUBOUT, 7F, IS PASSED ON AND SETS A FLAG, SO THAT THE NEXT CHARACTER WRITTEN IS REPLACED BY BACKSPACE, SPACE, BACKSPACE.
```

#### CONOUT {CONOUT}

<!-- ops: aEE0C -->

CONOUT, at EE0C, writes the character in C. A rubout written is not
printed (GO 579-611).

```panel
CONOUT AT EE0C WRITES THE CHARACTER IN C TO THE CONSOLE. A RUBOUT WRITTEN IS NOT PRINTED.
```

#### LIST, PUNCH, READER, LISTST {UNUSED}

<!-- ops: aEE0F aEE12 aEE15 aEE2D -->

LIST at EE0F, PUNCH at EE12, READER at EE15 and LISTST at EE2D do
nothing: each is a bare `RET`, and READER and LISTST do not set A
(GO 623-639).

```panel
LIST, PUNCH, READER AND LISTST DO NOTHING ON THIS CARD. EACH IS A BARE RET, AND READER AND LISTST DO NOT SET A.
EE0F LIST
EE12 PUNCH
EE15 READER
EE2D LISTST
```

#### HOME {HOME}

<!-- ops: aEE18 -->

HOME, at EE18, selects track 0; it clears C only, so B must be 0
(GO 681-689).

```panel
HOME AT EE18 SELECTS TRACK 0. IT CLEARS C ONLY, SO B MUST BE 0 WHEN IT IS CALLED.
```

#### SELDSK {SELDSK}

<!-- ops: aEE1B -->

SELDSK, at EE1B, takes the drive, 0-3, in C and returns its DPH in HL,
or 0 for no such drive or no open file (GO 652-665, 881-885).

```panel
SELDSK AT EE1B SELECTS THE DRIVE IN C, 0-3. IT RETURNS THE ADDRESS OF THE DRIVE'S DPH IN HL, OR HL=0 IF THERE IS NO SUCH DRIVE OR NO OPEN FILE FOR IT.
```

#### SETTRK, SETSEC, SETDMA {SET}

<!-- ops: aEE1E aEE21 aEE24 -->

SETTRK at EE1E, SETSEC at EE21 and SETDMA at EE24 take the track, the
sector and the DMA address in BC (GO 373-389, 543-728).

```panel
SETTRK, SETSEC AND SETDMA EACH TAKE THEIR VALUE IN BC: THE TRACK, THE SECTOR AND THE DMA ADDRESS. SECTORS ARE NUMBERED FROM 0.
EE1E SETTRK
EE21 SETSEC
EE24 SETDMA
```

#### READ {READ}

<!-- ops: aEE27 -->

READ, at EE27, returns A = 0, or 1 on error (GO 771-772).

```panel
READ AT EE27 READS THE 128 BYTE RECORD AT THE TRACK AND SECTOR THAT WERE SET, TO THE DMA ADDRESS. IT RETURNS A=0, OR A=1 ON AN ERROR.
```

#### WRITE {WRITE}

<!-- ops: aEE2A -->

WRITE, at EE2A, returns A = 0, or 1 on error (GO 771-772).

```panel
WRITE AT EE2A WRITES THE 128 BYTE RECORD AT THE DMA ADDRESS TO THE TRACK AND SECTOR THAT WERE SET. IT RETURNS A=0, OR A=1 ON AN ERROR.
THE RECORD REACHES THE SD CARD ONLY WHEN A DIFFERENT SECTOR IS NEXT READ. SO HAVE THE DRIVE READ AGAIN, FOR EXAMPLE WITH DIR, BEFORE A RESET OR TURNING OFF.
```

#### SECTRAN {SECTRN}

<!-- ops: aEE30 -->

SECTRAN, at EE30, returns HL = BC: there is no translation
(GO 722-728).

```panel
SECTRAN AT EE30 RETURNS HL EQUAL TO BC. THERE IS NO SECTOR TRANSLATION ON THIS CARD.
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
THE BIOS CONSOLE IS WHICHEVER PORT THE ROM'S CONSOLE IS ON, WHICH IS BOTH THE BIT PORT AND THE ACE AFTER A COLD START. CONST, CONIN AND CONOUT CALL THE ROM'S RX_COUNT, IN_CHAR AND PUT_CHAR ON A STACK OF THEIR OWN AT F940-F97F.
A RUBOUT, 7F, TYPED IS PASSED ON AND SETS A FLAG. THE NEXT CHARACTER WRITTEN, WHICH IS THE BDOS'S ECHO OF THE ONE DELETED, IS THEN REPLACED BY BACKSPACE, SPACE, BACKSPACE. A RUBOUT WRITTEN IS NOT PRINTED. CONIN CLEARS BIT 7.
LIST, PUNCH AND READER DEVICES DO NOTHING, AND THE IOBYTE IS IGNORED.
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
EACH CP/M DRIVE IS A FILE ON THE SD CARD, A FLAT IMAGE IN WHICH RECORD 0 IS TRACK 0, SECTOR 0. FILES CANNOT GROW, SO A DRIVE'S FILE MUST BE THE FULL SIZE OF ITS FORMAT BEFORE CP/M USES IT.
WRITES ARE NOT ON THE CARD AT ONCE. WRITE COPIES THE RECORD INTO THE SECTOR BUFFER AND SETS DIRTY_DATA, AND THE ROM WRITES THE BUFFER BACK WHEN A DIFFERENT SECTOR IS NEXT READ. SO HAVE THE DRIVE READ AGAIN, FOR EXAMPLE WITH DIR, BEFORE A RESET OR TURNING OFF, OR THE LAST WRITE MAY BE LOST.
TRACK AND SECTOR ARE TURNED INTO A RECORD NUMBER IN THE FILE: TRACK TIMES SECTORS PER TRACK, PLUS SECTOR, WITH THE SECTORS PER TRACK FROM THE DRIVE'S DPB. SECTORS ARE NUMBERED FROM 0 AND NOT TRANSLATED.
FOUR 128 BYTE RECORDS FILL ONE 512 BYTE SD SECTOR. READ ASKS THE ROM'S DISK_READ FOR THE RECORD NUMBER DIVIDED BY 4 AND COPIES THE RIGHT QUARTER OF THE BUFFER AT FC00 TO THE DMA ADDRESS.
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
THE BIOS KEEPS ITS VARIABLES AT FAEB-FAFB. CONOTF AT FAEB IS THE RUBOUT FLAG. DIRBUF AT F980 IS THE 128 BYTE DIRECTORY BUFFER, SHARED BY ALL DRIVES. THE BIOS STACK RUNS DOWN FROM F940, AND THE STACK FOR BIOS CALLS RUNS DOWN FROM F980.
LINE_INPUT IN THE ROM MUST NEVER BE CALLED WHILE CP/M RUNS, BECAUSE THE ROM'S LINE BUFFER IS ALSO AT FA00.
FAEC TRK, THE TRACK
FAEE SECT, THE SECTOR
FAF0 SEC_PER_TRACK
FAF2 DMAADD, THE DMA ADDRESS
FAF4 DISKNO, THE DRIVE
FAF6 DISK_LOG_SEC, THE RECORD
FAF8 DPH_PTR
FAFA SP_SAVE, CALLER'S STACK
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
ROM_SUB AT F119 LETS A CP/M PROGRAM CALL AN ENTRY POINT IN THE ROM, WHICH IT CANNOT CALL DIRECTLY BECAUSE IT RUNS IN THE RAM THAT REPLACES THE ROM. WRITE CALL F119, THEN A WORD HOLDING THE ENTRY TO CALL, SUCH AS 0057 FOR PRINT. THE PROGRAM CARRIES ON AFTER THE WORD.
THE REGISTERS ARE PASSED AS THEY WERE. ROM_SUB READS THE WORD AFTER THE CALL, CHOOSES THE ROM, CALLS THE ENTRY, AND CHOOSES RAM AGAIN WHEN IT RETURNS.
SP MUST BE IN 8000-FFFF, BECAUSE THE STACK IS USED WHILE THE ROM IS CHOSEN. THE CCP'S OWN STACK IS ABOVE D800, BUT A PROGRAM THAT SETS SP INSIDE THE TPA BELOW 8000 MUST CHANGE IT BEFORE CALLING ROM_SUB.
DATA THAT THE ROM READS OR WRITES THROUGH A POINTER MUST BE IN 8000-FFFF TOO, SO COPY A STRING ABOVE 8000 BEFORE PRINTING IT.
RRSTATE AT FFD9 MUST SAY WHAT IS CHOSEN, SO THAT INTERRUPTS PUT THE RIGHT MEMORY BACK. ROM_SUB AND THE BIOS'S MAP_RAM AND MAP_ROM KEEP IT. THE ADDRESS F119 IS FOR THIS BUILD OF THE BIOS, AND CHANGES IF THE BIOS IS REBUILT.
```

## BDOS {BDOS}

The BDOS gives a program the console, the disks and files, in a way that
is the same on every CP/M 2.2 machine.

```panel
THE BDOS GIVES A PROGRAM THE CONSOLE, THE DISKS AND FILES, IN A WAY THAT IS THE SAME ON EVERY COMPUTER RUNNING CP/M 22.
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
TO CALL THE BDOS, PUT THE FUNCTION NUMBER IN C AND ITS ARGUMENT IN E OR DE, THEN CALL 0005. A BYTE RESULT RETURNS IN A AND A WORD IN HL. THE BDOS ALSO COPIES THEM SO THAT A EQUALS L AND B EQUALS H.
NO OTHER REGISTER IS KEPT, SO SAVE WHAT YOU NEED FIRST.
THE BDOS USES ITS OWN STACK FOR MOST CALLS, BUT A PROGRAM'S STACK STILL NEEDS ROOM FOR THE CALL ITSELF AND ABOUT EIGHT LEVELS MORE.
FUNCTION NUMBERS ARE GIVEN HERE IN DECIMAL, AND THE VALUE FOR C IS THEN GIVEN IN HEX.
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

```panel
FUNCTIONS 0-6 ARE FOR THE CONSOLE AND THE READER, PUNCH AND LIST DEVICES. FUNCTIONS 1 AND 2 HANDLE CTRL-S, CTRL-P AND CTRL-C, AND FUNCTION 6 HANDLES NONE OF THEM. ON THIS CARD FUNCTIONS 3, 4 AND 5 DO NOTHING, BECAUSE THE BIOS'S DEVICES DO NOTHING.
```

#### 0 Reset {0 BOOT}

Function 0 is a reset: a warm boot. It does not return.

```panel
FUNCTION 0 IS A RESET: A WARM BOOT. CALL IT WITH C=00. IT DOES NOT RETURN.
```

#### 1 Console in {1 IN}

Function 1 returns a character from the console in A, echoed. It handles
Ctrl-S, Ctrl-P and Ctrl-C.

```panel
FUNCTION 1 RETURNS A CHARACTER FROM THE CONSOLE IN A, AND ECHOES IT. CALL IT WITH C=01. IT HANDLES CTRL-S, CTRL-P AND CTRL-C.
```

#### 2 Console out {2 OUT}

Function 2 writes the character in E to the console. It handles Ctrl-S,
Ctrl-P and Ctrl-C.

```panel
FUNCTION 2 WRITES THE CHARACTER IN E TO THE CONSOLE. CALL IT WITH C=02. IT HANDLES CTRL-S, CTRL-P AND CTRL-C.
```

#### 3 Reader in {3 RDR}

Function 3 returns a character from the reader in A. On this card it
does nothing, because the BIOS's devices do nothing (GO 623-637).

```panel
FUNCTION 3 RETURNS A CHARACTER FROM THE READER IN A. CALL IT WITH C=03. ON THIS CARD IT DOES NOTHING, BECAUSE THE BIOS'S DEVICES DO NOTHING.
```

#### 4 Punch out {4 PUN}

Function 4 sends the character in E to the punch. On this card it does
nothing, because the BIOS's devices do nothing (GO 623-637).

```panel
FUNCTION 4 SENDS THE CHARACTER IN E TO THE PUNCH. CALL IT WITH C=04. ON THIS CARD IT DOES NOTHING, BECAUSE THE BIOS'S DEVICES DO NOTHING.
```

#### 5 List out {5 LST}

Function 5 sends the character in E to the list device. On this card it
does nothing, because the BIOS's devices do nothing (GO 623-637).

```panel
FUNCTION 5 SENDS THE CHARACTER IN E TO THE LIST DEVICE. CALL IT WITH C=05. ON THIS CARD IT DOES NOTHING, BECAUSE THE BIOS'S DEVICES DO NOTHING.
```

#### 6 Direct console {6 IO}

Function 6 is direct console I/O. With E = FF it reads: A is the
character, or 0 if there is none. With any other E, E is written. It
handles none of Ctrl-S, Ctrl-P and Ctrl-C.

```panel
FUNCTION 6 IS DIRECT CONSOLE INPUT AND OUTPUT. CALL IT WITH C=06. WITH E=FF IT READS: A RETURNS THE CHARACTER, OR 0 IF THERE IS NONE. WITH ANY OTHER E, THE CHARACTER IN E IS WRITTEN.
CTRL-S, CTRL-P AND CTRL-C ARE NOT HANDLED BY FUNCTION 6.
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
FUNCTION 7 RETURNS THE IOBYTE IN A. CALL IT WITH C=07. THE BIOS ON THIS CARD IGNORES THE IOBYTE.
```

#### 8 Set IOBYTE {8 SET}

Function 8 sets the IOBYTE from E. The BIOS here ignores the IOBYTE (see
BIOS › Console).

```panel
FUNCTION 8 SETS THE IOBYTE FROM E. CALL IT WITH C=08. THE BIOS ON THIS CARD IGNORES THE IOBYTE.
```

#### 9 Print string {9 STR}

Function 9 prints the text DE points to, which ends in `$`. It handles
Ctrl-S, Ctrl-P and Ctrl-C.

```panel
FUNCTION 9 PRINTS THE TEXT THAT DE POINTS TO, WHICH ENDS IN A DOLLAR SIGN. CALL IT WITH C=09. IT HANDLES CTRL-S, CTRL-P AND CTRL-C.
```

#### 10 Read line {10 BUF}

Function 10 reads a line into the buffer DE points to: byte 0 is its
size, byte 1 gets the count, and the text starts at byte 2. It handles
Ctrl-S, Ctrl-P and Ctrl-C.

```panel
FUNCTION 10 READS A LINE INTO THE BUFFER THAT DE POINTS TO. CALL IT WITH C=0A. IT HANDLES CTRL-S, CTRL-P AND CTRL-C.
BYTE 0 OF THE BUFFER IS ITS SIZE, BYTE 1 GETS THE COUNT, AND THE TEXT STARTS AT BYTE 2.
```

#### 11 Console status {11 RDY}

Function 11 returns A = 00 if no key is waiting, else non-zero (01 in
DR's BDOS).

```panel
FUNCTION 11 RETURNS THE CONSOLE STATUS IN A: 00 IF NO KEY IS WAITING, AND NON-ZERO IF ONE IS. CALL IT WITH C=0B. DIGITAL RESEARCH'S BDOS RETURNS 01 FOR A KEY.
```

#### 12 Version {12 ID}

Function 12 returns the version, HL = 0022; A = L, so A is 22.

```panel
FUNCTION 12 RETURNS THE CP/M VERSION IN HL, WHICH IS 0022. CALL IT WITH C=0C. A EQUALS L, SO A IS 22.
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
FUNCTION 13 RESETS THE DISKS. CALL IT WITH C=0D. ALL DRIVES BECOME READ/WRITE, DRIVE A IS SELECTED, AND THE DMA ADDRESS IS 0080.
```

#### 14 Select drive {14 SEL}

Function 14 selects the drive in E, 0-15; 0 is A.

```panel
FUNCTION 14 SELECTS THE DRIVE IN E, 0-15, WHERE 0 IS A. CALL IT WITH C=0E.
```

#### 15 Open {15 OPN}

Function 15 opens the file of the FCB at DE. A = 0-3, or FF if it is not
found.

```panel
FUNCTION 15 OPENS THE FILE OF THE FCB THAT DE POINTS TO. CALL IT WITH C=0F. A RETURNS 0-3, OR FF IF THE FILE IS NOT FOUND.
SET EX AND S2 IN THE FCB TO 0 BEFORE OPENING, AND SET CR TO 0 AFTER OPENING.
```

#### 16 Close {16 CLS}

Function 16 closes the file of the FCB at DE. A = FF on error.

```panel
FUNCTION 16 CLOSES THE FILE OF THE FCB THAT DE POINTS TO. CALL IT WITH C=10. A RETURNS FF ON AN ERROR.
```

#### 17 Search first {17 1ST}

Function 17 searches for the first entry that matches the FCB at DE,
where `?` matches anything. A = 0-3, and the entry is at DMA + 32 × A;
FF if there is none.

```panel
FUNCTION 17 SEARCHES FOR THE FIRST DIRECTORY ENTRY THAT MATCHES THE FCB THAT DE POINTS TO. A QUESTION MARK IN THE FCB MATCHES ANYTHING. CALL IT WITH C=11.
A RETURNS 0-3, AND THE ENTRY IS AT THE DMA ADDRESS PLUS 32 TIMES A. A RETURNS FF IF THERE IS NO MATCH.
```

#### 18 Search next {18 2ND}

Function 18 searches for the next entry. It takes no argument, and its
result is as function 17's.

```panel
FUNCTION 18 SEARCHES FOR THE NEXT MATCHING ENTRY. CALL IT WITH C=12. IT TAKES NO ARGUMENT, AND ITS RESULT IS THE SAME AS FUNCTION 17'S.
```

#### 19 Delete {19 DEL}

Function 19 deletes the file of the FCB at DE. A = FF if there is none.

```panel
FUNCTION 19 DELETES THE FILE OF THE FCB THAT DE POINTS TO. CALL IT WITH C=13. A RETURNS FF IF THERE IS NO SUCH FILE.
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
FUNCTION 20 READS THE NEXT RECORD OF THE FILE OF THE FCB THAT DE POINTS TO. CALL IT WITH C=14. A RETURNS 0, OR NON-ZERO AT THE END OF THE FILE.
```

#### 21 Write next {21 PUT}

Function 21 writes the next record of the file of the FCB at DE. A = 0,
or non-zero if the disk is full.

```panel
FUNCTION 21 WRITES THE NEXT RECORD OF THE FILE OF THE FCB THAT DE POINTS TO. CALL IT WITH C=15. A RETURNS 0, OR NON-ZERO IF THE DISK IS FULL.
```

#### 22 Make {22 CRE}

Function 22 makes the file of the FCB at DE. A = FF if the directory is
full.

```panel
FUNCTION 22 CREATES THE FILE OF THE FCB THAT DE POINTS TO. CALL IT WITH C=16. A RETURNS FF IF THE DIRECTORY IS FULL.
```

#### 23 Rename {23 REN}

Function 23 renames the file of the FCB at DE to the new name at FCB +
16. A = FF if it is not found.

```panel
FUNCTION 23 RENAMES THE FILE OF THE FCB THAT DE POINTS TO. THE NEW NAME IS AT THE FCB PLUS 16. CALL IT WITH C=17. A RETURNS FF IF THE FILE IS NOT FOUND.
```

#### 24 Logged drives {24 LOG}

Function 24 returns the logged drives in HL, a bit per drive, bit 0 = A.

```panel
FUNCTION 24 RETURNS THE LOGGED DRIVES IN HL, ONE BIT FOR EACH DRIVE, WITH BIT 0 FOR DRIVE A. CALL IT WITH C=18.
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
FUNCTION 25 RETURNS THE CURRENT DRIVE IN A, 0-15, WHERE 0 IS A. CALL IT WITH C=19.
```

#### 26 Set DMA {26 DMA}

Function 26 sets the DMA address to DE, the address of a 128-byte
buffer.

```panel
FUNCTION 26 SETS THE DMA ADDRESS TO DE, THE ADDRESS OF A 128 BYTE BUFFER. CALL IT WITH C=1A. THE DMA ADDRESS IS 0080 UNTIL A PROGRAM CHANGES IT.
```

#### 27 Allocation vector {27 ALC}

Function 27 returns the address of the allocation vector in HL. Drive
A's is at FA00 (see Disk tables › DPH).

```panel
FUNCTION 27 RETURNS THE ADDRESS OF THE ALLOCATION VECTOR IN HL. CALL IT WITH C=1B. ON THIS CARD DRIVE A'S IS AT FA00.
```

#### 28 Write-protect drive {28 PRO}

Function 28 write-protects: the current drive becomes read-only.

```panel
FUNCTION 28 WRITE-PROTECTS THE CURRENT DRIVE, WHICH BECOMES READ-ONLY. CALL IT WITH C=1C.
```

#### 29 Read-only drives {29 RO}

Function 29 returns the read-only drives in HL, a bit per drive.

```panel
FUNCTION 29 RETURNS THE READ-ONLY DRIVES IN HL, ONE BIT FOR EACH DRIVE. CALL IT WITH C=1D.
```

#### 30 Set attributes {30 ATT}

Function 30 sets the attributes of the file of the FCB at DE, which has
bit 7 of the type bytes set as wanted. A = FF if it is not found.

```panel
FUNCTION 30 SETS THE ATTRIBUTES OF THE FILE OF THE FCB THAT DE POINTS TO. FIRST SET BIT 7 OF THE TYPE BYTES IN THE FCB AS WANTED: T1 FOR READ-ONLY AND T2 FOR A SYSTEM FILE. CALL IT WITH C=1E. A RETURNS FF IF THE FILE IS NOT FOUND.
```

#### 31 DPB address {31 DPB}

Function 31 returns the address of the current drive's DPB in HL.

```panel
FUNCTION 31 RETURNS THE ADDRESS OF THE CURRENT DRIVE'S DPB IN HL. CALL IT WITH C=1F.
```

#### 32 User number {32 USR}

Function 32 gets the user number with E = FF, or sets it with E = 0-15.
A = user number.

```panel
FUNCTION 32 GETS OR SETS THE USER NUMBER. CALL IT WITH C=20. WITH E=FF IT GETS THE USER NUMBER, AND WITH E=0-15 IT SETS IT. A RETURNS THE USER NUMBER.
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
FUNCTION 33 READS THE RECORD WHOSE NUMBER IS IN R0-R2 OF THE FCB THAT DE POINTS TO. CALL IT WITH C=21. A RETURNS 0, OR ONE OF THE RANDOM ERROR CODES.
```

#### 34 Write random {34 PUT}

Function 34 writes the record whose number is in r0-r2 of the FCB at DE.
A = 0, or an error code (see Random errors).

```panel
FUNCTION 34 WRITES THE RECORD WHOSE NUMBER IS IN R0-R2 OF THE FCB THAT DE POINTS TO. CALL IT WITH C=22. A RETURNS 0, OR ONE OF THE RANDOM ERROR CODES.
```

#### 35 File size {35 LEN}

Function 35 puts the size in records of the file of the FCB at DE into
r0-r2.

```panel
FUNCTION 35 PUTS THE SIZE OF THE FILE, IN RECORDS, INTO R0-R2 OF THE FCB THAT DE POINTS TO. CALL IT WITH C=23.
```

#### 36 Set random record {36 POS}

Function 36 sets r0-r2 of the FCB at DE to the sequential position.

```panel
FUNCTION 36 SETS R0-R2 OF THE FCB THAT DE POINTS TO, FROM THE FILE'S SEQUENTIAL POSITION. CALL IT WITH C=24.
```

#### 37 Reset drives {37 RES}

Function 37 resets the drives whose bits are set in DE, a bit per drive.
A = 0.

```panel
FUNCTION 37 RESETS THE DRIVES WHOSE BITS ARE SET IN DE, ONE BIT FOR EACH DRIVE. CALL IT WITH C=25. A RETURNS 0.
```

#### 40 Write random, zero fill {40 FIL}

Function 40 writes a random record with zero fill; its argument and
result are as function 34's.

```panel
FUNCTION 40 WRITES A RANDOM RECORD WITH ZERO FILL. CALL IT WITH C=28. ITS ARGUMENT AND RESULT ARE THE SAME AS FUNCTION 34'S.
```

#### Random errors {ERRORS}

Random errors: 1 reading data never written, 2 disk full (write),
3 cannot close the extent,
4 seek to an extent never written, 5 directory full, 6 past the end of
the disk.

```panel
RANDOM ERROR CODES ARE RETURNED IN A BY FUNCTIONS 33, 34 AND 40.
1 READ DATA NEVER WRITTEN
2 DISK FULL, ON A WRITE
3 CANNOT CLOSE THE EXTENT
4 EXTENT NEVER WRITTEN
5 DIRECTORY FULL
6 PAST THE END OF THE DISK
```

## FCB {FCB}

A file control block is how a program names a file to the BDOS and
keeps its place in it. It is 33 bytes for sequential access and 36 for
random access. Do not confuse it with the firmware's own 32-byte file
blocks for SD files (ASM 7168-7177).

```panel
A FILE CONTROL BLOCK, OR FCB, IS HOW A PROGRAM NAMES A FILE TO THE BDOS AND KEEPS ITS PLACE IN IT. IT IS 33 BYTES FOR SEQUENTIAL ACCESS AND 36 FOR RANDOM ACCESS.
DO NOT CONFUSE IT WITH THE ROM'S OWN 32 BYTE FILE BLOCKS FOR SD FILES.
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
DR, THE FIRST BYTE OF AN FCB, IS THE DRIVE: 0 IS THE CURRENT DRIVE, 1 IS A, AND SO ON UP TO 16 FOR P. THE NAME IS IN CAPITALS, PADDED WITH SPACES. BIT 7 OF T1 MEANS READ-ONLY, AND BIT 7 OF T2 MEANS A SYSTEM FILE.
SET EX AT 12 AND S2 AT 14 TO 0 BEFORE OPENING A FILE, AND SET CR AT 32 TO 0 AFTER OPENING. R0-R2 ARE THE RANDOM RECORD NUMBER, WITH R0 THE LOW BYTE AND R2 FOR OVERFLOW. BYTES 16-31 HOLD THE BLOCKS OF THIS EXTENT, FOR THE BDOS.
0 DR, DRIVE
1-8 F1-F8, NAME
9-11 T1-T3, TYPE
12 EX, EXTENT
15 RC, RECORDS USED
32 CR, NEXT RECORD
33-35 R0-R2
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
THE CCP FILLS THE FCB AT 005C FROM THE FIRST ARGUMENT OF THE COMMAND AND THE ONE AT 006C FROM THE SECOND: DRIVE, NAME AND TYPE, WITH QUESTION MARKS IN PLACE OF A STAR.
SECOND FCB FIRST: THE ONE AT 006C LIES INSIDE THE FIRST ONE'S BLOCK AREA, SO COPY IT BEFORE OPENING THE FIRST.
0080 GETS THE COMMAND TAIL: A COUNT, THEN THE TEXT IN CAPITALS, STARTING WITH A SPACE. 0080 IS ALSO THE DMA ADDRESS UNTIL THE PROGRAM CHANGES IT.
```

### Records {RECS}

Files are read and written 128 bytes at a time. An extent is 128 records,
16K; a file has as many directory entries as it needs extents (more
than one extent per entry on large disks). For random access, put the
record number in r0-r1 and use function 33 or 34; function 36 turns the
sequential position into a random one. The file's length is in records;
text files end at the first Ctrl-Z (1A).

```panel
FILES ARE READ AND WRITTEN 128 BYTES AT A TIME, AND A FILE'S LENGTH IS IN RECORDS. TEXT FILES END AT THE FIRST CTRL-Z, 1A.
AN EXTENT IS 128 RECORDS, 16K. A FILE HAS AS MANY DIRECTORY ENTRIES AS IT NEEDS EXTENTS, THOUGH ON LARGE DISKS ONE ENTRY HOLDS MORE THAN ONE EXTENT.
FOR RANDOM ACCESS, PUT THE RECORD NUMBER IN R0-R1 AND USE FUNCTION 33 OR 34. FUNCTION 36 TURNS THE SEQUENTIAL POSITION INTO A RANDOM ONE.
```

### Directory {DIR}

Each directory entry is 32 bytes, four to a record. Byte 0 is the user
number 0-15, or E5 for an empty entry; bytes 1-15 are as in the FCB; the
last sixteen hold the block numbers, one byte each when DSM is 255 or
less, else two. Function 17 and 18 return the entry in
the DMA buffer.

```panel
EACH DIRECTORY ENTRY IS 32 BYTES, FOUR TO A RECORD. BYTE 0 IS THE USER NUMBER, 0-15, OR E5 FOR AN EMPTY ENTRY. BYTES 1-15 ARE AS IN THE FCB.
THE LAST SIXTEEN BYTES HOLD THE BLOCK NUMBERS, ONE BYTE EACH WHEN DSM IS 255 OR LESS, AND TWO BYTES EACH OTHERWISE. FUNCTIONS 17 AND 18 RETURN THE ENTRY IN THE DMA BUFFER.
```

## Disk tables {DPB}

For each drive the BIOS keeps a disk parameter header (DPH), and the
DPH points to a disk parameter block (DPB) that describes the format.

```panel
FOR EACH DRIVE THE BIOS KEEPS A DISK PARAMETER HEADER, THE DPH, AND THE DPH POINTS TO A DISK PARAMETER BLOCK, THE DPB, THAT DESCRIBES THE FORMAT.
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
THE FOUR DPHS ARE AT EE33, EE43, EE53 AND EE63, FOR DRIVES A TO D. THE WORD AT +0 IS THE SECTOR TRANSLATE TABLE, WHICH IS 0 HERE FOR NONE. THE THREE WORDS AT +2 TO +7 ARE FOR THE BDOS. THE DIRECTORY BUFFER AT +8 IS F980 FOR EVERY DRIVE.
DPB POINTERS AT +10 ARE EE73, EE82, EEA0 AND EE91 FOR A TO D. THE DPBS FOR C AND D ARE IN THE OPPOSITE ORDER IN MEMORY, BUT EACH DPH POINTS AT ITS OWN.
CHECK VECTORS AT +12 ARE FA1F, FA4E, FA7D AND FAAC FOR A TO D. ALLOCATION VECTORS AT +14 ARE FA00, FA2F, FA5E AND FA8D.
+8 DIRECTORY BUFFER
+10 DPB
+12 CHECK VECTOR
+14 ALLOCATION VECTOR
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

The default DPB is the 8-inch single-sided single-density format, 77
tracks of 26 records, 256,256 bytes (GO 402-445, 902).

```panel
THE DPB DESCRIBES A DRIVE'S FORMAT. THE FOUR DPBS ARE AT EE73 FOR DRIVE A, EE82 FOR B, EEA0 FOR C AND EE91 FOR D.
THE DEFAULT DPB IS THE 8 INCH SINGLE SIDED SINGLE DENSITY FORMAT: 77 TRACKS OF 26 RECORDS, 256256 BYTES. THAT IS 243 BLOCKS OF 1K, TWO OF THEM THE DIRECTORY, SO 241K FOR FILES. THE LOADER REPLACES IT WITH THE LINE OF THE TEXT FILE CPMDISKS THAT MATCHES EACH FILE'S SIZE.
```

#### Size fields {SIZE}

SPT, at offset 0, is the 128-byte records per track. BSH at 2 is the
block shift, 3 for 1K blocks, and BLM at 3 the block mask. EXM at 4 is
the extent mask, and DSM at 5 the blocks on the disk, less 1 (GO 402-445).

```panel
SPT AT OFFSET 0 IS THE NUMBER OF 128 BYTE RECORDS ON A TRACK. DSM AT 5 IS THE NUMBER OF BLOCKS ON THE DISK, LESS 1. EXM AT 4 IS THE EXTENT MASK.
BSH AT 2 IS THE BLOCK SHIFT: A BLOCK IS 128 BYTES TIMES 2 TO THE POWER BSH, SO 3 GIVES 1K BLOCKS. BLM AT 3 IS THE BLOCK MASK, WHICH IS 2 TO THE POWER BSH, LESS 1.
DEFAULTS BELOW ARE IN DECIMAL.
0 SPT, DEFAULT 26
2 BSH, DEFAULT 3
3 BLM, DEFAULT 7
4 EXM, DEFAULT 0
5 DSM, DEFAULT 242
```

#### Directory fields {DIR}

DRM, at offset 7, is the directory entries, less 1. AL0 and AL1 at 9
have one bit for each block the directory takes. CKS at 11 is the
directory check bytes, and OFF at 13 the reserved tracks before the
directory (GO 402-445).

```panel
DRM AT OFFSET 7 IS THE NUMBER OF DIRECTORY ENTRIES, LESS 1. AL0 AND AL1 AT 9 HAVE ONE BIT FOR EACH BLOCK THE DIRECTORY TAKES, AND THE DEFAULT, C0 00, IS 2 BLOCKS.
CKS AT 11 IS THE NUMBER OF DIRECTORY CHECK BYTES, AND OFF AT 13 IS THE NUMBER OF RESERVED TRACKS BEFORE THE DIRECTORY.
DEFAULTS BELOW ARE IN DECIMAL, BUT AL0 AND AL1 ARE IN HEX.
7 DRM, DEFAULT 63
9 AL0 AL1, DEFAULT C0 00
11 CKS, DEFAULT 16
13 OFF, DEFAULT 2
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
THE TEXT FILE CPMDISKS KNOWS 13 DISK SIZES, AND THE LOADER MATCHES EACH DISK FILE TO ONE BY ITS SIZE IN BYTES. THE DISK FILES ON THE CARD AS SHIPPED ARE ALL THE 250K SIZE.
THE LARGEST, CALLED VERY BIG DISK, IS 8519680 BYTES.
```

#### 3.5 and 5 inch {5 INCH}

The 3.5-inch and 5-inch sizes, by file size: 1,474,560 for 1.44M;
1,228,800 for 1.2M, and 512,512 under the same description; 327,680 for
320K; 368,640 for 360K; 409,600 for 400K; and 184,320 for 180K
(DISKS 5-17).

```panel
FILE SIZES IN BYTES OF THE 3 AND A HALF INCH AND 5 INCH FORMATS. THE 1440K ONE IS THE 3 AND A HALF INCH SIZE. THE SIZE 512512 HAS THE SAME DESCRIPTION AS THE 1200K SIZE, THOUGH ITS SIZE AND PARAMETERS DIFFER.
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
FILE SIZES IN BYTES OF THE 8 INCH FORMATS. THE 250K SIZE IS THE DEFAULT.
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
KEEP TO 250K DISK IMAGES, OR FIRST ENLARGE THE VECTORS IN THE BIOS FOR THE LARGEST FORMAT IN USE. THE BIOS SETS ASIDE 31 BYTES OF ALLOCATION VECTOR AND 16 OF CHECK VECTOR FOR EACH DRIVE, WHICH IS EXACTLY WHAT THE 250K FORMAT NEEDS.
THE BDOS NEEDS DSM DIVIDED BY 8, PLUS 1, BYTES OF ALLOCATION VECTOR AND CKS BYTES OF CHECK VECTOR. EVERY OTHER FORMAT IN CPMDISKS HAS A CKS OF 64, AND SOME NEED MORE ALLOCATION VECTOR TOO: THE 1440K ONE NEEDS 45 BYTES.
WITH A BIGGER FORMAT A DRIVE'S VECTORS RUN INTO THE NEXT DRIVE'S, AND DRIVE D'S RUN INTO THE BIOS'S VARIABLES.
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
A CP/M PROGRAM IS ASSEMBLED TO RUN AT 0100 AND SAVED AS A COM FILE. THIS ONE PRINTS A LINE THROUGH THE BDOS AND RETURNS TO THE CCP, WHOSE STACK IT IS ON.
LOAD DE WITH THE ADDRESS OF THE TEXT, WHICH MUST END IN A DOLLAR SIGN, AND C WITH 9, THE PRINT STRING FUNCTION. THEN CALL 0005 AND RETURN.
ORG 0100
LD DE,TEXT
LD C,9
CALL 0005
RET
```
