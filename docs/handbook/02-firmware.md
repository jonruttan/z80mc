# Firmware v1.5 {SYS15}

The EPROM holds Josh Bensadon's monitor, version 1.5 of July 23, 2017,
for the Z80 Membership Card with the micro-SD board (ASM 1-5, 51; MAN
p.13). It has two monitors: one in the interrupt handler, worked from the
keypad and display, which keeps running while your program runs; and one
for a serial terminal, which stops while your program runs (MAN p.7). It
also has a table of entry points your program can call, a loader for
HEX files from the SD card, and Dave Dunfield's BASIC.

This repository also builds v1.5.1, which is v1.5 with two changes; see
Versions.

```panel
JULY 2017
2 MONITORS
BASIC
```

## Start-up {START}

Every reset, of whatever type, enters at 0000 and runs the same start-up
code. It saves the registers, finds the boards, decides why it was
reset, and then shows the reason with a count of how many times it has
happened (ASM 420-817; MAN p.12).

```panel
AT 0000
ALL RESETS
SHOWS WHY
```

### What it does {STEPS}

<!-- ops: a0000 -->

1. `DI`, `JP 0100` (ASM 359-362). The code at 0100 sets interrupt mode 1,
   puts the ACE in reset, and saves every register, including the
   alternate set, I and R, into FF96-FFAF (ASM 422-462). The PC it saves
   is the word on top of the stack, which is the right PC only when the
   reset came from an RST 0 or from the interrupt handler (MAN p.12).
2. It tests for the front panel and the SIO board and stores the result
   in `HW_LIST` (ASM 488-539).
3. It checks the RAM signature at FF78 to tell a cold start from a warm
   one, and works out the cause (ASM 559-668).
4. It clears FFD4-FFFF, sets up the display, keypad and interrupt
   variables, copies its interrupt dispatch code to FB2A, and enables
   interrupts (ASM 677-760, 6979-6983).
5. It shows the cause on the display. On the console it prints the
   cause, then the version after a cold start, or the count and the
   registers after any other (ASM 712-739, 783-817).
6. On a cold start or a hard reset it offers to boot from the SD card;
   otherwise it goes to the terminal's main menu (ASM 842-875).

```panel
DI
JP 0100
IM 1
ACE RESET
SAVE REGS
FIND BOARDS
ZERO FFD4 UP
EI
```

### Cold or warm {COLD}

<!-- ops: aFF78 -->

Eight bytes at FF78-FF7F hold a signature: F0, E1, D2, C3, B4, A5, 96,
87, each 0F less than the one before (ASM 7264, 579-587, 774-780). When
they are wrong, as after power-up, the start is cold: the reset counters,
error counters and the ACE speed are cleared or set to their defaults,
the console is chosen from the boards found, the user interrupt hook is
pointed at a `RET`, and the saved PC and SP are set to 8000 and FAFC
(ASM 589-624, 7120, 7143). A warm start keeps all of those.

A program that overwrites FF78-FF7F makes the next reset a cold one.

```panel
FF78-7F
F0 E1 D2 C3
B4 A5 96 87
BAD=COLD
```

#### Cold start {SETS}

A cold start clears the reset counters, points the user interrupt hook
at a `RET`, and sets the saved PC and SP to 8000 and FAFC (ASM 589-624,
7120, 7143).

```panel
PC=8000
SP=FAFC
HOOK=RET
CNT=0
```

### Reset causes {CAUSES}

<!-- ops: aFF80 -->

The start-up code keeps the cause in `RC_TYPE` (FF80) and counts each
type in FF81-FF87 (ASM 559-576, 7266-7273). It tests them in this order
(ASM 626-668):

| RC_TYPE | Display | Cause | Test |
|---|---|---|---|
| 0 | `COLd 00` | power on, or the signature was overwritten | signature wrong |
| 1 | `SoFt nn` | F and E held on the keypad | flag FF DF = FE |
| 2 | `StEP nn` | one single step done | flag = D1 |
| 3 | `^C nn` | Ctrl-C on the BIT port | flag = CC |
| 4 | `HALt nn` | a HALT instruction | flag = 76 |
| 5 | `F-0 nn` | the F and 0 keys, the hardware reset | F or 0 still down |
| 6 | `RSt0 nn` | an RST 0 instruction | the byte before the saved PC is C7 |
| 7 | `Hard nn` | the reset line, or a jump to 0000 | none of the above |

(MAN p.12.) `nn` is the count for that cause. The flag is
`SOFT_RST_FLAG` at FFDF, which the interrupt handler sets before it
jumps to 0000; start-up clears it each time (ASM 4273-4283, 664-665,
677-679, 7352). The source's comment calls HALT's flag F6, but the code
uses 76 (ASM 4274, 4001, 642).

For causes 5 and 7 the saved PC is only the word that happened to be on
top of the stack (MAN p.12).

```panel
AT FF80
CNT AT FF81
5,7: PC LOST
```

#### Codes {CODES}

`RC_TYPE` at FF80 holds a number from 0 to 7 for the cause of the last
reset, and the display shows the cause with its count (ASM 559-576,
626-668; MAN p.12).

```panel
0 COLD
1 SOFT
2 STEP
3 CTRL-C
4 HALT
5 F-0
6 RST 0
7 HARD
```

#### Flag {FLAG}

<!-- ops: aFFDF -->

`SOFT_RST_FLAG` at FFDF tells the start-up code why the interrupt
handler jumped to 0000: FE for F and E, D1 for a single step, CC for
Ctrl-C, 76 for a HALT. The handler sets it and start-up clears it each
time (ASM 4273-4283, 664-665, 677-679, 7352).

```panel
FE SOFT
D1 STEP
CC CTRL-C
76 HALT
ISR SETS
START: 0
```

#### Counts {COUNTS}

<!-- ops: aFF81 aFF82 aFF83 aFF84 aFF85 aFF86 aFF87 -->

FF81-FF87 count the resets of each type (ASM 559-576, 7266-7273). The
step count is at FF82 (ASM 7268). A cold start clears them (ASM
589-624).

```panel
FF81-87
1 EACH
FF82 STEP
COLD: 0
```

### Auto boot {AUTO}

After a cold start or a hard reset (cause 0 or 7) the firmware prints
"Press M for Monitor" and a row of 30 dots. M goes to the monitor.
Otherwise, when the dots run out: with no boards at all it starts
BASIC; with the SIO board it loads and runs `Z80MC_GO.HEX` from the SD
card, which is the CP/M loader; with the front panel alone it goes
straight to the monitor without waiting (ASM 842-875; MAN p.20).

```panel
CAUSE 0,7
30 DOTS
M STOPS
NO BOARD:BASIC
SIO: Z80MC_GO
PANEL: MONITOR
```

### Breaking in {STOPS}

Ways back to the monitor from a running program (MAN p.11):

| Way | Needs | Registers |
|---|---|---|
| hold F, press E | front panel, run mode | all saved |
| Ctrl-C on the terminal | BIT port, run mode, front panel, not after an SD load | all saved |
| HALT | front panel, run mode, not after an SD load | all saved |
| RST 0 | — | all saved, PC right |
| F and 0 together | front panel | PC lost |
| JP 0000 | — | PC lost |
| the reset line | — | PC lost |

F-E, Ctrl-C and HALT are noticed by the timer interrupt, so a program
that runs with interrupts off can only be stopped with F-0 (MAN p.4,
p.11). All three work only in run mode, which G, the 4 key and the SD
loader turn on (ASM 4273-4277, 4002, 1548-1549, 5058). Ctrl-C is looked
for in the BIT port's receive buffer, so Ctrl-C typed on the ACE port
is not seen; it must be the latest byte received for ten keypad sweeps
in a row (ASM 4285-4294). The SD loader turns off the HALT test and the
Ctrl-C check, so that CP/M programs may halt and use Ctrl-C (ASM
3993-3995, 5052-5053, 5061).

For F-E, Ctrl-C and HALT, "all saved" leaves out AF' and HL', which
the interrupt handler has used by then (ASM 390-392, 3937-3958).

A program can stop itself with `RST 0` (one byte, C7) and come back to
the monitor with every register saved (ASM 359-362, 428-458, 656-662). G
then carries on after it, though it writes 0000 over the word on top of
the stack (see Go).

```panel
F-E
CTRL-C
HALT
THOSE NEED EI
LOSE AF' HL'
RST 0
F-0 NO PC
JP 0 NO PC
```

## Terminal monitor {SERIAL}

<!-- ops: a0042 -->

The terminal monitor talks to a terminal at 9600 baud, 8 data bits, no
parity, one stop bit, on whichever ports the console uses (MAN p.13).
It prompts "Main Menu >" and takes one-letter commands, upper or lower
case (ASM 940-1004). Enter or any unknown key prints the help.

```panel
9600 8N1
MAIN MENU
1 LETTER
```

### Commands {LIST}

| Key | Command |
|---|---|
| D xxxx yyyy | dump memory, a page at a time |
| C xxxx yyyy | dump without pausing |
| E xxxx | edit memory, a byte at a time |
| M xxxx yy yy ... | put bytes into memory |
| G [xxxx] | go: run at xxxx, or at the saved PC |
| W | single step one instruction |
| I xx | read port xx |
| O xx yy | write yy to port xx |
| R [rr [=xxxx]] | show or set registers |
| L | loop-back test: echo keys to the terminal and display |
| T xx yy | RAM test of pages xx to yy |
| V | version and boards |
| H | load an Intel HEX file sent as text |
| X U xxxx | XMODEM upload into memory at xxxx |
| X D xxxx cccc | XMODEM download of cccc 128-byte blocks from xxxx |
| P | ACE speed |
| 1, 2, 3 | console on BIT, ACE or both |
| Y | which port am I on |
| U | read ROM or a RAM bank at 0000-7FFF |
| S | SD card menu |
| B | BASIC |

(ASM 957-1027; MAN p.13.)

```panel
ANY CASE
ENTER: HELP
```

#### Memory and running {RUN}

The commands that show and change memory and registers, and run a
program (ASM 957-1027; MAN p.13).

```panel
D DUMP
C DUMP ALL
E EDIT
M BYTES
G GO
W STEP
R REGS
T TEST
```

#### Ports and loading {IO}

The commands for ports, for loading a program, and for the rest of the
firmware (ASM 957-1027; MAN p.13).

```panel
I IN
O OUT
H HEX
X XMODEM
S SD
B BASIC
L ECHO
V BOARDS
```

#### Console {CONSOL}

The commands that choose and report the console's port, the ACE speed,
and what is read at 0000-7FFF (ASM 957-962, 1062-1149; MAN p.17-18).

```panel
1 BIT
2 ACE
3 BOTH
Y WHICH
P SPEED
U BANK
```

#### Numbers {DIGITS}

Every number is hex. An address may be typed with any number of digits;
only the last four count, so a mistake is fixed by typing on (MAN p.14).
Esc leaves most commands.

```panel
ALL HEX
LAST 4 COUNT
ESC=END
```

### Dump and enter {D C E}

