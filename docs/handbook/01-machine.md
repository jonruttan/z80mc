# The machine {CARD}

The Z80 Membership Card is a stack of small boards: a CPU board, an
optional front panel, and an optional SIO board with more RAM, a real
UART and a micro-SD slot. This domain describes the hardware as a
program sees it: where memory is, what each port does, how the serial
lines, the SD card and the front panel work.

```panel
Z80 CPU
4 MHZ
```

## Boards {BOARDS}

Up to three boards, plus a prototyping board, stack on one another with
no backplane (ASM 64-75; MAN p.1). The firmware works out at every
start which of them are fitted.

```panel
UP TO 3
STACKED
FOUND AT START
```

### CPU board {CPU}

The CPU board alone is a complete computer: a Z80 at 4 MHz, a 5 V
regulator, a 32K EPROM holding the firmware at 0000-7FFF, 32K of RAM at
8000-FFFF, one 8-bit input port and one 8-bit output port (ASM 66-67,
212-222). The ports are both at 40 and share their top bit with the
bit-banged serial line, so the board can talk to a terminal on its own
at 9600 baud (ASM 96, 249-268; MAN p.3).

The ROM also holds Dave Dunfield's BASIC, which the firmware runs when
it finds no other board fitted (ASM 866-870, 7087-7089; MAN p.4).

```panel
4 MHZ
ROM 0000
ROM 32K
RAM 8000
RAM 32K
PORT 40
SERIAL
BASIC
```

### Front panel board {PANEL}

The front panel adds seven seven-segment digits (d1 to d7), seven
annunciator LEDs (x1 to x7) under them, a sixteen-key hex keypad, a
piezo beeper, and the 1 ms timer that interrupts the Z80 (ASM 74-88;
MAN p.1). It has no ports of its own: the display and keypad are driven
through port 40 on the CPU board, and the panel's counter decides which
digit and which keypad column port 40 reaches at any moment (ASM
244-271; MAN p.3).

The timer interrupt is what makes the panel work. Without it the
firmware cannot scan the display or keypad, count tics, or watch for
HALT and Ctrl-C (MAN p.4).

```panel
7 DIGITS
7 LEDS
16 KEYS
BEEPER
TIMER
PORT 40
```

### SIO board {SIO}

The SIO board adds a RAM chip of 32K, 128K or 512K that can replace the
EPROM in the low 32K, 32K at a time; an 8250 (or 16C450) UART that the
source calls the ACE; and a micro-SD slot driven by bit-banged SPI (ASM
69-72, 273-343; MAN p.3, p.17-19). With it the card runs CP/M 2.2 from
disk images on the SD card. It also has three LEDs: SD access, SD write
and a spare (MAN p.21).

```panel
RAM TO 512K
UART C8
SD CARD
CP/M
3 LEDS
```

### What is fitted {FITTED}

At every start the firmware tests for the boards and keeps the answer
in `HW_LIST` at FF95 (ASM 488-539, 7292):

| HW_LIST | Boards found |
|---|---|
| 00 | CPU board alone |
| 01 | front panel |
| 02 | SIO board |
| 03 | front panel and SIO board |

The panel test reads port 40's column counter (bits 0-2) while writing
port 40, and expects it to step 0, 1, 2 ... in turn; ten wrong readings
mean no panel (ASM 491-511). The SIO test sets the ACE's divisor latch
and writes and reads back all 256 values of its low divisor byte at C8
(ASM 518-531). The source comment speaks of the scratch register, but the
code uses the divisor latch, which every 8250 has (ASM 343, 525-527).

Bit 0 of HW_LIST is the front panel and bit 1 the SIO board, and the
firmware tests them that way (ASM 646-648, 850-854, 4601-4603).

```panel
AT FF95
00 CPU
01 PANEL
02 SIO
03 BOTH
```

### Power {SUPPLY}

The CPU board's regulator takes 6-8 V unregulated on JP2 pin 20, or a
regulated 5 V can go to pin 19; pin 10 is ground (MAN p.1).

```panel
ON JP2
PIN 10 GND
PIN 19 5V
PIN 20 6-8V
```

## Memory map {ADDR}

The Z80 sees 64K. The top half is always the CPU board's RAM. The bottom
half is the EPROM after a reset, and can be switched to a 32K bank of
the SIO board's RAM.

```panel
64K
0000 ROM/RAM
8000 RAM
```

### Layout {LAYOUT}

| Range | What |
|---|---|
| 0000-7FFF | EPROM (firmware and BASIC), or a 32K bank of SIO RAM (ASM 214) |
| 8000-F9FF | RAM free for programs |
| FA00-FFFF | RAM the firmware uses for buffers, stacks and its variables (ASM 7123-7382) |

Inside the EPROM, 0000-00FF holds the restart and interrupt entries and
the table of entry points, the startup code begins at 0100, the
seven-segment font is at 2900-297F and BASIC starts at 2A00 (ASM 359,
420, 7063-7089; LST 7259, 7265, 7283).

