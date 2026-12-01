# The machine {CARD}

The Z80 Membership Card is a stack of small boards: a CPU board, an
optional front panel, and an optional SIO board with more RAM, a real
UART and a micro-SD slot. This domain describes the hardware as a
program sees it: where memory is, what each port does, how the serial
lines, the SD card and the front panel work.

```panel
THE Z80 MEMBERSHIP CARD IS A STACK OF SMALL BOARDS: A CPU BOARD, AN OPTIONAL FRONT PANEL, AND AN OPTIONAL SIO BOARD WITH MORE RAM, A REAL UART AND A MICRO-SD SLOT.
THIS PART DESCRIBES THE HARDWARE AS A PROGRAM SEES IT.
```

## Boards {BOARDS}

Up to three boards, plus a prototyping board, stack on one another with
no backplane (ASM 64-75; MAN p.1). The firmware works out at every
start which of them are fitted.

```panel
UP TO THREE BOARDS AND A PROTOTYPING BOARD STACK ON ONE ANOTHER, WITH NO BACKPLANE. THE ROM FINDS OUT AT EVERY START WHICH OF THEM ARE FITTED.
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
THE CPU BOARD ALONE IS A COMPLETE COMPUTER: A Z80 AT 4 MHZ, A 5 VOLT REGULATOR, A 32K ROM AT 0000-7FFF HOLDING THE FIRMWARE, AND 32K OF RAM AT 8000-FFFF.
PORT 40 IS BOTH ITS ONE 8 BIT INPUT PORT AND ITS ONE 8 BIT OUTPUT PORT. THE TOP BIT OF EACH IS THE BIT-BANGED SERIAL LINE, SO THE BOARD CAN TALK TO A TERMINAL ON ITS OWN AT 9600 BAUD.
BASIC, BY DAVE DUNFIELD, IS ALSO IN THE ROM. IT RUNS WHEN THE ROM FINDS NO OTHER BOARD FITTED.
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
THE FRONT PANEL ADDS SEVEN 7 SEGMENT DIGITS, D1 TO D7, SEVEN LEDS UNDER THEM, X1 TO X7, A SIXTEEN KEY HEX KEYPAD, A BEEPER, AND THE 1 MS TIMER THAT INTERRUPTS THE Z80.
NO PORTS BELONG TO THE PANEL ITSELF. THE DISPLAY AND KEYPAD ARE DRIVEN THROUGH PORT 40 ON THE CPU BOARD, AND THE PANEL'S COUNTER DECIDES WHICH DIGIT AND WHICH KEYPAD COLUMN PORT 40 REACHES AT ANY MOMENT.
THE TIMER INTERRUPT IS WHAT MAKES THE PANEL WORK. WITHOUT IT THE ROM CANNOT SCAN THE DISPLAY OR KEYPAD, COUNT TICS, OR WATCH FOR HALT AND CTRL-C.
```

### SIO board {SIO}

The SIO board adds a RAM chip of 32K, 128K or 512K that can replace the
EPROM in the low 32K, 32K at a time; an 8250 (or 16C450) UART that the
source calls the ACE; and a micro-SD slot driven by bit-banged SPI (ASM
69-72, 273-343; MAN p.3, p.17-19). With it the card runs CP/M 2.2 from
disk images on the SD card. It also has three LEDs: SD access, SD write
and a spare (MAN p.21).

```panel
THE SIO BOARD ADDS A RAM CHIP OF 32K, 128K OR 512K THAT CAN REPLACE THE ROM IN THE LOW 32K, ONE 32K BANK AT A TIME.
THE UART ON IT IS AN 8250 OR 16C450, WHICH THE SOURCE CALLS THE ACE, AND ITS MICRO-SD SLOT IS DRIVEN BY BIT-BANGED SPI. WITH THIS BOARD THE CARD RUNS CP/M FROM DISK IMAGES ON THE SD CARD.
THREE LEDS ARE ON THE SIO BOARD: SD ACCESS, SD WRITE AND A SPARE.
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
HW_LIST AT FF95 HOLDS WHICH BOARDS THE ROM FOUND AT THE LAST START. BIT 0 IS THE FRONT PANEL AND BIT 1 IS THE SIO BOARD.
THE PANEL TEST WRITES PORT 40 AND EXPECTS THE COLUMN COUNTER IN BITS 0-2 OF PORT 40 TO STEP 0, 1, 2 AND SO ON. TEN WRONG READINGS MEAN NO PANEL.
THE SIO TEST OPENS THE ACE'S DIVISOR LATCH AND WRITES AND READS BACK ALL 256 VALUES OF THE LOW DIVISOR BYTE AT C8.
00 CPU BOARD ALONE
01 FRONT PANEL
02 SIO BOARD
03 PANEL AND SIO
```

### Power {SUPPLY}

The CPU board's regulator takes 6-8 V unregulated on JP2 pin 20, or a
regulated 5 V can go to pin 19; pin 10 is ground (MAN p.1).

```panel
POWER GOES IN ON JP2. THE CPU BOARD'S REGULATOR TAKES 6-8 VOLTS UNREGULATED ON PIN 20, OR A REGULATED 5 VOLTS CAN GO TO PIN 19. PIN 10 IS GROUND.
PIN 10 GROUND
PIN 19 5 VOLTS
PIN 20 6-8 VOLTS
```

## Memory map {ADDR}

