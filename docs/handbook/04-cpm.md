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
61K CP/M
4 DISKS
 ON SD CARD
BIOS EE00
BDOS 0005
```

## Booting {BOOT}

The firmware's auto boot, or the S menu, loads `Z80MC_GO.HEX` from the
SD card and runs it at F400. That is the CP/M loader; it sets up the four
disk files, then jumps into the BIOS's cold boot (ASM 866-875; GO 21-25;
MAN p.20).

```panel
Z80MC_GO
 AT F400
CPMDISKS
C = BOOT
```

### Loader {LOADER}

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
READ DISKS
OPEN A-D
MATCH SIZE
 SET DPB
10 DOTS
 THEN BOOT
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
1-4 DISK
 FILE NAME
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
LINE 1-4
 >NAME EXT
THEN SIZE
 + DPB HEX
LOW BYTE
 FIRST
```

### Cold boot {CBOOT}

`CBOOT`, at EEAF and reached through the first entry of the BIOS, sets
the stack to F940, prints "Z80MC 61K CP/M 2.2", sets the IOBYTE and the
current drive to 0, and falls into the warm boot (GO 373, 477-486;
CONST 13; MAN p.21).

```panel
EE00 CBOOT
61K CP/M
IOBYTE = 0
DRIVE A
```

### Warm boot {RELOAD}

`WBOOT` prints "WBOOT", switches the low 32K to RAM, and reads the CCP
and BDOS again from drive A: 44 records of 128 bytes, records 1 to 44 of
the file, into D800-EDFF (GO 490-519, 349-353). It then sets the DMA
address to 0080, writes `JP EE03` at 0000 and `JP E006` at 0005, clears
the IOBYTE, and enters the CCP with the drive in C (GO 523-540). Record
0 is a boot record the BIOS never reads; the BIOS itself is not reloaded
from the disk, so a damaged BIOS needs a reset (MAN p.20).

```panel
EE03 WBOOT
READ 44 REC
 TO D800
0000 JP EE03
0005 JP E006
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
F+E MONITOR
F+0 MONITOR
RESET LINE
 PRESS M
```

## Memory {ADDR}

CP/M has the whole 64K as RAM. The loader selects RAM in place of the
EPROM for 0000-7FFF, and CP/M runs in bank 0 of the SIO RAM (GO 977-982;
MAN p.18).

```panel
ALL RAM
BANK 0
TPA 0100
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
E006 BDOS
EE00 BIOS
F900 STACKS
FA00 ALV
FB00 SYS RAM
```

### TPA {TPA}

A program loads at 0100 and may use memory up to D7FF with the CCP left
in place, or up to E005 if it does not mind the CCP being reloaded. The
address at 0006, E006 here, is the BDOS entry and so the first byte it
must keep; read it rather than assume it (GO 530-531).

A program that keeps the CCP can end with `RET` on the CCP's stack. One
that overwrote it ends with `JP 0000`, a warm boot, which reloads the
CCP and BDOS.

```panel
0100-D7FF
 54K
TO E005 IF
 CCP GOES
(0006) TOP
JP 0 = END
```

### Page zero {PAGE 0}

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
 KEEP IT
005C FCB
0080 BUFFER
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
PORT C1 CC
PORT 40
 BIT7 = 1
```

## BIOS {BIOS}

The BIOS is at EE00 (GO 351, 364). Programs normally go through the
BDOS; the BIOS can be called directly through its jump table, whose
address is the word at 0001 less 3.

```panel
EE00 TABLE
(0001)-3
17 ENTRIES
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
EE06 CONST
EE09 CONIN
EE0C CONOUT
EE0F LIST
EE18 HOME
EE1B SELDSK
EE1E SETTRK
EE21 SETSEC
EE24 SETDMA
EE27 READ
EE2A WRITE
EE30 SECTRN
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
CONSOLE
 = FIRMWARE
BIT + ACE
LIST
PUNCH
READER
 NOTHING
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
FILE = DISK
REC = TRK X
 SPT + SEC
4 REC
 = 1 SECTOR
WRITE-BACK
 ON NEXT
 READ
```

### BIOS RAM {DATA}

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
F940 STACK
F980 DIRBUF
FAEC TRACK
FAEE SECTOR
FAF2 DMA
FAF6 RECORD
```

