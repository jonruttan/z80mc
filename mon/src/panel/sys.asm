; sys.asm -- the SYS menu: the machine's settings.
;
;	Lo	what the views see at 0000-7FFF: the ROM, or the RAM under it
;	PAGE	which of the SIO board's 16 pages of RAM that is
;	Port	the console: the bit-banged line, the ACE, or both
;	bAud	the ACE's speed
;	bEEP	the key beep
;	boot	start the SD card, as the monitor's S does
;	rESEt	a hard reset
;	End	back to the monitor, as F+E does
;
; Lo and PAGE are the monitor's own (READ_RAMROM, ZMCV15.ASM 1119-1138),
; kept in step with it.  They change what the byte, text, line and code
; views read and write, and what Find searches.  The panel itself, the
; debugger and a program it runs stay on the ROM: the panel calls the ROM
; for its keys, its display and the card.  A view reaches the RAM by
; switching it in for a moment with interrupts off (LOWIN, LOWOUT).

VSET_IO		EQU	00B6H		;C = 1 bit, 2 ACE, 3 both; CY when not fitted
HW_SETIO	EQU	0FF94H		;which it is now
ACE_BAUD	EQU	0FF8FH		;the ACE's divisor: 12 is 9600
FILENAME	EQU	0FF43H		;the file the SD start runs: name (8), type (3)
READ_RAMROM	EQU	0FFDBH		;the monitor's: bit 0 RAM, bits 1-4 the page
ACE_DATA	EQU	0C8H
ACE_BAUD0	EQU	0C8H
ACE_BAUD1	EQU	0C9H
ACE_LCR		EQU	0CBH
ACE_OUT		EQU	0CCH		;the page of RAM

;----------------------------------------------------------------------
; Low memory as the views are set to see it.

; Switch the RAM in, if the views are set to it.  Interrupts go off until
; LOWOUT.  The debug view sees what a program runs in: the ROM.
LOWIN		LD	A,(LOMODE)
		OR	A
		RET	Z
		LD	A,(VIEW)
		CP	V_DBG
		RET	Z
		DI
		LD	A,1
		OUT	(RAMROM),A
		RET

; And the ROM back.  AF is kept.
LOWOUT		PUSH	AF
		LD	A,(LOMODE)
		OR	A
		JR	Z,LOWOUT1
		XOR	A
		OUT	(RAMROM),A
		EI
LOWOUT1		POP	AF
		RET

; A = the byte at HL, as the views see it.
RDHL		CALL	LOWIN
		LD	A,(HL)
		JP	LOWOUT

; The byte at HL = A, likewise.
WRHL		PUSH	AF
		CALL	LOWIN
		POP	AF
		LD	(HL),A
		JP	LOWOUT

; The instruction at HL, likewise.
DIS		CALL	LOWIN
		CALL	DIS0
		JP	LOWOUT

; Z when there is no SIO board; it says so.
NEEDSIO		LD	A,(HW_LIST)
		AND	02H
		RET	NZ
		LD	HL,S_NOSIO
		CALL	SAYQ
		XOR	A
		RET

; Tell the board and the monitor what Lo and PAGE are.
SYSAPPLY	LD	A,(HW_LIST)
		AND	02H
		RET	Z
		LD	A,(LOPAGE)
		OUT	(ACE_OUT),A
		ADD	A,A
		LD	HL,LOMODE
		OR	(HL)
		LD	(READ_RAMROM),A
		RET

;----------------------------------------------------------------------
; The settings.  Each is a count, then what gives its value now, what
; sets it, and what names value A into MNAME.

SET_LO		DB	2
		DW	LOGET,LOSET,LONAME
SET_PAGE	DB	16
		DW	PGGET,PGSET,PGNAME
SET_PORT	DB	3
		DW	POGET,POSET,PONAME
SET_BAUD	DB	8
		DW	BDGET,BDSET,BDNAME
SET_BEEP	DB	2
		DW	BEGET,BESET,BENAME

; MNAME = name A of the six-letter names at HL.
NAME6		LD	E,A
		ADD	A,A
		ADD	A,E
		ADD	A,A
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	DE,MNAME
		LD	BC,6
		LDIR
		XOR	A
		LD	(DE),A
		RET

LOGET		LD	A,(LOMODE)
		RET
LOSET		OR	A
		JR	Z,LOSET1
		PUSH	AF
		CALL	NEEDSIO
		POP	BC
		RET	Z
		LD	A,B