The Z80 sees 64K. The top half is always the CPU board's RAM. The bottom
half is the EPROM after a reset, and can be switched to a 32K bank of
the SIO board's RAM.

```panel
THE Z80 SEES 64K OF MEMORY. THE TOP HALF IS ALWAYS THE CPU BOARD'S RAM. THE BOTTOM HALF IS THE ROM AFTER A RESET, AND CAN BE CHANGED TO A 32K BANK OF THE SIO BOARD'S RAM.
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
PROGRAMS, DATA AND STACKS BELONG BELOW FA00. THE ROM USES FA00-FFFF FOR ITS BUFFERS, STACKS AND VARIABLES: ITS LINE BUFFER STARTS AT FA00 AND ITS STACK GROWS DOWN FROM FAFE. THE MANUAL'S ADVICE TO KEEP CLEAR OF FE00-FFFF IS NOT ENOUGH.
THE T COMMAND'S RAM TEST DOES NOT REFUSE PAGES FA-FF, WHICH CANNOT BE TESTED, SO KEEP ITS RANGE BELOW FA.
IN THE ROM, 0000-00FF HOLDS THE RESTART AND INTERRUPT ENTRIES AND THE TABLE OF ENTRY POINTS. THE START CODE BEGINS AT 0100, THE 7 SEGMENT FONT IS AT 2900-297F AND BASIC STARTS AT 2A00.
UNDER CP/M ALL 64K IS RAM. THE LOADER CHANGES READS OF THE LOW HALF TO SIO RAM, IN THE BANK THE ROM CHOSE AT START, WHICH IS BANK 0.
0000-7FFF ROM OR SIO RAM
8000-F9FF FREE RAM
FA00-FFFF RAM THE ROM USES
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
PORT C1 CHOOSES WHAT A READ FROM 0000-7FFF SEES. BIT 0 IS 0 FOR THE ROM AND 1 FOR SIO RAM. A RESET CHOOSES THE ROM.
A WRITE TO 0000-7FFF ALWAYS GOES INTO THE CHOSEN SIO RAM BANK, EVEN WHILE THE ROM IS BEING READ. SO A PROGRAM RUNNING IN THE ROM CAN FILL THE RAM BENEATH IT, WHICH IS HOW THE MONITOR AND THE HEX LOADER PUT CODE BELOW 8000.
THE INTERRUPT HANDLER CHANGES TO THE ROM ON ENTRY, AND ON EXIT GOES BACK TO THE CHOICE KEPT IN RRSTATE AT FFD9. SO INTERRUPTS RUN WHICHEVER IS CHOSEN.
WITHOUT THE SIO BOARD, 0000-7FFF IS THE ROM ONLY, AND WRITES TO IT GO NOWHERE.
```

### Bank select {SELECT}

<!-- ops: pCC -->

The SIO RAM is cut into 32K banks, and the low four bits of the ACE's
modem control register, port CC, choose which one appears at 0000-7FFF
(ASM 309-314, 340). The firmware writes the bank number there directly
(`OUT (CC),A` with A = 0-15, ASM 1134-1138). The four lines are
inverted on their way to the RAM, and a reset of the ACE sets them all
high, which is bank 0 (ASM 309-310; JR 458).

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
firmware (LAYOUT; JR 7-9).

```panel
PORT CC, THE ACE'S MODEM CONTROL REGISTER, CHOOSES WHICH 32K BANK OF SIO RAM APPEARS AT 0000-7FFF. THE ROM WRITES THE BANK NUMBER, 0-15, TO ITS LOW FOUR BITS WITH OUT (CC),A.
A 32K RAM CHIP HAS ONE BANK, AND THE BANK BITS DO NOTHING. A 128K CHIP HAS BANKS 0-3 ONLY, AND BIT 2 OF THE BANK NUMBER MUST BE 0. A 512K CHIP HAS BANKS 0-15.
EVERY START, COLD OR WARM, CHOOSES BANK 0, AND CP/M RUNS IN BANK 0. A RESET OF THE ACE ALSO GIVES BANK 0.
READ_RAMROM AT FFDB KEEPS THE ROM'S CHOICE: BIT 0 IS 1 FOR RAM OR 0 FOR ROM, AND BITS 1-4 ARE THE BANK. THE TERMINAL'S U COMMAND AND THE KEYPAD'S 9 KEY CHANGE IT.
THE V15JR BUILD FOR RAM BANK 15 RUNS FROM THAT BANK IN PLACE OF THE ROM. THERE, WRITES TO 0000-7FFF LAND IN THE RUNNING FIRMWARE.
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
8000-FFFF IS THE CPU BOARD'S OWN RAM AND IS NOT TOUCHED BY BANK CHANGES. CODE THAT CHANGES BANKS, THE STACK, AND ANYTHING THE INTERRUPT HANDLER NEEDS MUST BE HERE.
INTERRUPT DISPATCH CODE IS COPIED UP TO FB2A BY THE ROM FOR THIS REASON, AND ITS JUMP-TO-RAM ROUTINE IS JUST AFTER IT AT FB53.
A COLD START LEAVES THE PC REGISTER AT 8000, SO A PROGRAM LOADED THERE RUNS WITH THE KEYPAD'S 4 KEY OR THE TERMINAL'S G COMMAND.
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
PAGE ZERO OF THE ROM HOLDS THE RESET, RESTART, INTERRUPT AND NMI ENTRIES AND THE ENTRY POINT TABLE. RST 38 AT 0038, THE INTERRUPT ENTRY, DOES EX AF,AF' AND EXX, THEN JUMPS THROUGH THE POINTER AT FFCE. THE NMI AT 0066 PUSHES HL AND JUMPS THROUGH THE POINTER AT FFDC.
WHEN THE SD LOADER STARTS, IT COPIES THE RST 38 CODE INTO THE RAM UNDER 0038, SO THAT INTERRUPTS STILL RUN ONCE RAM IS CHOSEN.
0000 RESET: DI, JP 0100
0008-0030 EACH A BARE RET
0038 INTERRUPT ENTRY
0042-0065 ENTRY POINTS
0066 NMI
006B-00F4 ENTRY POINTS
```