Under CP/M the whole 64K is RAM: the loader switches reads of the low
half to SIO RAM (GO 977-982). It does not choose a bank; it uses the one
the firmware selected at start-up, bank 0 (ASM 743; MAN p.18). See
CP/M › Memory.

The manual's advice to keep clear of FE00-FFFF is not enough: the
firmware's line buffer starts at FA00 and its stack grows down from
FAFE (ASM 7123-7143; MAN p.9). The manual also says pages FA-FF cannot
be RAM tested; the T command does not check this, so keep its range
below FA (ASM 2721-2728; MAN p.16). Keep programs, data and stacks
below FA00.

```panel
0000 ROM
0100 START
2900 FONT
2A00 BASIC
8000 FREE
FA00 SYS RAM
```

### Low 32K {0000}

<!-- ops: pC1 -->

Port C1 chooses what a read from 0000-7FFF sees: bit 0 = 0 for the
EPROM, 1 for SIO RAM (ASM 277, 328). Writes are different: a write to
0000-7FFF always goes into the selected SIO RAM bank, even while the
EPROM is being read (ASM 236-241; MAN p.18-19). So a program running in
the EPROM can fill the RAM beneath it, which is how the monitor and the
HEX loader put code below 8000 while the firmware is still running from
ROM.

A reset selects the EPROM (MAN p.3). The firmware's interrupt handler
switches to the EPROM on entry and back to the remembered selection
(`RRSTATE`, FFD9) on exit, so interrupts work whichever is selected
(ASM 6988-7005, 7345).

Without the SIO board, 0000-7FFF is the EPROM only, and writes to it go
nowhere (ASM 219-222).

```panel
PORT C1
0=ROM
1=RAM
READS ONLY
WRITE: RAM
RESET: ROM
FFD9 COPY
```

### Bank select {SELECT}

<!-- ops: pCC -->

The SIO RAM is cut into 32K banks, and the low four bits of the ACE's
modem control register, port CC, choose which one appears at 0000-7FFF
(ASM 309-314, 340). The firmware writes the bank number there directly
(`OUT (CC),A` with A = 0-15, ASM 1134-1138). The four lines are
inverted on their way to the RAM, and a reset of the ACE sets them all
high, which is bank 0 (ASM 309-310; JR 454).

