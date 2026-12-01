; calc.asm -- the programmer's calculator, on its own: the keypad and the
; seven digits, run from the v1.5 monitor.  The design is docs/calc.md;
; this is its word half (no reals yet).
;
;	asmx -e -w -C Z80 -o calc.hex calc.asm
;
; Load calc.hex with the monitor's H and start it with G8000.  The stack
; is kept in RAM, so G8000 again comes back to it.
;
; RPN on a 16-deep stack.  Plain keys are digits in the base of the line
; shown; F+keys are the commands:
;	F+D	Enter: X up into Y		F+5	the tree of operations
;	F+A	again: the last operation	F+C	swap X and Y
;	F+3	undo				F+8 F+2	the line above, below
;	F+4 F+6	page the binary line; while typing F+4 rubs out
;	F+7	help on what is shown		F+9	record keys (F+A plays)
;	F+B	drop the number typed; else clear X; twice, clear all
; F+E (the firmware's soft reset) goes back to the monitor.
; Lines: h u d b o r F c i q; a real has r h F.  On b, 0 and 1 are the digits.
;
; The serial line works too: 0-9 a-f are the keys, / then a key is F+key,
; Enter F+D, Esc F+B, Backspace F+4, ? help, the arrows F+8 F+2 F+6 F+4.
; Every change to the display is written to it as a line.
;
; F+0 is the card's reset and F+E the firmware's soft reset.

; The ROM's entry table (resources/roms/v15/ZMCV15.LST).
PUT_CHAR	EQU	0045H		;A = the character; all kept
IN_CHAR		EQU	0051H		;CY clear: A = a character; CY set: none
VIC_KEY		EQU	00B9H		;A = the key, 80+key or 90+key with F; Z when none
VLED_UPDATE	EQU	00BCH		;A = 0: the keys and the display are ours

; The firmware's RAM (resources/roms/v15/ZMCV15.ASM 7314-7376).
LED_DISPLAY	EQU	0FFE0H		;digits 1-7, left to right
LED_ANBAR	EQU	0FFE7H		;the lamps: bit 0 is the beeper, bit 6 the leftmost
HW_LIST		EQU	0FF95H		;the boards fitted: bit 1, the SIO board
RRSTATE		EQU	0FFD9H		;what the interrupt routine maps back at 0000
RAMROM		EQU	0C1H		;the SIO board's latch: bit 0, RAM at 0000
KEYSCAN		EQU	0FFEBH		;the keys down now: 9x while F is held
KEY_PRES_EV	EQU	0FFEDH		;the last key down
KEYDOWN		EQU	0FFEEH		;the key the ROM takes as down; no other counts until all are up
TICS		EQU	0FFF0H		;counts milliseconds
SOFT_RST_FLAG	EQU	0FFDFH		;FE: the next reset is a soft one

TX		EQU	80H		;bit 7 of every display byte: the serial line, kept 1

; The lamps, left to right.
AN_SHIFT	EQU	6		;F is held
AN_TYPE		EQU	5		;a number is being typed
AN_C		EQU	4		;the carry flag
AN_Z		EQU	3		;the zero flag
AN_TREE		EQU	2		;the tree, LooK or help
AN_REC		EQU	1		;recording keys

; The views.
V_CALC		EQU	0
V_TREE		EQU	1
V_LOOK		EQU	2
V_HELP		EQU	3

; The lines of a word.
L_H		EQU	0
L_U		EQU	1
L_D		EQU	2
L_B		EQU	3
L_O		EQU	4
L_R		EQU	5
L_F		EQU	6
L_C		EQU	7
L_I		EQU	8
L_Q		EQU	9
NLINES		EQU	10

; The flags.
F_S		EQU	80H
F_Z		EQU	40H
F_H		EQU	10H
F_P		EQU	04H
F_N		EQU	02H
F_C		EQU	01H

; The stack: DEPTH places of E_LEN bytes: a type, then the number.  Type
; 0 is a word, in two bytes; type 1 is a real, IEEE 754 single precision,
; in four.  Places below the last number are 0.
DEPTH		EQU	16
E_LEN		EQU	5
; What undo keeps: the stack, its count, L, the flags and the size,
; which lie together from CST on.
SNAPLEN		EQU	DEPTH*E_LEN+1+E_LEN+1+1
UNDO_N		EQU	8		;a power of two
REC_MAX		EQU	64

; The tree's items: a type, where, the help, and six characters.
K_OP		EQU	0		;where: an operation
K_SUB		EQU	1		;where: a list
K_FN		EQU	2		;where: a routine, run as it is
K_R1		EQU	3		;where: a routine on reals: X in FA, and out
K_R2		EQU	4		;where: the same, Y in FA and X in FB
K_RC		EQU	5		;where: a real, which is pushed
K_HLP		EQU	6		;where: text to read
ITEM_LEN	EQU	11
TDEPTH_MAX	EQU	4

; An operation: its class, the 8-bit and 16-bit routines, how it runs.
C2		EQU	0		;Y op X: both go, the result is pushed
C1		EQU	1		;op X: X is changed
CK		EQU	2		;Y op X: only the flags change
C0		EQU	3		;only the flags change
CV		EQU	4		;pushes the word in the 8-bit place
CS		EQU	5		;the 16-bit routine does it all
P_INS		EQU	0		;a Z80 instruction, flags and all
P_WIDE		EQU	1		;the same, with S Z P from all 16 bits
P_PLAIN		EQU	2		;a routine: HL, CY when it did not fit
P_BIT		EQU	3		;BIT SET RES: the 8-bit place is the opcode

SEG_E		EQU	02H
SEG_F		EQU	04H
SEG_G		EQU	20H
SEG_C		EQU	40H

MAGIC_V		EQU	0CA1CH

		ORG	8000H

START		LD	SP,STACK
		LD	A,(HW_LIST)	;with the SIO board, the ROM at 0000: the
		AND	02H		;SD menu runs a file with RAM there
		JR	Z,START0
		XOR	A
		LD	(RRSTATE),A
		OUT	(RAMROM),A
START0		XOR	A
		CALL	VLED_UPDATE
		LD	HL,(MAGIC)
		LD	DE,MAGIC_V+STACK
		OR	A
		SBC	HL,DE
		JR	Z,WARM
		LD	HL,CST		;a cold start: an empty stack
		LD	BC,SNAPLEN+4
CLR1		LD	(HL),0
		INC	HL
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,CLR1
		LD	A,16
		LD	(CSIZE),A
		LD	A,L_R
		LD	(RLINE),A
		LD	HL,MAGIC_V+STACK
		LD	(MAGIC),HL
WARM		LD	HL,VARS		;everything else starts afresh
		LD	BC,VARS_END-VARS
CLR2		LD	(HL),0
		INC	HL
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,CLR2
		LD	A,1
		LD	(CLIFT),A
		LD	A,0FFH
		LD	(LASTOUT),A
		LD	HL,S_HELLO
		LD	DE,800
		CALL	SAY

MAIN		CALL	DRAW
		CALL	SERIN
		CALL	ESCTIME
		CALL	FWATCH
		CALL	VIC_KEY
		JR	Z,MAIN
		CALL	KEYROM
		JR	MAIN

;----------------------------------------------------------------------
; A key, A as the ROM gives it.  F+9 starts and stops recording; while
; recording, every other key is kept too.

; Note F newly going down: a new hold, with nothing shifted in it yet.
FWATCH		LD	A,(KEYSCAN)
		AND	0F0H
		CP	90H
		LD	A,0
		JR	NZ,FWATCH1
		INC	A
FWATCH1		LD	HL,FWAS
		CP	(HL)
		LD	(HL),A
		RET	Z		;as it was
		OR	A
		RET	Z		;gone up
		XOR	A
		LD	(FUSED),A
		RET

; A key from the keypad.  This is the panel's filter (mon/src/panel,
; FWATCH and PRESS) and is to become one routine the two share.
; The ROM gives F alone (8F) when F is let go, but also when F is held
; long enough to repeat, and, after a shifted key, both when that key is
; let go with F still down and when F next goes down (ZMCV15.ASM 4160:
; it looks at bit 4 of the last key).  Only the first is F.
;	A shifted key has its bit 4 cleared in the ROM's last key, so
;	the ROM makes no F of its own after it, and sets FUSED: the F
;	that comes when this hold of F ends is dropped.
;	An F that comes while F is still down (a repeat) is dropped, and
;	FUSED set.
;	FWATCH clears FUSED when F newly goes down.
; The ROM also takes no second key until every key is up (4188: the key
; it holds as down), which F staying down prevents; so after a shifted
; key that is cleared too.
KEYROM		LD	C,A
		CP	8FH
		JR	NZ,KEYROM1
		XOR	A		;the ROM holds this F as down, and would
		LD	(KEYDOWN),A	;lose the next key
		LD	A,(KEYSCAN)
		OR	A
		JR	Z,KEYROM0
		LD	A,90H
		LD	(KEY_PRES_EV),A
		LD	(FUSED),A
		RET
KEYROM0		LD	HL,FUSED
		LD	A,(HL)
		LD	(HL),0
		OR	A
		RET	NZ
		JR	KEYROM2
KEYROM1		AND	10H
		LD	(FUSED),A
		JR	Z,KEYROM2
		LD	HL,KEY_PRES_EV
		RES	4,(HL)
		INC	HL		;KEYDOWN: let another key count while F
		LD	(HL),0		;stays down
KEYROM2		LD	A,C

KEY		LD	C,A
		CP	99H
		JR	NZ,KEY1
		LD	A,(VIEW)
		OR	A
		JR	Z,RECKEY
KEY1		LD	A,(RECON)
		OR	A
		JR	Z,PRESS
		LD	A,(PLAYING)
		OR	A
		JR	NZ,PRESS
		LD	A,(RECN)
		CP	REC_MAX
		JR	NC,PRESS
		LD	E,A
		INC	A
		LD	(RECN),A
		LD	D,0
		LD	HL,RECBUF
		ADD	HL,DE
		LD	(HL),C
; C = the key: B = 0-F, then the view's handler.
PRESS		LD	A,(CLRARM)	;was the last key F+B clearing X?
		LD	(CLRPREV),A
		XOR	A
		LD	(CLRARM),A
		XOR	A
		LD	(QWANT),A
		LD	A,(ELAST)	;was the last key an E, for the sign?
		LD	(EPREV),A
		XOR	A
		LD	(ELAST),A
		LD	A,C		;any key but a slide: the number from its start
		CP	94H
		JR	Z,PRESSA
		CP	96H
		JR	Z,PRESSA
		XOR	A
		LD	(CSLIDE),A
PRESSA
		LD	A,C
		AND	0FH
		LD	B,A
		XOR	A
		LD	(MSGON),A
		LD	A,(VIEW)
		LD	HL,VIEWKEYS
		JP	JUMPTAB

VIEWKEYS	DW	CALCKEY,TREEKEY,LOOKKEY,HELPKEY

; NC when F was held.
SHIFTED		LD	A,C
		CP	90H
		RET

RECKEY		LD	A,(RECON)
		OR	A
		JR	NZ,RECSTOP
		INC	A
		LD	(RECON),A
		XOR	A
		LD	(RECN),A
		LD	HL,S_REC
		JP	SAYQ
RECSTOP		XOR	A
		LD	(RECON),A
		LD	HL,I_PLAY
		LD	(CLAST),HL
		LD	HL,S_PLAY
		JP	SAYQ

; Play the keys back.  F+A inside a recording plays nothing.
PLAY		LD	A,(PLAYING)
		OR	A
		JP	NZ,ERR
		LD	A,(RECN)
		OR	A
		JP	Z,ERR
		LD	A,1
		LD	(PLAYING),A
		LD	A,(RECN)
		LD	B,A
		LD	HL,RECBUF
PLAY1		PUSH	BC
		PUSH	HL
		LD	C,(HL)
		CALL	PRESS
		POP	HL
		POP	BC
		LD	A,(PLAYING)	;Err stops it
		OR	A
		RET	Z
		INC	HL
		DJNZ	PLAY1
PLAY2		XOR	A
		LD	(PLAYING),A
		LD	HL,I_PLAY
		LD	(CLAST),HL
		RET

;----------------------------------------------------------------------
; The calculator's own keys.

CALCKEY		CALL	SHIFTED
		JP	C,DIGIT
		LD	A,B
		LD	HL,CCMDS
		JP	JUMPTAB

CCMDS		DW	ERR,ERR,LDOWN,UNDO,LEFT,OPENTREE,RIGHT,OPENHELP
		DW	LUP,ERR,AGAIN,BACK,ERR,ENTER,ERR,ERR

ENTER		CALL	ENDTYP
		RET	C
		CALL	SNAP
		LD	HL,0
		CALL	PUSHW
		LD	HL,CST+E_LEN	;the place whole, a word or a real
		LD	DE,CST
		LD	BC,E_LEN
		LDIR
		XOR	A
		LD	(CLIFT),A
		RET

SWAP		CALL	ENDTYP
		RET	C
		CALL	SNAP
		LD	HL,CST
		LD	DE,CST+E_LEN
		LD	B,E_LEN
SWAP1		LD	A,(DE)
		LD	C,(HL)
		LD	(HL),A
		LD	A,C
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	SWAP1
		LD	A,(CDEPTH)
		CP	2
		JR	NC,SWAP2
		LD	A,2
		LD	(CDEPTH),A
SWAP2		LD	A,1
		LD	(CLIFT),A
		RET

; Undo, or drop what is being typed.
UNDO		LD	A,(CTYP)
		OR	A
		JR	NZ,DROPTYP
		LD	A,(UNDON)
		OR	A
		JR	NZ,UNDO1
		LD	HL,S_NOUNDO
		JP	SAYQ
UNDO1		CALL	RESTORE
		LD	HL,S_UNDO	;"undo 3": how many are left
		LD	DE,MSGBUF
		LD	BC,5
		LDIR
		LD	A,(UNDON)
		ADD	A,'0'
		LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		LD	HL,MSGBUF
		JP	SAYQ

DROPTYP		XOR	A
		LD	(CTYP),A
		LD	(QTYP),A
		CALL	RESTORE
		LD	HL,S_CANCEL
		JP	SAYQ

; F+B: drop what is typed; else clear X; twice running, clear them all.
; (F+E, the firmware's soft reset, is the way back to the monitor; the
; stack stays in RAM for G8000.)
BACK		LD	A,(CTYP)
		OR	A
		JR	NZ,DROPTYP
		LD	A,(CLRPREV)
		OR	A
		LD	HL,I_CLEAR
		JP	NZ,DOITEM
		LD	A,1
		LD	(CLRARM),A
		LD	HL,I_CLR
		JP	DOITEM

; F+2 and F+8: the next base and the last, round and round.  The line
; says its name as it comes.
LDOWN		CALL	ELINE
LDOWN1		INC	A
		CP	NLINES
		JR	C,LDOWN2
		XOR	A
LDOWN2		CALL	LINEOK
		JR	NZ,LDOWN1
		JR	SETLINE

LUP		CALL	ELINE
LUP1		OR	A
		JR	NZ,LUP2
		LD	A,NLINES
LUP2		DEC	A
		CALL	LINEOK
		JR	NZ,LUP1

; Line A, and its name for a moment.
SETLINE		PUSH	AF
		CALL	ENDTYP
		POP	BC
		RET	C
		LD	A,B
		CALL	LINEOK
		JP	NZ,ERR
		LD	C,A
		LD	A,(CST)
		OR	A
		LD	A,C
		JR	Z,SETLINE1
		LD	(RLINE),A
		JR	SETLINE2
SETLINE1	LD	(CLINE),A
SETLINE2	LD	E,A		;seven bytes a name
		ADD	A,A
		ADD	A,A
		ADD	A,A
		SUB	E
		LD	HL,LNAMES
		CALL	ADDA
		LD	DE,450
		JP	SAY

; A = the line shown.  A word and a real each remember their own; a
; real has only r, h and F.
ELINE		LD	A,(CST)
		OR	A
		LD	A,(CLINE)
		RET	Z
		LD	A,(RLINE)
		RET

; Z when line A can show X.  A is kept.
LINEOK		LD	B,A
		LD	A,(CST)
		OR	A
		LD	A,B
		RET	Z
		CP	L_R
		RET	Z
		CP	L_H
		RET	Z
		CP	L_F
		RET

SETL0		XOR	A
		JR	SETLINE
SETL1		LD	A,1
		JR	SETLINE
SETL2		LD	A,2
		JR	SETLINE
SETL3		LD	A,3
		JR	SETLINE
SETL4		LD	A,4
		JR	SETLINE
SETL5		LD	A,5
		JR	SETLINE
SETL6		LD	A,6
		JR	SETLINE
SETL7		LD	A,7
		JR	SETLINE
SETL8		LD	A,8
		JR	SETLINE
SETL9		LD	A,9
		JR	SETLINE

SAYEND		RET			;nothing further that way: it just stops

; F+4: rub out a digit, or the binary line's next nibble up.
LEFT		LD	A,(CTYP)
		OR	A
		JP	NZ,RUBOUT
		CALL	ELINE
		CP	L_B
		JR	NZ,LEFTS
; The binary line's cursor: the nibble above, or below.
PAGEUP		CALL	NPAGES
		LD	B,A
		LD	A,(CPAGE)
		INC	A
		CP	B
		RET	NC
		LD	(CPAGE),A
		RET

RIGHT		LD	A,(CTYP)
		OR	A
		RET	NZ
		CALL	ELINE
		CP	L_B
		JR	NZ,RIGHTS
PAGEDN		LD	A,(CPAGE)
		OR	A
		RET	Z
		DEC	A
		LD	(CPAGE),A
		RET

; A real slides; the line stops it at its end.
LEFTS		LD	A,(CSLIDE)
		OR	A
		RET	Z
		DEC	A
		LD	(CSLIDE),A
		RET
RIGHTS		CALL	ELINE		;a real slides, and an instruction
		CP	L_I
		JR	Z,RIGHTS1
		LD	A,(CST)
		OR	A
		RET	Z
RIGHTS1
		LD	HL,CSLIDE
		INC	(HL)
		RET

; A = the binary line's pages: 4, or 2 in 8 bits.
NPAGES		LD	A,(CSIZE)
		RRCA
		RRCA
		RET

AGAIN		LD	HL,(CLAST)
		LD	A,H
		OR	L
		JP	Z,ERR
		LD	DE,I_PLAY
		OR	A
		SBC	HL,DE
		JP	Z,PLAY
		LD	HL,(CLAST)
		JP	DOITEM

OPENTREE	CALL	ENDTYP
		RET	C
		LD	A,V_TREE
		LD	(VIEW),A
		LD	A,(TREEOK)
		OR	A
		JR	Z,OPENT3
		CALL	LEVEL		;it opens where it was left, so the next
		LD	E,(HL)		;sum is near the last; but a setting's list
		INC	HL		;shuts, to open again on what is set
		LD	D,(HL)
		LD	HL,SETLISTS
		LD	B,3