## I/O ports {PORTS}

The Z80 has 256 I/O ports. This machine uses a block at 40-5F on the CPU
board and C0-CF on the SIO board.

```panel
THE Z80 HAS 256 INPUT AND OUTPUT PORTS. THIS CARD USES 40-5F ON THE CPU BOARD AND C0-CF ON THE SIO BOARD.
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
PORTS 40 TO 5F ARE ALL THE SAME PORT, BECAUSE THE CPU BOARD DECODES ONLY THREE ADDRESS LINES. PORTS OUTSIDE 40-5F AND C0-CF ARE FREE, AND AN UNUSED INPUT PORT READS 00 ON THE MANUAL'S CARD.
40-5F PANEL AND SERIAL
C0 SD CLOCK
C1 ROM OR RAM AT 0000
C4 SD CARD SELECT
C5 SD DATA OUT
C6 GREEN LED
C7 ACE RESET
C8-CF ACE REGISTERS
```

### Port 40 out {OUT 40}

<!-- ops: p40 -->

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

Every write, whatever the data, also clears the timer interrupt and
steps the panel's column counter to the next digit (ASM 250). The
firmware's interrupt handler writes port 40 once per tic, and that is
what multiplexes the display. A program that writes port 40 itself
moves the scan and clears the interrupt, so while the firmware is
running it is better to write the display buffer at FFE0 (see Front
panel › Display). Keep bit 7 set in anything written, or the serial
line sees a start bit (ASM 258, 3417).

On a CPU board with no panel, port 40 is a plain output port, but the
serial output code writes the byte in `SCAN_LED` (FFF5) to it between
bits; the manual advises writing a value to both port 40 and FFF5, with
bit 7 set (MAN p.4; ASM 3558-3566, 7380).

```panel
A WRITE TO PORT 40 DRIVES THE DISPLAY COLUMN THAT THE PANEL'S COUNTER HAS CHOSEN, AND THE SERIAL TX LINE ON BIT 7. EVERY WRITE, WHATEVER THE DATA, ALSO CLEARS THE TIMER INTERRUPT AND STEPS THE COUNTER TO THE NEXT COLUMN.
KEEP BIT 7 SET IN ANYTHING WRITTEN, OR THE SERIAL LINE SEES A START BIT. WHILE THE ROM IS RUNNING IT IS BETTER TO WRITE THE DISPLAY BUFFER AT FFE0, BECAUSE A PROGRAM THAT WRITES PORT 40 ITSELF STEPS THE SCAN AND CLEARS THE INTERRUPT.
ON A CPU BOARD WITH NO PANEL, PORT 40 IS A PLAIN OUTPUT PORT, BUT THE SERIAL OUTPUT CODE WRITES THE BYTE IN SCAN_LED AT FFF5 TO IT BETWEEN BITS. SO WRITE YOUR VALUE TO BOTH PORT 40 AND FFF5, WITH BIT 7 SET.
BIT 0 D, OR LED7
BIT 1 E, OR LED6
BIT 2 F, OR LED5
BIT 3 B, OR LED4
BIT 4 A, OR LED3
BIT 5 G, OR LED2
BIT 6 C, OR LED1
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
A READ OF PORT 40 GIVES THE COLUMN THE PANEL IS SCANNING, THE KEYS DOWN IN THAT COLUMN, THE TIMER'S REQUEST AND THE SERIAL RX LINE. A KEY IN ROW 0 OR ROW 1 READS AS 0 WHEN IT IS DOWN, BUT THE F KEY READS AS 1 WHEN IT IS DOWN.
THE F KEY HAS ITS OWN LINE, SEEN IN ANY COLUMN, SO THAT IT CAN ACT AS A SHIFT KEY. WITH NO PANEL, BITS 0-6 ARE THE CPU BOARD'S GENERAL INPUT LINES.
BITS 0-2 COLUMN, 0-7
BIT 3 A KEY 0-7, 0 IS DOWN
BIT 4 A KEY 8-E, 0 IS DOWN
BIT 5 F KEY, 1 IS DOWN
BIT 6 TIMER REQUEST
BIT 7 SERIAL RX, 1 IS IDLE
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
THE SIO BOARD'S LATCH HOLDS EIGHT SINGLE BITS AT PORTS C0-C7. OUT (C0+N),A SETS BIT N TO BIT 0 OF A, AND THE OTHER BITS OF A DO NOT MATTER. WRITING 1 TO C7 HOLDS THE ACE IN RESET. THE ROM DOES THAT AT THE VERY START, AND RELEASES IT ONCE THE REGISTERS ARE SAVED.
C0 SD CLOCK
C1 0 FOR ROM, 1 FOR RAM
C2 C3 SPARE, PINS 6 AND 7
C4 SD CARD SELECT
C5 SD DATA OUT
C6 GREEN LED, PIN 11
C7 ACE RESET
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
THE ACE UART HAS EIGHT REGISTERS AT PORTS C8-CF. WHILE BIT 7 OF THE LINE CONTROL REGISTER AT CB IS SET, C8 AND C9 ARE THE LOW AND HIGH DIVISOR BYTES. IN THE LINE STATUS AT CD, BIT 0 MEANS A BYTE HAS ARRIVED AND BIT 5 MEANS THE ACE IS READY FOR A BYTE TO SEND.
HANDSHAKE PINS OF THE ACE ARE USED UP ON THE BOARD. THE FOUR MODEM CONTROL OUTPUTS AT CC CHOOSE THE RAM BANK, AND BIT 7 OF THE MODEM STATUS AT CE, THE DCD INPUT, IS THE SD CARD'S DATA OUT, INVERTED. THE ROM DOES NOT USE THE ACE'S INTERRUPT LINE.
C8 DATA
C9 INTERRUPT ENABLE
CA INTERRUPT ID
CB LINE CONTROL
CC BANK SELECT
CD LINE STATUS
CE SD DATA IN, BIT 7
CF SCRATCH, NOT USED
```