| RAM chip | Banks |
|---|---|
| 32K | one; the bank bits do nothing |
| 128K | 0-3 only (bank bit 2 must be 0, because the inverted line drives the chip's enable) |
| 512K | 0-15 |

(MAN p.18.) Every start, cold or warm, clears `READ_RAMROM` and so
selects bank 0, and CP/M runs in bank 0 (ASM 677-679, 743, 7338, 7347;
MAN p.18).

The firmware keeps its choice in `READ_RAMROM` at FFDB: bit 0 is RAM (1)
or ROM (0), bits 1-4 the bank (ASM 7347, 1119-1138). The terminal's U
command and the keypad's 9 key change it (ASM 994, 4550-4588).

The v15jr build of the firmware for RAM bank 15 runs from that bank in
place of the EPROM; there, writes to 0000-7FFF land in the running
firmware (LAYOUT; JR 5-8).

```panel
PORT CC
BIT 0-3
128K 0-3
512K 0-15
RESET 0
CP/M 0
FFDB COPY
```

### High RAM {8000}

8000-FFFF is the CPU board's own RAM and never moves. Bank switching does
not touch it, so code that switches banks, the stack, and anything the
interrupt handler needs must live here (GO 959). For exactly this
reason the firmware copies its interrupt dispatch up to FB2A, and its
jump-to-RAM routine just after it at FB53 (ASM 6976-6983, 7150-7157,
5570-5575; LST 9449).

A cold start leaves the PC register at 8000, so a program loaded there
runs with the keypad's 4 or the terminal's G (ASM 173, 621-624).

```panel
FIXED
STACK HERE
ISR FB2A
FREE TO F9FF
COLD PC=8000
```

### Page zero {PAGE 0}

The EPROM's first page:

| Address | Contents |
|---|---|
| 0000 | `DI`, `JP 0100`: reset, and RST 0 (ASM 359-362) |
| 0008-0030 | RST 08 to RST 30: each a bare `RET` (ASM 364-380) |
| 0038 | RST 38, the interrupt entry: `EX AF,AF'`, `EXX`, `LD HL,(FFCE)`, `JP (HL)` (ASM 382-393) |
| 0042-0065 | entry points, first block (ASM 7392-7405) |
| 0066 | NMI: `PUSH HL`, `LD HL,(FFDC)`, `JP (HL)` (ASM 406-409) |
| 006B-00F4 | entry points, second block (ASM 7407-7459) |
| 0100 | startup code (ASM 420-422) |

When the SD loader starts, it copies the RST 38 code into the RAM under
0038 so that interrupts still work once RAM is selected (ASM 5045-5048).

```panel
0000 RESET
RST 08-30 RET
0038 INT
0066 NMI
0042 ENTRIES
006B ENTRIES
0100 START
```

## I/O ports {PORTS}

The Z80 has 256 I/O ports. This machine uses a block at 40-5F on the CPU
board and C0-CF on the SIO board.

```panel
40-5F CPU
C0-CF SIO
```

### Port list {LIST}

| Port | Out | In |
|---|---|---|
| 40-5F | display segments / LEDs, serial TX (bit 7) | keypad rows, column counter, timer flag, serial RX (bit 7) |
| C0 | SD clock mode (bit 0) | pulses the SD clock |
| C1 | 0 = read ROM, 1 = read RAM at 0000-7FFF | |
| C2, C3 | spare latch bits (pins 6, 7) | |
| C4 | SD card select, 0 = selected | |
| C5 | SD data out (MOSI) | |
| C6 | green LED (pin 11) | |
| C7 | 1 = hold the ACE in reset | |
| C8-CF | ACE registers | ACE registers |

(ASM 244-343.) The CPU board decodes only A7=0, A6=1, A5=0, so every
port from 40 to 5F is the same port (ASM 244-247; MAN p.15). Ports
outside these blocks are free; an unused input port reads 00 on the
manual's card (MAN p.15).

```panel
40-5F PANEL
C0 CLK
C1 ROM/RAM
C4 CS
C5 MOSI
C6 LED
C7 ACE RESET
C8-CF ACE
```

### Port 40 out {OUT 40}

<!-- ops: p40 -->

Every write, whatever the data, also clears the timer interrupt and
steps the panel's column counter to the next digit (ASM 250). The
firmware's interrupt handler writes port 40 once per tic, and that is
what multiplexes the display. A program that writes port 40 itself
moves the scan and clears the interrupt, so while the firmware is
running it is better to write the display buffer at FFE0 (see Front
panel › Display). Keep bit 7 set in anything written, or the serial
line sees a start bit (ASM 258, 3417).

```panel
CLEARS INT
NEXT DIGIT
BIT 7=1
```

#### Bits written {BITS}

Writing port 40 drives the display column that the panel's counter has
selected, and the serial TX line (ASM 249-258):

| Bit | Segment, or annunciator LED in column 7 |
|---|---|
| 0 | D, or LED7 |
| 1 | E, or LED6 |
| 2 | F, or LED5 |
| 3 | B, or LED4 |
| 4 | A, or LED3 |
| 5 | G, or LED2 |
| 6 | C, or LED1 |
| 7 | serial TX: 1 = idle, 0 = start bit |

```panel
BIT 0 D
BIT 1 E
BIT 2 F
BIT 3 B
BIT 4 A
BIT 5 G
BIT 6 C
BIT 7 TX
```

#### CPU board alone {ALONE}

On a CPU board with no panel, port 40 is a plain output port, but the
serial output code writes the byte in `SCAN_LED` (FFF5) to it between
bits; the manual advises writing a value to both port 40 and FFF5, with
bit 7 set (MAN p.4; ASM 3558-3566, 7380).

```panel
PLAIN PORT
SAME TO FFF5
BIT 7=1
```

### Port 40 in {IN 40}

| Bit | Meaning |
|---|---|
| 0-2 | the column the panel is scanning now, 0-7 |
| 3 | 0 when a key 0-7 in this column is down (row 0) |
| 4 | 0 when a key 8-E in this column is down (row 1) |
| 5 | 1 when the F key is down (its own line, in any column) |
| 6 | 1 when the timer is asking for an interrupt |
| 7 | serial RX: 1 = idle or nothing connected, 0 = start bit |

(ASM 260-271.) The F key has its own input so it can act as a shift key
(ASM 87, 270). With no panel, bits 0-6 are the CPU board's general input
lines (MAN p.5).

```panel
BIT 0-2 COLUMN
BIT 3 KEY 0-7
BIT 4 KEY 8-E
KEY DOWN=0
BIT 5 F
F DOWN=1
BIT 6 TIMER
BIT 7 RX
```

### Latch C0-C7 {LATCH}

<!-- ops: pC2 pC3 pC7 -->

The SIO board's 74LS259 addressable latch U5 holds eight single bits.
`OUT (C0+n),A` sets bit Qn to bit 0 of A; the other bits of A do not
matter (ASM 273-283, 326-334).

| Port | Bit | Use |
|---|---|---|
| C0 | Q0 | SD clock: 0 holds the clock high; 1 holds it low, and each `IN A,(C0)` pulses it high once (ASM 285-296) |
| C1 | Q1 | 0 = ROM, 1 = RAM for reads at 0000-7FFF (ASM 277) |
| C2 | Q2 | spare, pin 6 (ASM 329) |
| C3 | Q3 | spare, pin 7 (ASM 330) |
| C4 | Q4 | SD card /CS (ASM 280, 331) |
| C5 | Q5 | SD card data in, MOSI (ASM 281, 332) |
| C6 | Q6 | green LED, pin 11 (ASM 333) |
| C7 | Q7 | ACE master reset, 1 = reset (ASM 283, 334) |

The firmware resets the ACE at the very start and releases it once the
registers are saved (ASM 439-440, 518-519).

```panel
C0 CLK
C1 ROM/RAM
C2 C3 SPARE
C4 CS
C5 MOSI
C6 LED
C7 ACE RESET
USES A BIT 0
```

### ACE C8-CF {ACE}

<!-- ops: pC8 pC9 pCA pCB pCD pCF -->

The UART's eight registers, at C8-CF (ASM 299-307, 336-343):

| Port | Register |
|---|---|
| C8 | receive / transmit data; with LCR bit 7 set, divisor low |
| C9 | interrupt enable; with LCR bit 7 set, divisor high |
| CA | interrupt identification |
| CB | line control (word length, stop bits, parity; bit 7 opens the divisor) |
| CC | modem control: its bits 0-3 pick the RAM bank |
| CD | line status: bit 0 = a byte has arrived, bit 5 = ready for a byte to send |
| CE | modem status: bit 7 (DCD) is the SD card's data out, inverted |
| CF | scratch, not used because not every UART has it |

The ACE's own handshake pins are spent on the board: the four modem
control outputs choose the bank, and the DCD input reads the SD card
(ASM 309-317). Its interrupt line is not used by the firmware (MAN
p.17).

```panel
C8 DATA
C9 INT ENABLE
CA INT ID
CB LCR
CC BANK
CD STATUS
CE MISO
CF SCRATCH
```

## Serial {SERIAL}

There are two serial ports: one bit-banged by the Z80 through port 40,
called BIT, and the ACE UART on the SIO board, called ACE (MAN p.17).
Both run at 9600 baud, 8 data bits, no parity, one stop bit by default
(ASM 96, 3492-3501).

```panel
2 PORTS
9600
8N1
```

### Bit-banged port {BIT}

Transmit is bit 7 of port 40 out; receive is bit 7 of port 40 in (ASM
258, 268). The falling edge of a start bit interrupts the Z80, and the
interrupt handler then times the eight data bits itself and puts the
byte in the receive buffer (ASM 383-386, 3832-3932, 6990-6992).

Sending shares the port with the display. Each byte is first spread over
a ten-byte buffer at FFF6, one byte per bit time, each carrying the
display byte due at that moment with bit 7 set to the serial bit, so the
display keeps scanning while the byte goes out (ASM 3544-3583, 7381).
Interrupts are off while a byte is sent, about a millisecond, but the
sender watches for an incoming start bit and receives that byte too
(ASM 3589, 3597-3739).

```panel
PORT 40
TX,RX BIT 7
RX BY INT
TX: INT OFF
FFF6 TX BUFFER
```

### Bit timing {BAUD}

At 4 MHz one bit at 9600 baud is 416.67 T-states (ASM 3598). The
receive handler reaches the start bit 25 to 200 T after its edge,
checks it twice more, waits about one and a half bit times to reach the
middle of the first data bit, then samples each bit 416 T apart (ASM
3834-3879). It does not check the stop bit; it waits for the line to go
idle before returning (ASM 3870-3873, 3928-3930). The speed is fixed by
these counts: the BIT port runs only at 9600.

```panel
9600 ONLY
EACH BIT 416T
START 25-200T
NO STOP TEST
```

### ACE port {ACE}

The firmware programs the UART for 8 bits, no parity, one stop bit
(line control 03) with the divisor from `ACE_BAUD` at FF8F, high byte
always 0 (ASM 3492-3501, 7284). It polls: a byte is waiting when line
status bit 0 is 1, and a byte may be sent when bit 5 is 1 (ASM
3458-3490). The ACE's interrupt is not used (MAN p.17).

```panel
POLLED
NO INT
RX: CD BIT 0
TX: CD BIT 5
CB=03 8N1
FF8F DIVISOR
```

### ACE speed {SPEED}

The divisor in FF8F is set to 0C at a cold start, which gives 9600 baud
(ASM 609-610, 1110). The terminal's P command shows it and takes a new
one (ASM 1109-1117; MAN p.18). Since 0C gives 9600, the UART's clock
gives 115200 divided by the divisor:

| Divisor | Baud |
|---|---|
| 01 | 115200 |
| 02 | 57600 |
| 03 | 38400 |
| 06 | 19200 |
| 0C | 9600 |
| 18 | 4800 |
| 30 | 2400 |
| 60 | 1200 |

Only a cold start resets FF8F; a warm start keeps the speed you chose
(ASM 590-610, 747).

```panel
AT FF8F
115200/BAUD
9600=0C
19200=06
38400=03
115200=01
4800=18
P SETS
```

### Console {CONSOL}

The firmware's character routines go through two pointers, `PUTCHAR_EXE`
at FF90 and `INCHAR_EXE` at FF92, which `SET_IO` fills (ASM 7286-7288,
3174-3223). With C = 1 they use the BIT port, 2 the ACE, 3 both (output
to both, input from either). The choice is refused, with carry set, if
the hardware is not there; with C = 3 and only one board, that one is
used (ASM 3180-3195). C = 4 is meant for the LED display and keypad,
but always fails, because the code has already cleared C when it tests
for 4 (ASM 3175, 3180-3195). At a cold start the firmware chooses by what
it found, so with both boards fitted the console is both ports (ASM
615-618; MAN p.17). The terminal keys 1, 2 and 3 switch, and Y shows
which port you are on (ASM 957-962, 1091-1107).

```panel
CALL SET_IO
C=1 BIT
C=2 ACE
C=3 BOTH
C=4 FAILS
CY: REFUSED
FF90 PUT PTR
FF92 GET PTR
```

### Receive buffer {BUFFER}

Bytes from the BIT port go into a 256-byte ring at FE00-FEFF (ASM 7200).
The head pointer at FFCA points at the last byte stored, the tail at
FFCC at the last byte read; each steps on by one before it is used, and
they are equal when the buffer is empty (ASM 7329-7330, 3520-3541,
3890-3894). When the buffer is full the oldest byte is
dropped (ASM 3899-3907). The ACE has no buffer beyond the UART's own
one byte (ASM 3465-3475).

```panel
AT FE00
256B
FFCA HEAD
FFCC TAIL
EQUAL=EMPTY
FULL: OLD LOST
ACE HAS NONE
```

### Errors {ERRORS}

The BIT port counts its troubles in three bytes, which stop at FF
rather than wrap (ASM 7278-7280, 2110-2114):

| Address | Counts |
|---|---|
| FF8C | false start bits (noise) |
| FF8D | missing stop bits, but only for a byte received while one is being sent |
| FF8E | overruns (a byte dropped from a full buffer) |

The receive interrupt skips its stop-bit test, so FF8D counts only the
bytes the sending code catches on the way, where it does check the stop
bit (ASM 3706-3710, 3870-3872). A cold start clears all three (ASM
590-607).

```panel
FF8C NOISE
FF8D NO STOP
FF8E OVERRUN
MAX FF
COLD: 0
```

## SD card {SDCARD}

The SIO board's micro-SD socket is driven in SPI mode, every clock
pulse by the Z80 (MAN p.19). The firmware can find files in the root
directory of a FAT16 partition, read them, and write back sectors of
files that already exist; it cannot create or extend a file (MAN p.19).

```panel
SPI
FAT16
ROOT ONLY
NO NEW FILES
```

### Wiring {SPI}

<!-- ops: pC0 pC4 pC5 pCE -->

| Signal | Port |
|---|---|
| clock | C0: bit 0 = 1 holds it low; `IN A,(C0)` pulses it high (ASM 285-296) |
| card select | C4 bit 0, 0 = selected (ASM 331, 6596-6609) |
| data to card (MOSI) | C5 bit 0 (ASM 332) |
| data from card (MISO) | ACE modem status CE bit 7, inverted (ASM 317) |

One byte goes out and one comes in together, most significant bit
first: for each bit the firmware reads CE, takes bit 7 into carry and
into the byte being built, writes the outgoing bit to C5, then pulses
the clock with `IN A,(C0)`. After eight bits it complements the result
to undo the inversion (ASM 6657-6673). To read, it sends FF (ASM 6657).
Deselecting the card also writes 1 to C0 and C6 (ASM 6596-6602).

```panel
CLK C0
CS C4
MOSI C5
MISO CE BIT 7
MISO INVERTED
IN C0 PULSES
C4=0 SELECTS
READ: SEND FF
```

### Start-up {INIT}

`INIT_SDCARD` follows the usual SPI start (ASM 6503-6593):

1. With the card deselected, send 128 bytes of FF to clock it awake.
2. CMD0 until the card answers 01 (idle), up to 256 times.
3. CMD8 with argument 1AA. A card that calls it illegal is type 1 (SD
   version 1); one that echoes AA is type 2.
4. CMD55 and ACMD41, repeated until the card answers 00.
5. For type 2, CMD58: if the top two bits of the OCR are set, the card
   is type 3 (high capacity, addressed by block).

The type is kept in `SD_CARD_TYPE` at FF10 (ASM 7224; CONST 126).
Commands carry a CRC of 95 for CMD0 and 87 for CMD8 and FF otherwise
(ASM 6619-6630). On success Z is set; on failure it prints "-FAILED"
and Z is clear (ASM 6523-6528, 6591-6593).

```panel
Z=OK
NZ=FAIL
FF10 TYPE
TYPE 3 BLOCKS
CMD0 IDLE
CMD8 1AA
ACMD41
CMD58 OCR
```

### Sectors {SECTOR}

A sector is 512 bytes and is read into, or written from, the buffer at
FC00-FDFF (ASM 7198). `SD_READ_SEC` takes the sector number, 32 bits,
in BCDE, and `SEC_PTR` at FF3D keeps the number of the sector now in the
buffer (ASM 6336-6338, 7241; CONST 138). For card types 1 and 2 the
firmware turns it into a byte address by shifting it left nine bits;
type 3 cards take it as it is (ASM 6472-6488).

Reading sends CMD17, tried up to five times, waits for the FE start
token, takes 512 bytes and discards the two CRC bytes (ASM 6361-6406).
Writing sends CMD24, the FE token, 512 bytes and two dummy CRC bytes,
checks the card's data response for 05, waits while the card is busy,
and asks for its status with CMD13 (ASM 6414-6462). A failed write
prints "-Write Failed:" and an error code 1-5 (ASM 6464-6468).

```panel
512B
AT FC00
BCDE=SECTOR
FF3D LOADED
CMD17 READ
CMD24 WRITE
```

### Write-back {FLUSH}

The buffer at FC00 is a one-sector cache. `SD_READ_SEC` reads nothing
if the sector asked for is the one already there. A program that
changes the buffer sets `DIRTY_DATA` (FF0F) non-zero; the next read of a
different sector first writes the changed one back (ASM 6336-6360,
7223; CONST 36). CP/M's disk writes work this way (GO 765-788).

So the last sector written is not on the card until some other sector is
read. Read another sector, for instance by listing a directory, before
taking the card out or turning the power off.

```panel
HOLDS 1 SECTOR
FF0F CHANGED
SAVED ON READ
READ, THEN OFF
```

### FAT16 {FAT16}

`INIT_FAT` reads sector 0, checks the 55 AA signature, and takes the
first partition entry (ASM 6103-6131):

- the partition type at 1C2 must be 04, 06 or 86 (ASM 6118-6129); the
  v1.5.1 firmware built here also takes 0E, FAT16 with LBA, as Windows
  formats a card (JR 66-67, 6151-6152);
- the partition's first sector and size are at 1C6 and 1CA (ASM
  6131-6134).