OPENT1		LD	A,(HL)
		INC	HL
		CP	E
		JR	NZ,OPENT2
		LD	A,(HL)
		CP	D
		JR	NZ,OPENT2
		LD	HL,TDEPTH
		DEC	(HL)
		RET
OPENT2		INC	HL
		DJNZ	OPENT1
		RET
OPENT3		INC	A
		LD	(TREEOK),A
		XOR	A
		LD	(TDEPTH),A
		LD	HL,M_TOP
		LD	(LEVELS),HL
		LD	(LEVELS+2),A
		RET
SETLISTS	DW	M_BASE,M_SIZE,M_ANG

; On the decimal lines, where they are not digits: A adds, B takes
; away, C multiplies and D divides, with no trip to the tree.  B = the
; key.
QUICK		LD	A,B
		LD	HL,I_ADD
		CP	0AH
		JR	Z,QUICK1
		LD	HL,I_SUB
		CP	0BH
		JR	Z,QUICK1
		LD	HL,I_PROD
		CP	0CH
		JR	Z,QUICK1
		LD	HL,I_DIV
		CP	0DH
		RET	NZ
QUICK1		POP	DE		;not back to the digits
		JP	DOITEM

; The messages that say why.
NOKEY		LD	HL,S_NOKEY	;the key means nothing here
		JR	WHY
TOOBIG		LD	HL,S_BIG	;the number does not fit
WHY		XOR	A
		LD	(PLAYING),A
		LD	DE,700
		JP	SAY

;----------------------------------------------------------------------
; Typing.  The first digit starts a number: it is pushed, or written
; over X after Enter.  B = the digit.

DIGIT		CALL	ELINE
		CP	L_R
		JP	Z,RDIGIT
		CP	L_B		;the binary line: 4 and 6 move its cursor,
		JR	NZ,DIGITA	;typing or not
		LD	A,B
		CP	4
		JP	Z,PAGEUP
		CP	6
		JP	Z,PAGEDN
		LD	A,L_B
DIGITA		CP	L_F		;the flags' line: C flips the carry
		JR	NZ,DIGITB
		LD	A,B
		CP	0CH
		LD	A,L_F
		JR	NZ,DIGITB
		LD	HL,I_CCF
		JP	DOITEM
DIGITB		CP	L_Q		;8.8 fixed point is typed as a real, and
		JR	NZ,DIGITC	;becomes a word when it ends
		LD	C,A
		LD	A,(CSIZE)
		CP	8
		LD	A,C
		JR	Z,DIGITC
		LD	A,1
		LD	(QWANT),A
		JP	RDIGIT
DIGITC
		CP	L_U		;the decimal lines: A B C D are the sums,
		JR	Z,DIGIT00	;E the sign and the power of ten, F the
		CP	L_D		;point
		JR	NZ,DIGIT01
DIGIT00		LD	C,A
		CALL	QUICK
		LD	A,B
		CP	0EH
		JP	Z,DEKEY
		CP	0FH		;the point: the number is a real
		JP	Z,DPOINT
		LD	A,C
DIGIT01		LD	HL,BASES
		CALL	ADDA
		LD	A,(HL)
		OR	A
		JR	NZ,DIGIT02
		LD	A,(CST)		;a line that takes no digits: a real is
		OR	A		;typed on its r line, a word on the line
		JP	NZ,RDIGIT	;last typed on
		LD	A,(CTLINE)
		LD	(CLINE),A
		LD	HL,BASES
		CALL	ADDA
DIGIT02		LD	A,B
		CP	(HL)
		JP	NC,NOKEY	;not a digit here
		LD	A,(CTYP)
		OR	A
		CALL	Z,STARTTYP
		LD	A,(CLINE)
		CP	L_H
		JP	Z,DIGHEX
		CP	L_B
		JP	Z,DIGBIN
		CP	L_O
		JP	Z,DIGOCT
; Decimal: too big is refused.  A number made negative by C is worked
; on without its sign.
		LD	A,(DEXP)
		OR	A
		JR	NZ,DEXPDIG
		CALL	GETX
		CALL	DMAG
		CALL	MUL10
		OR	A
		JP	NZ,TOOBIG
		LD	E,B
		LD	D,0
		ADD	HL,DE
		JP	C,TOOBIG
DIGMAX		PUSH	HL
		CALL	DECMAX		;HL = the most
		LD	A,(DNEG)	;a negative goes one further
		OR	A
		JR	Z,DIGMAX1
		INC	HL
DIGMAX1
		POP	DE
		OR	A
		SBC	HL,DE		;the most less this
		EX	DE,HL
		JP	C,TOOBIG
DSETX		CALL	DMAG
		JP	SETX

; E on a decimal line.  On the signed line it is the sign: of a number
; already there, or of the one being typed; E twice running is the
; power of ten instead.  The unsigned line has no sign, so one E is the
; power, and a second is let pass.  C = the line.
DEKEY		LD	A,C
		CP	L_U
		JR	Z,DEKEYU
		LD	A,(CTYP)
		OR	A
		JP	Z,CHS
		LD	A,(DEXP)	;once the power of ten is begun, E is the
		OR	A		;sign again: 3 E E E 4 is -30000
		JP	NZ,DSIGN1
		LD	A,(EPREV)
		OR	A
		JR	NZ,DEKEY2
		INC	A
		LD	(ELAST),A
		JP	DSIGN1
DEKEY2		CALL	DSIGN1		;the sign back as it was
		JR	DEXPKEY
DEKEYU		LD	A,(DEXP)
		DEC	A
		JR	NZ,DEKEYU1
		LD	A,(EPREV)
		OR	A
		RET	NZ
DEKEYU1		LD	A,1
		LD	(ELAST),A
; The number typed so far is kept, and the next digit is how many 0s go
; after it: 1 E 4 is 10000.
DEXPKEY		LD	A,(CTYP)
		OR	A
		JP	Z,NOKEY
		LD	A,(DEXP)
		OR	A
		JP	NZ,NOKEY
		CALL	GETX
		CALL	DMAG
		LD	(DMANT),HL
		LD	A,1
		LD	(DEXP),A
		RET
DEXPDIG		DEC	A
		JP	NZ,TOOBIG	;one digit is all that can fit
		LD	HL,(DMANT)
		LD	A,B
		OR	A
		JR	Z,DEXPD2
DEXPD1		CALL	MUL10
		OR	A
		JP	NZ,TOOBIG
		DJNZ	DEXPD1
DEXPD2		LD	A,2
		LD	(DEXP),A
		CALL	DIGMAX		;too big, and the digit is not taken
		LD	A,(MSGON)
		OR	A
		RET	Z
		LD	A,1
		LD	(DEXP),A
		RET

; F on a decimal line is the point: the digits so far become a real's,
; and the typing goes on on the r line.
DPOINT		LD	A,(CTYP)
		OR	A
		JP	Z,RDIGIT
		LD	A,(DEXP)
		OR	A
		JP	NZ,NOKEY
		CALL	GETX
		CALL	DMAG
		LD	DE,RBUF
		CALL	UDEC
		LD	A,(DNEG)
		AND	1
		LD	(RSGN),A
		LD	A,L_R+1
		LD	(CTYP),A
		LD	A,L_R
		LD	(RLINE),A
		LD	B,0FH
		JP	RDIGIT

; The sign of a number already there: as nEG does.
CHS		LD	HL,I_NEG
		JP	DOITEM
; The sign of the signed number being typed.
DSIGN1		CALL	GETX
		CALL	NEGHL
		CALL	SETX
		LD	HL,DNEG
		LD	A,(HL)
		XOR	1
		LD	(HL),A
		RET

; HL without its sign, or with it again, while a negative is typed.
DMAG		LD	A,(DNEG)
		OR	A
		RET	Z
		JP	NEGHL

; Hex: the top digit falls off, as in the panel's Ad prompt.
DIGHEX		CALL	GETX
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		LD	A,L
		OR	B
		LD	L,A
		CALL	MASKHL
		JP	SETX

; Binary: 0 and 1 come in at the right, as hex digits do, and the line
; shows the lowest nibble while they are typed.
DIGBIN		CALL	GETX
		CALL	BSPLIT
		ADD	HL,HL
		LD	A,L
		OR	B
		LD	L,A
		CALL	BJOIN
		CALL	MASKHL
		JP	SETX

; The binary line's cursor is the nibble shown: a bit typed goes in at
; its right, the bits from there up moving along, and those below
; staying.  BSPLIT: HL = the bits from the cursor up, DE and C the ones
; below.  BJOIN puts them back.  B is kept.
BSPLIT		LD	DE,0
		LD	A,(CPAGE)
		ADD	A,A
		ADD	A,A
		LD	C,A
		RET	Z
BSPLIT1		SRL	H
		RR	L
		RR	D
		RR	E
		DEC	A
		JR	NZ,BSPLIT1
		RET
BJOIN		LD	A,C
		OR	A
		RET	Z
BJOIN1		SLA	E
		RL	D
		ADC	HL,HL
		DEC	A
		JR	NZ,BJOIN1
		RET

; Octal: the digits are kept as typed, three to a byte.
DIGOCT		LD	A,(CSIZE)	;three digits a byte, and no more
		CP	8
		LD	C,3
		JR	Z,DIGOCT1
		LD	C,6
DIGOCT1		LD	A,(ODIG)
		CP	C
		JP	NC,TOOBIG
		INC	A
		LD	(ODIG),A
		LD	A,B
		LD	(DIGSAVE),A
		LD	HL,COBUF+1
		LD	DE,COBUF
		LD	BC,5
		LDIR
		LD	A,(DIGSAVE)
		LD	(COBUF+5),A
		CALL	OCTVAL
		RET	C		;a byte over 377 for now
		JP	SETX

; HL = the most the line takes.
DECMAX		LD	A,(CSIZE)
		CP	8
		JR	Z,DECMAX8
		LD	HL,0FFFFH
		LD	A,(CLINE)
		CP	L_D
		RET	NZ
		LD	H,7FH
		RET
DECMAX8		LD	HL,0FFH
		LD	A,(CLINE)
		CP	L_D
		RET	NZ
		LD	L,7FH
		RET

STARTTYP	PUSH	BC
		CALL	ELINE		;a word starts on the line shown, even
		LD	(CLINE),A	;a real's h line
		LD	(CTLINE),A
		CALL	SNAP
		LD	HL,0
		LD	A,(CLIFT)
		OR	A
		JR	Z,START1
		CALL	PUSHW
		JR	START2
START1		CALL	SETX
START2		LD	A,(CLINE)
		INC	A
		LD	(CTYP),A
		XOR	A
		LD	(CPAGE),A	;a new number: the cursor at its right
		LD	(ODIG),A
		LD	(QTYP),A
		LD	(DNEG),A
		LD	(DEXP),A
		LD	HL,COBUF
		LD	B,6
START3		LD	(HL),0
		INC	HL
		DJNZ	START3
		POP	BC
		RET

; The value of the octal digits: HL, CY when a byte is over 377.
OCTVAL		LD	HL,COBUF+3
		CALL	OCT1
		RET	C
		LD	E,A
		LD	D,0
		LD	A,(CSIZE)
		CP	8
		JR	Z,OCTVAL1
		LD	HL,COBUF
		CALL	OCT1
		RET	C
		LD	D,A
OCTVAL1		EX	DE,HL
		OR	A
		RET
; A = the three digits at HL as a byte; CY when over 377.
OCT1		LD	A,(HL)
		CP	4
		CCF
		RET	C
		RLCA
		RLCA
		RLCA
		INC	HL
		OR	(HL)
		RLCA
		RLCA
		RLCA
		INC	HL
		OR	(HL)
		OR	A
		RET

; DE = bit B.
BITMASK		LD	DE,1
		LD	A,B
		OR	A
BITMASK1	RET	Z
		EX	DE,HL
		ADD	HL,HL
		EX	DE,HL
		DEC	A
		JR	BITMASK1

; The number is finished.  CY (and Err) when it cannot be taken.
ENDTYP		LD	A,(CTYP)
		OR	A
		RET	Z
		CP	L_R+1
		JR	NZ,ENDTYP0
		LD	A,(QTYP)	;typed on the q line: the real becomes
		OR	A		;8.8 fixed point
		JR	Z,ENDTYP1
		CALL	QCONV
		JR	C,ENDTYPB
		XOR	A
		LD	(QTYP),A
		JR	ENDTYP1
ENDTYP0
		CP	L_O+1
		JR	NZ,ENDTYP1
		CALL	OCTVAL
		JR	NC,ENDTYP1
ENDTYPB		CALL	TOOBIG
		SCF
		RET
ENDTYP1		XOR	A
		LD	(CTYP),A
		INC	A
		LD	(CLIFT),A
		OR	A		;NC
		RET

RUBOUT		LD	A,(CTYP)
		CP	L_R+1
		JP	Z,RRUB
		LD	A,(CLINE)
		CP	L_H
		JR	Z,RUBHEX
		CP	L_O
		JR	Z,RUBOCT
		CP	L_B
		JR	NZ,RUBDEC
		CALL	GETX		;binary: the bit at the cursor goes
		CALL	BSPLIT
		SRL	H
		RR	L
		CALL	BJOIN
		JP	SETX
RUBDEC		LD	A,(DEXP)	;a power of ten goes first: its digit,
		OR	A		;then its E
		JR	Z,RUBDEC1
		DEC	A
		LD	(DEXP),A
		RET	Z
		LD	HL,(DMANT)
		JP	DSETX
RUBDEC1		CALL	GETX		;decimal: divide by 10
		CALL	DMAG
		LD	BC,10
		CALL	DIV16
		JP	DSETX
RUBHEX		CALL	GETX
		LD	B,4
RUBHEX1		SRL	H
		RR	L
		DJNZ	RUBHEX1
		JR	SETX
RUBOCT		LD	A,(ODIG)
		OR	A
		JR	Z,RUBOCT1
		DEC	A
		LD	(ODIG),A
RUBOCT1		LD	HL,COBUF+4
		LD	DE,COBUF+5
		LD	BC,5
		LDDR
		XOR	A
		LD	(COBUF),A
		CALL	OCTVAL
		RET	C
		JR	SETX

;----------------------------------------------------------------------
; The stack.

; HL = place A.  DE is changed.
ENTRY		LD	L,A
		ADD	A,A
		ADD	A,A
		ADD	A,L
		LD	L,A
		LD	H,0
		PUSH	DE		;DE is kept
		LD	DE,CST
		ADD	HL,DE
		POP	DE
		RET

; HL = the word at place A.  DE is kept.
GETW		PUSH	DE
		CALL	ENTRY
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		EX	DE,HL
		POP	DE
		RET
GETX		XOR	A
		JR	GETW
GETY		LD	A,1
		JR	GETW

; Place A = the word HL; the count is at least A+1.  HL is kept.
SETW		PUSH	HL
		PUSH	DE
		PUSH	AF
		EX	DE,HL
		CALL	ENTRY
		LD	(HL),0
		INC	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	(HL),0
		INC	HL
		LD	(HL),0
		POP	AF
		INC	A
		LD	HL,CDEPTH
		CP	(HL)
		JR	C,SETW1
		LD	(HL),A
SETW1		POP	DE
		POP	HL
		RET
SETX		XOR	A
		JR	SETW

; X = FA, a real.
SETXR		LD	HL,CST
		LD	(HL),1
		INC	HL
		CALL	FSTA
		LD	A,(CDEPTH)
		OR	A
		RET	NZ
		INC	A
		LD	(CDEPTH),A
		RET

; Push FA, a real.
PUSHR		LD	HL,0
		CALL	PUSHW
		JR	SETXR

; FA = place A as a real.  A word is read without a sign, so an address
; stays an address.
GETR		CALL	ENTRY
		LD	A,(HL)
		INC	HL
		OR	A
		JP	NZ,FLDA
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		EX	DE,HL
		JP	FLT16

; Push the word HL.  When the stack is full the bottom one falls off.
PUSHW		PUSH	HL
		LD	HL,CST+(DEPTH-1)*E_LEN-1
		LD	DE,CST+DEPTH*E_LEN-1
		LD	BC,(DEPTH-1)*E_LEN
		LDDR
		LD	HL,CDEPTH
		LD	A,(HL)
		CP	DEPTH
		JR	C,PUSHW1
		PUSH	HL
		LD	HL,S_FULL
		CALL	SAYQ
		POP	HL
		DEC	(HL)
PUSHW1		INC	(HL)
		POP	HL
		JR	SETX

; Take X off; what was below moves up.  HL is kept.
POP1		PUSH	HL
		LD	HL,CST+E_LEN
		LD	DE,CST
		LD	BC,(DEPTH-1)*E_LEN
		LDIR
		LD	B,E_LEN
POP1A		XOR	A
		LD	(DE),A
		INC	DE
		DJNZ	POP1A
		LD	HL,CDEPTH
		LD	A,(HL)
		OR	A
		JR	Z,POP1B
		DEC	(HL)
POP1B		POP	HL
		RET

; Take X and Y off, and push HL.
DROPSET		CALL	POP1
		CALL	POP1
		JR	PUSHW

; In 8 bits a word is its low byte.
MASKHL		LD	A,(CSIZE)
		CP	8
		RET	NZ
		LD	H,0
		RET

; Undo: a ring of UNDO_N copies of CST and what follows it.
SNAP		PUSH	HL
		PUSH	DE
		PUSH	BC
		LD	A,(UNDOI)
		LD	E,A
		INC	A
		AND	UNDO_N-1
		LD	(UNDOI),A
		LD	A,E
		CALL	UNDOSLOT
		EX	DE,HL
		LD	HL,CST
		LD	BC,SNAPLEN
		LDIR
		LD	A,(UNDON)
		CP	UNDO_N
		JR	NC,SNAP1
		INC	A
		LD	(UNDON),A
SNAP1		POP	BC
		POP	DE
		POP	HL
		RET

; Put the newest copy back (UNDON is not 0).
RESTORE		LD	A,(UNDON)
		OR	A
		RET	Z
		DEC	A
		LD	(UNDON),A
		LD	A,(UNDOI)
		DEC	A
		AND	UNDO_N-1
		LD	(UNDOI),A
		CALL	UNDOSLOT
		LD	DE,CST
		LD	BC,SNAPLEN
		LDIR
		RET

; HL = undo slot A.
UNDOSLOT	LD	HL,UNDOS
		LD	DE,SNAPLEN
		OR	A
UNDOSL1		RET	Z
		ADD	HL,DE
		DEC	A
		JR	UNDOSL1

;----------------------------------------------------------------------
; Doing an operation: HL = its item in the tree.

DOITEM		LD	(CURITEM),HL
		LD	A,(HL)
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		CP	K_FN
		JR	NZ,DOITEM1
		EX	DE,HL
		JP	(HL)