## Serial {SERIAL}

There are two serial ports: one bit-banged by the Z80 through port 40,
called BIT, and the ACE UART on the SIO board, called ACE (MAN p.17).
Both run at 9600 baud, 8 data bits, no parity, one stop bit by default
(ASM 96, 3492-3501).

```panel
THERE ARE TWO SERIAL PORTS. ONE IS BIT-BANGED BY THE Z80 THROUGH PORT 40 AND IS CALLED BIT. THE OTHER IS THE ACE UART ON THE SIO BOARD AND IS CALLED ACE. BOTH START AT 9600 BAUD WITH 8 DATA BITS, NO PARITY AND ONE STOP BIT.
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
THE BIT PORT SENDS ON BIT 7 OF PORT 40 OUT AND RECEIVES ON BIT 7 OF PORT 40 IN. THE FALLING EDGE OF A START BIT INTERRUPTS THE Z80, AND THE INTERRUPT HANDLER THEN TIMES THE EIGHT DATA BITS ITSELF AND PUTS THE BYTE IN THE RECEIVE BUFFER.
SENDING SHARES THE PORT WITH THE DISPLAY. EACH BYTE IS FIRST SPREAD OVER A TEN BYTE BUFFER AT FFF6, ONE BYTE FOR EACH BIT TIME, EACH HOLDING THE DISPLAY BYTE DUE THEN WITH BIT 7 SET TO THE SERIAL BIT. SO THE DISPLAY GOES ON SCANNING WHILE THE BYTE GOES OUT.
INTERRUPTS ARE OFF WHILE A BYTE IS SENT, ABOUT A MILLISECOND, BUT THE SENDER WATCHES FOR AN INCOMING START BIT AND RECEIVES THAT BYTE TOO.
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
THE BIT PORT RUNS ONLY AT 9600 BAUD, BECAUSE ITS SPEED IS FIXED BY COUNTS IN THE CODE. AT 4 MHZ ONE BIT IS ABOUT 417T.
THE RECEIVE HANDLER REACHES THE START BIT 25 TO 200T AFTER ITS EDGE AND CHECKS IT TWICE MORE. IT WAITS ABOUT ONE AND A HALF BIT TIMES TO REACH THE MIDDLE OF THE FIRST DATA BIT, THEN SAMPLES EACH BIT 416T APART.
THE STOP BIT IS NOT CHECKED. THE HANDLER WAITS FOR THE LINE TO GO IDLE BEFORE IT RETURNS.
```

### ACE port {ACE}

The firmware programs the UART for 8 bits, no parity, one stop bit
(line control 03) with the divisor from `ACE_BAUD` at FF8F, high byte
always 0 (ASM 3492-3501, 7284). It polls: a byte is waiting when line
status bit 0 is 1, and a byte may be sent when bit 5 is 1 (ASM
3458-3490). The ACE's interrupt is not used (MAN p.17).