From the partition's boot sector it copies the bytes per sector, sectors
per cluster, reserved sectors, number of FATs, root directory entries,
total sectors, hidden sectors and sectors per FAT into FF1F-FF30 (ASM
6138-6176, 7230-7237). Then it works out where things are (ASM
6178-6260):

- first FAT = partition start + reserved sectors;
- root directory = first FAT + FATs × sectors per FAT;
- data = root directory + entries × 32 ÷ bytes per sector (ASM 6207).

Only the root directory is searched, and names are 8.3 (ASM
5620-5638, 5698-5716; MAN p.19).

```panel
TYPE 04 06 86
0E: 15JR ONLY
TYPE AT 1C2
ROOT ONLY
NAMES 8+3
```

### Files {FILES}

The firmware keeps its own 32-byte control block for each open file,
not CP/M's FCB (ASM 7168-7177):

| Offset | Size | Field |
|---|---|---|
| +0 | 1 | status: 00 closed, 01 open, 80 end of file reached by LINE_INPUT |
| +1 | 11 | name and extension, padded with spaces |
| +12 | 2 | first cluster, from the directory |
| +14 | 2 | current cluster, counted from the start of the file |
| +16 | 2 | current cluster number on the card |
| +18 | 2 | current sector, counted from the start of the file |
| +20 | 4 | first sector of the current cluster |
| +24 | 4 | sector on the card of the current file sector |
| +28 | 4 | file size |