DOITEM1		CP	K_OP
		JR	Z,DOOP
		LD	(RFN),DE
		CP	K_R1
		JP	Z,DOR1
		CP	K_R2
		JP	Z,DOR2
		CALL	ROPEN		;a real, pushed
		RET	C
		LD	HL,(RFN)
		CALL	FLDA
		CALL	PUSHR
		JP	DOFIN

DOOP		CALL	ENDTYP
		RET	C
		LD	HL,(CURITEM)
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		PUSH	DE
		POP	IX		;the operation
		LD	A,(IX+0)	;does it take a real?
		CP	C0
		JR	NC,DOOPW
		LD	B,A
		LD	A,(CST)
		LD	C,A
		LD	A,B
		CP	C1
		JR	Z,DOOPT
		LD	A,(CST+E_LEN)
		OR	C
		LD	C,A
DOOPT		LD	A,C
		OR	A
		JP	NZ,DOOPR
DOOPW		XOR	A
		LD	(OPERR),A
		LD	(NOLIFT),A
		CALL	SNAP
		LD	HL,CST		;X as it was, for L
		LD	DE,TMPL
		LD	BC,E_LEN
		LDIR
		LD	A,(IX+0)
		CP	CV
		JR	NZ,DOOP1
		LD	L,(IX+1)
		LD	H,(IX+2)
		CALL	MASKHL
		CALL	PUSHW
		JR	DOFIN
DOOP1		CP	CS
		JR	NZ,DOOP2
		LD	L,(IX+3)
		LD	H,(IX+4)
		CALL	JPHL
		JR	DOCHK
DOOP2		CP	C1
		JR	NZ,DOOP3
		CALL	GETX
		JR	DOOP4
DOOP3		CALL	GETX
		EX	DE,HL
		CALL	GETY
DOOP4		LD	A,(IX+5)
		CP	P_PLAIN
		JR	NZ,DOOP5
		CALL	RUNPLAIN
		JR	DOCHK
DOOP5		CP	P_BIT
		JR	NZ,DOOP6
		CALL	MKBIT
		LD	A,(OPERR)
		OR	A
		JR	NZ,DOCHK
		LD	BC,BITSTUB
		CALL	RUNSTUBBC
		JR	DOCHK
DOOP6		CALL	RUNSTUB
		LD	A,(IX+5)
		CP	P_WIDE
		CALL	Z,FIXSZP
DOCHK		LD	A,(OPERR)
		OR	A
		JR	Z,DOSTORE
		CALL	RESTORE
		JP	ERR
DOSTORE		CALL	MASKHL
		LD	A,(IX+0)
		CP	C2
		JR	NZ,DOST1
		CALL	DROPSET
		JR	DOFIN
DOST1		CP	C1
		CALL	Z,SETX
DOFIN		LD	HL,TMPL
		LD	DE,CL
		LD	BC,E_LEN
		LDIR
		LD	A,(NOLIFT)
		OR	A
		JR	NZ,DOFIN1
		INC	A
		LD	(CLIFT),A
DOFIN1		LD	HL,(CURITEM)
		LD	(CLAST),HL
; Say the item's name for half a second.
SAYITEM		LD	DE,5
		ADD	HL,DE
		LD	DE,MSGBUF
		LD	BC,6
		LDIR
		XOR	A
		LD	(DE),A
		LD	HL,MSGBUF
		LD	DE,500
		JP	SAY

JPHL		JP	(HL)
JPIY		JP	(IY)

;----------------------------------------------------------------------
; Reals.  A word that meets a real becomes one.

; An operation met a real: RTAB says what does it for reals, if anything.
DOOPR		PUSH	IX
		POP	DE
		LD	HL,RTAB
DOOPR1		LD	C,(HL)
		INC	HL
		LD	B,(HL)
		INC	HL
		LD	A,B
		OR	C
		JR	Z,DOOPRN
		LD	A,C
		CP	E
		JR	NZ,DOOPR2
		LD	A,B
		CP	D
		JR	Z,DOOPR3
DOOPR2		INC	HL
		INC	HL
		INC	HL
		JR	DOOPR1
DOOPR3		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		INC	HL
		LD	A,(HL)
		LD	(RFN),DE
		CP	2
		JR	Z,DOR2
		JR	C,DOR1
		CALL	ROPEN		;CP: Y against X, only the flags change
		XOR	A
		CALL	GETR
		CALL	FCPAB
		LD	A,1
		CALL	GETR
		CALL	FCMP
		LD	B,0
		JR	NZ,DOOPR4
		LD	B,F_Z
		JR	DOOPR5
DOOPR4		JR	NC,DOOPR5
		LD	B,F_S+F_C
DOOPR5		LD	A,B
		LD	(CF),A
		JP	DOFIN
DOOPRN		XOR	A
		LD	(PLAYING),A
		LD	HL,S_NOTR
		LD	DE,700
		JP	SAY

; One real in and out; or Y and X in, and one out.
DOR1		CALL	ROPEN
		RET	C
		XOR	A
		CALL	GETR
		CALL	RCALL
		JR	RSTORE
DOR2		CALL	ROPEN
		RET	C
		XOR	A
		CALL	GETR
		CALL	FCPAB
		LD	A,1
		CALL	GETR
		CALL	RCALL
		CALL	POP1
RSTORE		CALL	SETXR
		LD	A,(FERR)
		OR	A
		JR	Z,RSTORE1
		CALL	RESTORE
		JP	ERR
RSTORE1		LD	A,(FA+4)	;Z and S from what came out
		OR	A
		LD	B,F_Z
		JR	Z,RSTORE2
		LD	A,(FA+5)
		AND	F_S
		LD	B,A
RSTORE2		LD	A,B
		LD	(CF),A
		JP	DOFIN

RCALL		LD	HL,(RFN)
		JP	(HL)

; Before a real operation: the number typed ends, undo gets its copy,
; and X is kept for L.  CY when the number typed is no good.
ROPEN		CALL	ENDTYP
		RET	C
		XOR	A
		LD	(FERR),A
		LD	(NOLIFT),A
		LD	(OPERR),A
		CALL	SNAP
		LD	HL,CST
		LD	DE,TMPL
		LD	BC,E_LEN
		LDIR
		OR	A
		RET

; What the word operations do when a real is there: the operation, the
; routine, and 1 (X), 2 (Y and X) or 3 (compare).
RTAB		DW	O_ADD,FADD
		DB	2
		DW	O_SUB,FSUB
		DB	2
		DW	O_PROD,FMUL
		DB	2
		DW	O_DIV,FDIV
		DB	2
		DW	O_REST,FREM
		DB	2
		DW	O_NEG,FNEG
		DB	1
		DW	O_ABS,RABS
		DB	1
		DW	O_CP,0
		DB	3
		DW	0

RABS		XOR	A
		LD	(FA+5),A
		RET

; Angles in the unit set.  In degrees the sines take them as they are,
; so that sin 180 is 0.
SETDEG		LD	A,(CANG)
		XOR	1
		LD	(FDEG),A
		RET
RSIN		CALL	SETDEG
		JP	FSIN
RCOS		CALL	SETDEG
		JP	FCOS
RTAN		CALL	SETDEG
		JP	FTAN
RASIN		CALL	FASIN
		JR	FROMRAD
RACOS		CALL	FACOS
		JR	FROMRAD
RATAN		CALL	FATAN
FROMRAD		LD	A,(CANG)
		OR	A
		RET	NZ
R_R2D		LD	HL,F_R2D
		JP	FMULM
R_D2R		LD	HL,F_D2R
		JP	FMULM

RSQR		CALL	FCPAB
		JP	FMUL
RRECIP		CALL	FCPAB
		LD	HL,F_ONE
		CALL	FLDA
		JP	FDIV

; The conversions that are one sum.
R_C2F		LD	HL,RC_1P8
		CALL	FMULM
		LD	HL,RC_32
		JP	FADDM
R_F2C		LD	HL,RC_32
		CALL	FSUBM
		LD	HL,RC_1P8
		JP	FDIVM
R_IN2CM		LD	HL,RC_2P54
		JP	FMULM
R_CM2IN		LD	HL,RC_2P54
		JP	FDIVM
R_T2US		LD	HL,RC_QTR	;T states at 4 MHz
		JP	FMULM
R_US2T		LD	HL,RC_QTR
		JP	FDIVM
R_BAUD		CALL	FCPAB		;microseconds a bit
		LD	HL,F_1E6
		CALL	FLDA
		JP	FDIV

; Conv > int: a real to a word, toward 0; no good if it does not fit.
XINT		LD	A,(CST)
		OR	A
		RET	Z
		LD	HL,CST+1
		CALL	FLDA
		CALL	FINT
		CALL	FFIX
		JR	C,XFAIL
		LD	HL,(FA+2)
		LD	A,H
		OR	L
		JR	NZ,XFAIL
		LD	HL,(FA)
		LD	A,(FA+5)
		OR	A
		JR	Z,XINT1
		LD	DE,8001H	;down to -32768
		OR	A
		SBC	HL,DE
		JR	NC,XFAIL
		ADD	HL,DE
		EX	DE,HL
		LD	HL,0
		OR	A
		SBC	HL,DE
		LD	A,(CSIZE)
		CP	8
		JR	NZ,XINT3
		LD	A,H		;8 bits: down to -128
		INC	A
		JR	NZ,XINT0
		BIT	7,L
		JR	NZ,XINT3
XINT0		LD	A,H
		OR	L
		JR	NZ,XFAIL
		JR	XINT3
XINT1		LD	A,(CSIZE)
		CP	8
		JR	NZ,XINT3
		LD	A,H
		OR	A
		JR	NZ,XFAIL
XINT3		CALL	MASKHL
		JP	SETX
XFAIL		LD	A,1
		LD	(OPERR),A
		RET

; Conv > rEAL: a word to a real.  On the d line it has its sign.
XREAL		LD	A,(CST)
		OR	A
		RET	NZ
		CALL	GETX
		LD	A,(CLINE)
		CP	L_D
		JR	NZ,XREAL1
		CALL	SIGNED
		JR	Z,XREAL1
		CALL	NEGHL
		CALL	FLT16
		LD	A,80H
		LD	(FA+5),A
		JP	SETXR
XREAL1		CALL	FLT16
		JP	SETXR

; Conv > iEEE > bitS: a real's four bytes as two words, the high in X.
XBITS		LD	A,(CST)
		OR	A
		JR	Z,XFAIL
		LD	A,(CSIZE)
		CP	8
		JR	Z,XFAIL
		LD	HL,(CST+3)
		PUSH	HL
		LD	HL,(CST+1)
		CALL	SETX
		POP	HL
		JP	PUSHW

; Conv > iEEE > FLoAt: back again.
XFLOAT		LD	A,(CST)
		LD	HL,CST+E_LEN
		OR	(HL)
		JR	NZ,XFAIL
		LD	A,(CSIZE)
		CP	8
		JR	Z,XFAIL
		CALL	GETX
		LD	A,H		;an infinity is not a number here
		ADD	A,A
		CP	0FEH
		JR	C,XFLOAT1
		BIT	7,L
		JR	NZ,XFAIL
XFLOAT1		PUSH	HL
		CALL	GETY
		PUSH	HL
		CALL	POP1
		POP	DE
		POP	BC
		LD	HL,CST
		LD	(HL),1
		INC	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	(HL),C
		INC	HL
		LD	(HL),B
		RET

SETDEGS		XOR	A
		JR	SETANG
SETRADS		LD	A,1
SETANG		LD	(CANG),A
		LD	HL,(CURITEM)
		JP	SAYITEM

;----------------------------------------------------------------------
; Typing a real.  The keys are kept as text in RBUF: digits, a point,
; an E and the exponent's digits; RSGN holds the two signs.  Each key
; reads the text again and puts its value in X.  B = the key.

RDIGIT		CALL	QUICK
		LD	A,(CTYP)
		OR	A
		JR	NZ,RDIG1
		LD	A,B		;a number starts with a digit or the point;
		CP	10		;E changes the sign of the one there
		JR	C,RDIG0
		CP	0EH
		JP	Z,CHS
		CP	0FH
		JP	NZ,NOKEY
RDIG0		PUSH	BC
		CALL	SNAP
		CALL	FZERO
		LD	A,(CLIFT)
		OR	A
		JR	Z,RDIG00
		CALL	PUSHR
		JR	RDIG01
RDIG00		CALL	SETXR
RDIG01		LD	A,L_R+1
		LD	(CTYP),A
		LD	A,L_R
		LD	(RLINE),A
		XOR	A
		LD	(RBUF),A
		LD	(RSGN),A
		LD	A,(QWANT)
		LD	(QTYP),A
		POP	BC
RDIG1		CALL	RSCAN
		LD	A,B
		CP	10
		JR	NC,RDIG3
		BIT	1,C
		JR	NZ,RDIG2
		LD	A,D		;nine digits at most
		CP	9
		JP	NC,TOOBIG
		JR	RDIGA
RDIG2		LD	A,E		;and two in the exponent
		CP	2
		JP	NC,TOOBIG
RDIGA		LD	A,B
		ADD	A,'0'
RDIGP		LD	(HL),A
		INC	HL
		LD	(HL),0
		JR	RPARSE
RDIG3		CP	0FH		;F, the point
		JR	NZ,RDIG4
		LD	A,C
		AND	3
		JP	NZ,NOKEY
		LD	A,'.'
		JR	RDIGP
RDIG4		CP	0EH		;E: the sign.  Twice running: the exponent.
		JP	NZ,NOKEY	;In the exponent: its sign.
		BIT	1,C
		JR	NZ,RDIG6
		LD	A,(EPREV)
		OR	A
		JR	NZ,RDIG5
		INC	A
		LD	(ELAST),A
		LD	HL,RSGN
		LD	A,(HL)
		XOR	1
		LD	(HL),A
		JR	RPARSE
RDIG5		LD	A,D		;E again: the sign back, and the exponent
		OR	A
		JP	Z,NOKEY
		PUSH	HL
		LD	HL,RSGN
		LD	A,(HL)
		XOR	1
		LD	(HL),A
		POP	HL
		LD	A,'E'
		JR	RDIGP
RDIG6		LD	HL,RSGN		;in the exponent E goes round the signs:
		LD	A,(HL)		;the exponent's, then the number's too
		XOR	2
		LD	(HL),A
		AND	2
		JR	NZ,RPARSE
		LD	A,(HL)
		XOR	1
		LD	(HL),A
; RTXT = the text as it reads, and its value into X.
RPARSE		CALL	RTEXT
		LD	HL,RTXT
		XOR	A
		LD	(FERR),A
		CALL	FIN
		LD	A,(FERR)
		OR	A
		JP	Z,SETXR
		CALL	RDROP		;too big: the key is not taken
		CALL	RPARSE
		JP	TOOBIG

; X, a real typed on the q line, times 256 and rounded: a word.  CY when
; it does not fit.
QCONV		LD	HL,CST+1
		CALL	FLDA
		LD	A,(FA+4)
		OR	A
		JR	Z,QCONV1
		ADD	A,8
		JR	C,QCONVX
		LD	(FA+4),A
QCONV1		CALL	FNEAR
		CALL	FFIX
		RET	C
		LD	HL,(FA+2)
		LD	A,H
		OR	L
		JR	NZ,QCONVX
		LD	HL,(FA)
		LD	A,(FA+5)
		OR	A
		JR	NZ,QCONV2
		BIT	7,H
		JR	NZ,QCONVX
		JR	QCONV3
QCONV2		LD	DE,8001H
		OR	A
		SBC	HL,DE
		JR	NC,QCONVX
		ADD	HL,DE
		EX	DE,HL
		LD	HL,0
		OR	A
		SBC	HL,DE
QCONV3		CALL	SETX
		OR	A
		RET
QCONVX		SCF
		RET

; Rub out the last key.
RRUB		CALL	RDROP
		JR	RPARSE
RDROP		LD	A,(RBUF)
		OR	A
		RET	Z
		CALL	RSCAN
		DEC	HL
		LD	A,(HL)
		LD	(HL),0
		CP	'E'
		RET	NZ
		LD	HL,RSGN
		RES	1,(HL)
		RET

; RBUF looked over: C bit 0 a point, bit 1 an E; D the digits before the
; E and E those after; HL at its end.  B is kept.
RSCAN		LD	HL,RBUF
		LD	C,0
		LD	D,C
		LD	E,C
RSCAN1		LD	A,(HL)
		OR	A
		RET	Z
		CP	'.'
		JR	NZ,RSCAN2
		SET	0,C
		JR	RSCAN4
RSCAN2		CP	'E'
		JR	NZ,RSCAN3
		SET	1,C
		JR	RSCAN4
RSCAN3		BIT	1,C
		JR	NZ,RSCAN3A
		INC	D
		JR	RSCAN4
RSCAN3A		INC	E
RSCAN4		INC	HL
		JR	RSCAN1

; RTXT = RBUF with its signs.
RTEXT		LD	HL,RBUF
		LD	DE,RTXT
		LD	A,(RSGN)
		RRA
		JR	NC,RTEXT1
		LD	A,'-'
		LD	(DE),A
		INC	DE
RTEXT1		LD	A,(HL)
		LD	(DE),A
		OR	A
		RET	Z
		INC	HL
		INC	DE
		CP	'E'
		JR	NZ,RTEXT1
		LD	A,(RSGN)
		AND	2
		JR	Z,RTEXT1
		LD	A,'-'
		LD	(DE),A
		INC	DE
		JR	RTEXT1

; The Z80 does it: A or HL is loaded, the flags put back, the routine
; for the size run, and the flags kept.  HL = Y (or X), DE = X.
RUNSTUB		LD	A,(CSIZE)
		CP	8
		JR	Z,RUNSTUB1
		LD	C,(IX+3)
		LD	B,(IX+4)
		JR	RUNSTUBBC
RUNSTUB1	LD	C,(IX+1)
		LD	B,(IX+2)
RUNSTUBBC	PUSH	BC		;the routine, called through IY: nothing
		POP	IY		;here is written into the code
		LD	A,(CF)
		LD	C,A
		LD	B,L		;A, for the 8-bit routines
		PUSH	BC
		POP	AF
		CALL	JPIY
		PUSH	AF
		POP	BC
		LD	A,C
		LD	(CF),A
		LD	A,(CSIZE)
		CP	8
		RET	NZ
		LD	L,B
		LD	H,0
		RET

; S, Z and P from all 16 bits of HL.
FIXSZP		LD	A,(CSIZE)
		CP	8
		RET	Z
		LD	A,(CF)
		AND	0FFH-F_S-F_Z-F_P
		LD	C,A
		LD	A,H
		OR	L
		JR	NZ,FIXSZP1
		SET	6,C
FIXSZP1		BIT	7,H
		JR	Z,FIXSZP2
		SET	7,C
FIXSZP2		LD	A,H
		XOR	L
		JP	PO,FIXSZP3
		SET	2,C