```panel
THE ACE PORT IS POLLED, AND ITS INTERRUPT IS NOT USED. A BYTE IS WAITING WHEN BIT 0 OF THE LINE STATUS IS 1, AND A BYTE MAY BE SENT WHEN BIT 5 IS 1.
THE ROM SETS THE UART FOR 8 BITS, NO PARITY AND ONE STOP BIT, WHICH IS 03 IN THE LINE CONTROL REGISTER. THE DIVISOR COMES FROM ACE_BAUD AT FF8F, AND ITS HIGH BYTE IS ALWAYS 0.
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
ACE_BAUD AT FF8F HOLDS THE ACE'S DIVISOR, AND THE SPEED IS 115200 DIVIDED BY IT. A COLD START SETS 0C, WHICH IS 9600 BAUD, AND A WARM START KEEPS THE SPEED YOU CHOSE. THE TERMINAL'S P COMMAND SHOWS THE DIVISOR AND TAKES A NEW ONE.
01 115200
02 57600
03 38400
06 19200
0C 9600
18 4800
30 2400
60 1200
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
SET_IO CHOOSES THE CONSOLE PORT FROM THE VALUE IN C: 1 IS THE BIT PORT, 2 IS THE ACE, AND 3 IS BOTH, WITH OUTPUT TO BOTH AND INPUT FROM EITHER. IT FILLS THE POINTERS PUTCHAR_EXE AT FF90 AND INCHAR_EXE AT FF92, WHICH THE ROM'S CHARACTER ROUTINES GO THROUGH.
CARRY SET MEANS THE CHOICE WAS REFUSED BECAUSE THE HARDWARE IS NOT THERE. WITH C=3 AND ONLY ONE BOARD, THAT ONE IS USED. C=4 IS MEANT FOR THE DISPLAY AND KEYPAD BUT ALWAYS FAILS.
AT A COLD START THE ROM CHOOSES BY WHAT IT FOUND, SO WITH BOTH BOARDS FITTED THE CONSOLE IS BOTH PORTS. THE TERMINAL KEYS 1, 2 AND 3 CHANGE IT, AND Y SHOWS WHICH PORT YOU ARE ON.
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
BYTES FROM THE BIT PORT GO INTO A 256 BYTE RING AT FE00-FEFF. WHEN IT IS FULL THE OLDEST BYTE IS DROPPED. THE ACE HAS NO BUFFER BEYOND THE UART'S OWN ONE BYTE.
THE HEAD POINTER AT FFCA POINTS AT THE LAST BYTE STORED, AND THE TAIL POINTER AT FFCC AT THE LAST BYTE READ. EACH STEPS ON BY ONE BEFORE IT IS USED, AND THEY ARE EQUAL WHEN THE BUFFER IS EMPTY.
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
THE BIT PORT COUNTS ITS ERRORS IN THREE BYTES AT FF8C-FF8E. EACH STOPS AT FF AND DOES NOT WRAP, AND A COLD START CLEARS ALL THREE.
FF8D COUNTS A MISSING STOP BIT ONLY FOR A BYTE RECEIVED WHILE ANOTHER IS BEING SENT, BECAUSE THE RECEIVE INTERRUPT DOES NOT TEST THE STOP BIT.
FF8C FALSE START BITS
FF8D MISSING STOP BITS
FF8E OVERRUNS
```

## SD card {SDCARD}

The SIO board's micro-SD socket is driven in SPI mode, every clock
pulse by the Z80 (MAN p.19). The firmware can find files in the root
directory of a FAT16 partition, read them, and write back sectors of
files that already exist; it cannot create or extend a file (MAN p.19).

```panel
THE SIO BOARD'S MICRO-SD SOCKET IS DRIVEN IN SPI MODE, WITH EVERY CLOCK PULSE MADE BY THE Z80.
THE ROM CAN FIND FILES IN THE ROOT DIRECTORY OF A FAT16 PARTITION, READ THEM, AND WRITE BACK SECTORS OF FILES THAT ALREADY EXIST. IT CANNOT CREATE OR EXTEND A FILE.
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
THE SD CARD IS WIRED TO FOUR PORT BITS. THE CLOCK IS C0: WRITING 1 THERE HOLDS IT LOW, AND EACH IN A,(C0) THEN PULSES IT HIGH ONCE. THE CARD SELECT IS BIT 0 OF C4, AND 0 SELECTS THE CARD.
DATA TO THE CARD, MOSI, IS BIT 0 OF C5. DATA FROM THE CARD, MISO, IS BIT 7 OF THE ACE'S MODEM STATUS AT CE, AND IT IS INVERTED.
ONE BYTE GOES OUT AND ONE COMES IN TOGETHER, HIGH BIT FIRST. FOR EACH BIT THE ROM READS CE, WRITES THE OUTGOING BIT TO C5, THEN PULSES THE CLOCK. AFTER EIGHT BITS IT COMPLEMENTS THE RESULT TO UNDO THE INVERSION. TO READ, IT SENDS FF.
DESELECTING THE CARD ALSO WRITES 1 TO C0 AND C6.
C0 CLOCK
C4 CARD SELECT
C5 MOSI
CE BIT 7 MISO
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
INIT_SDCARD STARTS THE CARD IN THE USUAL SPI WAY. IT RETURNS Z SET IF THE CARD IS READY. ON FAILURE IT PRINTS -FAILED AND RETURNS Z CLEAR.
SD_CARD_TYPE AT FF10 KEEPS THE CARD TYPE. A CARD THAT CALLS CMD8 ILLEGAL IS TYPE 1, SD VERSION 1. ONE THAT ECHOES AA IS TYPE 2, OR TYPE 3 IF THE TOP TWO BITS OF ITS OCR ARE SET. TYPE 3 IS HIGH CAPACITY AND IS ADDRESSED BY BLOCK.
THE STEPS ARE: 128 BYTES OF FF WITH THE CARD DESELECTED, THEN CMD0 UP TO 256 TIMES UNTIL THE CARD ANSWERS 01, THEN CMD8 WITH ARGUMENT 1AA, THEN CMD55 AND ACMD41 REPEATED UNTIL THE CARD ANSWERS 00. A TYPE 2 CARD THEN GETS CMD58 TO READ ITS OCR.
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
SD_READ_SEC READS THE SECTOR WHOSE 32 BIT NUMBER IS IN BCDE INTO THE BUFFER AT FC00-FDFF. A SECTOR IS 512 BYTES. SEC_PTR AT FF3D KEEPS THE NUMBER OF THE SECTOR NOW IN THE BUFFER.
FOR CARD TYPES 1 AND 2 THE ROM TURNS THE SECTOR NUMBER INTO A BYTE ADDRESS BY SHIFTING IT LEFT NINE BITS. TYPE 3 CARDS TAKE IT AS IT IS.
A READ SENDS CMD17, TRIED UP TO FIVE TIMES, WAITS FOR THE FE START TOKEN, TAKES 512 BYTES AND DISCARDS THE TWO CRC BYTES.
A WRITE SENDS CMD24, THE FE TOKEN, 512 BYTES AND TWO DUMMY CRC BYTES. IT CHECKS THE CARD'S DATA RESPONSE FOR 05, WAITS WHILE THE CARD IS BUSY, AND ASKS FOR ITS STATUS WITH CMD13. A FAILED WRITE PRINTS -WRITE FAILED: AND AN ERROR CODE 1-5.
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
THE LAST SECTOR WRITTEN IS NOT ON THE CARD UNTIL SOME OTHER SECTOR IS READ. SO READ ANOTHER SECTOR, FOR INSTANCE BY LISTING A DIRECTORY, BEFORE TAKING THE CARD OUT OR TURNING THE POWER OFF.
DIRTY_DATA AT FF0F IS SET NON-ZERO BY A PROGRAM THAT CHANGES THE BUFFER AT FC00. THE NEXT READ OF A DIFFERENT SECTOR THEN WRITES THE CHANGED ONE BACK FIRST. CP/M'S DISK WRITES USE THIS.
SD_READ_SEC READS NOTHING IF THE SECTOR ASKED FOR IS THE ONE ALREADY IN THE BUFFER, WHICH HOLDS ONE SECTOR.
```