```panel
32B
NOT CP/M FCB
1 A DRIVE
```

#### Fields {FIELDS}

The status at +0 is 00 closed, 01 open, or 80 at the end of file reached
by LINE_INPUT. The name is at +1, the first cluster at +12, the current
sector at +18 and the file size at +28 (ASM 7168-7177).

```panel
+0=00 CLOSED
+0=01 OPEN
+0=80 END
+1 NAME
+12 CLUSTER
+18 SECTOR
+28 SIZE
```

#### Four blocks {A-D}

Four of them sit at FB80, FBA0, FBC0 and FBE0 (`SDISKA` to `SDISKD`),
one per CP/M drive (ASM 7180-7183). `FCB_PTR` at FF08 points to the one
in use (ASM 7210; CONST 61). A block must not cross a 256-byte page,
because the firmware adds offsets to its low byte only (ASM 185, 7179).
See Firmware › Files for the routines.

```panel
FB80 A
FBA0 B
FBC0 C
FBE0 D
FF08 CURRENT
IN ONE PAGE
```

### LEDs {LEDS}

<!-- ops: pC6 -->

The SIO board has three LEDs: one lit while the card is selected, wired
to the card select; one for writes, which software lights; and a spare
(MAN p.21). The write LED is the latch bit at C6: `SD_WRITE_SEC` writes
0 there as it starts a write, and deselecting the card writes 1 (ASM
333, 6414-6415, 6596-6600).