### Calling the ROM {F119}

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
DW 00NN
SP 8000+
DATA 8000+
FFD9 STATE
```

## BDOS {BDOS}

The BDOS gives a program the console, the disks and files, in a way that
is the same on every CP/M 2.2 machine.

```panel
LD C,FN
LD DE,ARG
CALL 0005
```

### Calling {CALL}

Put the function number in C and its argument in E or DE, then
`CALL 0005`. A byte result comes back in A, a word in HL; the BDOS also
copies them so that A = L and B = H. No other register is kept: save
what you need first. The BDOS uses its own stack for most calls, but a
program's stack still needs room for the call itself and about eight
levels more.

```panel
C = FUNCTION
E/DE = ARG
A/HL BACK
A = L
B = H
SAVE REGS
```

### 0-12 Console {0-12}

| C | Function | Argument | Result |
|---|---|---|---|
| 0 | reset: warm boot | | does not return |
| 1 | console in | | A = character, echoed |
| 2 | console out | E = character | |
| 3 | reader in | | A = character |
| 4 | punch out | E = character | |
| 5 | list out | E = character | |
| 6 | direct console | E = FF to read, else E is written | A = character, or 0 if none |
| 7 | get IOBYTE | | A = IOBYTE |
| 8 | set IOBYTE | E = IOBYTE | |
| 9 | print string | DE = text ending in `$` | |
| 10 | read line | DE = buffer: byte 0 = size, byte 1 gets the count, text from byte 2 | |
| 11 | console status | | A = 00 if no key is waiting, else non-zero (01 in DR's BDOS) |
| 12 | version | | HL = 0022 |

Functions 1, 2, 9 and 10 handle Ctrl-S, Ctrl-P and Ctrl-C; function 6
handles none of them. On this card 3, 4 and 5 do nothing, because the
BIOS's devices do nothing (GO 623-637).

```panel
0 BOOT
1 CON IN
2 CON OUT
6 DIRECT
9 PRINT $
10 LINE IN
11 STATUS
12 VERSION
```

### 13-24 Files {13-24}

| C | Function | Argument | Result |
|---|---|---|---|
| 13 | reset disks | | all drives read/write; A selected; DMA 0080 |
| 14 | select drive | E = 0-15 | |
| 15 | open | DE = FCB | A = 0-3, or FF if not found |
| 16 | close | DE = FCB | A = FF on error |
| 17 | search first | DE = FCB, `?` matches anything | A = 0-3, the entry at DMA + 32 × A; FF if none |
| 18 | search next | | as 17 |
| 19 | delete | DE = FCB | A = FF if none |
| 20 | read next | DE = FCB | A = 0, or non-zero at end of file |
| 21 | write next | DE = FCB | A = 0, or non-zero if the disk is full |
| 22 | make | DE = FCB | A = FF if the directory is full |
| 23 | rename | DE = FCB, new name at FCB + 16 | A = FF if not found |
| 24 | logged drives | | HL = bit per drive, bit 0 = A |

```panel
13 RESET
14 DRIVE
15 OPEN
16 CLOSE
17 FIRST
18 NEXT
19 DELETE
20 READ
21 WRITE
22 MAKE
23 RENAME
24 LOGIN
```

### 25-40 More {25-40}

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
| 33 | read random | DE = FCB with r0-r2 set | A = 0, or an error code |
| 34 | write random | DE = FCB with r0-r2 set | A = 0, or an error code |
| 35 | file size | DE = FCB | r0-r2 = size in records |
| 36 | set random record | DE = FCB | r0-r2 = the sequential position |
| 37 | reset drives | DE = bit per drive | A = 0 |
| 40 | write random, zero fill | as 34 | as 34 |

Random errors: 1 reading data never written, 2 disk full (write),
3 cannot close the extent,
4 seek to an extent never written, 5 directory full, 6 past the end of
the disk.

```panel
25 GET DRV
26 SET DMA
31 DPB
32 USER
33 RND READ
34 RND WRITE
35 SIZE
36 SET RND
37 RESET DRV
40 RND ZERO
```

## FCB {FCB}

A file control block is how a program names a file to the BDOS and
keeps its place in it. It is 33 bytes for sequential access and 36 for
random access. Do not confuse it with the firmware's own 32-byte file
blocks for SD files (ASM 7168-7177).

```panel
33 BYTES
36 RANDOM
DE = FCB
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
15 RC
32 CR
33-35 R0-R2
```

### Defaults {5C 80}

The CCP fills the FCB at 005C from the first argument of the command and
the one at 006C from the second, drive and name and type, with `?` for
`*`. The second sits inside the first's block area, so copy it before
opening the first. The command tail goes to 0080: a count, then the
text in capitals, starting with a space. 0080 is also the DMA address
until the program changes it.

```panel
005C ARG 1
006C ARG 2
 COPY FIRST
0080 TAIL
 = DMA
```

### Records {RECS}

Files are read and written 128 bytes at a time. An extent is 128 records,
16K; a file has as many directory entries as it needs extents (more
than one extent per entry on large disks). For random access, put the
record number in r0-r1 and use function 33 or 34; function 36 turns the
sequential position into a random one. The file's length is in records;
text files end at the first Ctrl-Z (1A).

```panel
128 BYTES
EXTENT 16K
R0 R1
 RECORD
EOF = 1A
```

### Directory {DIR}

Each directory entry is 32 bytes, four to a record. Byte 0 is the user
number 0-15, or E5 for an empty entry; bytes 1-15 are as in the FCB; the
last sixteen hold the block numbers, one byte each when DSM is 255 or
less, else two. Function 17 and 18 return the entry in
the DMA buffer.

```panel
32 BYTES
4 PER REC
0 = USER
E5 = FREE
16 BLOCKS
```

## Disk tables {DPB}

For each drive the BIOS keeps a disk parameter header (DPH), and the
DPH points to a disk parameter block (DPB) that describes the format.

```panel
SELDSK
 HL = DPH
DPH -> DPB
```

### DPH {DPH}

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
EE33 A
EE43 B
EE53 C
EE63 D
+10 DPB
+14 ALV
```

### DPB {DPB}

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
SPT 26
BSH 3 1K
DSM 242
DRM 63
CKS 16
OFF 2
256256
 BYTES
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
250K 8 INCH
 256256
1.44M 3.5
1.2M 5 INCH
8M BIG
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
ALV 31
CSV 16
250K FITS
BIGGER
 OVERRUNS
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
TEXT .. $
```