### FAT16 {FAT16}

`INIT_FAT` reads sector 0, checks the 55 AA signature, and takes the
first partition entry (ASM 6103-6131):

- the partition type at 1C2 must be 04, 06 or 86 (ASM 6118-6129); the
  v1.5.1 firmware built here also takes 0E, FAT16 with LBA, as Windows
  formats a card (JR 68-69, 6156-6157);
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
INIT_FAT READS SECTOR 0, CHECKS THE 55 AA SIGNATURE AND TAKES THE FIRST PARTITION ENTRY. THE PARTITION TYPE AT 1C2 MUST BE 04, 06 OR 86. THE V151 ROM BUILT HERE ALSO TAKES 0E, FAT16 WITH LBA, AS WINDOWS FORMATS A CARD.
ONLY THE ROOT DIRECTORY IS SEARCHED, AND NAMES ARE 8 CHARACTERS WITH A 3 CHARACTER EXTENSION.
THE PARTITION'S FIRST SECTOR AND SIZE ARE AT 1C6 AND 1CA. INIT_FAT COPIES THE SIZES IT NEEDS FROM THE PARTITION'S BOOT SECTOR INTO FF1F-FF30.
THE FIRST FAT IS AT THE PARTITION START PLUS THE RESERVED SECTORS. THE ROOT DIRECTORY COMES AFTER THE FATS, AND THE DATA AFTER THE ROOT DIRECTORY.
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

The status at +0 is 00 closed, 01 open, or 80 at the end of file reached
by LINE_INPUT. The name is at +1, the first cluster at +12, the current
sector at +18 and the file size at +28 (ASM 7168-7177).

Four of them sit at FB80, FBA0, FBC0 and FBE0 (`SDISKA` to `SDISKD`),
one per CP/M drive (ASM 7180-7183). `FCB_PTR` at FF08 points to the one
in use (ASM 7210; CONST 61). A block must not cross a 256-byte page,
because the firmware adds offsets to its low byte only (ASM 185, 7179).
See Firmware › Files for the routines.

```panel
THE ROM KEEPS ITS OWN 32 BYTE CONTROL BLOCK FOR EACH OPEN FILE. IT IS NOT CP/M'S FCB.
FOUR BLOCKS, SDISKA TO SDISKD, ARE AT FB80, FBA0, FBC0 AND FBE0, ONE FOR EACH CP/M DRIVE. FCB_PTR AT FF08 POINTS TO THE ONE IN USE. A BLOCK MUST NOT CROSS A 256 BYTE PAGE, BECAUSE THE ROM ADDS OFFSETS TO ITS LOW BYTE ONLY.
STATUS, THE BYTE AT +0, IS 00 FOR CLOSED, 01 FOR OPEN, OR 80 AT THE END OF FILE REACHED BY LINE_INPUT.
+0 STATUS
+1 NAME AND EXTENSION
+12 FIRST CLUSTER
+18 SECTOR IN THE FILE
+28 FILE SIZE
```

### LEDs {LEDS}

<!-- ops: pC6 -->

The SIO board has three LEDs: one lit while the card is selected, wired
to the card select; one for writes, which software lights; and a spare
(MAN p.21). The write LED is the latch bit at C6: `SD_WRITE_SEC` writes
0 there as it starts a write, and deselecting the card writes 1 (ASM
333, 6414-6415, 6596-6600).

```panel
THE SIO BOARD HAS THREE LEDS. ONE IS LIT WHILE THE SD CARD IS SELECTED, ONE IS FOR WRITES AND IS LIT BY SOFTWARE, AND ONE IS A SPARE.
THE WRITE LED IS THE LATCH BIT AT C6. SD_WRITE_SEC WRITES 0 THERE AS IT STARTS A WRITE, AND DESELECTING THE CARD WRITES 1.
```