D shows sixteen bytes a line with their characters, aligned to sixteen,
and pauses at each page; C does the same without pausing (MAN p.14).
Each line of the dump begins with M, so a captured dump sent back to
the terminal as text re-enters itself through the M command, which
skips a semicolon and what follows it (MAN p.14).

E shows each byte, takes a new one, writes it and reads it back; Esc
ends it (MAN p.14).

Reads of 0000-7FFF show the ROM or RAM bank chosen with U; writes go to
the RAM bank (MAN p.18).

```panel
D AAAA BBBB
D PAUSES
C NO PAUSE
M AAAA BB BB
E AAAA
ESC=END
```

### Go {GO}

G with an address sets the saved PC to it; G alone uses the saved PC
(ASM 1521-1533). Before starting, G checks for RAM just under the saved
SP: it writes AA and then 55 to the byte two below it and reads each
back, and if one does not match it refuses with "STACK NOT IN RAM" and
`SP ERR` on the display (ASM 1535-1545, 1606-1610). Then it turns on
run mode (the run annunciator, register access to the live registers,
the Ctrl-C check), loads every register from FF96-FFAF, pushes 0000 on
the program's stack as a return address, enables interrupts and jumps
to the saved PC through a `JP` it writes at FB53 (ASM 1547-1600; LST
9449).

G puts that 0000 where the saved SP points: it sets SP two bytes above
the saved SP and pushes, so the program starts with SP at the saved SP
and 0000 on top (ASM 1586-1590). For a program started fresh, that word
is its return address. For one going on after a stop, it is the word on
top of the program's stack, and it is lost: whatever the program pushed
last, such as a subroutine's return address, is now 0000 (ASM 428-432,
1586-1590).

A program started with G can end with `RET`, which goes to 0000. The
start-up code then takes the next word up the stack as the PC, which
means nothing, and saves an SP four bytes above where the program
began, so each `RET` and G moves the stack up by four (ASM 428-432; MAN
p.11). Such an ending is normally reported as a hard reset, and after a
hard reset the firmware offers its auto boot: BASIC when no boards are
found, the SD card's `Z80MC_GO.HEX` when the SIO board is, unless M is
pressed during the dots (ASM 842-875). The creep adds up: from the
cold-start SP, FAFC, one such ending puts the saved SP at FB00, in the
firmware's interrupt stack, and after twelve the next G writes over the
interrupt code at FB2A (ASM 621-622, 1535-1545, 1586-1590; LST
9435-9444). `RST 0` is the better ending (see Breaking in).

G does not change the low 32K: it stays as the ROM unless something
else selected RAM.

```panel
G AAAA
G: SAVED PC
SP ERR: NO RAM
(SP)=0
EI
BY FB53
RET: SP+4
END: RST 0
```

### Step {STEP}

W runs one instruction at the saved PC and comes back showing the
registers and `Step nn` (MAN p.15). It is done with the timer: the
handler returns to the program so late in the tic that only one
instruction runs before the next interrupt, so it works on code in ROM
as well as RAM, but it needs the front panel (ASM 4593-4669; MAN p.11).
It starts the instruction through G's loader, so like G it writes 0000
over the word on top of the stack (ASM 4659, 1586-1590), and the
interrupt that ends it leaves HL' holding 1A98 (ASM 390-393, 4662-4663;
LST 4817); Debugging hooks says what that does.

```panel
1 INSTRUCTION
SHOWS REGS
NEEDS PANEL
ROM TOO
(SP)=0
HL'=1A98
```

### Registers {REGS}

R alone shows all registers. R and a name shows one; R name=value sets
it, for example `R BC'=1234` (MAN p.15). Type the name straight after
the R: the monitor prints the space itself, and a typed space gets `?`
(ASM 1196-1197, 1237-1239). Names are AF BC DE HL AF' BC' DE' HL' IX IY
IR PC SP. The manual asks for capitals, but the code makes both letters
upper case, so either works (MAN p.15; ASM 1237-1245). In monitor mode
these are the copies in FF96-FFAF that G loads; in run mode they are
the program's live registers (MAN p.9-10).

```panel
R: ALL
R HL
R HL=NN
NO SPACE
ANY CASE
```

### Ports {PORTS}

`I xx` reads port xx and shows the value; `O xx yy` writes yy to port xx
(ASM 1615-1626). Keep away from 40-5F, which is the front panel (MAN
p.15).

```panel
I PP
O PP DD
NOT 40-5F
```

### Loading {LOAD}

A program can be sent from the terminal as an Intel HEX file in text,
or by XMODEM (MAN p.16-17).

```panel
FROM TERMINAL
```

#### HEX load {H LOAD}

H waits for an Intel HEX file sent as text from the terminal. It checks
the digits and every line's checksum, stops at the end record, at Esc,
or when no character comes for 117 counts of `TIMED_GETCHAR`, about 20
seconds on the ACE and 25 on the BIT port, and reports the number of
lines (ASM 2194-2198; MAN p.16-17). The manual says ten seconds. Records for 0000-7FFF go into the RAM bank, even with ROM
selected (MAN p.18-19).

```panel
H, SEND
SUM CHECKED
TYPE 01 ENDS
ESC=END
ACE: 20 S IDLE
BIT: 25 S IDLE
0-7FFF: RAM
```

#### XMODEM {TRANSF}

`X U xxxx` receives a file by XMODEM into memory from xxxx; `X D xxxx
cccc` sends cccc blocks of 128 bytes from xxxx. It works out checksum or
CRC from the other end; 1K blocks are not supported (MAN p.16). Ctrl-X a
few times cancels, or it gives up after two minutes. Keep it out of
FA00-FFFF, which the firmware is using (MAN p.16; ASM 7123-7382).

```panel
X U AAAA
X D AAAA CCCC
CCCC X 128B
NO 1K
CTRL-X: STOP
120 S LIMIT
NOT FA00 UP
```

### Tests {TESTS}

`T xx yy` tests the RAM pages xx to yy with several march and sequence
tests; pages FA-FF cannot be tested because the firmware is using them
(MAN p.16). L echoes whatever is typed back to the terminal and to the
display until Esc (MAN p.15).

```panel
T AA BB
T: RAM PAGES
NOT FA-FF
L: ECHO
ESC=END
```

### Ports and banks {SETUP}

1, 2 and 3 put the console on the BIT port, the ACE, or both; Y says
which port you are typing on; P shows the ACE's speed divisor and takes
a new one; U shows whether 0000-7FFF reads ROM or a RAM bank and takes
0-F or R (ASM 957-962, 1062-1149; MAN p.17-18). See The machine ›
Serial and The machine › Memory map.

```panel
1 BIT
2 ACE
3 BOTH
Y WHICH
P SPEED
U 0-F R
```

### SD menu {SDCARD}

S starts the SD card and reads its partition, printing what it finds,
then offers L to list the root directory and load a HEX file, and W to
turn on a "witness" mode that shows the file as it loads and asks before
running it; W only sets it, it does not turn it off (ASM 5040-5127,
5382-5394; MAN p.19). The file is loaded, then the
low 32K is switched to RAM and the program runs at the address of the
file's first data record (ASM 5376-5580; MAN p.19). To start somewhere
else, put a one-byte record for the start address first in the file
(MAN p.20). The start address is taken only from the first file loaded
after S: S clears the flag that says it is set, and loading sets it
(ASM 5079-5080, 5535-5541). A second file picked from the list, after
the first returned to it, runs at the first file's address; press Esc
and S again before loading another.

S also copies the interrupt entry at 0038 into the RAM under the ROM,
turns off the HALT test and the Ctrl-C check, and turns on run mode,
ready for CP/M (ASM 5045-5069).

```panel
S START
L LIST
W WITNESS
GO: 1ST RECORD
0-7FFF: RAM
AGAIN: ESC, S
HALT OFF
CTRL-C OFF
```

## Keypad monitor {PAD}

The keypad monitor is part of the timer interrupt, so it runs whether
the CPU is in the monitor or running your program (MAN p.7). A key
starts a command; most then want hex digits, and every key must follow
the last within about three seconds or the command lapses. A key held
two seconds repeats (MAN p.7).

```panel
IN ISR
3 S LAPSE
2 S REPEAT
```

### Keys {LIST}

| Key | Command |
|---|---|
| 0 | show a register: then 1-D picks which |
| 4 | go: run at the saved PC |
| 5 | read an input port: then two digits |
| 6 | write an output port: two digits of port, two of data |
| 7 | single step |
| 9 | choose ROM or a RAM bank for reading 0000-7FFF |
| A | next: memory, register or port |
| B | back: memory, register or port |
| D | alter what is shown |
| E | show memory: then four digits |
| F and E | break into a running program |
| F and 0 | reset the Z80 |

(ASM 4333-4364; MAN p.8-11.)

```panel
A NEXT
B BACK
F-E BREAK
F-0 RESET
```

#### Command keys {0-E}

The keys that start a command (ASM 4333-4364; MAN p.8-11).

```panel
0 REGS
4 GO
5 IN
6 OUT
7 STEP
9 BANK
E BYTES
D ALTER
```

### Memory {ADDR}

E, then four digits, shows the address on d1-d4 and its contents on
d6-d7, updated as it changes. A steps forward and B back. D, then two
digits, writes a byte and steps on, so a run of bytes can be typed in
one go; let it lapse to stop (MAN p.9).

```panel
E AAAA
A: NEXT
B: BACK
D DD
D DD DD DD
WAIT=END
```

### Registers {REGS}

0, then a key, shows a register (MAN p.9; ASM 1680-1692, 4729-4736):

| Key | Register | | Key | Register |
|---|---|---|---|---|
| 1 | SP | | 8 | IY |
| 2 | AF | | 9 | IR |
| 3 | BC | | A | AF' |
| 4 | DE | | B | BC' |
| 5 | HL | | C | DE' |
| 6 | PC | | D | HL' |
| 7 | IX | | | |

D, then four digits, changes it. In monitor mode this changes the saved
copy that 4 loads. In run mode it changes the live register, except SP;
changing PC makes the program carry on from the new address (MAN p.9-10).

```panel
0, 1-D
D AAAA
RUN: LIVE
RUN: NOT SP
```

#### SP to IY {1-8}

0, then 1 to 8, shows SP, AF, BC, DE, HL, PC, IX or IY (MAN p.9; ASM
1680-1692, 4729-4736).

```panel
1 SP
2 AF
3 BC
4 DE
5 HL
6 PC
7 IX
8 IY
```

#### IR and the alternates {9-D}

0, then 9 to D, shows IR or one of the alternate pairs (MAN p.9; ASM
1680-1692, 4729-4736).

```panel
9 IR
A AF'
B BC'
C DE'
D HL'
```

### Ports {PORTS}

5, then two digits, shows `inPP xx` and keeps reading the port. 6, then
two digits for the port and two for the data, writes it and shows
`ouPP xx`; more data can be typed before it lapses (MAN p.11).

```panel
5 PP
INPP DD
6 PP DD
OUPP DD
```