FIXSZP3		LD	A,C
		LD	(CF),A
		RET

; A routine that is not an instruction: HL (and DE) in, HL out, CY when
; it did not fit.  The flags: S and Z from HL, C from CY.
RUNPLAIN	LD	C,(IX+3)
		LD	B,(IX+4)
		PUSH	BC
		POP	IY
		CALL	JPIY
		LD	B,0
		JR	NC,RUNPL1
		LD	B,F_C
RUNPL1		CALL	MASKHL
		LD	A,H
		OR	L
		JR	NZ,RUNPL2
		SET	6,B
RUNPL2		CALL	SIGNED
		JR	Z,RUNPL3
		SET	7,B
RUNPL3		LD	A,B
		LD	(CF),A
		RET

; NZ when HL is negative at this size.
SIGNED		LD	A,(CSIZE)
		CP	8
		LD	A,H
		JR	NZ,SIGNED1
		LD	A,L
SIGNED1		AND	80H
		RET

; BIT, SET or RES n: the opcode CB (base + 8n + r) is written into
; BITSTUB.  E = n.  In 8 bits r is A; in 16, L or H.
MKBIT		LD	A,D
		OR	A
		JR	NZ,MKBITERR
		LD	A,(CSIZE)
		LD	C,7		;A
		DEC	A
		CP	E
		JR	C,MKBITERR
		CP	7
		JR	Z,MKBIT2
		LD	C,5		;L
		LD	A,E
		CP	8
		JR	C,MKBIT2
		SUB	8
		LD	E,A
		LD	C,4		;H
MKBIT2		LD	A,E
		RLCA
		RLCA
		RLCA
		OR	C
		OR	(IX+1)
		LD	(BITSTUB+1),A
		LD	A,0CBH		;the stub is in RAM, so that the code can
		LD	(BITSTUB),A	;be in a ROM
		LD	A,0C9H
		LD	(BITSTUB+2),A
		RET
MKBITERR	LD	A,1
		LD	(OPERR),A
		RET

OPFAIL		LD	A,1
		LD	(OPERR),A
		RET

;----------------------------------------------------------------------
; The instructions.  8 bits: A op E.  16 bits: HL op DE.

S8ADD		ADD	A,E
		RET
S8SUB		SUB	E
		RET
S8ADC		ADC	A,E
		RET
S8SBC		SBC	A,E
		RET
S8CP		CP	E
		RET
S8AND		AND	E
		RET
S8OR		OR	E
		RET
S8XOR		XOR	E
		RET
S8NEG		NEG
		RET
S8CPL		CPL
		RET
S8INC		INC	A
		RET
S8DEC		DEC	A
		RET
S8DAA		DAA
		RET
SSCF		SCF
		RET
SCCF		CCF
		RET
S8SLA		SLA	A
		RET
S8SRA		SRA	A
		RET
S8SRL		SRL	A
		RET
S8RLC		RLC	A
		RET
S8RRC		RRC	A
		RET
S8RL		RL	A
		RET
S8RR		RR	A
		RET

S16ADD		OR	A
		ADC	HL,DE
		RET
S16SUB		OR	A
S16SBC		SBC	HL,DE
		RET
S16ADC		ADC	HL,DE
		RET
S16AND		LD	A,H
		AND	D
		LD	H,A
		LD	A,L
		AND	E
		LD	L,A
		RET
S16OR		LD	A,H
		OR	D
		LD	H,A
		LD	A,L
		OR	E
		LD	L,A
		RET
S16XOR		LD	A,H
		XOR	D
		LD	H,A
		LD	A,L
		XOR	E
		LD	L,A
		RET
S16NEG		EX	DE,HL
		LD	HL,0
		OR	A
		SBC	HL,DE
		RET
S16CPL		LD	A,H
		CPL
		LD	H,A
		LD	A,L
		CPL
		LD	L,A
		RET
S16INC		INC	HL
		RET
S16DEC		DEC	HL
		RET
S16DAA		LD	A,L
		DAA
		LD	L,A
		RET
S16SLA		SLA	L
		RL	H
		RET
S16SRA		SRA	H
		RR	L
		RET
S16SRL		SRL	H
		RR	L
		RET
S16RLC		LD	A,H
		RLCA
		RL	L
		RL	H
		RET
S16RRC		LD	A,L
		RRCA
		RR	H
		RR	L
		RET
S16RL		RL	L
		RL	H
		RET
S16RR		RR	H
		RR	L
		RET


;----------------------------------------------------------------------
; The routines that are not instructions.  HL = Y (or X), DE = X.

; Z when the sums are fixed point: the q line, at 16 bits.
ISFIX		LD	A,(CLINE)
		CP	L_Q
		RET	NZ
		LD	A,(CSIZE)
		CP	16
		RET

; HL and DE without their signs.  DSGNF bit 0: they differed; bit 1: HL
; was negative.
FIXABS		XOR	A
		LD	(DSGNF),A
		BIT	7,H
		JR	Z,FIXABS1
		CALL	NEGHL
		LD	A,3
		LD	(DSGNF),A
FIXABS1		BIT	7,D
		RET	Z
		EX	DE,HL
		CALL	NEGHL
		EX	DE,HL
		LD	A,(DSGNF)
		XOR	1
		LD	(DSGNF),A
		RET

; HL with its sign from DSGNF bit 0; CY when B says it did not fit.
FIXOUT		LD	A,H
		AND	80H
		OR	B
		LD	B,A
		LD	A,(DSGNF)
		RRA
		CALL	C,NEGHL
		LD	A,B
		OR	A
		RET	Z
		SCF
		RET

; 8.8 times 8.8 is 16.16: the middle two bytes are the 8.8.
PPRODQ		CALL	FIXABS
		LD	B,H
		LD	C,L
		CALL	MUL16
		LD	B,D
		LD	L,H
		LD	H,E
		JR	FIXOUT

; 8.8 over 8.8: the one on top goes up eight places first.
PDIVQ		LD	A,D
		OR	E
		JP	Z,OPFAIL
		CALL	FIXABS
		LD	B,D
		LD	C,E
		XOR	A
		LD	(DIVQ),A
		LD	(DIVQ+1),HL
		LD	(DIVQ+3),A
		CALL	DIV32
		LD	HL,(DIVQ+2)
		LD	A,H
		OR	L
		LD	B,A
		LD	HL,(DIVQ)
		JR	FIXOUT

PPROD		CALL	ISFIX
		JR	Z,PPRODQ
		LD	B,H
		LD	C,L
		CALL	MUL16		;DE:HL
		LD	A,D
		OR	E
		JR	NZ,PPROD1
		LD	A,(CSIZE)
		CP	8
		JR	NZ,PPROD2	;NC
		LD	A,H
		OR	A
		RET	Z		;NC
PPROD1		SCF
PPROD2		RET

PDIV		CALL	ISFIX
		JR	Z,PDIVQ
		CALL	PDIVIDE
		LD	HL,(DIVQ)
		LD	A,(DSGNF)
		RRA
		CALL	C,NEGHL
		OR	A
		RET
PREST		CALL	PDIVIDE
		LD	HL,(DIVR)
		LD	A,(DSGNF)
		AND	2
		CALL	NZ,NEGHL
		OR	A
		RET
; HL / DE.  On the signed line the two are taken with their signs, as C
; divides: toward 0, what is left having the sign of what was divided.
; DSGNF bit 0: the quotient is negative; bit 1: what is left is.
PDIVIDE		LD	A,D
		OR	E
		JR	Z,PDIVERR
		XOR	A
		LD	(DSGNF),A
		LD	A,(CLINE)	;and on the fixed point line, for rESt
		CP	L_D
		JR	Z,PDIVS
		CP	L_Q
		JR	NZ,PDIVU
PDIVS
		CALL	SIGNED
		JR	Z,PDIV1
		CALL	NEGHL
		LD	A,3
		LD	(DSGNF),A
PDIV1		EX	DE,HL
		CALL	SIGNED
		JR	Z,PDIV2
		CALL	NEGHL
		LD	A,(DSGNF)
		XOR	1
		LD	(DSGNF),A
PDIV2		EX	DE,HL
PDIVU		LD	B,D
		LD	C,E
DIV16		LD	(DIVQ),HL	;HL = HL / BC
		LD	HL,0
		LD	(DIVQ+2),HL
		CALL	DIV32
		LD	HL,(DIVQ)
		RET
PDIVERR		POP	HL		;not back to PDIV
		JP	OPFAIL

PABS		CALL	SIGNED
		RET	Z
		EX	DE,HL
		LD	HL,0
		OR	A
		SBC	HL,DE
		OR	A
		RET

PONES		LD	DE,0
PONES1		LD	A,H
		OR	L
		JR	Z,PONES2
		SRL	H
		RR	L
		JR	NC,PONES1
		INC	DE
		JR	PONES1
PONES2		EX	DE,HL
		OR	A
		RET

; The zero bits above the top 1.
PLEAD		LD	A,(CSIZE)
		LD	B,A
		CP	8
		JR	NZ,PLEAD1
		LD	H,L
PLEAD1		LD	DE,0
PLEAD2		ADD	HL,HL
		JR	C,PLEAD3
		INC	DE
		DJNZ	PLEAD2
PLEAD3		EX	DE,HL
		OR	A
		RET

; The zero bits below the low 1.
PTAIL		LD	A,(CSIZE)
		LD	B,A
		LD	DE,0
PTAIL1		SRL	H
		RR	L
		JR	C,PLEAD3
		INC	DE
		DJNZ	PTAIL1
		JR	PLEAD3

; X ones at the right, or at the left.
PRIGHT		LD	A,(CSIZE)
		CP	L
		JP	C,OPFAIL
		LD	A,H
		OR	A
		JP	NZ,OPFAIL
		LD	B,L
		LD	HL,0
		INC	B
PRIGHT1		DEC	B
		RET	Z		;NC
		SCF
		RL	L
		RL	H
		JR	PRIGHT1
PLEFT		CALL	PRIGHT
		LD	A,(OPERR)
		OR	A
		RET	NZ
; The bits in reverse order.
PFLIP		LD	A,(CSIZE)
		LD	B,A
		LD	DE,0
PFLIP1		SRL	H
		RR	L
		RL	E
		RL	D
		DJNZ	PFLIP1
		EX	DE,HL
		OR	A
		RET

PHILO		LD	A,(CSIZE)
		CP	8
		JP	Z,OPFAIL
		LD	A,H
		LD	H,L
		LD	L,A
		OR	A
		RET

PNIBS		LD	A,L
		RLCA
		RLCA
		RLCA
		RLCA
		LD	L,A
		OR	A
		RET

PSIGN		LD	A,(CSIZE)
		CP	8
		JP	Z,OPFAIL
		LD	H,0
		BIT	7,L
		RET	Z
		DEC	H
		OR	A
		RET

; Y the address of a JR, X where it goes: the offset byte.
PJREL		INC	HL
		INC	HL
		EX	DE,HL
		OR	A
		SBC	HL,DE		;where it goes less where it counts from
		LD	A,L
		RLA			;the sign of the low byte
		LD	A,H
		ADC	A,0		;0 when it reaches
		JP	NZ,OPFAIL
		LD	H,A
		OR	A
		RET

; Y the start, X how many: the bytes added up.
PSUM		LD	BC,0
PSUM1		LD	A,D
		OR	E
		JR	Z,PSUM2
		LD	A,(HL)
		ADD	A,C
		LD	C,A
		JR	NC,PSUM3
		INC	B
PSUM3		INC	HL
		DEC	DE
		JR	PSUM1
PSUM2		LD	H,B
		LD	L,C
		OR	A
		RET

; Y the start, X how many: their CRC-16/XMODEM (polynomial 1021, from 0).
PCRC		LD	BC,0
PCRC1		LD	A,D
		OR	E
		JR	Z,PSUM2
		LD	A,(HL)
		XOR	B
		LD	B,A
		PUSH	DE
		LD	E,8
PCRC2		SLA	C
		RL	B
		JR	NC,PCRC3
		LD	A,B
		XOR	10H
		LD	B,A
		LD	A,C
		XOR	21H
		LD	C,A
PCRC3		DEC	E
		JR	NZ,PCRC2
		POP	DE
		INC	HL
		DEC	DE
		JR	PCRC1

; Binary to BCD: 1234 becomes 1234h.
PTOBCD		PUSH	HL
		CALL	DECMAXU
		POP	DE
		OR	A
		SBC	HL,DE
		JP	C,OPFAIL
		EX	DE,HL
		LD	DE,0
		LD	A,4
PTOBCD1		PUSH	AF
		PUSH	DE
		LD	BC,10
		CALL	DIV16
		POP	DE
		LD	A,(DIVR)	;the digit, in at the top
		LD	B,4
PTOBCD2		RRA
		RR	D
		RR	E
		DJNZ	PTOBCD2
		POP	AF
		DEC	A
		JR	NZ,PTOBCD1
		EX	DE,HL
		OR	A
		RET
; HL = 9999, or 99 in 8 bits.
DECMAXU		LD	HL,9999
		LD	A,(CSIZE)
		CP	8
		RET	NZ
		LD	HL,99
		RET

; BCD to binary: 1234h becomes 1234.
PFROMBCD	LD	DE,0
		LD	B,4
PFROM1		XOR	A		;the top digit into A
		ADD	HL,HL
		RLA
		ADD	HL,HL
		RLA
		ADD	HL,HL
		RLA
		ADD	HL,HL
		RLA
		CP	10
		JP	NC,OPFAIL
		LD	(PDIGIT),A
		PUSH	HL
		EX	DE,HL
		CALL	MUL10
		LD	A,(PDIGIT)
		CALL	ADDA
		EX	DE,HL
		POP	HL
		DJNZ	PFROM1
		EX	DE,HL
		OR	A
		RET

; X the address: the byte there, or the two bytes, low first.
PPEEK		LD	L,(HL)
		LD	H,0
		OR	A
		RET
PPEEKW		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		OR	A
		RET
; Y the address, X the word: stored there; X stays.
PPOKE		LD	(HL),E
		EX	DE,HL
		OR	A
		RET
PPOKEW		LD	(HL),E
		INC	HL
		LD	(HL),D
		EX	DE,HL
		OR	A
		RET

;----------------------------------------------------------------------
; Operations that move the stack themselves.

; Y times X in two words: X the high, Y the low.
XDPROD		CALL	GETX
		EX	DE,HL
		CALL	GETY
		LD	B,H
		LD	C,L
		CALL	MUL16		;DE:HL
		LD	A,(CSIZE)
		CP	8
		JR	NZ,XDPROD1
		LD	E,H		;8 bits: the high byte and the low
		LD	D,0
		LD	H,0
XDPROD1		LD	A,1
		CALL	SETW		;Y = the low
		EX	DE,HL
		CALL	SETX		;X = the high
		LD	B,0
		CALL	SIGNED
		JR	Z,XDPROD2
		LD	B,F_S
XDPROD2		LD	A,H
		OR	L
		OR	D
		OR	E
		JR	NZ,XDPROD3
		SET	6,B
XDPROD3		LD	A,B
		LD	(CF),A
		RET

; Y and Z (Y the high) over X: the quotient, or the remainder.
XDDIV		CALL	XDIVIDE
		RET	C
		LD	HL,(DIVQ)
		JR	XDDIV1
XDREST		CALL	XDIVIDE
		RET	C
		LD	HL,(DIVR)
XDDIV1		CALL	MASKHL
		CALL	POP1
		CALL	POP1
		CALL	SETX
		LD	B,0
		LD	A,(XOVER)
		OR	A
		JR	Z,XDDIV2
		LD	B,F_C
XDDIV2		LD	A,H
		OR	L
		JR	NZ,XDDIV3
		SET	6,B
XDDIV3		CALL	SIGNED
		JR	Z,XDDIV4
		SET	7,B
XDDIV4		LD	A,B
		LD	(CF),A
		RET
XDIVIDE		CALL	GETX
		LD	B,H
		LD	C,L
		LD	A,H
		OR	L
		JR	Z,XDIVERR
		LD	A,1
		CALL	GETW		;the high
		EX	DE,HL
		LD	A,2
		CALL	GETW		;the low
		LD	A,(CSIZE)
		CP	8
		JR	NZ,XDIV1
		LD	H,E		;8 bits: the two bytes make one word
		LD	DE,0
XDIV1		LD	(DIVQ),HL
		LD	(DIVQ+2),DE
		CALL	DIV32
		LD	HL,(DIVQ+2)	;over when the quotient is too big
		LD	A,H
		OR	L
		JR	NZ,XDIV2
		LD	A,(CSIZE)
		CP	8
		JR	NZ,XDIV3
		LD	A,(DIVQ+1)
		OR	A
		JR	NZ,XDIV2
XDIV3		XOR	A
		JR	XDIV4
XDIV2		LD	A,1
XDIV4		LD	(XOVER),A
		OR	A		;NC
		RET
XDIVERR		CALL	OPFAIL
		SCF
		RET

XDROP		JP	POP1

; X to the bottom of the numbers.
XROLL		LD	A,(CDEPTH)
		CP	2
		RET	C
		LD	HL,CST
		LD	DE,TMPR
		LD	BC,E_LEN
		LDIR
		LD	A,(CDEPTH)
		DEC	A
		LD	B,A		;the places that move up
		LD	HL,0
		LD	DE,E_LEN
XROLL1		ADD	HL,DE
		DJNZ	XROLL1
		LD	B,H
		LD	C,L
		PUSH	BC
		LD	HL,CST+E_LEN
		LD	DE,CST
		LDIR
		LD	HL,TMPR
		LD	BC,E_LEN
		LDIR
		POP	BC
		RET

XLAST		LD	HL,0
		CALL	PUSHW
		LD	HL,CL
		LD	DE,CST
		LD	BC,E_LEN
		LDIR
		RET

XCLR		LD	HL,0
		CALL	SETX
		LD	A,1
		LD	(NOLIFT),A
		RET

XCLEAR		LD	HL,CST
		LD	B,DEPTH*E_LEN+1
XCLEAR1		LD	(HL),0
		INC	HL
		DJNZ	XCLEAR1
		LD	HL,TMPL
		LD	B,E_LEN
XCLEAR2		LD	(HL),0
		INC	HL
		DJNZ	XCLEAR2
		LD	A,1
		LD	(NOLIFT),A
		RET

; LooK and the settings are not operations: they don't change the stack.
XLOOK		LD	A,V_LOOK
		LD	(VIEW),A
		XOR	A
		LD	(CLOOK),A
		RET

SET16		LD	A,16
		JR	SETSIZE
SET8		LD	A,8
SETSIZE		LD	HL,CSIZE
		CP	(HL)
		JR	Z,SETSIZE2
		PUSH	AF
		CALL	SNAP
		POP	AF
		LD	(HL),A
		XOR	A
		LD	(CPAGE),A
		LD	A,(CSIZE)
		CP	8
		JR	NZ,SETSIZE2
		LD	HL,CST		;8 bits: every word's high byte is 0
		LD	B,DEPTH