```panel
3 LEDS
ACCESS: CS
WRITE: C6
C6=0 ON
1 SPARE
```

## Front panel {PANEL}

The panel is multiplexed: one digit, or the row of annunciators, is lit
at a time, eight in turn, one step per timer tic. The firmware keeps
what each column should show in eight bytes of RAM and writes the next
one to port 40 at every tic (ASM 3934-3938, 3981-3990).

```panel
8 COLUMNS
1 PER TIC
AT FFE0
```

### Display {DIGITS}

| Address | Shows |
|---|---|
| FFE0 | d1, the leftmost digit |
| FFE1-FFE5 | d2-d6 |
| FFE6 | d7, the rightmost digit |
| FFE7 | the annunciator LEDs x1-x7 |

(ASM 7355-7357, 699, 4520, 4760.) Each byte is written to port 40 as it
stands, so it uses the segment bits of Port 40 out, and bit 7 must be 1
or the serial line sees a start bit (ASM 3417). 80 is a blank digit
(ASM 3424-3429). The buffer must start at an address ending in E0,
because the scan wraps its pointer with an AND (ASM 7356, 3982-3986).

While the monitor is showing a register, memory or a port, it rewrites
the buffer at every scan. A program that wants the display calls
`LED_UPDATE` (00BC) with A = 0 first, which stops that (ASM 6924-6929);
see Firmware › LED and keys.