## Front panel {PANEL}

The panel is multiplexed: one digit, or the row of annunciators, is lit
at a time, eight in turn, one step per timer tic. The firmware keeps
what each column should show in eight bytes of RAM and writes the next
one to port 40 at every tic (ASM 3934-3938, 3981-3990).

```panel
THE PANEL IS SCANNED: ONE DIGIT, OR THE ROW OF LEDS, IS LIT AT A TIME, EIGHT IN TURN, ONE STEP FOR EACH TIMER TIC. THE ROM KEEPS WHAT EACH COLUMN SHOULD SHOW IN EIGHT BYTES OF RAM AND WRITES THE NEXT ONE TO PORT 40 AT EVERY TIC.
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
THE DISPLAY BUFFER IS EIGHT BYTES AT FFE0-FFE7. EACH BYTE IS WRITTEN TO PORT 40 AS IT STANDS, SO IT USES THE SEGMENT BITS OF PORT 40 OUT. BIT 7 MUST BE 1, OR THE SERIAL LINE SEES A START BIT. 80 IS A BLANK DIGIT.
TO USE THE DISPLAY YOURSELF, FIRST CALL LED_UPDATE AT 00BC WITH A=0. OTHERWISE THE MONITOR REWRITES THE BUFFER AT EVERY SCAN WHILE IT IS SHOWING A REGISTER, MEMORY OR A PORT.
FFE0 D1, THE LEFT DIGIT
FFE1-FFE5 D2-D6
FFE6 D7, THE RIGHT DIGIT
FFE7 THE LEDS X1-X7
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
EACH SEGMENT OF A DIGIT IS ONE BIT OF ITS BYTE. SEGMENT A IS THE TOP BAR, B TO F FOLLOW CLOCKWISE, AND G IS THE MIDDLE BAR. BIT 7 IS THE SERIAL TX LINE AND MUST STAY 1. THERE IS NO DECIMAL POINT.
DIGIT BYTES, WITH BIT 7 SET: 0 IS DF, 1 IS C8, 2 IS BB, 3 IS F9, 4 IS EC, 5 IS F5, 6 IS F7, 7 IS D8, 8 IS FF, 9 IS FC, A IS FE, B IS E7, C IS 97, D IS EB, E IS B7 AND F IS B6. A DASH IS A0 AND A BLANK IS 80.
A BIT 4
B BIT 3
C BIT 6
D BIT 0
E BIT 1
F BIT 2
G BIT 5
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
FFE7 DRIVES THE SEVEN LEDS UNDER THE DIGITS, ONE BIT EACH. GO BY THE BIT, NOT THE NAME: THE SOURCE CALLS BIT 6 X1 AND DRAWS IT AT THE LEFT, BUT THE 2017 MANUAL NUMBERS THEM FROM THE OTHER END.
BIT 0 BELONGS TO THE ROM: THE INTERRUPT HANDLER SETS AND CLEARS IT TO TIME THE BEEP. THE OTHER BITS ARE REWRITTEN FROM ANBAR_DEF AT FFB3 WHENEVER A KEYPAD COMMAND TIMES OUT.
BIT 0 BEEPER
BIT 1 RUN MODE
BIT 2 MONITOR MODE
BIT 3 SENDING TO A PORT
BIT 4 ALTERING
BIT 5 ENTERING AN ADDRESS
BIT 6 ENTERING A REGISTER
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
THE ROM DRAWS CHARACTERS FROM TWO TABLES. LED_HEX AT 2900 IS SIXTEEN BYTES FOR THE DIGITS 0-F. LED_FONT AT 2920 HOLDS THE CHARACTERS 20-7F, SO THE BYTE FOR A CHARACTER IS AT 2900 PLUS ITS ASCII CODE. EVERY BYTE HAS BIT 7 SET.
LETTERS HAVE THE SHAPES SEVEN SEGMENTS ALLOW, SO UPPER AND LOWER CASE ARE THE SAME FOR B, D, P, R AND S, BUT DIFFER FOR H, N, O, T AND U. K, M, V, W AND X HAVE NO GOOD SHAPE, AND V AND W DRAW AS U.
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
THE SIXTEEN KEYS ARE IN TWO ROWS OF EIGHT COLUMNS, READ THROUGH PORT 40 WHILE THE PANEL SCANS. KEYS 0-7 ARE ROW 0, IN COLUMNS 0-7, AND CLEAR BIT 3 WHEN DOWN. KEYS 8-E ARE ROW 1, IN COLUMNS 0-6, AND CLEAR BIT 4.
THE F KEY HAS ITS OWN LINE, BIT 5, HIGH WHEN DOWN IN EVERY COLUMN, SO IT CAN BE HELD AS A SHIFT. F AND 0 HELD DOWN TOGETHER RESET THE Z80 THROUGH A GATE.
THE INTERRUPT HANDLER SAMPLES ONE COLUMN A TIC, EIGHT IN A ROW, THEN WAITS 20 TICS, SO A SWEEP COMES ABOUT EVERY 29 MS. A KEY MUST READ THE SAME ON THREE SWEEPS BEFORE IT COUNTS. HELD DOWN, IT REPEATS.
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
IC_KEY AT 00B9 RETURNS THE KEY CODE IN A, 80-9E, WITH Z CLEAR, AND CLEARS IT SO THAT EACH PRESS IS READ ONCE. Z SET MEANS NO KEY. CODES REACH IT ONLY AFTER LED_UPDATE AT 00BC HAS POINTED KEY EVENTS AT IT.
KEYBFMODE AT FFC1 SETS WHAT THE F KEY DOES. IN SHIFT MODE, 90, F DOWN GIVES 90 AND WAITS. ANOTHER KEY PRESSED WITH IT GIVES 90 PLUS THAT KEY, AND F RELEASED ALONE, OR HELD UNTIL IT REPEATS, GIVES 8F. IN HEX MODE, 8F, THE F KEY IS SIMPLY 8F.
THE MONITOR USES HEX MODE WHILE YOU TYPE DIGITS AND SHIFT MODE OTHERWISE.
00 NO KEY
80-87 KEYS 0-7
88-8E KEYS 8-E
8F F ALONE
90-9E F WITH ANOTHER KEY
```