### Run {RUN}

Set PC with 0 6 D, then press 4. The monitor annunciator goes out and
the run one lights, and the program runs with the saved registers, as
the terminal's G does (MAN p.11; ASM 4337). F and E bring it back.

```panel
0 6 D AAAA
4: GO
RUN LED
F-E: STOP
```

### Bank key {SELECT}

9 shows `rom` or `ram n`. Pressing 9 again within the time-out steps
from ROM to bank 0, through bank F, and back to ROM, writing the bank to
port CC each time (ASM 4550-4588; MAN p.18). F with A does the same
(ASM 4359). It changes what the monitor reads at 0000-7FFF.

```panel
9: SHOW
9 9: NEXT
ROM, RAM 0-F
F-A TOO
PORT CC
```

### Display {SCREEN}

What the digits can be showing (MAN p.7):

- the reset cause, such as `COLd 00`;
- an address and the byte there, such as `FFF1 xx`;
- a register and its value, such as `HL xxxx`;
- an input port and its value, `inPP xx`;
- an output port and the value sent, `ouPP xx`;
- the ROM or RAM bank chosen.

The annunciators show the mode and what the monitor is waiting for; see
The machine › Front panel › Annunciators.

```panel
COLD 00
AAAA DD
HL DDDD
INPP DD
OUPP DD
ROM
RAM N
```

## Entry points {ENTRY}

From 0042 to 00F4 the EPROM holds a table of jumps to firmware routines,
three bytes each, so that programs can call them at fixed addresses
(ASM 7392-7459; LST 9683-9749). The table is broken at 0066, where the
Z80's NMI enters.

```panel
0042-F4
3B EACH
CALL 00NN
0066 NMI
```

### Rules {RULES}

- Call with `CALL 00nn` from code in 8000-FFFF, with the stack there
  too, and the EPROM selected at 0000-7FFF. Code running in the low
  RAM, such as a CP/M program, has to switch to the EPROM around the
  call, and its strings must be copied above 8000 first; CP/M's BIOS on
  this card does this (GO 956-989; cpm/src/test/cpm-test.asmx 5-8, 38-55).
- Unless the table below says a register is kept, assume it is changed.
  A, F and HL are the ones most often changed.
- Carry or zero returns a status; each routine says which.
- The console routines work on whatever port `SET_IO` chose.
- The SD routines expect the card and its FAT to have been set up
  already, which the S command and the auto boot do (ASM 5040-5075).
  The set-up routines are not in the table.

```panel
FROM 8000 UP
SP 8000 UP
ROM IN
REGS CHANGE
C OR Z: STATUS
SD: S FIRST
```

### Console {CONSOL}

<!-- ops: a0048 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 0045 | PUT_CHAR | A = character | all registers kept (ASM 3259-3272) |
| 0048 | GET_POS | | A = column of the console's cursor (ASM 3227-3233) |
| 004B | GET_CHAR | | waits; A = character; echoes it if echo is on and it is 20-9F: the test is `CP ' '` then `RET M`, so control codes and A0-FF are not echoed (ASM 3247-3254) |
| 004E | RX_COUNT | | A = bytes waiting in the BIT port's buffer; from the ACE, only 1 if a byte is ready; HL kept (ASM 3286-3300, 3458-3463, 3506-3512) |
| 0051 | IN_CHAR | | C = 0, A = character; C = 1, none waiting; does not wait (ASM 3307-3311) |
| 0054 | TIMED_GETCHAR | A = counts to wait, each 15 × 256 polls: about 0.16 s on the ACE, 0.2 s on the BIT port, 0.28 s on both, though the comment says half a second (ASM 3306, 3355-3363) | C = 0, A = character; C = 1, timed out (ASM 3352-3367) |
| 005D | SET_ECHO | A = 0 off, else on | (ASM 6921-6922) |
| 00B6 | SET_IO | C = 1 BIT, 2 ACE, 3 both | C flag = 1 if that board is missing; 3 with one board takes that one. C = 4, meant for the display and keypad, always fails: the code has cleared C before it tests for 4 (ASM 3174-3223) |

(Addresses LST 9683-9749.)

```panel
0048 GET_POS
PORT: SET_IO
```

#### PUT_CHAR {PUT}

<!-- ops: a0045 -->

`PUT_CHAR` at 0045 sends the character in A to the console. All
registers are kept (ASM 3259-3272).

```panel
A=CHAR
REGS KEPT
PORT: SET_IO
```

#### GET_CHAR {GET}

<!-- ops: a004B -->

`GET_CHAR` at 004B waits for a character and returns it in A. It echoes
the character if echo is on and it is 20-9F (ASM 3247-3254).

```panel
WAITS
A=CHAR
ECHO 20-9F
ECHO: SET_ECHO
```

#### RX_COUNT {RXCNT}

<!-- ops: a004E -->

`RX_COUNT` at 004E returns in A the bytes waiting in the BIT port's
buffer; from the ACE, only 1 if a byte is ready. HL is kept (ASM
3286-3300, 3458-3463, 3506-3512).

```panel
A=CNT
ACE 0-1
HL KEPT
```

#### IN_CHAR {IN}

<!-- ops: a0051 -->

`IN_CHAR` at 0051 does not wait: carry clear, A is the character; carry
set, none was waiting (ASM 3307-3311).

```panel
NO WAIT
C=0 A=CHAR
C=1 NONE
```

#### TIMED_GETCHAR {TIMED}

<!-- ops: a0054 -->

`TIMED_GETCHAR` at 0054 waits for a character for A counts, each about
0.16 s on the ACE, 0.2 s on the BIT port and 0.28 s on both. Carry
clear, A is the character; carry set, it timed out (ASM 3352-3367).

```panel
A=CNT
C=0 A=CHAR
C=1 NONE
ACE 160 MS
BIT 200 MS
BOTH 280 MS
```

#### SET_ECHO {ECHO}

<!-- ops: a005D aFFF2 -->

`SET_ECHO` at 005D turns `GET_CHAR`'s echo off with A = 0 and on with
any other value (ASM 6921-6922). The state is kept in `ECHO_STATE` at
FFF2 (ASM 7206-7381).

```panel
A=0 OFF
ELSE ON
FOR GET_CHAR
AT FFF2
```

#### SET_IO {SET_IO}

<!-- ops: a00B6 aFF94 -->

`SET_IO` at 00B6 chooses the console from register C: 1 the BIT port,
2 the ACE, 3 both. It returns carry set if that board is missing; 3
with one board takes that one. C = 4 always fails (ASM 3174-3223). The
choice is kept in `HW_SETIO` at FF94.

```panel
C=1 BIT
C=2 ACE
C=3 BOTH
CARRY: NONE
C=4 BAD
AT FF94
```

### Printing {PRINT}

<!-- ops: a006B a006E a0074 a0077 a007A a007D a0080 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 0057 | PRINT | HL = string ending in 00 | AF kept; HL just past the 00 (ASM 1990-1998) |
| 006B | PUT_VERSION | | prints the version and boards (ASM 1165-1189) |
| 006E | PUT_HEX | A, low four bits | one hex digit (ASM 2075-2076) |
| 0071 | PUT_BYTE | A | two hex digits; AF kept (ASM 2058-2070) |
| 0074 | PUT_BC | BC | four hex digits (ASM 2020-2024) |
| 0077 | PUT_DE | DE | four hex digits (ASM 2029-2033) |
| 007A | PUT_HL | HL | four hex digits (ASM 2038-2042) |
| 007D | PUT_SPACE | | a space (ASM 2095-2097) |
| 0080 | PUT_NEW_LINE | | CR, LF (ASM 2105-2107) |

```panel
006B PUT_VERSI
006E PUT_HEX
0074 PUT_BC
0077 PUT_DE
007A PUT_HL
007D PUT_SPACE
0080 PUT_NEW_L
```

#### PRINT {STRING}

<!-- ops: a0057 -->

`PRINT` at 0057 prints the string at HL, which ends in 00. AF is kept
and HL is left just past the 00 (ASM 1990-1998).

```panel
HL=TEXT
00 ENDS
AF KEPT
HL PAST 00
```

#### PUT_BYTE {BYTE}

<!-- ops: a0071 -->

`PUT_BYTE` at 0071 prints A as two hex digits and keeps AF (ASM
2058-2070).

```panel
A=BYTE
2 DIGITS
AF KEPT
```

### Input {INPUT}

| Addr | Name | In | Out |
|---|---|---|---|
| 0083 | GET_BYTE | | skips spaces, then returns as soon as two hex digits are typed: C = 0, A = the byte; one digit then a space also gives C = 0; C = 1: A = the other key that ended it, and a lone digit before it is lost (ASM 1884-1921) |
| 0086 | GET_WORD | | C = 1: DE = the word typed, A = the key that ended it; C = 0: no digits, A = the key (ASM 1929-1953) |
| 0089 | GET_HEX | | C = 0: A = the value of one hex key; C = 1: A = the key (ASM 1957-1966) |

GET_WORD's carry means the opposite of GET_BYTE's: carry set means a
word was typed (ASM 1938-1942, 1521-1522).

```panel
BYTE: C=0 GOOD
WORD: C=1 GOOD
HEX: C=0 GOOD
```

#### GET_BYTE {BYTE}

<!-- ops: a0083 -->

`GET_BYTE` at 0083 skips spaces, then returns as soon as two hex digits
are typed: carry clear, A is the byte. Carry set: A is the other key
that ended it, and a lone digit before it is lost (ASM 1884-1921).

```panel
C=0 A=BYTE
C=1 A=CHAR
SKIPS SPACES
2 DIGITS
C=1 DIGIT LOST
```

#### GET_WORD {WORD}

<!-- ops: a0086 -->

`GET_WORD` at 0086 returns carry set when a word was typed: DE is the
word and A the key that ended it. Carry clear: no digits, A is the key
(ASM 1929-1953). Its carry is the opposite of `GET_BYTE`'s.

```panel
C=1 DE=WORD
C=1 A=CHAR
C=0 NONE
C=0 A=CHAR
```

#### GET_HEX {HEX}

<!-- ops: a0089 -->

`GET_HEX` at 0089 takes one key: carry clear, A is the value of the
hex key; carry set, A is the key (ASM 1957-1966).

```panel
1 DIGIT
C=0 A=0-F
C=1 A=CHAR
```

### Time {DELAY}

<!-- ops: aFFF0 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 0060 | DELAY_C | C = count | waits about C × 110 ms by instruction count, more with interrupts on; C = 0 is 256; BC kept (ASM 2117-2127) |
| 0063 | DELAY_A | A = milliseconds, 0-255 | waits for the tic counter; needs the front panel's timer (ASM 2134-2140) |
| 005A | BEEP | A = length | sounds the beeper for A keypad sweeps, about 29 ms each (ASM 6918-6919, 4253-4262) |

The source says DELAY_C waits 100 ms per count. Its inner loop runs
256 + 255 + ... + 1 times at 13 T each, about 107 ms at 4 MHz before
interrupts (ASM 2117-2125).