```panel
FFE0 D1
D1 LEFT
FFE6 D7
FFE7 LEDS
BLANK=80
BIT 7=1
A=0 CALL 00BC
```

### Segments {SEGS}

```
    --A--          A = bit 4
   |     |         B = bit 3
   F     B         C = bit 6
   |     |         D = bit 0
    --G--          E = bit 1
   |     |         F = bit 2
   E     C         G = bit 5
   |     |         bit 7 = serial TX, keep 1
    --D--
```

(ASM 251-257, 7054-7060.) There is no decimal point. Some bytes, with
bit 7 set:

| Shows | Byte | | Shows | Byte |
|---|---|---|---|---|
| 0 | DF | | 8 | FF |
| 1 | C8 | | 9 | FC |
| 2 | BB | | A | FE |
| 3 | F9 | | b | E7 |
| 4 | EC | | C | 97 |
| 5 | F5 | | d | EB |
| 6 | F7 | | E | B7 |
| 7 | D8 | | F | B6 |
| - | A0 | | blank | 80 |

(ASM 7064-7065, 7070-7071.) Tables › Font has every character.

```panel
A BIT 4
B BIT 3
C BIT 6
D BIT 0
E BIT 1
F BIT 2
G BIT 5
BIT 7=1
```

### Annunciators {LIGHTS}

FFE7 drives the seven LEDs under the digits, one bit each (ASM
7357-7364, 100-108):

| Bit | Source's name | Lit for |
|---|---|---|
| 0 | x7 | the beeper: on for a moment at each key press |
| 1 | x6 | run mode |
| 2 | x5 | monitor mode |
| 3 | x4 | sending data to an output port |
| 4 | x3 | altering memory or a register |
| 5 | x2 | entering a memory address or port |
| 6 | x1 | entering a register |

The source draws x1 at the left (ASM 79-84). The 2017 manual numbers
them from the other end, with x1, the beeper, at the right (MAN p.8).
Go by the bit.

The firmware owns bit 0: the interrupt handler sets and clears it to
time the beep (ASM 4198-4201, 4252-4262). The other bits are rewritten
from `ANBAR_DEF` (FFB3) whenever a keypad command times out (ASM
4239-4240, 7315).

```panel
AT FFE7
BIT 0 BEEPER
BIT 1 RUN
BIT 2 MONITOR
BIT 3 OUTPUT
BIT 4 ALTER
BIT 5 ADDRESS
BIT 6 REGISTER
```

### Font {FONT}

The firmware draws characters through two tables in the EPROM (ASM
7063-7081):

- `LED_HEX` at 2900: sixteen bytes, the digits 0-F (LST 7259);
- `LED_FONT` at 2920: the characters 20-7F, indexed by the ASCII code
  itself, so the byte for character c is at 2900 + c (LST 7265; ASM
  3414-3416).

Every byte has bit 7 set. Letters come in the shapes seven segments
allow, so upper and lower case partly share them: B and b are the same,
as are D and d, P and p, R and r, S and s; H and h differ, as do N and
n, O and o, T and t, U and u. K, M, V, W and X have no good shape; V
and W draw as U (ASM 7074-7081). Tables › Font lists them all.

```panel
2900 0-F
2920 20-7F
2900+CHAR
BIT 7=1
V,W LIKE U
```

### Keypad {PAD}

The sixteen keys sit in a matrix of two rows by eight columns, read
through port 40 while the panel scans (ASM 260-271):

| Column (IN 40 bits 0-2) | Row 0 key (bit 3 = 0) | Row 1 key (bit 4 = 0) |
|---|---|---|
| 0 | 0 | 8 |
| 1 | 1 | 9 |
| 2 | 2 | A |
| 3 | 3 | B |
| 4 | 4 | C |
| 5 | 5 | D |
| 6 | 6 | E |
| 7 | 7 | — |