SETSIZE1	LD	A,(HL)
		OR	A
		JR	NZ,SETSIZE3
		INC	HL
		INC	HL
		LD	(HL),A
		DEC	HL
		DEC	HL
SETSIZE3	LD	DE,E_LEN
		ADD	HL,DE
		DJNZ	SETSIZE1
		LD	A,(CL)
		OR	A
		JR	NZ,SETSIZE2
		LD	(CL+2),A
SETSIZE2	LD	HL,(CURITEM)
		JP	SAYITEM

;----------------------------------------------------------------------
; The tree: a list is a count, then its items (see K_OP).  LEVELS holds,
; for each list open, the list and the item it is on.

; HL = this level's place in LEVELS.
LEVEL		LD	A,(TDEPTH)
		LD	L,A
		ADD	A,A
		ADD	A,L
		LD	L,A
		LD	H,0
		LD	DE,LEVELS
		ADD	HL,DE
		RET

; HL = the item, B = its place in the list, C = the count.
ITEM		CALL	LEVEL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		INC	HL
		LD	B,(HL)
		EX	DE,HL
		LD	C,(HL)
		INC	HL
		LD	DE,ITEM_LEN
		LD	A,B
ITEM1		OR	A
		RET	Z
		ADD	HL,DE
		DEC	A
		JR	ITEM1

TREEKEY		LD	A,B
		LD	HL,TREECMDS
		JP	JUMPTAB

TREECMDS	DW	ERR,ERR,MDOWN,ERR,MOUT,MDO,MIN,TREEHELP
		DW	MUP,ERR,ERR,MLEAVE,ERR,MDO,ERR,MCLOSE

MDOWN		CALL	ITEM
		LD	A,B
		INC	A
		CP	C
		RET	NC
		CALL	LEVEL
		INC	HL
		INC	HL
		INC	(HL)
		RET

MUP		CALL	ITEM
		LD	A,B
		OR	A
		RET	Z
		CALL	LEVEL
		INC	HL
		INC	HL
		DEC	(HL)
		RET

MIN		CALL	ITEM
		LD	A,(HL)
		CP	K_SUB
		RET	NZ
		LD	A,(TDEPTH)
		CP	TDEPTH_MAX-1
		JP	NC,ERR
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		PUSH	DE
		INC	A
		LD	(TDEPTH),A
		CALL	LEVEL
		POP	DE
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	(HL),0		;a list opens on its first item,
		PUSH	HL		;a setting on what it is
		LD	HL,M_BASE
		OR	A
		SBC	HL,DE
		POP	HL
		JR	NZ,MIN0
		CALL	ELINE
		LD	(HL),A
		RET
MIN0		PUSH	HL
		LD	HL,M_ANG
		OR	A
		SBC	HL,DE
		POP	HL
		JR	NZ,MIN1
		LD	A,(CANG)
		LD	(HL),A
		RET
MIN1		LD	A,E
		CP	M_SIZE & 0FFH
		RET	NZ
		LD	A,D
		CP	M_SIZE >> 8
		RET	NZ
		LD	A,(CSIZE)
		CP	8
		RET	NZ
		LD	(HL),1
		RET

MOUT		LD	A,(TDEPTH)
		OR	A
		RET	Z
		DEC	A
		LD	(TDEPTH),A
		RET

MLEAVE		LD	A,(TDEPTH)
		OR	A
		JR	NZ,MOUT
MCLOSE		XOR	A
		LD	(VIEW),A
		RET

MDO		CALL	ITEM
		LD	A,(HL)
		CP	K_SUB
		JR	Z,MIN
		CP	K_HLP
		JR	NZ,MDO1
		INC	HL		;text: read it, and come back here
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JP	SHOWHELP
MDO1
		PUSH	HL
		CALL	MCLOSE
		POP	HL
		JP	DOITEM

;----------------------------------------------------------------------
; LooK: "3  1234" is the stack's place 3 (X is 0).  D copies it to X.

LOOKKEY		LD	A,B
		CP	7
		JP	Z,LOOKHELP
		CP	2
		JR	Z,LOOKDN
		CP	8
		JR	Z,LOOKUP
		CP	0DH
		JR	Z,LOOKTAKE
		CP	5
		JR	Z,LOOKTAKE
		CP	0BH
		JR	Z,MCLOSE
		CP	4
		JR	Z,MCLOSE
		CP	0FH
		JR	Z,MCLOSE
		JP	ERR
LOOKDN		LD	A,(CDEPTH)
		LD	B,A
		LD	A,(CLOOK)
		INC	A
		CP	B
		RET	NC
		LD	(CLOOK),A
		RET
LOOKUP		LD	A,(CLOOK)
		OR	A
		RET	Z
		DEC	A
		LD	(CLOOK),A
		RET
LOOKTAKE	CALL	MCLOSE
		CALL	SNAP
		LD	A,(CLOOK)
		CALL	ENTRY
		LD	DE,TMPR
		LD	BC,E_LEN
		LDIR
		LD	HL,0
		CALL	PUSHW
		LD	HL,TMPR
		LD	DE,CST
		LD	BC,E_LEN
		LDIR
		LD	A,1
		LD	(CLIFT),A
		LD	HL,S_PICK
		JP	SAYQ

;----------------------------------------------------------------------
; Help: lines of text, 8/2 from one to the next, 4/6 to slide a long one;
; B, 7 or F comes back.  HLPP = the lines, each ending in 0, then a 0.

OPENHELP	CALL	ELINE
		ADD	A,A
		LD	HL,LINEHELP
		CALL	ADDA
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JR	SHOWHELP
TREEHELP	CALL	ITEM
		INC	HL
		INC	HL
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JR	SHOWHELP
LOOKHELP	LD	HL,H_LOOK
SHOWHELP	LD	(HLPP),HL
		LD	A,(VIEW)
		LD	(HBACK),A
		XOR	A
		LD	(HLPI),A
		LD	(HLPX),A
		LD	A,V_HELP
		LD	(VIEW),A
		RET

; The panel's reader keys: 2 / 8 the next and the last line, 6 / 4 slide
; a window (with F, one character), 4 at the line's start, 5, B or 7
; goes back, F leaves for the number.
HELPKEY		LD	A,B
		CP	2
		JR	Z,HLPDN
		CP	8
		JR	Z,HLPUP
		CP	4
		JR	Z,HLPL
		CP	6
		JP	Z,HLPR
		CP	5
		JR	Z,HLPOUT
		CP	0DH
		JR	Z,HLPMORE
		CP	0BH
		JR	Z,HLPOUT
		CP	7
		JR	Z,HLPOUT
		CP	0FH
		JP	Z,MCLOSE
		JP	ERR
HLPOUT		LD	A,(HBACK)
		LD	(VIEW),A
		RET
; D: the rest of the help, the tree's HELP list.
HLPMORE		LD	HL,M_TOP
		LD	(LEVELS),HL
		LD	A,(M_TOP)
		DEC	A
		LD	(LEVELS+2),A
		LD	HL,M_HELP
		LD	(LEVELS+3),HL
		XOR	A
		LD	(LEVELS+5),A
		INC	A
		LD	(TDEPTH),A
		LD	(TREEOK),A
		LD	A,V_TREE
		LD	(VIEW),A
		RET
HLPDN		LD	A,(HLPI)
		INC	A
		CALL	HLINE
		LD	A,(HL)
		OR	A
		RET	Z		;no line after it
		LD	HL,HLPI
		INC	(HL)
		XOR	A
		LD	(HLPX),A
		RET
HLPUP		LD	A,(HLPI)
		OR	A
		RET	Z
		DEC	A
		LD	(HLPI),A
		XOR	A
		LD	(HLPX),A
		RET
; E = how far a slide goes: a window of seven, or one with F.
HSTEP		LD	D,A		;A is kept
		LD	E,7
		CALL	SHIFTED
		LD	A,D
		RET	C
		LD	E,1
		RET
HLPL		LD	A,(HLPX)
		OR	A
		JR	Z,HLPOUT	;at the line's start, 4 goes back
		CALL	HSTEP
		SUB	E
		JR	NC,HLPL1
		XOR	A
HLPL1		LD	(HLPX),A
		RET
HLPR		CALL	HSTEP
		CALL	HSLIDE
		LD	B,A		;the furthest
		LD	A,(HLPX)
		ADD	A,E
		CP	B
		JR	C,HLPR1
		LD	A,B
HLPR1		LD	(HLPX),A
		RET

; HL = help line A.
HLINE		LD	HL,(HLPP)
		LD	B,A
		OR	A
HLINE1		RET	Z
HLINE2		LD	A,(HL)
		INC	HL
		OR	A
		JR	NZ,HLINE2
		DEC	B
		JR	HLINE1

; A = how far this line slides.
HSLIDE		LD	A,(HLPI)
		CALL	HLINE
		LD	B,0
HSLIDE1		LD	A,(HL)
		OR	A
		JR	Z,HSLIDE2
		INC	HL
		INC	B
		JR	HSLIDE1
HSLIDE2		LD	A,B
		SUB	7
		RET	NC
		XOR	A
		RET

;----------------------------------------------------------------------
; The display.  Each view writes seven characters into TXT and its lamps
; into ANN; a character with bit 7 set is drawn as its segments.

DRAW		CALL	BLANK
		XOR	A
		LD	(ANN),A
		LD	A,(VIEW)
		LD	HL,DRAWS
		CALL	JUMPTAB
		LD	A,(MSGON)
		OR	A
		JR	Z,DRAWOUT
		LD	HL,(TICS)
		LD	DE,(MSGT)
		OR	A
		SBC	HL,DE
		JP	M,DRAWMSG
		XOR	A
		LD	(MSGON),A
		JR	DRAWOUT
DRAWMSG		CALL	BLANK
		LD	HL,(MSGP)
		LD	DE,TXT
		LD	B,7
DRAWMSG1	LD	A,(HL)
		OR	A
		JR	Z,DRAWOUT
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWMSG1

DRAWOUT		LD	HL,ANN
		LD	A,(VIEW)	;help lights the reader's pair, not flags
		CP	V_HELP
		JR	NZ,DRAWOUTF
		SET	AN_Z,(HL)
		JR	DRAWOUTA
DRAWOUTF	LD	A,(CF)
		BIT	0,A
		JR	Z,DRAWOUT0
		SET	AN_C,(HL)
DRAWOUT0	BIT	6,A
		JR	Z,DRAWOUTA
		SET	AN_Z,(HL)
DRAWOUTA	LD	A,(RECON)
		OR	A
		JR	Z,DRAWOUTB
		SET	AN_REC,(HL)
DRAWOUTB	LD	A,(KEYSCAN)
		AND	0F0H
		CP	90H
		JR	NZ,DRAWOUT1
		SET	AN_SHIFT,(HL)
DRAWOUT1	CALL	MIRROR
		LD	HL,TXT
		LD	DE,LED_DISPLAY
		LD	B,7
DRAWOUT2	LD	A,(HL)
		OR	A
		JP	M,DRAWOUT3	;segments
		PUSH	HL
		SUB	' '
		LD	HL,FONT
		CALL	ADDA
		LD	A,(HL)
		POP	HL
DRAWOUT3	LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWOUT2
		LD	HL,ANN
		DI
		LD	A,(LED_ANBAR)
		AND	01H		;the beeper is the firmware's
		OR	(HL)
		OR	TX
		LD	(LED_ANBAR),A
		EI
		RET

DRAWS		DW	DRAWCALC,DRAWTREE,DRAWLOOK,DRAWHELP

BLANK		LD	HL,TXT
		LD	B,7
BLANK1		LD	(HL),' '
		INC	HL
		DJNZ	BLANK1
		RET

DRAWCALC	LD	A,(CTYP)
		OR	A
		JR	Z,DRAWC1
		LD	HL,ANN
		SET	AN_TYPE,(HL)
DRAWC1		CALL	ELINE
		LD	HL,LINEDRAW
		CALL	JUMPTAB
		RET

LINEDRAW	DW	DLH,DLU,DLD,DLB,DLO,DLR,DLF,DLC,DLI,DLQ

; The label, then NUMBUF (up to 0) at the right of the other six.
LABELRJ		LD	(TXT),A
RJ		LD	HL,NUMBUF
		LD	B,0
RJ1		LD	A,(HL)
		OR	A
		JR	Z,RJ2
		INC	HL
		INC	B
		JR	RJ1
RJ2		LD	A,B
		CP	7
		JR	C,RJ3
		LD	B,6
RJ3		LD	DE,TXT+7	;HL is past the end: copy B back from it
RJ4		DEC	HL
		DEC	DE
		LD	A,(HL)
		LD	(DE),A
		DJNZ	RJ4
		RET

; The label A, then RTXT in the six places after it.  More than six
; slide by CSLIDE, which is stopped at the end; with C not 0 an E and
; what follows it stay at the right, and the digits slide beside them.
WINDOW		LD	(TXT),A
		LD	HL,RTXT
		LD	B,0		;the digits
WIN1		LD	A,(HL)
		OR	A
		JR	Z,WIN2
		CP	'E'
		JR	NZ,WIN1A
		LD	A,C
		OR	A
		JR	NZ,WIN2
WIN1A		INC	HL
		INC	B
		JR	WIN1
WIN2		PUSH	HL		;what stays at the right
		LD	C,0
WIN3		LD	A,(HL)
		OR	A
		JR	Z,WIN4
		INC	HL
		INC	C
		JR	WIN3
WIN4		LD	A,6
		SUB	C
		LD	E,A		;room for the digits
		LD	(WR),A
		LD	A,B
		SUB	E
		JR	NC,WIN5
		XOR	A
WIN5		LD	D,A		;the furthest slide
		LD	A,(CSLIDE)
		CP	D
		JR	C,WIN6
		LD	A,D
		LD	(CSLIDE),A
WIN6		LD	(WS),A
		LD	A,B
		CP	E
		JR	C,WIN7
		LD	A,E
WIN7		LD	B,A		;how many digits show
		OR	A
		JR	Z,WIN9
		LD	A,(WR)
		SUB	B
		INC	A
		LD	HL,TXT
		CALL	ADDA
		EX	DE,HL
		LD	A,(WS)
		LD	HL,RTXT
		CALL	ADDA
WIN8		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	WIN8
WIN9		LD	A,(WR)
		INC	A
		LD	HL,TXT
		CALL	ADDA
		EX	DE,HL
		POP	HL
WIN10		LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		JR	WIN10

; r: a real, every digit of it; or a word as it counts, ready for a
; real to be typed.
DLR		LD	A,(CST)
		OR	A
		JR	NZ,DLR1
		CALL	GETX
		LD	DE,NUMBUF
		CALL	UDEC
		LD	A,'r'
		JP	LABELRJ
DLR1		LD	A,(CTYP)
		OR	A
		JR	Z,DLR2
		CALL	RTEXT		;typing: the last six typed
		LD	A,255
		LD	(CSLIDE),A
		LD	C,0
		JR	DLR3
DLR2		LD	HL,CST+1
		CALL	FLDA
		LD	DE,RTXT
		CALL	FOUT
		LD	HL,RTXT		;B = the digits before an E, C = the E
		LD	BC,0		;and after
DLR2A		LD	A,(HL)
		OR	A
		JR	Z,DLR2C
		CP	'E'
		JR	Z,DLR2B
		INC	HL
		INC	B
		JR	DLR2A
DLR2B		LD	A,(HL)
		OR	A
		JR	Z,DLR2C
		INC	HL
		INC	C
		JR	DLR2B
DLR2C		LD	A,C
		OR	A
		JR	Z,DLR2Z
		LD	A,6
		SUB	C
		CP	B
		JR	NC,DLR2Z	;the digits fit beside the exponent
		LD	E,A
		LD	A,(CSLIDE)
		OR	A
		JR	NZ,DLR2S
		LD	A,(RTXT)	;they don't: first it is shown rounded to
		CP	'-'		;what fits, so that what shows is true
		LD	A,E
		JR	NZ,DLR2D
		DEC	A
DLR2D		DEC	A
		JR	NZ,DLR2E
		INC	A
DLR2E		PUSH	AF
		LD	HL,CST+1
		CALL	FLDA
		POP	AF
		LD	DE,RTXT
		CALL	FOUTN
		JR	DLR2Z
DLR2S		DEC	A		;slid: every digit, a place on
		LD	(CSLIDE),A
		LD	C,1
		LD	A,'r'
		CALL	WINDOW
		LD	HL,CSLIDE
		INC	(HL)
		RET
DLR2Z		LD	C,1
DLR3		LD	A,(QTYP)	;a fixed point number being typed says q
		OR	A
		LD	A,'r'
		JP	Z,WINDOW
		LD	A,'q'
		JP	WINDOW

DLH		LD	A,(CST)
		OR	A
		JR	Z,DLHW
		LD	HL,(CST+3)	;a real: its four bytes
		LD	DE,RTXT
		CALL	HEX4
		LD	HL,(CST+1)
		CALL	HEX4
		XOR	A
		LD	(DE),A
		LD	C,A
		LD	A,'h'
		JP	WINDOW
DLHW		CALL	GETX
		LD	DE,NUMBUF
		LD	A,(CSIZE)
		CP	8
		JR	Z,DLH1
		CALL	HEX4
		JR	DLH2
DLH1		LD	A,L
		CALL	HEX2
DLH2		XOR	A
		LD	(DE),A
		LD	A,'h'
		JP	LABELRJ

DLU		CALL	GETX
		LD	DE,NUMBUF
		CALL	UDEC
		CALL	DEXPE
		LD	A,'u'
		JP	LABELRJ

DLD		CALL	GETX
		LD	DE,NUMBUF
		CALL	SIGNED
		JR	Z,DLD1
		CALL	NEGHL
		LD	A,'-'
		LD	(DE),A
		INC	DE
DLD1		CALL	UDEC
		CALL	DEXPE
		LD	A,'d'
		JP	LABELRJ

; An E after the number while its power of ten is awaited.
DEXPE		LD	A,(CTYP)
		OR	A
		RET	Z
		LD	A,(DEXP)
		DEC	A
		RET	NZ
		LD	A,'E'
		LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		RET

; HL = -HL, at the size.
NEGHL		PUSH	DE
		EX	DE,HL
		LD	HL,0
		OR	A
		SBC	HL,DE
		POP	DE
		JP	MASKHL

; "bC 0011": the nibble whose lowest bit is C.
DLB		LD	HL,TXT
		LD	(HL),'b'
		INC	HL
		LD	A,(CPAGE)
		ADD	A,A
		ADD	A,A
		LD	B,A
		EX	DE,HL
		CALL	HEXDIG
		EX	DE,HL
		INC	HL		;a space
		PUSH	HL
		CALL	GETX
		LD	A,B
		OR	A