The 16-bit tic counter at FFF0 counts milliseconds and can be read
directly (ASM 3971-3974, 7375).

```panel
FFF0 TICS
16 BIT
1 MS
```

#### DELAY_C {DELAYC}

<!-- ops: a0060 -->

`DELAY_C` at 0060 waits about C × 110 ms by instruction count, more
with interrupts on. C = 0 is 256. BC is kept (ASM 2117-2127).

```panel
C=CNT
110 MS
0=256
BC KEPT
EI: LONGER
```

#### DELAY_A {DELAYA}

<!-- ops: a0063 -->

`DELAY_A` at 0063 waits A milliseconds, 0-255, by the tic counter, so
it needs the front panel's timer (ASM 2134-2140).

```panel
A=MS
BY TICS
NEEDS PANEL
```

#### BEEP {BEEP}

<!-- ops: a005A aFFB2 -->

`BEEP` at 005A sounds the beeper for A keypad sweeps, about 29 ms each
(ASM 6918-6919, 4253-4262). The count is kept in `BEEP_TO` at FFB2.

```panel
A=CNT
29 MS
AT FFB2
```

### Data {DATA}

Routines that convert characters, work on memory, and do 32-bit
arithmetic (ASM 6744-6916).

#### Conversion {ASCII}

<!-- ops: a00B0 a00B3 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 00AA | ASC2BIN | HL = two hex characters, DE = where to put the byte | C = 0: (DE) = the byte, HL + 2; C = 1: not hex (ASM 6888-6916) |
| 00AD | ASC2HEX | A = a character | C = 0: A = its value 0-F; C = 1: not hex (ASM 1968-1984) |
| 00B0 | HEX2ASC | A, low four bits | A = '0'-'9' or 'A'-'F' (ASM 2081-2086) |
| 00B3 | TO_UPPER | A | a-z become A-Z, other values kept (ASM 6873-6878) |

```panel
00AA ASC2BIN
00AD ASC2HEX
00B0 HEX2ASC
00B3 TO_UPPER
```

#### ASC2BIN {2BIN}

<!-- ops: a00AA -->

`ASC2BIN` at 00AA turns the two hex characters at HL into a byte
stored at DE. Carry clear: done, HL + 2; carry set: not hex (ASM
6888-6916).

```panel
HL=2 CHARS
DE=DEST
C=0 GOOD
(DE)=BYTE
HL+2
C=1 NOT HEX
```

#### ASC2HEX {2HEX}

<!-- ops: a00AD -->

`ASC2HEX` at 00AD turns the character in A into its value: carry
clear, A is 0-F; carry set, not hex (ASM 1968-1984).

```panel
A=CHAR
C=0 A=0-F
C=1 NOT HEX
```

#### Memory {ADDR}

<!-- ops: a0092 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 008C | CLEAR_BLOCK | HL = start, B = count (0 is 256) | that many bytes set to 00; HL past them (ASM 1637-1640) |
| 008F | LD_HL_HL | HL = address | HL = the word stored there; A changed (ASM 2151-2155) |
| 0092 | ADD_HL_A | HL, A | HL = HL + A, unsigned (ASM 2144-2148) |

```panel
008C CLEAR_BLO
008F LD_HL_HL
0092 ADD_HL_A
```

#### CLEAR_BLOCK {CLEAR}

<!-- ops: a008C -->

`CLEAR_BLOCK` at 008C sets B bytes from HL to 00; B = 0 is 256. HL is
left past them (ASM 1637-1640).

```panel
HL=PTR
B=CNT
0=256
SETS 00
HL PAST END
```

#### LD_HL_HL {LD HL}

<!-- ops: a008F -->

`LD_HL_HL` at 008F loads HL with the word stored at the address in HL.
A is changed (ASM 2151-2155).

```panel
HL=PTR
HL=(HL)
A LOST
```

#### 32-bit {32 BIT}

These work on a 32-bit number in BCDE, B the high byte and E the low,
against four bytes in memory at HL, low byte first (ASM 6744-6835):

| Addr | Name | Does |
|---|---|---|
| 0095 | MOV_32_HL | BCDE = (HL); HL kept |
| 0098 | MOV_HL_32 | (HL) = BCDE; HL kept |
| 009B | ADD_32_HL | BCDE = BCDE + (HL); HL left past the four bytes; carry out |
| 009E | CMP_HL_32 | compare BCDE with (HL), high byte first; Z set when equal |
| 00A1 | INC_32 | BCDE + 1 |
| 00A4 | DEC_32 | BCDE − 1 |
| 00A7 | TSTZ_32 | Z set when BCDE is 0 |

All but the two moves change A (ASM 6745-6768).

```panel
IN BCDE
B HIGH
E LOW
(HL): LOW 1ST
MOV KEEPS A
REST LOSE A
```

#### 32-bit routines {32 OPS}

<!-- ops: a0095 a0098 a00A1 a00A4 a00A7 -->

The moves, `INC_32`, `DEC_32` and `TSTZ_32` (ASM 6744-6835).
`MOV_32_HL` loads BCDE from (HL) and `MOV_HL_32` stores it there, both
keeping HL; `TSTZ_32` sets Z when BCDE is 0.

```panel
0095 MOV_32_HL
0095 BCDE=(HL)
0098 MOV_HL_32
0098 (HL)=BCDE
00A1 INC_32
00A4 DEC_32
00A7 TSTZ_32
00A7 Z=1 IF 0
```

#### ADD_32_HL {ADD 32}

<!-- ops: a009B -->

`ADD_32_HL` at 009B adds the four bytes at HL to BCDE, leaves HL past
the four bytes, and returns the carry out. A is changed (ASM
6744-6835).

```panel
BCDE+(HL)
HL+4
C=CARRY
A LOST
```

#### CMP_HL_32 {CP 32}

<!-- ops: a009E -->

`CMP_HL_32` at 009E compares BCDE with the four bytes at HL, high byte
first; Z is set when they are equal. A is changed (ASM 6744-6835).

```panel
BCDE-(HL)
Z=1 SAME
HIGH 1ST
A LOST
```

### Display and keys {LED}

<!-- ops: aFFE0 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 00BC | LED_UPDATE | A = time-out, 0 for none | takes the display and keys from the keypad monitor (ASM 6924-6929) |
| 00B9 | IC_KEY | | Z = 1: no key; Z = 0: A = key code 80-9E (ASM 3439-3451) |
| 00C5 | LED_HOME | | cursor to d1 (ASM 3393-3397) |
| 00C8 | LED_PUT_CHAR | C = character | shows it at the cursor and moves on; 0C clears, 0D returns to d1; changes A, B, HL (ASM 3408-3437) |
| 00CB | LED_PRINT | HL = string ending in 00 | AF, BC kept (ASM 4964-4980) |
| 00CE | LED_PUT_BYTE | A | two hex digits at the cursor (ASM 4949-4954) |
| 00D1 | LED_PUT_HEX | A, low four bits | one hex digit at the cursor (ASM 4956-4961) |
| 00D4 | LED_CLEAR | C = 0C | meant to blank all eight bytes, the annunciators too, and put the cursor at d1; but it puts 0C in A, and LED_PUT_CHAR reads C, so it acts on whatever C holds; load C with 0C first (ASM 3399-3405, 3409-3410, 3422-3430) |
| 00BF | LED_GET_POS | | A = cursor, 0-7 (ASM 6931-6933) |
| 00C2 | LED_SET_POS | A = 0-7 | (ASM 6935-6938) |
| 00D7 | LED_RIGHT | | moves d1-d6 right one place, blanks d1, cursor to d1 (ASM 6940-6953) |
| 00DA | LED_LEFT | | broken; do not call (ASM 6955-6968) |

LED_UPDATE stores A in the keypad monitor's time-out and points the
display and key handling at plain routines: the display is left as
your program writes it, and keys go to `IC_KEY` (ASM 6924-6929, 4313-4314,
3445-3451). With A = 0 there is no time-out and the program keeps the
panel. With A non-zero the keypad monitor takes the panel back when the
count runs out (ASM 4223-4240). While the program has the keys, F and E
come to it as 9E and do not break in (ASM 4363, 4203-4204).

The cursor runs over the eight bytes FFE0-FFE7, so an eighth character
lands in the annunciator byte; then it wraps to d1 (ASM 3419, 3435).

`LED_LEFT` sends its loop back to `LED_RIGHT`'s, so instead of moving
the digits left it scrambles d6 and d7 and writes over FFE7-FFEA, the
annunciators and the keypad's state (ASM 6955-6965). Both v1.5 and
v1.5.1 have this (JR 6986-6990).

```panel
POS 0-7
FFE0-E7
8TH: LEDS
```

#### LED_UPDATE {UPDATE}

<!-- ops: a00BC -->

`LED_UPDATE` at 00BC takes the display and keys from the keypad
monitor. A is the time-out: with 0 the program keeps the panel, and
otherwise the keypad monitor takes it back when the count runs out.
Keys then go to `IC_KEY`, and F and E come as 9E and do not break in
(ASM 6924-6929, 4223-4240, 4363).

```panel
A=LIMIT
A=0 NONE
PANEL IS YOURS
USE IC_KEY
F-E=9E
F-E NO BREAK
```

#### IC_KEY {IC_KEY}

<!-- ops: a00B9 aFFEF -->

`IC_KEY` at 00B9 returns Z set when no key is waiting; with Z clear, A
is the key code, 80-9E (ASM 3439-3451). The key is held in
`KEY_PRESSED` at FFEF.

```panel
Z=1 NONE
Z=0 A=KEY
A=80-9E
AT FFEF
```

#### LED_PUT_CHAR {CHAR}

<!-- ops: a00C8 -->

`LED_PUT_CHAR` at 00C8 shows the character in C at the cursor and moves
on; 0C clears and 0D returns to d1. It changes A, B and HL (ASM
3408-3437).

```panel
C=CHAR
AT POS
POS+1
0C CLEARS
0D HOME
A B HL LOST
```

#### LED_PRINT {STRING}

<!-- ops: a00CB -->

`LED_PRINT` at 00CB shows the string at HL, which ends in 00. AF and BC
are kept (ASM 4964-4980).

```panel
HL=TEXT
00 ENDS
AF BC KEPT
```

#### LED_PUT_BYTE and LED_PUT_HEX {DIGITS}

<!-- ops: a00CE a00D1 -->

`LED_PUT_BYTE` at 00CE shows A as two hex digits at the cursor, and
`LED_PUT_HEX` at 00D1 shows the low four bits of A as one (ASM
4949-4961).

```panel
00CE LED_PUT_B
00CE 2 DIGITS
00D1 LED_PUT_H
00D1 1 DIGIT
A=VALUE
AT POS
```

#### LED_CLEAR {CLEAR}

<!-- ops: a00D4 -->

`LED_CLEAR` at 00D4 is meant to blank all eight bytes, the
annunciators too, and put the cursor at d1; but it puts 0C in A, and
`LED_PUT_CHAR` reads C, so it acts on whatever C holds. Load C with 0C
first (ASM 3399-3405, 3409-3410, 3422-3430).