F has its own line, bit 5, high when down in every column, so it can be
held as a shift (ASM 87, 266, 270). F and 0 are also wired to a gate
that resets the Z80 when both are down (ASM 88).

The interrupt handler samples one column per tic, eight in a row, then
waits 20 tics before the next sweep, about every 29 ms (ASM 4041-4077,
4122-4126). A key must read the same on three sweeps before it counts
(ASM 4128-4137); held, it repeats (ASM 4139-4150; MAN p.7).

```panel
2 ROWS
8 COLUMNS
ROW 0 0-7
ROW 1 8-E
F OWN LINE
F+0 RESET
SWEEP 29 MS
3 SWEEPS SAME
```

### Key codes {CODES}

After a sweep the handler forms a key code (ASM 4101-4120):

| Key | Code |
|---|---|
| none | 00 |
| 0-7 | 80-87 |
| 8-E | 88-8E |
| F alone | 8F |
| F held with another key | 90-9E: 90 + that key |

How F works depends on `KEYBFMODE` at FFC1 (ASM 4085-4096, 7323). In
shift mode (90), F down makes 90 and waits; another key pressed with it
makes 9n; F released alone, or held until it repeats, becomes 8F, the
plain F key (ASM 4159-4185; MAN p.7). In hex mode (8F), F is simply
8F. The monitor uses hex mode while you type digits and shift mode
otherwise (ASM 696, 4385, 4236-4237).

`IC_KEY` (00B9) returns the code in A, 80-9E, with Z clear, and clears
it so each press is read once; Z set means no key (ASM 3439-3451).
Codes reach it only after `LED_UPDATE` (00BC) has pointed key events at
it (ASM 6924-6929); see Firmware › LED and keys.

```panel
0-F 80-8F
F+N 9N
NONE 00
FFC1=90 SHIFT
FFC1=8F HEX
CALL 00B9
Z=NONE
```

### Beeper {BEEP}

The beeper sounds with bit 0 of FFE7, the x7 annunciator (ASM 108,
7358). At each key the interrupt handler turns it on and starts a count
in `BEEP_TO` (FFB2) and turns it off when the count runs out, one count
per keypad sweep (ASM 4198-4201, 4252-4262, 7314). `BEEP` (005A) stores
A in that count, so A sets the length of a beep in sweeps of about
29 ms (ASM 6918-6919).

```panel
CALL 005A
A=TIME
1=29 MS
FFE7 BIT 0
FFB2 COUNT
```

### Without the panel {NO FP}

With no front panel there is no timer interrupt. The firmware still
runs from the serial port, but nothing scans keys or display, the tic
counter stops, `DELAY_A` cannot be used, and HALT and Ctrl-C are not
noticed; a running program keeps the machine until it jumps back or the
reset is pressed (MAN p.4; ASM 3977-3979, 7405). Single step needs the
panel too (ASM 4606-4612).

Port 40 is then a free 7-bit output and input port, with bit 7 still
the serial line (MAN p.4-5).

```panel
NO INT
NO TICS
NO STEP
NO CTRL-C
NO DELAY_A
PORT 40 FREE
```

## Timer {TICS}

The front panel's timer interrupts the Z80 about every millisecond. The
firmware's interrupt handler uses it to scan the display and keypad,
count tics, and watch the running program.

```panel
1 MS
RST 38
```

### Tic rate {RATE}

The timer fires every 4096 T-states, 1.024 ms at 4 MHz (ASM 3815, 4648;
MAN p.11). Its request shows as bit 6 of port 40 in, and any write to
port 40 clears it (ASM 250, 267). The Z80 runs in interrupt mode 1, so
each request is an RST 38 (ASM 386, 425).

The handler adds one to the 16-bit `TicCounter` at FFF0 at every tic
(ASM 3971-3974, 7375). Reading its low byte is a cheap clock; `DELAY_A`
uses it (ASM 2134-2140).

```panel
4096T
1 MS
IM 1
IN 40 BIT 6
OUT 40 CLEARS
FFF0 COUNT
```

### Two sources {SOURCE}

The timer and the BIT port's start bit share the interrupt. The
dispatcher, at FB2A in RAM, selects the EPROM, reads port 40, and goes
to the receive code if bit 7 (RX) is low, to the timer code if bit 6 is
high, or else just clears the request (ASM 6985-6997). A start bit wins
over the timer (ASM 6992).

```panel
IN 40
BIT 7=0 RX
BIT 6=1 TIMER
RX 1ST
ISR AT FB2A
```

### Cost {COST}

The source works out an average of 515 T per tic while the display shows
a register, about 13% of the processor; plain tics take about 463 T
(ASM 3787-3816). The manual gives about 12% (MAN p.7). Timed loops in a
program run that much slower while interrupts are on.

```panel
13 PERCENT
515T A TIC
463T PLAIN
```