LOSET1		LD	(LOMODE),A
		JR	SYSAPPLY
LONAME		LD	HL,N_LO
		JP	NAME6
N_LO		DB	"roM   ","rAM   "

PGGET		LD	A,(LOPAGE)
		RET
PGSET		PUSH	AF
		CALL	NEEDSIO
		POP	BC
		RET	Z
		LD	A,B
		LD	(LOPAGE),A
		JR	SYSAPPLY
PGNAME		PUSH	AF
		XOR	A
		LD	HL,N_PAGE
		CALL	NAME6
		POP	AF
		LD	DE,MNAME+5
		JP	HEXDIG
N_PAGE		DB	"PAGE  "

POGET		LD	A,(HW_SETIO)
		DEC	A
		CP	3
		RET	C
		XOR	A
		RET
POSET		INC	A
		LD	C,A
		CALL	VSET_IO
		RET	NC
		LD	HL,S_NOTHERE
		JP	SAYQ
PONAME		LD	HL,N_PORT
		JP	NAME6
N_PORT		DB	"bit   ","AcE   ","both  "

; The value is the place of the ACE's divisor in BAUDS; 9600 if it is
; none of them.
BDGET		LD	A,(ACE_BAUD)
		LD	HL,BAUDS
		LD	BC,8*256
BDGET1		CP	(HL)
		JR	Z,BDGET2
		INC	HL
		INC	C
		DJNZ	BDGET1
		LD	C,3
BDGET2		LD	A,C
		RET
BDSET		PUSH	AF
		CALL	NEEDSIO
		POP	BC
		RET	Z
		LD	E,B
		LD	D,0
		LD	HL,BAUDS
		ADD	HL,DE
		LD	A,(HL)
		LD	(ACE_BAUD),A
		LD	A,80H		;as the ROM sets it (ZMCV15.ASM, ACE_SET_BAUD)
		OUT	(ACE_LCR),A
		LD	A,(ACE_BAUD)
		OUT	(ACE_BAUD0),A
		XOR	A
		OUT	(ACE_BAUD1),A
		LD	A,3		;8 data bits, no parity, 1 stop
		OUT	(ACE_LCR),A
		IN	A,(ACE_DATA)
		RET
BDNAME		LD	HL,N_BAUD
		JP	NAME6
BAUDS		DB	96,48,24,12,6,3,2,1
N_BAUD		DB	"1200  ","2400  ","4800  ","9600  "
		DB	"19200 ","38400 ","57600 ","115200"

; BEEPON is the beeper's bit as DRAW keeps or drops it.
BEGET		LD	A,(BEEPON)
		XOR	1
		RET
BESET		XOR	1
		LD	(BEEPON),A
		RET
BENAME		LD	HL,N_BEEP
		JP	NAME6
N_BEEP		DB	"on    ","oFF   "

;----------------------------------------------------------------------
; Leaving.

; Start the SD card, as the monitor's S does: its code is found by its
; first bytes (ZMCV15.ASM 5040: DI, LD HL,0038, LD DE,0038, LD BC,..).
SDBOOT		LD	DE,BOOTPAT
		LD	C,8
		CALL	FINDPAT
		JR	NC,SDBOOT1
		LD	HL,S_NOTHERE
		JP	SAYQ
SDBOOT1		PUSH	HL
		LD	HL,BOOTNAME	;the file it runs is the one last opened,
		LD	DE,FILENAME	;which HELP changes: put the ROM's own back
		LD	BC,11		;(ZMCV15.ASM 871-874)
		LDIR
		LD	A,1		;the keys and the display back to the ROM
		CALL	VLED_UPDATE
		POP	HL
		LD	DE,0		;a return from it is a reset
		PUSH	DE
		JP	(HL)
BOOTPAT		DB	0F3H,21H,38H,00H,11H,38H,00H,01H
BOOTNAME	DB	"Z80MC_GOHEX"

; A hard reset: 0000 with no reason given (ZMCV15.ASM 571-579).
HARD		DI
		XOR	A
		LD	(SOFT_RST_FLAG),A
		JP	0000H

S_NOSIO		DB	"no Sio",0
S_NOTHERE	DB	"not FIt",0

LOMODE		DS	1		;the views see: 0 the ROM, 1 the RAM
LOPAGE		DS	1		;and which page of it
BEEPON		DS	1		;1: the key beep sounds