```panel
LD C,0C
BUG: USES C
BLANKS 8
TO D1
```

#### Cursor {CURSOR}

<!-- ops: a00C5 a00BF a00C2 a00D7 -->

`LED_HOME` at 00C5 puts the cursor at d1; `LED_GET_POS` at 00BF returns
the cursor, 0-7, in A, and `LED_SET_POS` at 00C2 sets it from A;
`LED_RIGHT` at 00D7 moves d1-d6 right one place, blanks d1 and puts
the cursor at d1 (ASM 3393-3397, 6931-6953).

```panel
00C5 LED_HOME
00BF LED_GET_P
00C2 LED_SET_P
00D7 LED_RIGHT
POS 0-7
HOME: TO D1
RIGHT: D1-D6
```

#### LED_LEFT {LEFT}

<!-- ops: a00DA -->

`LED_LEFT` at 00DA is broken; do not call it. Instead of moving the
digits left it scrambles d6 and d7 and writes over FFE7-FFEA (ASM
6955-6968).

```panel
BROKEN
NO CALL
SPOILS D6 D7
HITS FFE7-EA
```

### SD files {FILES}

<!-- ops: aFF08 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 00E9 | PRINT_DIR | | lists the root directory; changes A, BC, DE, HL, IX (ASM 5136-5166, 5632-5666) |
| 00E0 | INPUT_FNAME | | reads an 8.3 name from the console into FILENAME (FF43); C = 1 if Esc (ASM 5698-5716) |
| 00DD | PRINT_FNAME | HL = 11-byte name | prints it as 8.3; changes A (ASM 5669-5695) |
| 00E6 | SD_OPEN_FILENAME | FILENAME set, FCB_PTR (FF08) = a file block | opens it; Z = 1 if not found (ASM 5169-5180) |
| 00E3 | SD_OPEN | FCB_PTR = a file block with its name filled in | opens it; Z = 1 if not found (ASM 5181-5266) |
| 00F2 | LINE_INPUT | FCB_PTR = an open file | Z = 1, HL = FA00: the next line, ending in 00; Z = 0: end of file. The source's comment has Z the other way round. Changes A, BC, DE, IX (ASM 5269-5350, 5409-5413) |
| 00EC | DISK_READ | FCB_PTR, LOGICAL_SEC (FF0D) = sector of the file, from 0 | reads it to FC00; HL = FC00; changes A, BC, DE, HL, IX (ASM 5787-5814, 6077-6080) |
| 00EF | SD_READ_SEC | BCDE = sector on the card | reads it to FC00, writing back a changed buffer first (ASM 6336-6406) |

To change a file, read its sector with DISK_READ, change the buffer at
FC00, and set `DIRTY_DATA` (FF0F) to a non-zero value; the sector is
written back when another is read (ASM 6336-6360, 7223). See The machine
› SD card › Write-back.

The file blocks are described in The machine › SD card › Files.

```panel
S FIRST
FC00 DATA
FA00 LINE
FF08 FCB
```

#### PRINT_DIR {DIR}

<!-- ops: a00E9 -->

`PRINT_DIR` at 00E9 lists the root directory. It changes A, BC, DE, HL
and IX (ASM 5136-5166, 5632-5666).

```panel
ROOT DIR
A BC DE LOST
HL IX LOST
```

#### INPUT_FNAME {INPUT}

<!-- ops: a00E0 aFF43 -->

`INPUT_FNAME` at 00E0 reads an 8.3 name from the console into
`FILENAME` at FF43, eleven bytes. Carry is set if Esc was pressed (ASM
5698-5716).

```panel
8+3 NAME
TO FF43
11B
C=1 ESC
```

#### PRINT_FNAME {PRINT}

<!-- ops: a00DD -->

`PRINT_FNAME` at 00DD prints the 11-byte name at HL as 8.3. It changes
A (ASM 5669-5695).

```panel
HL=NAME
11B
AS 8+3
A LOST
```

#### SD_OPEN_FILENAME {OPENFN}

<!-- ops: a00E6 -->

`SD_OPEN_FILENAME` at 00E6 opens the file named in `FILENAME`, with
`FCB_PTR` (FF08) pointing at a file block. Z is set if it is not found
(ASM 5169-5180).

```panel
FF43=NAME
FF08=FCB
Z=1 NONE
```

#### SD_OPEN {OPEN}

<!-- ops: a00E3 -->

`SD_OPEN` at 00E3 opens the file whose name is filled in in the file
block that `FCB_PTR` points at. Z is set if it is not found (ASM
5181-5266).

```panel
FF08=FCB
NAME IN FCB
Z=1 NONE
```

#### LINE_INPUT {LINE}

<!-- ops: a00F2 -->

`LINE_INPUT` at 00F2 reads the next line of the open file that
`FCB_PTR` points at. Z set: HL = FA00, the line, ending in 00; Z clear:
end of file. It changes A, BC, DE and IX (ASM 5269-5350, 5409-5413).

```panel
FF08=FCB
Z=1 LINE
HL=FA00
00 ENDS
Z=0 END
A BC DE LOST
IX LOST
```

#### DISK_READ {READ}

<!-- ops: a00EC aFF0D -->

`DISK_READ` at 00EC reads a sector of the file that `FCB_PTR` points
at to FC00 and returns HL = FC00. `LOGICAL_SEC` (FF0D) is the sector
of the file, from 0. It changes A, BC, DE, HL and IX (ASM 5787-5814,
6077-6080).

```panel
FF08=FCB
FF0D=SECTOR
FROM 0
TO FC00
HL=FC00
A BC DE LOST
IX LOST
```

#### SD_READ_SEC {SECTOR}

<!-- ops: a00EF -->

`SD_READ_SEC` at 00EF reads the card's sector BCDE to FC00, writing
back a changed buffer first (ASM 6336-6406).

```panel
BCDE=SECTOR
TO FC00
FF0F: SAVE 1ST
```

#### Changing a file {CHANGE}

<!-- ops: aFF0F -->

To change a file, read its sector with `DISK_READ`, change the buffer
at FC00, and set `DIRTY_DATA` (FF0F) to a non-zero value; the sector is
written back when another is read (ASM 6336-6360, 7223).

```panel
READ
CHANGE FC00
FF0F NOT 0
SAVED ON READ
```

### Full list {TABLE}

| Addr | Name | Routine at |
|---|---|---|
| 0042 | MAIN_MENU | 03E2 |
| 0045 | PUT_CHAR | 13E8 |
| 0048 | GET_POS | 13C9 |
| 004B | GET_CHAR | 13DC |
| 004E | RX_COUNT | 1404 |
| 0051 | IN_CHAR | 141D |
| 0054 | TIMED_GETCHAR | 1447 |
| 0057 | PRINT | 0DBD |
| 005A | BEEP | 27CC |
| 005D | SET_ECHO | 27D0 |
| 0060 | DELAY_C | 0E2C |
| 0063 | DELAY_A | 0E3A |
| 006B | PUT_VERSION | 089B |
| 006E | PUT_HEX | 0E09 |
| 0071 | PUT_BYTE | 0DF6 |
| 0074 | PUT_BC | 0DD8 |
| 0077 | PUT_DE | 0DE1 |
| 007A | PUT_HL | 0DEA |
| 007D | PUT_SPACE | 0E19 |
| 0080 | PUT_NEW_LINE | 0E1F |
| 0083 | GET_BYTE | 0D4C |
| 0086 | GET_WORD | 0D79 |
| 0089 | GET_HEX | 0D95 |
| 008C | CLEAR_BLOCK | 0C10 |
| 008F | LD_HL_HL | 0E4A |
| 0092 | ADD_HL_A | 0E45 |
| 0095 | MOV_32_HL | 2739 |
| 0098 | MOV_HL_32 | 2744 |
| 009B | ADD_32_HL | 274F |
| 009E | CMP_HL_32 | 2773 |
| 00A1 | INC_32 | 2760 |
| 00A4 | DEC_32 | 2766 |
| 00A7 | TSTZ_32 | 276E |
| 00AA | ASC2BIN | 27BD |
| 00AD | ASC2HEX | 0D98 |
| 00B0 | HEX2ASC | 0E0F |
| 00B3 | TO_UPPER | 27AD |
| 00B6 | SET_IO | 1382 |
| 00B9 | IC_KEY | 14B6 |
| 00BC | LED_UPDATE | 27D4 |
| 00BF | LED_GET_POS | 27E4 |
| 00C2 | LED_SET_POS | 27EA |
| 00C5 | LED_HOME | 1473 |
| 00C8 | LED_PUT_CHAR | 1486 |
| 00CB | LED_PRINT | 1C74 |
| 00CE | LED_PUT_BYTE | 1C5C |
| 00D1 | LED_PUT_HEX | 1C68 |
| 00D4 | LED_CLEAR | 147C |
| 00D7 | LED_RIGHT | 27F2 |
| 00DA | LED_LEFT | 2807 |
| 00DD | PRINT_FNAME | 2100 |
| 00E0 | INPUT_FNAME | 2125 |
| 00E3 | SD_OPEN | 1DB1 |
| 00E6 | SD_OPEN_FILENAME | 1DA4 |
| 00E9 | PRINT_DIR | 1D5A |
| 00EC | DISK_READ | 2183 |
| 00EF | SD_READ_SEC | 2491 |
| 00F2 | LINE_INPUT | 1E23 |

(ASM 7392-7459; LST 9683-9749.) The routine addresses are those of the
v1.5 EPROM; call through the table, not these.

```panel
58 ENTRIES
3B EACH
```

#### 0042 to 0057 {0042}

The table's entries from 0042 to 0057 (ASM 7392-7459; LST 9683-9749).

```panel
0042 MAIN_MENU
0045 PUT_CHAR
0048 GET_POS
004B GET_CHAR
004E RX_COUNT
0051 IN_CHAR
0054 TIMED_GET
0057 PRINT
```

#### 005A to 0074 {005A}

The table's entries from 005A to 0074 (ASM 7392-7459; LST 9683-9749).

```panel
005A BEEP
005D SET_ECHO
0060 DELAY_C
0063 DELAY_A
006B PUT_VERSI
006E PUT_HEX
0071 PUT_BYTE
0074 PUT_BC
```

#### 0077 to 008C {0077}

The table's entries from 0077 to 008C (ASM 7392-7459; LST 9683-9749).

```panel
0077 PUT_DE
007A PUT_HL
007D PUT_SPACE
0080 PUT_NEW_L
0083 GET_BYTE
0086 GET_WORD
0089 GET_HEX
008C CLEAR_BLO
```

#### 008F to 00A4 {008F}

The table's entries from 008F to 00A4 (ASM 7392-7459; LST 9683-9749).

```panel
008F LD_HL_HL
0092 ADD_HL_A
0095 MOV_32_HL
0098 MOV_HL_32
009B ADD_32_HL
009E CMP_HL_32
00A1 INC_32
00A4 DEC_32
```

#### 00A7 to 00BC {00A7}

