; dim.asm -- sixteen levels of brightness on the front panel, by scanning
; the display in a tight loop instead of once a millisecond.
;
;	x -l asm -- -C Z80 -o dim.hex dim.asm
;
; Load dim.hex with the monitor's H and start it with G8000, or put it
; on the SD card as DIM.HEX and run it from there.
;
; What it shows.  The seven digits are all 8s, each brighter than the
; one to its left: 1, 2, 4, 6, 8, 12 and 16 sixteenths.  The six lamps
; are 1, 2, 4, 8, 12 and 16 sixteenths.  The seventh lamp is the beeper
; and stays off.
;
; Keys.  Hold F to scan at the firmware's rate, a column a millisecond,
; and see the same levels flicker.  Any other key goes back to the
; monitor.
;
; How it works.  The firmware writes one column of the display to port
; 40 at each 1 ms interrupt, so the display goes round 125 times a
; second, and a segment lit on one round in sixteen would blink 8 times
; a second.  Here interrupts are off and the loop at SCAN1 writes a
; column every 114 T states, about 29 us at 4 MHz: the display goes
; round some 4400 times a second, and sixteen rounds, each lighting the
; segments whose level is above the round's number, repeat 274 times a
; second.
;
; A write to port 40 steps the panel's column counter and then drives
; the new column, so the byte for column n+1 is written when a read
; says n (as the firmware does, ZMCV15.ASM IRXD_RESET).  Every pass of
; the loop takes the same time whichever column or round it is, so no
; column is lit longer than another.
;
; With interrupts off the firmware scans no keys and counts no time, so
; the loop reads the keys itself, from the same read that gives the
; column.

P40		EQU	40H		;out: a column's segments; in: the column, the keys
SOFT_RST_FLAG	EQU	0FFDFH		;FE: the next reset is a soft one
RRSTATE		EQU	0FFD9H		;what the interrupt routine maps back at 0000
HW_LIST		EQU	0FF95H		;bit 1: the SIO board
RAMROM		EQU	0C1H		;the SIO board's latch: bit 0, RAM at 0000

TX		EQU	80H		;bit 7 of every byte out is the serial line, kept 1
KEYS		EQU	18H		;in: bits 3 and 4, each 0 when a key in this column is down
FBIT		EQU	5		;in: 1 when F is down

NROUND		EQU	16		;rounds to a cycle, and so the levels
ROWS		EQU	9000H		;16 rounds of 8 columns; must start a page
SLOW		EQU	250		;with F held: 250 x 16 T, a millisecond a column

		ORG	8000H

START		DI
		LD	SP,STACK
		LD	A,(HW_LIST)	;with the SIO board, the ROM at 0000, for
		AND	02H		;the way out
		JR	Z,START1
		XOR	A
		LD	(RRSTATE),A
		OUT	(RAMROM),A
START1

; Build ROWS.  In round p, column c, a bit is lit when its level is
; above p.  LEVELS lists each column's bits from bit 6 down to bit 0.
BUILD		LD	HL,ROWS
		LD	C,0		;the round
BUILD1		LD	DE,LEVELS
		LD	B,8		;columns
BUILD2		PUSH	BC
		LD	(HL),0
		LD	B,7		;bits
BUILD3		LD	A,C
		EX	DE,HL
		CP	(HL)		;carry: the round is below the level, so lit
		INC	HL
		EX	DE,HL
		RL	(HL)
		DJNZ	BUILD3
		SET	7,(HL)		;the serial line
		INC	HL
		POP	BC
		DJNZ	BUILD2
		INC	C
		LD	A,C
		CP	NROUND
		JR	NZ,BUILD1

; Wait until no key has been down for 64 ms, so the key that started
; this does not end it.  Each write steps to the next column.
WAITUP		LD	B,64
WAIT1		LD	A,TX
		OUT	(P40),A
		LD	C,0
WAIT2		DEC	C
		JR	NZ,WAIT2
		IN	A,(P40)
		AND	KEYS
		CP	KEYS
		JR	NZ,WAITUP
		DJNZ	WAIT1

; The scan.  H is ROWS' page, B the round times 8, E counts the writes:
; the column steps once a write and so does E, so each column meets
; each round once in 128 writes, wherever the two started.
		LD	H,ROWS/256
		LD	B,0
		LD	E,B
SCAN1		IN	A,(P40)		;11  the column lit now, and its keys
		LD	C,A		;4
		INC	A		;4   the column the write will light
		AND	7		;7
		OR	B		;4
		LD	L,A		;4
		LD	A,(HL)		;7
		OUT	(P40),A		;11
		INC	E		;4
		LD	A,E		;4
		AND	78H		;7
		LD	B,A		;4   the round, for the next write
		LD	A,C		;4
		AND	KEYS		;7
		CP	KEYS		;7
		JR	NZ,LEAVE	;7   a key: out
		BIT	FBIT,C		;8
		JP	Z,SCAN1		;10  114 in all
		LD	A,SLOW		;F: wait out the rest of a millisecond
SCAN2		DEC	A
		JR	NZ,SCAN2
		JP	SCAN1

; Back to the monitor, by a soft reset.
LEAVE		LD	A,0FEH
		LD	(SOFT_RST_FLAG),A
		JP	0000H

; The levels, 0 to 16, a row to a column, bit 6 first.  A digit's bits
; from 6 down are C G A B F E D; the lamps' are x1 to x6, left to
; right, and the beeper.
LEVELS		DB	1,1,1,1,1,1,1
		DB	2,2,2,2,2,2,2
		DB	4,4,4,4,4,4,4
		DB	6,6,6,6,6,6,6
		DB	8,8,8,8,8,8,8
		DB	12,12,12,12,12,12,12
		DB	16,16,16,16,16,16,16
		DB	1,2,4,8,12,16,0

		DS	32
STACK

		END	START