DLB1		JR	Z,DLB2
		SRL	H
		RR	L
		DEC	A
		JR	DLB1
DLB2		LD	A,L
		POP	HL
		RLCA
		RLCA
		RLCA
		RLCA
		LD	B,4
DLB3		RLCA
		LD	C,'0'
		JR	NC,DLB4
		INC	C
DLB4		LD	(HL),C
		INC	HL
		DJNZ	DLB3
		RET

; Split octal, a byte at a time; while typing, the digits as typed.
DLO		LD	DE,NUMBUF
		LD	A,(CTYP)
		CP	L_O+1
		JR	Z,DLOTYP
		CALL	GETX
		LD	A,(CSIZE)
		CP	8
		JR	Z,DLO1
		LD	A,H
		CALL	OCT3
DLO1		LD	A,L
		CALL	OCT3
		JR	DLO3
DLOTYP		LD	HL,COBUF+3	;the last 3, or all 6
		LD	B,3
		LD	A,(CSIZE)
		CP	8
		JR	Z,DLOTYP1
		LD	HL,COBUF
		LD	B,6
DLOTYP1		LD	A,(HL)
		ADD	A,'0'
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DLOTYP1
DLO3		XOR	A
		LD	(DE),A
		LD	A,'o'
		JP	LABELRJ

; A as three octal digits at DE.
OCT3		PUSH	AF
		RLCA
		RLCA
		AND	3
		CALL	OCTDIG
		POP	AF
		PUSH	AF
		RRCA
		RRCA
		RRCA
		CALL	OCTDIG
		POP	AF
OCTDIG		AND	7
		ADD	A,'0'
		LD	(DE),A
		INC	DE
		RET

; "FS-h-nC": a flag's letter when set, - when clear.
DLF		LD	HL,TXT
		LD	(HL),'F'
		INC	HL
		LD	DE,FLAGTAB
		LD	A,(CF)
		LD	C,A
		LD	B,6
DLF1		LD	A,(DE)		;the bit
		AND	C
		INC	DE
		LD	A,(DE)		;the letter
		INC	DE
		JR	NZ,DLF2
		LD	A,'-'
DLF2		LD	(HL),A
		INC	HL
		DJNZ	DLF1
		RET

FLAGTAB		DB	F_S,'S',F_Z,'Z',F_H,'h',F_P,'P',F_N,'n',F_C,'C'

; The low byte as a character.
DLC		CALL	GETX
		LD	DE,NUMBUF
		LD	A,L
		LD	HL,CTRLTAB
DLC1		LD	C,(HL)		;a name for it?
		INC	HL
		INC	C
		JR	Z,DLC3		;FF: the end of the table
		DEC	C
		CP	C
		JR	Z,DLC2
		INC	HL
		INC	HL
		INC	HL
		JR	DLC1
DLC2		LD	BC,3
		LDIR
		JR	DLC9
DLC3		CP	20H
		JR	NC,DLC4
		EX	DE,HL
		LD	(HL),'^'
		INC	HL
		ADD	A,40H
		LD	(HL),A
		INC	HL
		EX	DE,HL
		JR	DLC9
DLC4		CP	80H
		JR	C,DLC5
		LD	A,'-'
		LD	(DE),A
		INC	DE
		LD	(DE),A
		INC	DE
		JR	DLC9
DLC5		EX	DE,HL
		LD	(HL),27H
		INC	HL
		LD	(HL),A
		INC	HL
		LD	(HL),27H
		INC	HL
		EX	DE,HL
DLC9		XOR	A
		LD	(DE),A
		LD	A,'c'
		CALL	LABELRJ
		CALL	GETX		;and its code beside it
		LD	A,L
		LD	DE,TXT+1
		JP	HEX2

CTRLTAB		DB	00H,"nuL",08H,"bS ",09H,"tAb",0AH,"LF ",0DH,"Cr "
		DB	1BH,"ESC",20H,"SP ",7FH,"dEL",0FFH

; i: X's bytes read as an instruction, the panel's disassembler doing
; it.  It is read as if it stood at the address in Y, so a JR or a DJNZ
; shows where it would go from there.
DLI		CALL	GETX
		LD	DE,0
		LD	(IBUF+2),DE
		LD	A,(CSIZE)
		CP	8
		JR	Z,DLI1
		LD	A,H
		LD	(IBUF),A
		LD	A,L
		LD	(IBUF+1),A
		JR	DLI2
DLI1		LD	A,L
		LD	(IBUF),A
		XOR	A
		LD	(IBUF+1),A
DLI2		LD	HL,IBUF
		CALL	DIS0
		LD	A,(DHAS)
		OR	A
		JR	Z,DLI4
		LD	A,(IBUF)	;10 18 20 28 30 38: the relative ones
		AND	0C7H
		JR	NZ,DLI4
		LD	HL,(DTARG)
		LD	DE,IBUF
		OR	A
		SBC	HL,DE
		PUSH	HL
		LD	A,1
		CALL	GETW
		POP	DE
		ADD	HL,DE
		PUSH	HL
		LD	HL,DTXT
DLI3		LD	A,(HL)
		OR	A
		JR	Z,DLI3A
		INC	HL
		JR	DLI3
DLI3A		DEC	HL
		DEC	HL
		DEC	HL
		DEC	HL
		EX	DE,HL
		POP	HL
		CALL	HEX4
DLI4		LD	HL,DTXT		;O and I are drawn o and i, so that they
		LD	DE,RTXT		;don't read as 0 and 1
		LD	B,17
DLI5		LD	A,(HL)
		CP	'O'
		JR	NZ,DLI6
		LD	A,'o'
DLI6		CP	'I'
		JR	NZ,DLI7
		LD	A,'i'
DLI7		LD	(DE),A
		OR	A
		JR	Z,DLI8
		INC	HL
		INC	DE
		DJNZ	DLI5
		XOR	A
		LD	(DE),A
DLI8		LD	C,0
		LD	A,'i'
		JP	WINDOW

; 8.8 fixed point: the high byte whole, the low byte 256ths.
DLQ		LD	DE,NUMBUF
		LD	A,(CSIZE)
		CP	8
		JR	NZ,DLQ1
		LD	A,'-'
		LD	(DE),A
		INC	DE
		LD	(DE),A
		INC	DE
		JR	DLQ4
DLQ1		CALL	GETX
		BIT	7,H
		JR	Z,DLQ2
		CALL	NEGHL
		LD	A,'-'
		LD	(DE),A
		INC	DE
DLQ2		LD	C,L		;the 256ths
		LD	L,H
		LD	H,0
		CALL	UDEC
		LD	A,'.'
		LD	(DE),A
		INC	DE
		LD	A,E		;digits until there are six
		SUB	NUMBUF & 0FFH
		NEG
		ADD	A,6
		JR	Z,DLQ4
		LD	B,A
DLQ3		LD	H,0		;the next digit: 256ths times 10
		LD	L,C
		PUSH	DE
		LD	D,H
		LD	E,L
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,DE
		ADD	HL,HL
		POP	DE
		LD	C,L
		LD	A,H
		ADD	A,'0'
		LD	(DE),A
		INC	DE
		DJNZ	DLQ3
DLQ4		XOR	A
		LD	(DE),A
		LD	A,'q'
		JP	LABELRJ

; The tree: the left digit marks the item's place, the six after it are
; its name.
;	-	an item of the top list		(G)
;	,-	the first of a sub-menu		(E G)
;	|-	one in the middle		(E F G)
;	'-	the last			(F G)
; with C lit too when the item has a sub-menu of its own.
DRAWTREE	LD	HL,ANN
		SET	AN_TREE,(HL)
		CALL	ITEM
		LD	E,TX + SEG_G
		LD	A,(TDEPTH)
		OR	A
		JR	Z,DRAWT2
		LD	A,B
		OR	A
		JR	Z,DRAWT1
		SET	2,E		;F: a line from the item above
DRAWT1		INC	A
		CP	C
		JR	NC,DRAWT2
		SET	1,E		;E: a line on down to the next
DRAWT2		LD	A,(HL)
		CP	K_SUB
		JR	NZ,DRAWT3
		SET	6,E		;C: a sub-menu
DRAWT3		LD	A,E
		LD	(TXT),A
		LD	DE,5
		ADD	HL,DE
		LD	DE,TXT+1
		LD	BC,6
		LDIR
		RET

DRAWLOOK	LD	HL,ANN
		SET	AN_TREE,(HL)
		LD	DE,TXT
		LD	A,(CLOOK)
		CALL	HEXDIG
		LD	A,(CLOOK)
		CALL	ENTRY
		LD	A,(HL)
		OR	A
		JR	Z,DRAWLK0
		INC	HL		;a real: as much as fits
		CALL	FLDA
		LD	DE,RTXT
		CALL	FOUT
		LD	HL,RTXT
		LD	DE,TXT+2
		LD	B,5
DRAWLKR		LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWLKR
		RET
DRAWLK0		LD	A,(CLOOK)
		CALL	GETW
		LD	A,(CSIZE)
		CP	8
		JR	Z,DRAWLK1
		LD	DE,TXT+3
		JP	HEX4
DRAWLK1		LD	DE,TXT+5
		LD	A,L
		JP	HEX2

DRAWHELP	LD	HL,ANN
		SET	AN_TREE,(HL)
		CALL	HSLIDE
		LD	B,A
		LD	A,(HLPX)
		CP	B
		JR	C,DRAWH1
		LD	A,B
DRAWH1		PUSH	AF
		LD	A,(HLPI)
		CALL	HLINE
		POP	AF
		CALL	ADDA
		LD	DE,TXT
		LD	B,7
DRAWH2		LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWH2
		RET

;----------------------------------------------------------------------
; The serial line.  What the display shows is written as a line whenever
; it changes; keys come in as characters.

MIRROR		LD	HL,TXT		;the same as last time?
		LD	DE,LASTOUT
		LD	B,8
MIRROR1		LD	A,(DE)
		CP	(HL)
		JR	NZ,MIRROR2
		INC	HL
		INC	DE
		DJNZ	MIRROR1
		RET
MIRROR2		LD	HL,TXT
		LD	DE,LASTOUT
		LD	BC,8
		LDIR
		LD	A,0DH
		CALL	PUT_CHAR
		LD	A,0AH
		CALL	PUT_CHAR
		LD	HL,TXT
		LD	B,7
MIRROR3		LD	A,(HL)
		OR	A
		JP	P,MIRROR4
		AND	SEG_C		;a tree mark
		LD	A,'-'
		JR	Z,MIRROR4
		LD	A,'>'
MIRROR4		CALL	PUT_CHAR
		INC	HL
		DJNZ	MIRROR3
		LD	A,' '
		CALL	PUT_CHAR
		LD	A,(ANN)		;the lamps, left to right
		RLCA
		LD	C,A
		LD	B,6
MIRROR5		RLC	C		;bit 6, then 5, ... into the carry
		LD	A,'.'
		JR	NC,MIRROR6
		LD	A,'*'
MIRROR6		CALL	PUT_CHAR
		DJNZ	MIRROR5
		RET

; A character from the serial line, if one is waiting.
SERIN		CALL	IN_CHAR
		RET	C
		AND	7FH
		LD	C,A
		LD	A,(ESCST)
		OR	A
		JR	Z,SERIN2
		CP	1
		JR	NZ,SERIN1
		LD	A,C		;Esc, then:
		CP	'['
		JR	NZ,SERESC
		LD	A,2
		LD	(ESCST),A
		RET
SERESC		XOR	A		;Esc on its own is F+B
		LD	(ESCST),A
		PUSH	BC
		LD	A,9BH
		CALL	KEY
		POP	BC
		JR	SERIN2