The table's entries from 00A7 to 00BC (ASM 7392-7459; LST 9683-9749).

```panel
00A7 TSTZ_32
00AA ASC2BIN
00AD ASC2HEX
00B0 HEX2ASC
00B3 TO_UPPER
00B6 SET_IO
00B9 IC_KEY
00BC LED_UPDAT
```

#### 00BF to 00D4 {00BF}

The table's entries from 00BF to 00D4 (ASM 7392-7459; LST 9683-9749).

```panel
00BF LED_GET_P
00C2 LED_SET_P
00C5 LED_HOME
00C8 LED_PUT_C
00CB LED_PRINT
00CE LED_PUT_B
00D1 LED_PUT_H
00D4 LED_CLEAR
```

#### 00D7 to 00E3 {00D7}

The table's entries from 00D7 to 00E3 (ASM 7392-7459; LST 9683-9749).

```panel
00D7 LED_RIGHT
00DA LED_LEFT
00DD PRINT_FNA
00E0 INPUT_FNA
00E3 SD_OPEN
```

#### 00E6 to 00F2 {00E6}

The table's entries from 00E6 to 00F2 (ASM 7392-7459; LST 9683-9749).

```panel
00E6 SD_OPEN_F
00E9 PRINT_DIR
00EC DISK_READ
00EF SD_READ_S
00F2 LINE_INPU
```

## Interrupts {INTS}

The Z80 runs in interrupt mode 1, so every interrupt is an RST 38 (ASM
425). The firmware's handler serves the timer and the BIT port's start
bit, and keeps working while your program runs, as long as interrupts
are enabled.

```panel
IM 1
TO 0038
TIMER
BIT RX
```

### The path {PATH}

<!-- ops: a0038 aFB2A aFB3B aFFD9 -->

At 0038: `EX AF,AF'`, `EXX`, `LD HL,(FFCE)`, `JP (HL)` (ASM 382-393).
`INT_VEC` at FFCE normally holds FB2A, the dispatch code copied to RAM,
which selects the EPROM, reads port 40, and goes to the receive code or
the timer code (ASM 6979-6997, 7331). On the way out the code at FB3B
puts back the RAM/ROM selection kept in `RRSTATE` (FFD9), swaps the
registers back, enables interrupts and returns with `RETI` (ASM
6999-7005, 7345).

Because the entry at 0038 is the same in RAM, an interrupt works with
either selected, as long as RAM at 0038 holds the same code; the SD
loader puts it there (ASM 5045-5048).

```panel
EX AF,AF'
EXX
LD HL,(FFCE)
JP (HL)
FFCE=FB2A
FB2A DISPATCH
FB3B EXIT
FFD9 ROM/RAM
```

### Alternate registers {ALT}

The entry at 0038 swaps in the other register set, and the exit swaps
it back (ASM 389-393, 6999-7005). The code that runs before the timer
handler swaps back to the program's set, and all of the receive path,
uses only A, the flags and HL of the swapped set (ASM 3836-3958). So
while interrupts are on, AF and HL of the set the program is not using
can change at any moment; B, C, D and E of that set are left alone. The
comments claim the whole alternate set (ASM 3784), but the code takes
only AF' and HL'.

A program running with interrupts on must not keep anything in AF' or
HL'. By v1.5's code it could keep values in BC' and DE', but since the
comments claim the whole set, another version might use them; with
interrupts off, all four are yours.

```panel
AF' HL' USED
BC' DE' KEPT
DI: ALL FREE
```

### Stack {SP}

<!-- ops: aFB28 -->

An interrupt pushes its return address on your program's stack. The
timer code moves to a stack of its own at FB00-FB27 before it pushes
anything more; the receive code stays on your stack and may call one
routine, and a single step pushes two words there (ASM 3937-3950,
3908-3911, 4662-4666, 7145-7147). So an interrupt takes at most six
bytes of your stack, though the dispatch code's comments allow up to
seven words (ASM 6992-6994). The stack must be in 8000-FFFF.

```panel
6B USED
OWN SP FB00
FB28 YOUR SP
SP 8000 UP
```

### User hook {USER}

<!-- ops: aFFB0 -->

`UiVec` at FFB0 holds the address of a routine that the timer handler
calls once each time it has done a step of the keypad scan, eight times
per sweep of about 29 ms (ASM 4041, 4265-4271, 7309). A cold start
sets it to a bare `RET` (ASM 612-613). Point it at your own routine to
run something in the background.

The routine is called with interrupts enabled, on the handler's own
40-byte stack, with the EPROM selected at 0000-7FFF, and with the
program's own registers in place, AF and HL already saved (ASM 3773,
3949-3958, 7145). So it must be in 8000-FFFF, keep BC, DE, IX and IY,
use little stack, not use the alternate registers, and return quickly.
Set FFB0-FFB1 with interrupts off, so the handler never sees half an
address.

```panel
FFB0-B1
8 PER 29 MS
COLD: RET
AT 8000 UP
KEEP BC DE
KEEP IX IY
NO ALT
DI TO SET
```

### NMI {0066}

<!-- ops: a0066 aFFDC -->

The NMI enters at 0066: `PUSH HL`, `LD HL,(FFDC)`, `JP (HL)` (ASM
406-409). FFDC is marked "not used" and is cleared to 0000 at every
start, so an NMI restarts the firmware (ASM 7338-7339, 7349). None of
the sources says what, if anything, drives the Z80's NMI pin on these
boards. To use it, store a handler's address at
FFDC after start-up; the handler finds HL on the stack above the return
address, and ends with `POP HL`, `RETN`.

```panel
PUSH HL
LD HL,(FFDC)
JP (HL)
FFDC=0
0=RESTART
END: POP HL
END: RETN
```

### RST {RST}

| RST | Address | Does |
|---|---|---|
| RST 0 | 0000 | restart the firmware; the cause is shown as `RSt0` with all registers saved (ASM 659-662) |
| RST 08 to RST 30 | 0008-0030 | `RET`: nothing (ASM 364-380) |
| RST 38 | 0038 | the interrupt entry; do not call it (ASM 382-393) |

Under CP/M the low RAM replaces these; CP/M itself uses 0000 and 0005,
and the loader puts the interrupt code at 0038 (GO 490-540; ASM
5045-5048).

```panel
0: RESTART
8-30: RET
38: INT
CP/M: IN RAM
```

## Debugging hooks {DEBUG}

What a debugger, such as one in the front panel app, can build on: the
single step, a way to make breakpoints, the vectors in RAM, and which RAM
is the firmware's.

```panel
TIMER STEP
RST 0 BREAK
USE 8000-F9FF
```

### Single step {STEP}

The firmware steps with the timer, not by patching code (MAN p.11). The
keypad's 7 and the terminal's W both end at `GS_OK` (ASM 998,
4596-4616):

1. `GS_OK` stores `ISINGLE` in `INT_VEC` (FFCE) and executes `HALT`, so
   that it starts exactly on a timer interrupt (ASM 4614-4616).
2. That interrupt goes through 0038 and `INT_VEC` to `ISINGLE` instead of
   the normal dispatch. `ISINGLE` writes port 40 to clear the request,
   puts the display scan back in step, and stores `ISINGLE_DONE` in
   `INT_VEC` (ASM 4627-4643).
3. It then wastes 3387 T in a counted loop and jumps into the G
   command's register loader, which loads every register from FF96-FFAF
   and jumps to the saved PC with interrupts on (ASM 4645-4660,
   1547-1600). The loader takes 507 T; its comments say 515, counting
   `LD HL,(nn)` as 20 T where it takes 16 (LST 1678, 1705). So the
   program's instruction starts 4092 T after the tic that ended the
   `HALT`, plus up to 4 T for the CPU to notice it. The next timer
   request, 4096 T after the last (MAN p.11), comes while that
   instruction runs, so the CPU takes it as soon as the one instruction
   is done (ASM 4648-4654). It cannot be taken sooner: after `EI` the
   Z80 waits one instruction, the `JP` to FB53, and the `JP` there runs
   before the request arrives.
4. That interrupt goes to `ISINGLE_DONE`, which swaps the registers
   back, saves SP, sets the flag to D1 and jumps to 0000 the way F-E
   does (ASM 4662-4669, 4273-4283). The start-up code saves the
   registers again, with PC now at the next instruction, and reports
   cause 2, `StEP nn` (ASM 428-458, 631-668).

So each step is a whole restart: the registers are saved to FF96-FFAF,
the step count at FF82 goes up, FFD4-FFFF are cleared and RAM bank 0 is
selected again (ASM 440, 668, 677-679, 743, 7268, 7338-7339). Of the
cells it rewrites, only the display mode is put back as it was before
the step (ASM 681-682, 819-824). The step works on code in ROM as well
as RAM, because nothing is written into the program.

HL' does not survive a step. The entry at 0038 loads it with the address
in `INT_VEC` while the registers are swapped, so after every step it
holds 1A98, the address of `ISINGLE_DONE` (ASM 390-393, 4662-4663; LST
4817). The others, R aside, come back as the instruction left them.

The loader is G's, so a step also writes 0000 over the word at the
saved SP, the top of the program's stack, before the instruction runs:
G sets SP two bytes above the saved SP and pushes 0000 there (ASM
1586-1590). A stepped `POP`, `RET` or `EX (SP),HL` therefore reads
0000, not the program's word, and whatever a stepped `CALL` or `PUSH`
puts on the stack is 0000 after the next step; a subroutine entered by
stepping its `CALL` returns to 0000. A debugger that must keep the
stack has to load the registers and start the program with its own
code, and step with its own handler through `INT_VEC`, in place of G and
`ISINGLE`. HL' it cannot keep that way, since 0038 in the EPROM loads it
before any handler runs.

It needs the front panel's timer. The terminal's W refuses without the
panel, and the keypad's 7 works only in monitor mode, not while a
program runs (ASM 4596-4612).

```panel
7 OR W
TIMER
ROM TOO
NEEDS PANEL
```

#### Sequence {SEQ}

`GS_OK` stores `ISINGLE` in `INT_VEC` and halts until a timer interrupt.
`ISINGLE` wastes 3387 T and jumps into G's register loader, which takes
507 T, so that the next timer request, 4096 T after the last, comes
while the program's one instruction runs. That interrupt goes to
`ISINGLE_DONE`, which sets the flag to D1 and jumps to 0000 (ASM
4614-4669).

```panel
FFCE=ISINGLE
HALT
WAIT 3387T
LOAD 507T
1 INSTRUCTION
INT 4096T
FFDF=D1
JP 0000
```

#### What a step changes {AFTER}

Each step is a whole restart: it reports cause 2, the registers are
saved to FF96-FFAF, the step count at FF82 goes up, FFD4-FFFF are
cleared and RAM bank 0 is selected again. HL' holds 1A98 afterwards,
and the word at the saved SP is 0000 (ASM 390-393, 440, 668, 677-679,
743, 1586-1590).

```panel
CAUSE 2
FF82+1
REGS SAVED
HL'=1A98
(SP)=0
FFD4-FF=0
BANK 0
```