### Beeper {BEEP}

The beeper sounds with bit 0 of FFE7, the x7 annunciator (ASM 108,
7358). At each key the interrupt handler turns it on and starts a count
in `BEEP_TO` (FFB2) and turns it off when the count runs out, one count
per keypad sweep (ASM 4198-4201, 4252-4262, 7314). `BEEP` (005A) stores
A in that count, so A sets the length of a beep in sweeps of about
29 ms (ASM 6918-6919).

```panel
BEEP AT 005A SOUNDS THE BEEPER FOR THE TIME IN A, COUNTED IN KEYPAD SWEEPS OF ABOUT 29 MS. IT STORES A IN THE COUNT BEEP_TO AT FFB2.
THE BEEPER SOUNDS WHILE BIT 0 OF FFE7 IS SET, WHICH ALSO LIGHTS THE X7 LED. AT EACH KEY THE INTERRUPT HANDLER TURNS IT ON AND STARTS THE COUNT IN BEEP_TO, THEN TURNS IT OFF WHEN THE COUNT RUNS OUT, ONE COUNT FOR EACH SWEEP.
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
WITH NO FRONT PANEL THERE IS NO TIMER INTERRUPT. THE ROM STILL RUNS FROM THE SERIAL PORT, BUT NOTHING SCANS THE KEYS OR DISPLAY, THE TIC COUNTER STOPS, AND DELAY_A CANNOT BE USED.
HALT AND CTRL-C ARE NOT NOTICED WITHOUT THE PANEL, SO A RUNNING PROGRAM KEEPS THE CARD UNTIL IT JUMPS BACK OR THE RESET IS PRESSED. SINGLE STEP NEEDS THE PANEL TOO.
PORT 40 IS THEN A FREE 7 BIT OUTPUT AND INPUT PORT, WITH BIT 7 STILL THE SERIAL LINE.
```

## Timer {TICS}

The front panel's timer interrupts the Z80 about every millisecond. The
firmware's interrupt handler uses it to scan the display and keypad,
count tics, and watch the running program.

```panel
THE FRONT PANEL'S TIMER INTERRUPTS THE Z80 ABOUT EVERY MILLISECOND. THE ROM'S INTERRUPT HANDLER USES IT TO SCAN THE DISPLAY AND KEYPAD, COUNT TICS, AND WATCH THE RUNNING PROGRAM.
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
THE TIMER FIRES EVERY 4096T, WHICH IS 1024 US AT 4 MHZ. ITS REQUEST SHOWS AS BIT 6 OF PORT 40 IN, AND ANY WRITE TO PORT 40 CLEARS IT. THE Z80 RUNS IN INTERRUPT MODE 1, SO EACH REQUEST IS AN RST 38.
TICCOUNTER AT FFF0 IS A 16 BIT COUNT, AND THE HANDLER ADDS ONE TO IT AT EVERY TIC. READING ITS LOW BYTE IS A CHEAP CLOCK, AND DELAY_A USES IT.
```

### Two sources {SOURCE}

The timer and the BIT port's start bit share the interrupt. The
dispatcher, at FB2A in RAM, selects the EPROM, reads port 40, and goes
to the receive code if bit 7 (RX) is low, to the timer code if bit 6 is
high, or else just clears the request (ASM 6985-6997). A start bit wins
over the timer (ASM 6992).

```panel
THE TIMER AND THE BIT PORT'S START BIT SHARE THE ONE INTERRUPT. THE DISPATCHER AT FB2A IN RAM CHOOSES THE ROM, READS PORT 40, AND GOES TO THE RECEIVE CODE IF BIT 7 IS LOW, OR TO THE TIMER CODE IF BIT 6 IS HIGH. OTHERWISE IT JUST CLEARS THE REQUEST. A START BIT IS TAKEN BEFORE THE TIMER.
```

### Cost {COST}

The source works out an average of 515 T per tic while the display shows
a register, about 13% of the processor; plain tics take about 463 T
(ASM 3787-3816). The manual gives about 12% (MAN p.7). Timed loops in a
program run that much slower while interrupts are on.

```panel
THE TIMER INTERRUPT TAKES ABOUT 13 PERCENT OF THE PROCESSOR. THE SOURCE GIVES AN AVERAGE OF 515T A TIC WHILE THE DISPLAY SHOWS A REGISTER, AND ABOUT 463T FOR A PLAIN TIC. THE MANUAL SAYS ABOUT 12 PERCENT. TIMED LOOPS IN A PROGRAM RUN THAT MUCH SLOWER WHILE INTERRUPTS ARE ON.
```
