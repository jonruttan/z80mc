; term.asm -- the panel from a terminal.
;
; The console's keys work the panel as the keypad does, and what the
; display shows is written to it as a line whenever it changes: the
; seven characters, then the lamps, * for one lit.  The line is written
; only once a key has come from the terminal, or when the panel was
; asked for from there, so a card worked from its keypad says nothing.
;
;	0-9 a-f	the keys
;	/ key	F+key
;	Return	D: enter		Esc	B: back
;	Backspace 4			?	7: help
;	arrows	8 2 4 6
;
; Return, Esc, Backspace, ? and the arrows are the plain key where every
; key is a command, and the key with F where digits are data, so they do
; the same thing in every view.

VPUT_CHAR	EQU	0045H
VIN_CHAR	EQU	0051H		;A = a character, or CY when none waits
TESC_N		EQU	40		;turns to wait for what follows an Esc

; A turn's look at the terminal.
TERMIN		CALL	VIN_CHAR
		JR	C,TNONE
		AND	7FH
		LD	C,A
		LD	A,1
		LD	(TERMON),A
		LD	A,(ESCST)
		OR	A
		JR	Z,TCHAR
		DEC	A
		JR	NZ,TARROW
		LD	A,C		;after Esc:
		CP	'['
		JR	NZ,TESC1
		LD	A,2
		LD	(ESCST),A
		RET
TESC1		XOR	A		;something else: the Esc was back, and
		LD	(ESCST),A	;this is a key of its own
		PUSH	BC
		LD	B,0BH
		CALL	TCMD
		POP	BC
		JR	TCHAR