#### The stack {SP}

A step writes 0000 over the word at the saved SP before the
instruction runs, so a stepped `POP` or `RET` reads 0000, and whatever
a stepped `CALL` or `PUSH` puts on the stack is 0000 after the next
step. A debugger that must keep the stack has to load the registers
with its own code (ASM 1586-1590).

```panel
(SP)=0
POP: 0
RET: 0
CALL: LOST
PUSH: LOST
USE OWN LOADER
```

### Step limits {SNAGS}

<!-- ops: aFB53 -->

These follow from how the step works, rather than from anything the
source says:

- A step of `DI` does not stop after it: the timer request waits with
  interrupts off, and the program runs on until it enables them again,
  stopping one instruction after its `EI`.
- A step of `EI` runs two instructions, because the Z80 takes no
  interrupt until the instruction after `EI` is done.
- A step of `LDIR`, `CPIR`, `INIR`, `OTIR` or their downward forms does
  one pass: the Z80 takes interrupts between passes, and PC stays on the
  instruction until BC or B runs out, or `CPIR` or `CPDR` finds its
  byte.
- A start bit arriving on the BIT port during a step raises the same
  interrupt, which now goes to `ISINGLE_DONE`, so the step ends early
  and the byte is not received. If the request is already waiting when
  the loader enables interrupts, the CPU takes it after the `JP` to
  FB53, before the instruction, and the saved PC is FB53; set it back
  before going on, or the `JP` that G writes at FB53 jumps to itself.
- A step writes port 40 and runs the firmware's whole restart, so a
  program that times itself, or drives port 40, sees the delay.

```panel
DI: RUNS ON
EI: 2
LDIR: 1 PASS
RX: ENDS IT
RX: BYTE LOST
FB53: SET PC
OUT 40
```

### Breakpoints {RST 0}

The firmware has no breakpoints, but RST 0 makes one. `RST 0` (C7)
pushes the address after it and goes to 0000; the start-up code pops
that address as the saved PC, saves SP as it was before the RST, saves
every other register, and reports cause 6, `RSt0 nn`, when the byte
before the saved PC is C7 (ASM 359-362, 428-458, 656-662).

So to stop at an address in RAM: keep the byte there, write C7 in its
place, and run. After the stop, the breakpoint is at saved PC − 1: put
the byte back, set the saved PC (FFA0) to that address, and go or step
on. The flag test reads memory at saved PC − 1 with whatever is selected
at 0000-7FFF (ASM 659-661).

Going on with G has the catch described under Single step: the word on
top of the program's stack becomes 0000 (ASM 1586-1590). At a
breakpoint in code that has pushed nothing, and not moved SP, since G
started it, that word is G's own 0000 and nothing is lost; otherwise it
is whatever the program pushed last, such as a return address. A
breakpoint assembled into the program can bring its own spare word:
`DEC SP`, `DEC SP`, `RST 0`, `INC SP`, `INC SP`. With SP at S, the RST
pushes its return address at S−4; the start-up code pops it and saves
S−2 as SP. G writes its 0000 at S−2, the spare word, and starts the
first `INC SP` with SP at S−2, and the two `INC SP` bring SP back to S
with the word there untouched. A 16-bit `INC` or `DEC` changes no flag,
and RST 0 saves every register, so the program goes on as before. Go on
with G, not W: a step of the first `INC SP` leaves SP at S−1, and the
next step's 0000 lands on the low byte of the word at S.

Whatever the breakpoint, a stop does not keep everything: G always
enables interrupts, and the restart resets the ACE, selects RAM bank 0
and empties the BIT receive buffer (ASM 440, 673-675, 743, 1599). A
program that is to go on after a stop also needs its stack outside
FA00-FAFF, which the monitor's own stack reuses at every stop (see Safe
RAM).

A program that ends with `RET` after the G command returns to 0000 too,
through the 0000 that G pushed (ASM 1589-1590). The start-up code then
pops the next word up as the PC, which means nothing, and saves an SP
four bytes above where the program began (ASM 428-432; MAN p.11). It is
normally cause 7, a hard reset, and after a cold or hard reset the
firmware offers its auto boot: BASIC when no boards are found, the SD
card's `Z80MC_GO.HEX` when the SIO board is, unless M is pressed (ASM
842-875). End a program under test with RST 0 instead.

The other RSTs, 08 to 30, are a bare `RET` in the EPROM, so they cannot
be breakpoints unless RAM is mapped at 0000 (ASM 364-380).

```panel
PUT C7
CAUSE 6
AT PC-1
IN RAM
```

#### Going on {GO ON}

After the stop, put the byte back, set the saved PC (FFA0) to the
breakpoint's address, saved PC − 1, and go or step on. G writes 0000
over the word on top of the program's stack and always enables
interrupts, and the restart has reset the ACE, selected RAM bank 0 and
emptied the BIT receive buffer (ASM 440, 673-675, 743, 1586-1590,
1599).

```panel
BYTE BACK
FFA0=PC-1
G OR W
(SP)=0
EI
ACE RESET
BANK 0
RX EMPTY
```

#### Spare word {SPARE}

A breakpoint assembled into the program can bring its own spare word
for G's 0000: `DEC SP`, `DEC SP`, `RST 0`, `INC SP`, `INC SP`. Go on
with G, not W (ASM 1586-1590).

```panel
DEC SP
DEC SP
RST 0
INC SP
INC SP
USE G, NOT W
```

#### Ending with RET {RET}

A program that ends with `RET` after G returns to 0000. It is normally
cause 7, a hard reset, the saved SP is four bytes above where the
program began, and the firmware offers its auto boot. End a program
under test with RST 0 instead (ASM 428-432, 842-875, 1589-1590).

```panel
TO 0000
CAUSE 7
AUTO BOOT
SP+4
USE RST 0
```

### Vectors {CELLS}

The firmware jumps through these words in RAM, so a program can redirect
them (ASM 7309-7352):

| Addr | Name | Used for | Set at each start to |
|---|---|---|---|
| FFB0 | UiVec | user hook, called from the timer handler | kept; a cold start sets `RET` (ASM 612-613) |
| FFB4 | GET_REG | how the keypad reads a register | the monitor-mode reader (ASM 689) |
| FFB6 | PUT_REG | how the keypad writes a register | the monitor-mode writer (ASM 690) |
| FFB8 | CTRL_C_CHK | the Ctrl-C test | off; G turns it on (ASM 691, 1554-1555) |
| FFBC | DISPMODE | what the display shows | `IDISP_RET`, no display routine; after a step, the one in use before it (ASM 681-682, 693, 819-824) |
| FFBE | KEY_EVENT | what a key does | the command dispatcher (ASM 694) |
| FFCE | INT_VEC | where 0038 jumps | FB2A, the dispatch (ASM 704) |
| FFD2 | HALT_TEST | the HALT test | on; the SD loader turns it off (ASM 706, 5052-5053) |
| FFDC | NMI_VEC | where 0066 jumps | cleared to 0000 (ASM 677-679) |

And two flags:

| Addr | Name | Holds |
|---|---|---|
| FFDF | SOFT_RST_FLAG | FE, D1, CC or 76: why the handler jumped to 0000 (ASM 4001-4002, 4273-4274, 4293, 4668, 7352) |
| FFB3 | ANBAR_DEF | the mode: bit 1 run, bit 2 monitor (ASM 688, 1548-1549, 4275-4277) |

FFB2-FFD3 are rewritten and FFD4-FFFF cleared at every start, warm or
cold, so anything a debugger puts there must be put back after each stop
(ASM 673-706). UiVec is the exception: a warm start keeps it, so a hook
still points at the program's code after a crash (ASM 589-613).

A program that takes over `INT_VEC` takes on all the dispatch's work: it
is entered on the alternate registers, must clear the timer request by
writing port 40, and must leave through `ISR_RET` at FB3B or do what it
does (ASM 6985-7005).

```panel
SET EACH STOP
PUT BACK AFTER
FFB0 KEPT
```

#### Keypad vectors {PAD}

<!-- ops: aFFB4 aFFB6 aFFB8 aFFBC aFFBE -->

The keypad monitor's vectors: how it reads and writes a register, the
Ctrl-C test, what the display shows and what a key does. The Ctrl-C
test is off at each start, and G turns it on (ASM 689-694, 1554-1555).

```panel
FFB4 GET_REG
FFB6 PUT_REG
FFB8 CTRL_C_CH
FFBC DISPMODE
FFBE KEY_EVENT
G SETS FFB8 ON
```

#### INT_VEC {INT}

<!-- ops: aFFCE -->

`INT_VEC` at FFCE is where 0038 jumps. Each start sets it to FB2A, the
dispatch (ASM 704); a single step points it at `ISINGLE`. A program
that takes it over is entered on the alternate registers, must clear
the timer request by writing port 40, and must leave through `ISR_RET`
at FB3B (ASM 6985-7005).

```panel
FFCE-CF
FROM 0038
START: FB2A
STEP: ISINGLE
ON ALT REGS
OUT 40
LEAVE: FB3B
```

#### HALT_TEST {HALT}

<!-- ops: aFFD2 -->

`HALT_TEST` at FFD2 is the vector of the HALT test. Each start turns
the test on, and the SD loader turns it off (ASM 706, 5052-5053).

```panel
FFD2-D3
START: ON
SD: OFF
```

#### ANBAR_DEF {ANBAR}

<!-- ops: aFFB3 -->

`ANBAR_DEF` at FFB3 holds the mode: bit 1 is run and bit 2 monitor
(ASM 688, 1548-1549, 4275-4277). G turns on run mode.

```panel
BIT 1 RUN
BIT 2 MONITOR
G: RUN
```

### Page zero {PAGE 0}

<!-- ops: a0008 a0010 a0018 a0020 a0028 a0030 -->

What each restart address and the NMI do in this EPROM:

| Address | Does |
|---|---|
| 0000 | `DI`, `JP 0100`: save the registers and restart the monitor; RST 0 is a breakpoint (ASM 359-362) |
| 0008 | RST 08: `RET` (ASM 364-365) |
| 0010 | RST 10: `RET` |
| 0018 | RST 18: `RET` |
| 0020 | RST 20: `RET` |
| 0028 | RST 28: `RET` |
| 0030 | RST 30: `RET` (ASM 379-380) |
| 0038 | RST 38 and the interrupt: `EX AF,AF'`, `EXX`, then jump through INT_VEC (ASM 382-393) |
| 0066 | NMI: `PUSH HL`, then jump through NMI_VEC, which is 0000 unless set (ASM 406-409) |

An NMI handler finds the program's HL on top of the stack, with the
return address under it, and ends with `POP HL`, `RETN`. None of the
sources says what, if anything, drives the Z80's NMI pin on these
boards.

```panel
0000 RESTART
0008-30 RET
0038 INT
INT: (FFCE)
0066 NMI
NMI: (FFDC)
```

### Safe RAM {SAFE}