SERIN1		XOR	A		;Esc [, then an arrow
		LD	(ESCST),A
		LD	A,C
		SUB	'A'
		CP	4
		RET	NC
		LD	HL,ARROWS
		CALL	ADDA
		LD	A,(HL)
		JP	KEY
SERIN2		LD	A,(SLASH)
		LD	B,A
		XOR	A
		LD	(SLASH),A
		LD	A,C
		CP	1BH
		JR	Z,SERIN3
		CP	0DH
		LD	A,9DH
		JP	Z,KEY
		LD	A,C
		CP	08H
		JR	Z,SERBS
		CP	7FH
		JR	Z,SERBS
		CP	'?'
		LD	A,97H
		JP	Z,KEY
		LD	A,C
		CP	'/'
		JR	Z,SERSL
		CALL	HEXVAL
		RET	C
		OR	80H
		BIT	0,B		;after /: F+key
		JR	Z,SERIN4
		OR	10H
SERIN4		JP	KEY
SERBS		LD	A,94H
		JP	KEY
SERSL		LD	A,1
		LD	(SLASH),A
		RET
SERIN3		LD	A,1
		LD	(ESCST),A
		LD	HL,(TICS)
		LD	(ESCT),HL
		RET

ARROWS		DB	98H,92H,96H,94H	;up, down, right, left

; Esc with nothing after it for 50 ms is F+B.
ESCTIME		LD	A,(ESCST)
		CP	1
		RET	NZ
		LD	HL,(TICS)
		LD	DE,(ESCT)
		OR	A
		SBC	HL,DE
		LD	DE,50
		OR	A
		SBC	HL,DE
		RET	C
		XOR	A
		LD	(ESCST),A
		LD	A,9BH
		JP	KEY

; A = the hex digit C, 0-F; CY when it is not one.
HEXVAL		LD	A,C
		SUB	'0'
		RET	C
		CP	10
		CCF
		RET	NC
		LD	A,C
		OR	20H		;lower case
		SUB	'a'
		RET	C
		CP	6
		CCF
		RET	C
		ADD	A,10
		RET

;----------------------------------------------------------------------
; Saying something: the string at HL, up to a 0, for DE milliseconds.

SAY		LD	A,(PLAYING)	;quiet while playing keys back
		OR	A
		RET	NZ
		LD	(MSGP),HL
		LD	HL,(TICS)
		ADD	HL,DE
		LD	(MSGT),HL
		LD	A,1
		LD	(MSGON),A
		RET

SAYQ		LD	DE,800
		JR	SAY

ERR		XOR	A		;said even while playing
		LD	(PLAYING),A
		LD	HL,S_ERR
		LD	DE,600
		JR	SAY

;----------------------------------------------------------------------
; Arithmetic.

; DE:HL = BC times DE.
MUL16		LD	HL,0
		LD	A,16
MUL16A		ADD	HL,HL
		RL	E
		RL	D
		JR	NC,MUL16B
		ADD	HL,BC
		JR	NC,MUL16B
		INC	DE
MUL16B		DEC	A
		JR	NZ,MUL16A
		RET

; A:HL = HL times 10.
MUL10		PUSH	BC
		LD	B,H
		LD	C,L
		XOR	A
		ADD	HL,HL
		ADC	A,A
		ADD	HL,HL
		ADC	A,A
		ADD	HL,BC
		ADC	A,0
		ADD	HL,HL
		ADC	A,A
		POP	BC
		RET

; DIVQ (four bytes, low first) / BC: the quotient in DIVQ, the
; remainder in DIVR and HL.
DIV32		PUSH	IX
		LD	IX,DIVQ
		LD	HL,0
		LD	A,32
DIV32A		SLA	(IX+0)
		RL	(IX+1)
		RL	(IX+2)
		RL	(IX+3)
		ADC	HL,HL
		JR	C,DIV32B	;17 bits: more than BC
		OR	A
		SBC	HL,BC
		JR	NC,DIV32C
		ADD	HL,BC
		JR	DIV32D
DIV32B		OR	A
		SBC	HL,BC
DIV32C		INC	(IX+0)
DIV32D		DEC	A
		JR	NZ,DIV32A
		LD	(DIVR),HL
		POP	IX
		RET

; HL in decimal at DE, with no leading zeros; DE moves past it.
UDEC		PUSH	BC
		PUSH	IX
		LD	IX,POW10
		XOR	A
		LD	(UDF),A
UDEC1		LD	C,(IX+0)
		LD	B,(IX+1)
		LD	A,'0'-1
UDEC2		INC	A
		OR	A
		SBC	HL,BC
		JR	NC,UDEC2
		ADD	HL,BC
		CP	'0'
		JR	NZ,UDEC3
		LD	A,(UDF)		;a 0: only after a digit, or the last
		OR	A
		JR	NZ,UDEC2A
		LD	A,C
		DEC	A
		OR	B
		JR	NZ,UDEC4
UDEC2A		LD	A,'0'
UDEC3		LD	(DE),A
		INC	DE
		LD	A,1
		LD	(UDF),A
UDEC4		INC	IX
		INC	IX
		LD	A,C
		DEC	A
		OR	B
		JR	NZ,UDEC1
		XOR	A		;ends it; DE stays on the 0
		LD	(DE),A
		POP	IX
		POP	BC
		RET

POW10		DW	10000,1000,100,10,1

;----------------------------------------------------------------------
; Little things.

; Jump to entry A of the table at HL.
JUMPTAB		ADD	A,A
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JP	(HL)

; HL = HL + A.
ADDA		ADD	A,L
		LD	L,A
		RET	NC
		INC	H
		RET

; HL, A or A's low digit in hex at DE; DE moves past it.
HEX4		LD	A,H
		CALL	HEX2
		LD	A,L
HEX2		PUSH	AF
		RRCA
		RRCA
		RRCA
		RRCA
		CALL	HEXDIG
		POP	AF
HEXDIG		AND	0FH
		ADD	A,90H
		DAA
		ADC	A,40H
		DAA
		LD	(DE),A
		INC	DE
		RET

BASES		DB	16,10,10,2,8,0,0,0,0,0	;each line's digits; 0: none

;----------------------------------------------------------------------
; The tree.  An item: type, where, help, six characters.

ITM		MACRO	t,w,h,n
		DB	t
		DW	w
		DW	h
		DB	n
		ENDM

M_TOP		DB	15
		ITM	K_SUB,M_BASE,H_BASE,"bASE  "
		ITM	K_SUB,M_ARITH,H_ARITH,"AritH "
		ITM	K_SUB,M_STAC,H_STAC,"StAC  "
		ITM	K_SUB,M_LOGIC,H_LOGIC,"LoGiC "
		ITM	K_SUB,M_SHIFT,H_SHIFT,"SHiFt "
		ITM	K_SUB,M_BIT,H_BIT,"bit   "
		ITM	K_SUB,M_SCI,H_SCI,"SCi   "
		ITM	K_SUB,M_CARRY,H_CARRY,"CArrY "
		ITM	K_SUB,M_BLOC,H_BLOC,"bLoc  "
		ITM	K_SUB,M_DBL,H_DBL,"dbL   "
		ITM	K_SUB,M_CONV,H_CONV,"Conv  "
		ITM	K_SUB,M_CONST,H_CONST,"ConSt "
		ITM	K_SUB,M_MEM,H_MEM,"PEEh  "
		ITM	K_SUB,M_SET,H_SET,"SEt   "
		ITM	K_SUB,M_HELP,H_HELP,"HELP  "

; How to use it all: each is text, read as help is.
M_HELP		DB	9
		ITM	K_HLP,HT_START,HT_START,"StArt "
		ITM	K_HLP,HT_KEYS,HT_KEYS,"hEYS  "
		ITM	K_HLP,HT_TYPE,HT_TYPE,"tYPinG"
		ITM	K_HLP,HT_BASE,HT_BASE,"bASES "
		ITM	K_HLP,HT_STAC,HT_STAC,"StACh "
		ITM	K_HLP,HT_TREE,HT_TREE,"trEE  "
		ITM	K_HLP,HT_REAL,HT_REAL,"rEALS "
		ITM	K_HLP,HT_FLAG,HT_FLAG,"FLAGS "
		ITM	K_HLP,HT_REC,HT_REC,"rECord"

M_ARITH		DB	10
I_ADD		ITM	K_OP,O_ADD,H_ADD,"Add   "
I_SUB		ITM	K_OP,O_SUB,H_SUB,"Sub   "
I_PROD		ITM	K_OP,O_PROD,H_PROD,"Prod  "
I_DIV		ITM	K_OP,O_DIV,H_DIV,"div   "
		ITM	K_OP,O_REST,H_REST,"rESt  "
I_NEG		ITM	K_OP,O_NEG,H_NEG,"nEG   "
		ITM	K_OP,O_ABS,H_ABS,"AbS   "
		ITM	K_OP,O_INC,H_INC,"inC   "
		ITM	K_OP,O_DEC,H_DEC,"dEC   "
		ITM	K_OP,O_JREL,H_JREL,"JrEL  "

M_LOGIC		DB	4
		ITM	K_OP,O_AND,H_AND,"And   "
		ITM	K_OP,O_OR,H_OR,"or    "
		ITM	K_OP,O_XOR,H_XOR,"Xor   "
		ITM	K_OP,O_CPL,H_CPL,"CPL   "

M_SHIFT		DB	7
		ITM	K_OP,O_SLA,H_SLA,"SLA   "
		ITM	K_OP,O_SRA,H_SRA,"SrA   "
		ITM	K_OP,O_SRL,H_SRL,"SrL   "
		ITM	K_OP,O_RLC,H_RLC,"rLC   "
		ITM	K_OP,O_RRC,H_RRC,"rrC   "
		ITM	K_OP,O_RL,H_RL,"rL    "
		ITM	K_OP,O_RR,H_RR,"rr    "

M_BIT		DB	12
		ITM	K_OP,O_BIT,H_BITT,"bit   "
		ITM	K_OP,O_SET,H_SETB,"SEt   "
		ITM	K_OP,O_RES,H_RES,"rES   "
		ITM	K_OP,O_ONES,H_ONES,"onES  "
		ITM	K_OP,O_LEAD,H_LEAD,"LEAd  "
		ITM	K_OP,O_TAIL,H_TAIL,"tAiL  "
		ITM	K_OP,O_LEFT,H_LEFT,"LEFt  "
		ITM	K_OP,O_RIGHT,H_RIGHT,"riGht "
		ITM	K_OP,O_FLIP,H_FLIP,"FLiP  "
		ITM	K_OP,O_HILO,H_HILO,"hiLo  "
		ITM	K_OP,O_NIBS,H_NIBS,"nibS  "
		ITM	K_OP,O_SIGN,H_SIGN,"SiGn  "

M_CARRY		DB	6
		ITM	K_OP,O_ADC,H_ADC,"AdC   "
		ITM	K_OP,O_SBC,H_SBC,"SbC   "
		ITM	K_OP,O_CP,H_CP,"CP    "
		ITM	K_OP,O_DAA,H_DAA,"dAA   "
		ITM	K_OP,O_SCF,H_SCF,"SCF   "
I_CCF		ITM	K_OP,O_CCF,H_CCF,"CCF   "

M_BLOC		DB	2
		ITM	K_OP,O_SUM,H_SUM,"SuM   "
		ITM	K_OP,O_CRC,H_CRC,"Cr16  "

M_DBL		DB	3
		ITM	K_OP,O_DPROD,H_DPROD,"d Prod"
		ITM	K_OP,O_DDIV,H_DDIV,"d div "
		ITM	K_OP,O_DREST,H_DREST,"d rESt"

M_SCI		DB	16
		ITM	K_R1,RSIN,H_SIN,"Sin   "
		ITM	K_R1,RCOS,H_COS,"CoS   "
		ITM	K_R1,RTAN,H_TAN,"tAn   "
		ITM	K_R1,RASIN,H_ASIN,"ASin  "
		ITM	K_R1,RACOS,H_ACOS,"ACoS  "
		ITM	K_R1,RATAN,H_ATAN,"AtAn  "
		ITM	K_R1,FSQRT,H_ROOT,"root  "
		ITM	K_R1,RSQR,H_SQR,"SQuArE"
		ITM	K_R1,RRECIP,H_RECIP,"rECiP "
		ITM	K_R2,FPOW,H_RAISE,"rAiSE "
		ITM	K_R1,FLN,H_LN,"Ln    "
		ITM	K_R1,FLOG,H_LOG,"LoG   "
		ITM	K_R1,FEXP,H_ETO,"E to  "
		ITM	K_R1,FALOG,H_10TO,"10 to "
		ITM	K_R1,FFACT,H_FACT,"FACt  "
		ITM	K_R1,FFRAC,H_FRAC,"FrAC  "

M_CONV		DB	8
		ITM	K_OP,O_INT,H_INT,"int   "
		ITM	K_OP,O_REAL,H_REAL,"rEAL  "
		ITM	K_SUB,M_CANG,H_CANG,"AnGLE "
		ITM	K_SUB,M_CTEMP,H_CTEMP,"tEMP  "
		ITM	K_SUB,M_CLEN,H_CLEN,"LEn   "
		ITM	K_SUB,M_CTIME,H_CTIME,"tiME  "
		ITM	K_SUB,M_CBCD,H_CBCD,"bCd   "
		ITM	K_SUB,M_CIEEE,H_CIEEE,"iEEE  "

M_CANG		DB	2
		ITM	K_R1,R_D2R,H_D2R,"to rAd"
		ITM	K_R1,R_R2D,H_R2D,"to dEG"
M_CTEMP		DB	2
		ITM	K_R1,R_C2F,H_C2F,"C to F"
		ITM	K_R1,R_F2C,H_F2C,"F to C"
M_CLEN		DB	2
		ITM	K_R1,R_IN2CM,H_IN2CM,"in Cm "
		ITM	K_R1,R_CM2IN,H_CM2IN,"Cm in "
M_CTIME		DB	3
		ITM	K_R1,R_T2US,H_T2US,"t uS  "
		ITM	K_R1,R_US2T,H_US2T,"uS t  "
		ITM	K_R1,R_BAUD,H_BAUDUS,"bAud  "
M_CBCD		DB	2
		ITM	K_OP,O_TOBCD,H_TOBCD,"to bCd"
		ITM	K_OP,O_FROMBCD,H_FROMBCD,"bCd to"
M_CIEEE		DB	2
		ITM	K_OP,O_BITS,H_BITS,"bitS  "
		ITM	K_OP,O_FLOAT,H_FLOAT,"FLoAt "

M_CONST		DB	3
		ITM	K_SUB,M_KMATH,H_KMATH,"MAtH  "
		ITM	K_SUB,M_KPHYS,H_KPHYS,"PHYS  "
		ITM	K_SUB,M_KCARD,H_CONST,"CArd  "

M_KMATH		DB	5
		ITM	K_RC,F_PI,H_KPI,"Pi    "
		ITM	K_RC,RC_E,H_KE,"E     "
		ITM	K_RC,RC_RT2,H_KRT2,"root 2"
		ITM	K_RC,F_LN2,H_KLN2,"Ln 2  "
		ITM	K_RC,RC_PHI,H_KPHI,"PHi   "
M_KPHYS		DB	3
		ITM	K_RC,RC_C,H_KC,"C LiGt"
		ITM	K_RC,RC_G,H_KG,"GrAv  "
		ITM	K_RC,RC_Q,H_KQ,"E CHG "
M_KCARD		DB	8
		ITM	K_RC,RC_CLOC,H_KCLOC,"CLoC  "
		ITM	K_RC,RC_TICMS,H_KTICMS,"tiC MS"
		ITM	K_OP,O_KBAUD,H_KBAUD,"bAud  "
		ITM	K_OP,O_KLED,H_KLED,"LEd   "
		ITM	K_OP,O_KANBAR,H_KANBAR,"AnbAr "
		ITM	K_OP,O_KTICS,H_KTICS,"tiCS  "
		ITM	K_OP,O_KTPA,H_KTPA,"tPA   "
		ITM	K_OP,O_KBDOS,H_KBDOS,"bdoS  "

; Reals the lists above push, and the conversions use.
RC_E		DB	054H,0F8H,02DH,040H
RC_RT2		DB	0F3H,004H,0B5H,03FH
RC_PHI		DB	0BDH,01BH,0CFH,03FH
RC_C		DB	0C2H,0F3H,08EH,04DH
RC_G		DB	00AH,0E8H,01CH,041H
RC_Q		DB	0D1H,026H,03DH,020H
RC_CLOC		DB	000H,024H,074H,04AH
RC_TICMS	DB	06FH,012H,083H,03FH
RC_1P8		DB	066H,066H,0E6H,03FH
RC_32		DB	000H,000H,000H,042H
RC_2P54		DB	05CH,08FH,022H,040H
RC_QTR		DB	000H,000H,080H,03EH

M_STAC		DB	7
		ITM	K_FN,XLOOK,H_LOOK,"LooK  "
		ITM	K_FN,SWAP,H_SWAP,"SuAP  "
		ITM	K_OP,O_DROP,H_DROP,"droP  "
		ITM	K_OP,O_ROLL,H_ROLL,"roLL  "
		ITM	K_OP,O_LAST,H_LAST,"LASt  "
I_CLR		ITM	K_OP,O_CLR,H_CLR,"CLr   "
I_CLEAR		ITM	K_OP,O_CLEAR,H_CLEAR,"CLEAr "

M_MEM		DB	4
		ITM	K_OP,O_PEEK,H_PEEK,"bYtE  "
		ITM	K_OP,O_PEEKW,H_PEEKW,"PAir  "
		ITM	K_OP,O_POKE,H_POKE,"Put bY"
		ITM	K_OP,O_POKEW,H_POKEW,"Put PA"

M_BASE		DB	10
		ITM	K_FN,SETL0,HL_H,"HEX   "
		ITM	K_FN,SETL1,HL_U,"dEC   "
		ITM	K_FN,SETL2,HL_D,"SiGnEd"
		ITM	K_FN,SETL3,HL_B,"bin   "
		ITM	K_FN,SETL4,HL_O,"oct   "
		ITM	K_FN,SETL5,HL_R,"rEAL  "
		ITM	K_FN,SETL6,HL_F,"FLAGS "
		ITM	K_FN,SETL7,HL_C,"CHAr  "
		ITM	K_FN,SETL8,HL_I,"inSt  "
		ITM	K_FN,SETL9,HL_Q,"FiXEd "

; The lines' names, seven bytes each, in the lines' order.
LNAMES		DB	"HEX",0,0,0,0
		DB	"dEC",0,0,0,0
		DB	"SiGnEd",0
		DB	"bin",0,0,0,0
		DB	"oct",0,0,0,0
		DB	"rEAL",0,0,0
		DB	"FLAGS",0,0
		DB	"CHAr",0,0,0
		DB	"inSt",0,0,0
		DB	"FiXEd",0,0

M_SET		DB	2
		ITM	K_SUB,M_SIZE,H_SIZE,"SizE  "
		ITM	K_SUB,M_ANG,H_ANG,"AnGLE "

M_ANG		DB	2
		ITM	K_FN,SETDEGS,H_ANG,"dEG   "
		ITM	K_FN,SETRADS,H_ANG,"rAd   "

M_SIZE		DB	2
		ITM	K_FN,SET16,H_SIZE,"16 bit"
		ITM	K_FN,SET8,H_SIZE,"8 bit "

; Pressed again by F+A, after F+9 has recorded keys.
I_PLAY		DB	K_FN
		DW	PLAY,0
		DB	"PLAY  "

;----------------------------------------------------------------------
; The operations: class, 8-bit routine, 16-bit routine, how it runs.

OPN		MACRO	c,a8,a16,p
		DB	c
		DW	a8,a16
		DB	p
		ENDM

O_ADD		OPN	C2,S8ADD,S16ADD,P_INS
O_SUB		OPN	C2,S8SUB,S16SUB,P_INS
O_PROD		OPN	C2,0,PPROD,P_PLAIN
O_DIV		OPN	C2,0,PDIV,P_PLAIN
O_REST		OPN	C2,0,PREST,P_PLAIN
O_NEG		OPN	C1,S8NEG,S16NEG,P_INS
O_ABS		OPN	C1,0,PABS,P_PLAIN
O_INC		OPN	C1,S8INC,S16INC,P_INS
O_DEC		OPN	C1,S8DEC,S16DEC,P_INS
O_JREL		OPN	C2,0,PJREL,P_PLAIN
O_AND		OPN	C2,S8AND,S16AND,P_WIDE
O_OR		OPN	C2,S8OR,S16OR,P_WIDE
O_XOR		OPN	C2,S8XOR,S16XOR,P_WIDE
O_CPL		OPN	C1,S8CPL,S16CPL,P_INS
O_SLA		OPN	C1,S8SLA,S16SLA,P_WIDE
O_SRA		OPN	C1,S8SRA,S16SRA,P_WIDE
O_SRL		OPN	C1,S8SRL,S16SRL,P_WIDE
O_RLC		OPN	C1,S8RLC,S16RLC,P_WIDE
O_RRC		OPN	C1,S8RRC,S16RRC,P_WIDE
O_RL		OPN	C1,S8RL,S16RL,P_WIDE
O_RR		OPN	C1,S8RR,S16RR,P_WIDE
O_BIT		OPN	CK,40H,0,P_BIT
O_SET		OPN	C2,0C0H,0,P_BIT
O_RES		OPN	C2,80H,0,P_BIT
O_ONES		OPN	C1,0,PONES,P_PLAIN
O_LEAD		OPN	C1,0,PLEAD,P_PLAIN
O_TAIL		OPN	C1,0,PTAIL,P_PLAIN
O_LEFT		OPN	C1,0,PLEFT,P_PLAIN
O_RIGHT		OPN	C1,0,PRIGHT,P_PLAIN
O_FLIP		OPN	C1,0,PFLIP,P_PLAIN
O_HILO		OPN	C1,0,PHILO,P_PLAIN
O_NIBS		OPN	C1,0,PNIBS,P_PLAIN
O_SIGN		OPN	C1,0,PSIGN,P_PLAIN
O_ADC		OPN	C2,S8ADC,S16ADC,P_INS
O_SBC		OPN	C2,S8SBC,S16SBC,P_INS
O_CP		OPN	CK,S8CP,S16SUB,P_INS
O_DAA		OPN	C1,S8DAA,S16DAA,P_INS
O_SCF		OPN	C0,SSCF,SSCF,P_INS
O_CCF		OPN	C0,SCCF,SCCF,P_INS
O_SUM		OPN	C2,0,PSUM,P_PLAIN
O_CRC		OPN	C2,0,PCRC,P_PLAIN
O_DPROD		OPN	CS,0,XDPROD,0
O_DDIV		OPN	CS,0,XDDIV,0
O_DREST		OPN	CS,0,XDREST,0
O_TOBCD		OPN	C1,0,PTOBCD,P_PLAIN
O_INT		OPN	CS,0,XINT,0
O_REAL		OPN	CS,0,XREAL,0
O_BITS		OPN	CS,0,XBITS,0
O_FLOAT		OPN	CS,0,XFLOAT,0
O_FROMBCD	OPN	C1,0,PFROMBCD,P_PLAIN
O_KLED		OPN	CV,0FFE0H,0,0
O_KANBAR	OPN	CV,0FFE7H,0,0
O_KTICS		OPN	CV,0FFF0H,0,0
O_KTPA		OPN	CV,0100H,0,0
O_KBDOS		OPN	CV,0005H,0,0
O_KBAUD		OPN	CV,9600,0,0
O_DROP		OPN	CS,0,XDROP,0
O_ROLL		OPN	CS,0,XROLL,0
O_LAST		OPN	CS,0,XLAST,0
O_CLR		OPN	CS,0,XCLR,0
O_CLEAR		OPN	CS,0,XCLEAR,0
O_PEEK		OPN	C1,0,PPEEK,P_PLAIN
O_PEEKW		OPN	C1,0,PPEEKW,P_PLAIN
O_POKE		OPN	C2,0,PPOKE,P_PLAIN
O_POKEW		OPN	C2,0,PPOKEW,P_PLAIN

;----------------------------------------------------------------------
; Help: each a few lines, in the font's case, then an empty one.

LINEHELP	DW	HL_H,HL_U,HL_D,HL_B,HL_O,HL_R,HL_F,HL_C,HL_I,HL_Q

HL_H		DB	"h  HEX",0,"tYPE 0-F",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_U		DB	"u  unSiGnEd",0,"tYPE 0-9",0,"E tEnS 1E4",0,"F Point: rEAL",0,"A Add b Sub",0,"C Prod d div",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_D		DB	"d  SiGnEd",0,"tYPE 0-9",0,"E SiGn",0,"EE tEnS 1EE4",0,"F Point: rEAL",0,"A Add b Sub",0,"C Prod d div",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_B		DB	"b  binArY",0,"tYPE 0 1",0,"4 6 MoVE to",0,"A nibbLE",0,"bitS Go in",0,"tHErE",0,"F4 rub out",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_R		DB	"r  rEAL",0,"0-9 F Point",0,"E SiGn",0,"EE EXPonEnt",0,"tHEn E turnS",0,"tHE SiGnS",0,"A Add b Sub",0,"C Prod d div",0,"F4 F6 SLidE",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_O		DB	"o  oCtAL",0,"bYtE bY bYtE",0,"377 377",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_F		DB	"F  FLAGS",0,"S 2 h P n C",0,"C FLiPS CArrY",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_C		DB	"C  CHAr",0,"LoU bYtE",0,"itS CodE And",0,"CHArACtEr",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_I		DB	"i  inStruCtion",0,"X AS An oPCodE",0,"And itS bYtE",0,"Jr GoES FroM Y",0,"F4 F6 SLidE",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_Q		DB	"q  8.8 FiXEd",0,"16 bit onLY",0,"tYPE 0-9",0,"F Point E SiGn",0,"1 F 5 iS 0180",0,"A Add b Sub",0,"C Prod d div",0,"in 8.8",0,"F8 F2 bASE",0,"d MorE HELP",0,0

H_ARITH		DB	"AritHnEtiC",0,"6 GoES in",0,0
H_LOGIC		DB	"LoGiC",0,"6 GoES in",0,0
H_SHIFT		DB	"SHiFt And",0,"rotAtE",0,0
H_BIT		DB	"bitS",0,"6 GoES in",0,0
H_CARRY		DB	"uSE thE",0,"CArrY FLAG",0,0
H_BLOC		DB	"A bLoCh oF",0,"nEnorY",0,0
H_DBL		DB	"doubLE",0,"uidth",0,0
H_CONV		DB	"ConVErSionS",0,0
H_HELP		DB	"HoU to uSE",0,"ALL oF it",0,0
HT_START	DB	"CALC iS rPn",0,"tYPE A nuMbEr",0,"Fd EntEr",0,"tYPE AnotHEr",0
		DB	"F5 trEE",0,"2 d d: Add",0,"or on dEC: A",0,"AnSuEr in X",0,"F7 HELP on",0
		DB	"AnYtHinG",0
		DB	0
HT_KEYS		DB	"PLAin: diGitS",0,"Fd EntEr",0,"F5 trEE oF oPS",0,"FA AGAin",0
		DB	"F3 undo",0,"Fb CLEAr X",0,"tuiCE: ALL",0,"F8 F2 bASE",0
		DB	"F4 F6 SLidE",0,"F4 rub out",0,"F7 HELP",0,"F9 rECord",0
		DB	"FE Monitor",0
		DB	0
HT_TYPE		DB	"HEX 0-F",0,"bin 0 1 4 6",0,"oct 0-7",0,"dEC SiGnEd rEAL:",0
		DB	"0-9",0,"F Point",0,"E SiGn",0,"EE tEnS 1EE4",0
		DB	"EEE 1E-4 rEAL",0,"E on A nuMbEr",0,"CHAnGES SiGn",0,"A Add b Sub",0
		DB	"C Prod d div",0,"F Point on dEC",0,"MAhES A rEAL",0,"on FLAGS CHAr",0
		DB	"FiXEd A diGit",0,"GoES to tHE",0,"LASt bASE",0
		DB	0
HT_BASE		DB	"F8 F2 turn",0,"HEX dEC SiGnEd",0,"bin oct rEAL",0,"FLAGS CHAr",0
		DB	"inSt FiXEd 8.8",0,"LEFt LEttEr",0,"nAMES it",0,"bin: 4 6 MoVE",0
		DB	"nEXt nibbLE",0,"or trEE: bASE",0
		DB	0
HT_STAC		DB	"16 nuMbErS",0,"X iS SHoun",0,"Y bELou it",0,"EntEr LiFtS",0
		DB	"oPS tAhE Y X",0,"trEE: StAC",0,"LooK SEES ALL",0,"SuAP droP roLL",0
		DB	"LASt: X bEForE",0,"CLr CLEAr",0
		DB	0
HT_TREE		DB	"F5 oPEnS it",0,"uHErE You",0,"LEFt it",0,"8 2 uP doun",0
		DB	"6 or d in",0,"4 or b out",0,"d or 5 doES",0,"7 HELP on it",0
		DB	"F LEAVES",0
		DB	0
HT_REAL		DB	"r LinE: rEAL",0,"7 diGitS",0,"F4 F6 SLidE",0,"uord And rEAL",0
		DB	"MAhE A rEAL",0,"trEE: SCi",0,"ConSt Conv",0,"SEt: AnGLE",0
		DB	"dEG or rAd",0,"Conv: int",0,"bACh to uord",0
		DB	0
HT_FLAG		DB	"LAMP 4 CArrY",0,"LAMP 3 ZEro",0,"F LinE ALL",0,"S Z H P n C",0
		DB	"tHE Z80 itSELF",0,"SEtS tHEM",0,"trEE: CArrY",0,"AdC SbC CP",0
		DB	"SCF CCF",0
		DB	0
HT_REC		DB	"F9 StArtS",0,"hEYS ArE hEPt",0,"F9 StoPS",0,"FA PLAYS",0
		DB	"64 hEYS",0,"F3 undoES",0
		DB	0
H_SCI		DB	"SCiEnCE",0,"on rEALS",0,0
H_SIN		DB	"SinE oF X",0,"SEt AnGLE",0,0
H_COS		DB	"CoSinE oF X",0,"SEt AnGLE",0,0
H_TAN		DB	"tAnGEnt oF X",0,"SEt AnGLE",0,0
H_ASIN		DB	"AnGLE uHoSE",0,"SinE iS X",0,0
H_ACOS		DB	"AnGLE uHoSE",0,"CoSinE iS X",0,0
H_ATAN		DB	"AnGLE uHoSE",0,"tAnGEnt iS X",0,0
H_ROOT		DB	"SQuArE root",0,"oF X",0,0
H_SQR		DB	"X tiMES X",0,0
H_RECIP		DB	"1 oVEr X",0,0
H_RAISE		DB	"Y to tHE X",0,0
H_LN		DB	"LoG oF X",0,"bASE E",0,0
H_LOG		DB	"LoG oF X",0,"bASE 10",0,0
H_ETO		DB	"E to tHE X",0,0
H_10TO		DB	"10 to tHE X",0,0
H_FACT		DB	"X FACtoriAL",0,"0 to 34",0,0
H_FRAC		DB	"X AFtEr",0,"tHE Point",0,0
H_INT		DB	"rEAL to uord",0,"touArd 0",0,0
H_REAL		DB	"uord to rEAL",0,"SiGnEd on d",0,0
H_CANG		DB	"AnGLES",0,0
H_D2R		DB	"dEGrEES",0,"to rAdiAnS",0,0
H_R2D		DB	"rAdiAnS",0,"to dEGrEES",0,0
H_CTEMP		DB	"tEMPErAturE",0,0
H_C2F		DB	"CELSiuS to",0,"FAHrEnHEit",0,0
H_F2C		DB	"FAHrEnHEit",0,"to CELSiuS",0,0
H_CLEN		DB	"LEnGtH",0,0
H_IN2CM		DB	"inCHES",0,"to Cm",0,0
H_CM2IN		DB	"Cm to",0,"inCHES",0,0
H_CTIME		DB	"tiME At",0,"4 MHZ",0,0
H_T2US		DB	"t StAtES to",0,"MiCroSEC",0,0
H_US2T		DB	"MiCroSEC to",0,"t StAtES",0,0
H_BAUDUS	DB	"bAud to",0,"uS A bit",0,0
H_CBCD		DB	"dECiMAL in",0,"HEX diGitS",0,0
H_CIEEE		DB	"A rEAL And",0,"itS bYtES",0,0
H_BITS		DB	"rEAL to tuo",0,"uordS",0,"HiGH in X",0,0
H_FLOAT		DB	"tuo uordS",0,"to A rEAL",0,0
H_KMATH		DB	"nuMbErS",0,0
H_KPHYS		DB	"nAturE",0,0
H_KPI		DB	"3.141593",0,0
H_KE		DB	"2.718282",0,0
H_KRT2		DB	"1.414214",0,0
H_KLN2		DB	"0.6931472",0,0
H_KPHI		DB	"1.618034",0,"GoLdEn",0,0
H_KC		DB	"LiGHt M/S",0,"299792448",0,"For ...458",0,0
H_KG		DB	"9.80665",0,"M/S/S",0,0
H_KQ		DB	"1.602177E-19",0,"CouLoMb",0,0
H_KCLOC		DB	"4000000 HZ",0,0
H_KTICMS	DB	"1.024 MS",0,"A tiCh",0,0
H_ANG		DB	"AnGLES in",0,"dEG or rAd",0,0
H_CONST		DB	"ConStAntS",0,"oF thE CArd",0,0
H_STAC		DB	"thE StACh",0,0
H_MEM		DB	"PEEh And",0,"PohE",0,0
H_SET		DB	"SEttinGS",0,0
H_SWAP		DB	"X And Y",0,"SuAPPEd",0,0
H_BASE		DB	"X in HEX dEC",0,"bin oct ...",0,"or F8 F2",0,0
H_SIZE		DB	"uord SiZE",0,"16 or 8 bit",0,0
H_ADD		DB	"Y + X",0,"8  Add A,X",0,"16 Adc hL,dE",0,"C CLEAr FirSt",0,0
H_SUB		DB	"Y - X",0,"8  Sub X",0,"16 Sbc hL,dE",0,"C CLEAr FirSt",0,0
H_PROD		DB	"Y tinES X",0,"C  it did",0,"not Fit",0,"on q: 8.8",0,0
H_DIV		DB	"Y / X",0,"unSiGnEd",0,"on d: SiGnEd",0,"touArd 0",0,"on q: 8.8",0,0
H_REST		DB	"Y nod X",0,"uhAt div",0,"LEAVES",0,"on d: SiGnEd",0,0
H_NEG		DB	"0 - X",0,"8  nEG",0,0
H_ABS		DB	"X uithout",0,"itS SiGn",0,0
H_INC		DB	"X + 1",0,"16 inC hL",0,"SEtS no FLAGS",0,0
H_DEC		DB	"X - 1",0,"16 dEC hL",0,"SEtS no FLAGS",0,0
H_JREL		DB	"Y thE Jr",0,"X uhErE to",0,"thE oFFSEt",0,"Err too FAr",0,0
H_AND		DB	"Y And X",0,"h SEt",0,0
H_OR		DB	"Y or X",0,0
H_XOR		DB	"Y Xor X",0,0
H_CPL		DB	"not X",0,0
H_SLA		DB	"X LEFt 1",0,"C  bit out",0,0
H_SRA		DB	"X riGht 1",0,"hEEPS SiGn",0,0
H_SRL		DB	"X riGht 1",0,"0 in At toP",0,0
H_RLC		DB	"rotAtE LEFt",0,"C  bit out",0,0
H_RRC		DB	"rotAtE riGht",0,"C  bit out",0,0
H_RL		DB	"rotAtE LEFt",0,"thrOuGh C",0,0
H_RR		DB	"rotAtE riGht",0,"thrOuGh C",0,0
H_BITT		DB	"bit X oF Y",0,"2  it iS 0",0,0
H_SETB		DB	"Y uith",0,"bit X SEt",0,0
H_RES		DB	"Y uith",0,"bit X CLEAr",0,0
H_ONES		DB	"1 bitS in X",0,0
H_LEAD		DB	"0 bitS AboVE",0,"thE toP 1",0,0
H_TAIL		DB	"0 bitS bELou",0,"thE LoU 1",0,0
H_LEFT		DB	"X onES",0,"At thE LEFt",0,0
H_RIGHT		DB	"X onES",0,"At thE riGht",0,0
H_FLIP		DB	"bitS in",0,"rEVErSE",0,0
H_HILO		DB	"bYtES",0,"SuAPPEd",0,0
H_NIBS		DB	"LoU bYtE",0,"nibbLES",0,"SuAPPEd",0,0
H_SIGN		DB	"LoU bYtE",0,"SiGn EXtEndEd",0,0
H_ADC		DB	"Y + X + C",0,0
H_SBC		DB	"Y - X - C",0,0
H_CP		DB	"Y - X",0,"FLAGS onLY",0,0
H_DAA		DB	"dECinAL",0,"AdJuSt",0,0
H_SCF		DB	"C SEt",0,0
H_CCF		DB	"C FLiPPEd",0,0
H_SUM		DB	"Y FroN",0,"X hou nAnY",0,"bYtES AddEd",0,0
H_CRC		DB	"Y FroN",0,"X hou nAnY",0,"Crc-16",0,"XnodEn",0,0
H_DPROD		DB	"Y tinES X",0,"X  hiGh",0,"Y  LoU",0,0
H_DDIV		DB	"Y.2 / X",0,"Y hiGh",0,0
H_DREST		DB	"Y.2 nod X",0,"Y hiGh",0,0
H_TOBCD		DB	"1234 to",0,"1234h",0,0
H_FROMBCD	DB	"1234h to",0,"1234",0,0
H_KLED		DB	"thE diGitS",0,"FFE0",0,0
H_KANBAR	DB	"thE LAnPS",0,"FFE7",0,0
H_KTICS		DB	"tiCS",0,"FFF0",0,0
H_KTPA		DB	"CP/n tPA",0,"0100",0,0
H_KBDOS		DB	"CP/n bdoS",0,"0005",0,0
H_KBAUD		DB	"bAud",0,"9600",0,0
H_LOOK		DB	"uALh thE",0,"StACh",0,"d CoPiES",0,0
H_DROP		DB	"X GoES",0,0
H_ROLL		DB	"X to thE",0,"bottoN",0,0
H_LAST		DB	"X bEForE",0,"thE LASt oP",0,0
H_CLR		DB	"X  0",0,0
H_CLEAR		DB	"EnPtY",0,"StACh",0,0
H_PEEK		DB	"thE bYtE",0,"At X",0,0
H_PEEKW		DB	"tuo bYtES",0,"At X",0,0
H_POKE		DB	"Y thE PLACE",0,"X thE bYtE",0,0
H_POKEW		DB	"Y thE PLACE",0,"X LoU FirSt",0,0

;----------------------------------------------------------------------
; Words.

S_HELLO		DB	"CALC",0

S_ERR		DB	"Err",0
S_NOTR		DB	"no rEAL",0
S_NOKEY		DB	"no hEY",0
S_BIG		DB	"too biG",0
S_CANCEL	DB	"Cancel",0
S_NOUNDO	DB	"no undo",0
S_UNDO		DB	"undo "
S_FULL		DB	"FuLL",0
S_REC		DB	"rEC",0
S_PLAY		DB	"PLAY",0
S_PICK		DB	"PiCh",0

; The firmware's font, ASCII 20-7F (ZMCV15.ASM 7070), bits 0-6 the
; segments D E F B A G C, bit 7 the TX line.
FONT		DB	080H,086H,08CH,0BCH,0D5H,0A8H,0A9H,084H,097H,0D9H,094H,0A6H,0C1H,0A0H,081H,0AAH
		DB	0DFH,0C8H,0BBH,0F9H,0ECH,0F5H,0F7H,0D8H,0FFH,0FCH,091H,0D1H,083H,0A1H,0C1H,0BAH
		DB	0FBH,0FEH,0E7H,097H,0EBH,0B7H,0B6H,0D7H,0EEH,0C8H,0CBH,0AEH,087H,0EAH,0DEH,0DFH
		DB	0BEH,0FCH,0A2H,0F5H,096H,0CFH,0CFH,0CFH,0E0H,0EDH,09BH,097H,0E4H,0D9H,09CH,081H
		DB	088H,0FBH,0E7H,0A3H,0EBH,0BFH,0B6H,0FDH,0E6H,0C0H,0CBH,0AEH,086H,0EAH,0E2H,0E3H
		DB	0BEH,0FCH,0A2H,0F5H,0A7H,0C3H,0C3H,0C3H,0E0H,0EDH,09BH,097H,086H,0D9H,090H,0EBH

		INCLUDE	"real.asm"
		INCLUDE	"../panel/dis.asm"

;----------------------------------------------------------------------
; What is kept between runs: the stack and what follows it, in this
; order (SNAP copies them as one), then the lines, the page and the
; angles' unit.

; MAGIC holds MAGIC_V once the stack has been set up, so G8000 again
; keeps it.  MAGIC_V has the variables' end in it, so that a build laid
; out differently starts afresh.
MAGIC		DS	2
BITSTUB		DS	3		;BIT, SET or RES n, written by MKBIT; RET
CST		DS	DEPTH*E_LEN	;the stack, X first
CDEPTH		DS	1		;how many numbers are on it
CL		DS	E_LEN		;L: X before the last operation
CF		DS	1		;the flags
CSIZE		DS	1		;16 or 8
CLINE		DS	1		;the line shown
CPAGE		DS	1		;the binary line's nibble
RLINE		DS	1		;the line a real is shown on
CANG		DS	1		;angles: 0 degrees, 1 radians

; What starts afresh each run.
VARS
VIEW		DS	1
TXT		DS	7		;the seven characters to show,
ANN		DS	1		;then the lamps: the serial line compares the eight
LASTOUT		DS	8		;what was last written to the serial line
CTYP		DS	1		;typing: the line + 1, or 0
CLIFT		DS	1		;the next number pushes
COBUF		DS	6		;octal digits as typed
DIGSAVE		DS	1
CLAST		DS	2		;the item F+A does
CURITEM		DS	2
OPERR		DS	1
NOLIFT		DS	1
TMPL		DS	E_LEN
TMPR		DS	E_LEN
XOVER		DS	1
CLOOK		DS	1
TDEPTH		DS	1
LEVELS		DS	3*TDEPTH_MAX
HLPP		DS	2
HLPI		DS	1
HLPX		DS	1
HBACK		DS	1
MSGON		DS	1
MSGP		DS	2
MSGT		DS	2
MSGBUF		DS	8
NUMBUF		DS	10
UDF		DS	1
DIVQ		DS	4
DIVR		DS	2
PDIGIT		DS	1
UNDON		DS	1
UNDOI		DS	1
RECON		DS	1
RECN		DS	1
PLAYING		DS	1
ESCST		DS	1
ESCT		DS	2
SLASH		DS	1
CLRARM		DS	1
TREEOK		DS	1		;the tree has been opened: it opens where it was left
CTLINE		DS	1		;the line a word was last typed on
ELAST		DS	1		;this key was E, the sign
EPREV		DS	1		;the last key was
IBUF		DS	4		;X's bytes, for the disassembler
ODIG		DS	1		;octal digits typed
QWANT		DS	1		;this key is on the q line
QTYP		DS	1		;the real being typed is to be 8.8 fixed point
FND		DS	1		;real.asm's: digits wanted
DSGNF		DS	1		;a signed division's signs
DNEG		DS	1		;the signed number being typed is negative
DEXP		DS	1		;its power of ten: 1 E typed, 2 the digit too
DMANT		DS	2		;the number before the E
CSLIDE		DS	1		;how far a long number is slid
WS		DS	1
WR		DS	1
RBUF		DS	16		;a real as typed
RSGN		DS	1		;bit 0: it is negative; bit 1: its exponent is
RTXT		DS	18		;a real as text
RFN		DS	2		;the routine a real operation runs
FA		DS	6		;real.asm's own
FB		DS	6
FPR		DS	5
FE16		DS	2
FERR		DS	1
FT1		DS	4
FT2		DS	4
FT3		DS	4
FT4		DS	4
FT5		DS	4
FK		DS	2
FFLG		DS	1
FDEXP		DS	1
FDIG		DS	10
FDEG		DS	1
FUSED		DS	1		;this hold of F has shifted a key, or repeated
FWAS		DS	1		;F was down when last looked at
CLRPREV		DS	1
VARS_END
RECBUF		DS	REC_MAX
UNDOS		DS	UNDO_N*SNAPLEN

		DS	128
STACK

		END	START