TARROW		XOR	A		;after Esc [: an arrow
		LD	(ESCST),A
		LD	A,C
		SUB	'A'
		CP	4
		RET	NC
		LD	E,A
		LD	D,0
		LD	HL,TARROWS
		ADD	HL,DE
		LD	B,(HL)
		JR	TCMD
; Nothing typed: an Esc that nothing has followed is back.
TNONE		LD	A,(ESCST)
		DEC	A
		RET	NZ
		LD	HL,ESCN
		DEC	(HL)
		RET	NZ
		LD	(ESCST),A
		LD	B,0BH
		JR	TCMD

; The character in C.
TCHAR		LD	HL,SLASH
		LD	E,(HL)
		LD	(HL),0
		LD	A,C
		CP	1BH
		JR	Z,TESC
		LD	B,0DH
		CP	0DH
		JR	Z,TCMD
		LD	B,04H
		CP	08H
		JR	Z,TCMD
		CP	7FH
		JR	Z,TCMD
		LD	B,07H
		CP	'?'
		JR	Z,TCMD
		CP	'/'
		JR	Z,TSLASH
		SUB	'0'		;a hex digit, in either case
		RET	C
		CP	10
		JR	C,TCHAR1
		AND	0DFH
		SUB	7
		CP	10
		RET	C
		CP	16
		RET	NC
TCHAR1		OR	80H
		BIT	0,E
		JR	Z,TCHAR2
		OR	10H
TCHAR2		LD	C,A
		JP	PRESS2
TESC		LD	A,1
		LD	(ESCST),A
		LD	A,TESC_N
		LD	(ESCN),A
		RET
TSLASH		LD	(HL),1
		RET

; Command key B: with F where digits are data.
TCMD		LD	A,(VIEW)
		LD	HL,TDATA
		LD	C,90H
TCMD1		BIT	7,(HL)
		JR	NZ,TCMD2
		CP	(HL)
		JR	Z,TCMD3
		INC	HL
		JR	TCMD1
TCMD2		LD	C,80H
TCMD3		LD	A,B
		OR	C
		LD	C,A
		JP	PRESS2

TARROWS		DB	08H,02H,06H,04H	;up, down, right, left
TDATA		DB	V_BYTE,V_TEXT,V_LINE,V_ENTRY,V_STR,V_CALC,0FFH

;----------------------------------------------------------------------
; The display as a line, when it is not the one last written.  F held
; is left out of the lamps, and the bar that blinks after half a byte
; counts as lit, so neither writes a line by itself.

MIRROR		LD	A,(TERMON)
		OR	A
		RET	Z
		LD	A,(VIEW)	;the reader's line goes out whole, once
		CP	V_READ
		JR	NZ,MIRRORV
		LD	A,(MSGON)
		OR	A
		JR	NZ,MIRRORV
		LD	A,(RSHOWN)
		OR	A
		RET	NZ
		INC	A
		LD	(RSHOWN),A
		JP	TPARA
MIRRORV
		LD	A,(NIB)
		INC	A
		JR	Z,MIRROR0
		LD	A,(VIEW)
		OR	A
		JR	Z,MIRRORB
		CP	V_TEXT
		JR	Z,MIRRORB
		CP	V_LINE
		JR	NZ,MIRROR0
MIRRORB		LD	A,'_'
		LD	(TXT+6),A
MIRROR0		LD	A,(ANN)
		AND	3EH		;not F held, nor the beep
		LD	C,A
		LD	HL,LASTOUT
		CP	(HL)
		JR	NZ,MIRROR2
		LD	DE,TXT
		LD	B,7
MIRROR1		INC	HL
		LD	A,(DE)
		CP	(HL)
		JR	NZ,MIRROR2
		INC	DE
		DJNZ	MIRROR1
		RET
MIRROR2		LD	HL,LASTOUT
		LD	(HL),C
		INC	HL
		EX	DE,HL
		LD	HL,TXT
		PUSH	BC
		LD	BC,7
		LDIR
		POP	BC
		LD	A,0DH
		CALL	VPUT_CHAR
		LD	A,0AH
		CALL	VPUT_CHAR
		LD	HL,TXT
		LD	B,7
MIRROR3		LD	A,(HL)
		OR	A
		JP	P,MIRROR4
		AND	7FH		;segments: the code view's marks,
		LD	E,A
		LD	A,'_'
		DEC	E		;SEG_D: PC
		JR	Z,MIRROR4
		LD	A,E
		CP	SEG_G		;SEG_G + SEG_D: PC at a breakpoint
		LD	A,'='
		JR	Z,MIRROR4
		LD	A,E
		INC	A
		AND	SEG_C		;or the menu's: > with a list under it
		LD	A,'-'
		JR	Z,MIRROR4
		LD	A,'>'
MIRROR4		CALL	VPUT_CHAR
		INC	HL
		DJNZ	MIRROR3
		LD	A,' '
		CALL	VPUT_CHAR
		LD	A,C		;the lamps, left to right
		RLCA
		LD	C,A
		LD	B,6
MIRROR5		RLC	C
		LD	A,'.'
		JR	NC,MIRROR6
		LD	A,'*'
MIRROR6		CALL	VPUT_CHAR
		DJNZ	MIRROR5
		RET

; The reader's line, all of it: a terminal has the room.  It is read
; from the card 63 characters at a time, and then as the reader had it.
TPARA		LD	HL,(RSKIP)
		PUSH	HL
		LD	A,(ROFF)
		PUSH	AF
		LD	A,0FFH		;whatever is drawn next is new
		LD	(LASTOUT+1),A
		LD	A,0DH
		CALL	VPUT_CHAR
		LD	A,0AH
		CALL	VPUT_CHAR
		LD	HL,0
TPARA1		LD	(RSKIP),HL
		CALL	RLOADS
		LD	HL,MNAME
		LD	B,0
TPARA2		LD	A,(HL)
		OR	A
		JR	Z,TPARA3
		CALL	VPUT_CHAR
		INC	HL
		INC	B
		JR	TPARA2
TPARA3		LD	A,B
		CP	LBUF_LEN-1
		JR	C,TPARA4
		LD	HL,(RSKIP)
		LD	DE,LBUF_LEN-1
		ADD	HL,DE
		JR	TPARA1
TPARA4		POP	AF
		LD	(ROFF),A
		POP	HL
		LD	(RSKIP),HL
		JP	RLOADS