| Range | Owner | Touched by a restart |
|---|---|---|
| 0000-7FFF | ROM, or a RAM bank | no, but bank 0 is selected again (ASM 440, 743) |
| 8000-F9FF | your program | no, except as below |
| FA00-FAFF | firmware: line buffer and stack | yes |
| FB00-FB7F | firmware: interrupt stack and code copied from ROM | yes, recopied (ASM 745) |
| FB80-FDFF | firmware: SD file blocks and sector buffer | when the SD card is used |
| FE00-FEFF | firmware: BIT receive buffer | cleared (ASM 673-675) |
| FF00-FF77 | firmware: bit table, SD and FAT variables | FF00-FF07 refilled (ASM 480-485); the rest when the SD card is used |
| FF78-FFAF | firmware: signature, counters, saved registers | rewritten |
| FFB0-FFFF | firmware: vectors, display, keypad | rewritten or cleared |

The exceptions in 8000-F9FF: a cold start or a hard reset with the SIO
board fitted runs the auto boot, and loading `Z80MC_GO.HEX` writes the
CP/M BIOS over EE00-F142 and its loader over F400-F65A, the ranges its
HEX file's records cover (ASM 842-875; GO 21, 364). With no board
fitted the auto boot runs BASIC instead, which keeps its buffers and
variables from 8000 up (ASM 866-870; LST 7353). Press M during the dots
to stop either. The RAM test, T, writes the pages it tests.

A debugger's own code and data belong in 8000-F9FF, and its stack there
too; a program under test should not use the space the debugger takes.
The program needs its own stack there as well. After a cold start the
saved SP is FAFC, inside the firmware's page, and the monitor's stack
starts at FAFE at every restart, so a program left on that stack finds
what it pushed overwritten after any stop (ASM 461, 621-622, 940; LST
9435).

```panel
8000-F9FF FREE
FA00 UP: USED
EE00-F142 BIOS
F400-F65A BOOT
BASIC: 8000 UP
M STOPS BOOT
SET OWN SP
COLD SP=FAFC
```

## Firmware RAM {DATA}

The firmware uses FA00-FFFF. Programs should stay below FA00 and leave
these alone except where this section says otherwise.

```panel
FA00-FFFF
STAY BELOW
```

### Areas {AREAS}

| Range | Use |
|---|---|
| FA00-FA7F | line buffer: the line `LINE_INPUT` returns (ASM 7124) |
| FA80-FA8B | line-input and HEX-load counters (ASM 7125-7132) |
| FA8C-FAFF | the firmware's stack, from FAFE down (ASM 7142-7143) |
| FB00-FB27 | the interrupt handler's stack (ASM 7145-7146) |
| FB28-FB29 | the interrupted program's SP (ASM 7147) |
| FB2A-FB52 | interrupt dispatch and memory-read code, copied from ROM (ASM 7150-7154) |
| FB53-FB5A | the "run in RAM" stub (ASM 7157; LST) |
| FB80-FBFF | four SD file blocks (ASM 7167-7183) |
| FC00-FDFF | SD sector buffer (ASM 7198) |
| FE00-FEFF | BIT port receive buffer (ASM 7200) |
| FF00-FF77 | SD card and FAT variables (ASM 7206-7257) |
| FF78-FF7F | RAM signature (ASM 7264) |
| FF80-FFB1 | reset counts, console, boards, saved registers, user hook; a warm start keeps the counts, console and hook (ASM 7263-7309) |
| FFB2-FFD3 | the monitor's and the keypad's vectors and timers, set again at every start (ASM 7312-7334, 684-706) |
| FFD4-FFFF | display, keypad and serial state, cleared at each start (ASM 7338-7381) |

```panel
FF80 KEPT WARM
FFB2 UP: RESET
FFD4 UP: ZERO
```

#### FA00 to FB5A {FA00}

<!-- ops: aFA00 -->

The line buffer, the firmware's two stacks and the code it copies from
ROM (ASM 7124-7157).

```panel
FA00 LINE
FA80 CNTS
FAFE STACK
FB00 ISR SP
FB28 YOUR SP
FB2A ISR
FB53 RUN STUB
```

#### FB80 to FFFF {FB80}

<!-- ops: aFB80 aFC00 aFE00 -->

The SD card's file blocks, buffers and variables, and the firmware's
own variables (ASM 7167-7381).

```panel
FB80 4 FILES
FC00 SECTOR
FE00 BIT RX
FF00 SD, FAT
FF78 SIGNATURE
FF80 CNT, REGS
FFB2 VECTORS
FFD4 DISPLAY
```

### Useful cells {CELLS}

| Addr | Size | Name | Holds |
|---|---|---|---|
| FF08 | 2 | FCB_PTR | the file block in use |
| FF0D | 2 | LOGICAL_SEC | sector of the file for DISK_READ |
| FF0F | 1 | DIRTY_DATA | non-zero: the sector buffer must be written back |
| FF10 | 1 | SD_CARD_TYPE | 1, 2 or 3 |
| FF3D | 4 | SEC_PTR | the card sector now in the buffer |
| FF43 | 11 | FILENAME | name for SD_OPEN_FILENAME, 8 + 3, space-padded |
| FF80 | 1 | RC_TYPE | last reset cause; bit 7 set by the auto boot |
| FF8F | 1 | ACE_BAUD | ACE speed divisor |
| FF94 | 1 | HW_SETIO | console: 1 BIT, 2 ACE, 3 both |
| FF95 | 1 | HW_LIST | boards: bit 0 panel, bit 1 SIO |
| FFB0 | 2 | UiVec | user hook |
| FFB2 | 1 | BEEP_TO | beep count |
| FFC1 | 1 | KEYBFMODE | 90 F is shift, 8F F is a hex key |
| FFCE | 2 | INT_VEC | interrupt dispatch address |
| FFD9 | 1 | RRSTATE | RAM/ROM selection to restore after an interrupt |
| FFDB | 1 | READ_RAMROM | bank and RAM/ROM the monitor reads |
| FFDC | 2 | NMI_VEC | NMI handler |
| FFE0 | 8 | LED_DISPLAY | d1-d7 and the annunciators |
| FFEF | 1 | KEY_PRESSED | key for IC_KEY |
| FFF0 | 2 | TicCounter | milliseconds |
| FFF2 | 1 | ECHO_STATE | echo for GET_CHAR |

(ASM 7206-7381; LST symbol table; CONST 36, 61, 126, 138.)

#### SD card {SD}

<!-- ops: aFF10 aFF3D -->

The cells of the SD card and its files (ASM 7206-7257).

```panel
FF08 FCB PTR
FF0D SECTOR
FF0F DIRTY
FF10 CARD TYPE
FF10: 1, 2, 3
FF3D IN BUFFER
FF43 NAME 11B
```

#### Start-up and console {STATE}

<!-- ops: aFF8F -->

The reset cause, the ACE speed, the console and the boards (ASM
7263-7309).

```panel
FF80 CAUSE
FF8F ACE SPEED
FF94 CONSOLE
FF95 BOARDS
FFB0 HOOK
FFB2 BEEP CNT
```

#### HW_LIST {BOARDS}

<!-- ops: aFF95 -->

`HW_LIST` at FF95 holds the boards the start-up code found: bit 0 the
front panel, bit 1 the SIO board (ASM 488-539).

```panel
BIT 0 PANEL
BIT 1 SIO
SET AT START
```

#### Interrupts and banks {ISR}

<!-- ops: aFFDB -->

The interrupt and NMI vectors, and the two cells that hold a RAM/ROM
selection (ASM 7331-7349).

```panel
FFCE INT PTR
FFD9 ROM/RAM
FFDB BANK READ
FFDC NMI PTR
```

#### Display and keys {PANEL}

<!-- ops: aFFC1 -->

The display, the keypad, the tic counter and the echo state (ASM
7338-7381).

```panel
FFC1 90: SHIFT
FFC1 8F: F HEX
FFE0 DISPLAY
FFEF KEY
FFF0 TICS
FFF2 ECHO
```

### Saved registers {REGS}

The monitor keeps a program's registers at FF96-FFAF, two bytes each,
low byte first: SP, AF, BC, DE, HL, PC, IX, IY, IR, AF', BC', DE', HL'
(ASM 7295-7307). The start-up code fills them at every reset; G and the
4 key load them (ASM 422-462, 1561-1597). In IR, I is the high byte and
R the low (ASM 1571-1575).

| Addr | Reg | | Addr | Reg |
|---|---|---|---|---|
| FF96 | SP | | FFA4 | IY |
| FF98 | AF | | FFA6 | IR |
| FF9A | BC | | FFA8 | AF' |
| FF9C | DE | | FFAA | BC' |
| FF9E | HL | | FFAC | DE' |
| FFA0 | PC | | FFAE | HL' |
| FFA2 | IX | | | |

```panel
FF96-AF
2B EACH
LOW 1ST
I HIGH
```

#### SP to IY {FF96}

<!-- ops: aFF96 aFF98 aFF9A aFF9C aFF9E aFFA0 aFFA2 aFFA4 -->

The saved SP, AF, BC, DE, HL, PC, IX and IY (ASM 7295-7307).

```panel
FF96 SP
FF98 AF
FF9A BC
FF9C DE
FF9E HL
FFA0 PC
FFA2 IX
FFA4 IY
```

#### IR and the alternates {FFA6}

<!-- ops: aFFA6 aFFA8 aFFAA aFFAC aFFAE -->

The saved IR and the alternate pairs (ASM 7295-7307).

```panel
FFA6 IR
FFA8 AF'
FFAA BC'
FFAC DE'
FFAE HL'
```

## Versions {BUILDS}

```panel
15 SHIPPED
151 ADDS 2
```

### v1.5 {1.5}

The EPROM as shipped: "Z80 MEMBERSHIP CARD MICRO-SD, v1.5beta July
23, 2017" (ASM 5; MAN p.13). Its source and listing are in
`resources/roms/v15/`, and everything in this handbook is checked
against them.

```panel
JULY 2017
AS SHIPPED
SEE ROMS/V15
```

### v1.5.1 {1.5.1}

v1.5.1, built in this repository from `roms/src/v15jr/`, adds two
things (JR 1-8, 64-70; LAYOUT 58):

- the FAT set-up also takes partition type 0E, which is how Windows
  formats a card (JR 66-67, 6151-6152);
- a build switch, `FWBANK`, makes a copy that runs from a RAM bank of
  the SIO board in place of the EPROM, for trying a change without
  burning an EPROM. There the bank stays selected, so a write to
  0000-7FFF lands in the running firmware (JR 5-7, 68-70). CP/M does
  not boot from that build: the SD loader's BIOS calls the EPROM's
  routines, and the bank firmware's interrupt return selects RAM under
  them (LAYOUT 69-77).

It keeps the entry table and every RAM address. Its shorter version
message and the 0E test move the routines behind the table by a few
bytes, so call through the table (JR 9-14, 6151-6152).

```panel
TYPE 0E
FWBANK: IN RAM
FWBANK NO CP/M
SAME TABLE
SAME RAM
```
