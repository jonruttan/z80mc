; main.asm -- the front panel: a hex editor, disassembler and debugger
; for the keypad and the seven digits of the Z80 Membership Card.
;
; This is the panel itself.  It is INCLUDEd by panel.asm, which builds it
; as a program for RAM, or by panelrom.asm, which builds it as a block
; for the firmware's EPROM.  README.md has every key.
;
; Byte view: "8100 3E", the address and the byte there.
;	0-F		type a byte: two digits store it and move on
;	F+2 F+6 F+A	next byte		F+8 F+4	previous byte
;	F+1		go to an address	F+3	undo the last change
;	F+5		follow a jump		F+B	drop a half-typed byte,
;	F+C		the code view			or come back
;	F+D		the menu
; Code view: "8100 LD A,05", the address and the instruction there.  The
; keys are the commands, with F or without:
;	2 A		next instruction	8	the one before
;	6 4		slide the line		5	follow a jump or call
;	B		come back from one	E	mark this place
;	0		go to the mark		C	the byte view
;	1 3 D		go to, undo, menu, as in the byte view
; Address entry: "Ad 8100".
;	0-F		type the address	F+4	rub out a digit
;	F+D		take it			F+B	cancel
; The menu, a tree:
;	8 2		up and down the list	6 4	into a sub-menu and out
;	D 5		do it			B	back out; from the top, leave
;	F		leave
;
; F+0 is the card's reset and F+E the firmware's soft reset; the program
; never sees them.

; The ROM's entry table (resources/roms/v15/ZMCV15.LST 9683-9729).
VIC_KEY		EQU	00B9H		;A = the key, 80+key or 90+key with F; Z when none
VLED_UPDATE	EQU	00BCH		;A = 0: the keys and the display are ours

; The firmware's RAM (resources/roms/v15/ZMCV15.ASM 7314-7376).
LED_DISPLAY	EQU	0FFE0H		;digits 1-7, left to right
LED_ANBAR	EQU	0FFE7H		;the lamps: bit 0 is the beeper, bit 6 the leftmost
KEY_PRES_EV	EQU	0FFEDH		;the last key down
KEYDOWN		EQU	0FFEEH		;the key the ROM takes as down; no other counts until all are up
KEYSCAN		EQU	0FFEBH		;the keys down now: 9x while F is held
TICS		EQU	0FFF0H		;counts milliseconds
SOFT_RST_FLAG	EQU	0FFDFH		;FE: the next reset is a soft one
RRSTATE		EQU	0FFD9H		;what the interrupt routine maps back at 0000
RAMROM		EQU	0C1H		;the SIO board's latch: bit 0, RAM at 0000

; Bit 7 of every display byte is the serial line's TX and is kept 1.
TX		EQU	80H

; The lamps, left to right (bit 0, the beeper, is the firmware's).
AN_SHIFT	EQU	6		;F is held
AN_ENTRY	EQU	5		;typing a value
AN_ALTER	EQU	4		;half a byte typed
AN_CODE		EQU	3		;code view
AN_MENU		EQU	2		;in the menu
AN_RUN		EQU	1		;a program is running

; The views.
V_BYTE		EQU	0
V_MENU		EQU	1
V_ENTRY		EQU	2
V_CODE		EQU	3
V_READ		EQU	4
V_DBG		EQU	5
V_LIST		EQU	6
V_TEXT		EQU	7
V_STR		EQU	8
V_LINE		EQU	9
V_CHOOSE	EQU	10
V_CALC		EQU	11		;the calculator, when it is in the image

OP_COL		EQU	5		;code view: the instruction starts here, after "8100 "
STACK_N		EQU	16		;places kept on the ways back

; Segments, for drawing the tree's marks.
SEG_D		EQU	01H
SEG_E		EQU	02H
SEG_A		EQU	10H
SEG_F		EQU	04H
SEG_G		EQU	20H
SEG_C		EQU	40H

UNDO_MAX	EQU	64		;changes kept for undo; a power of two

; The file that INCLUDEs this one sets ROMBUILD and the ORG:
; The file that INCLUDEs this one INCLUDEs api.inc first.
;	panel.asm	ROMBUILD 0: a program for RAM at 8000, its variables
;			after it
;	panelrom.asm	ROMBUILD 1: a block for the firmware's EPROM, its
;			variables at VARBASE
; and FWBANK, 0 unless the firmware it is part of runs from a RAM bank
; (panelrom-bank15.asm), which changes how the views reach low memory
; (stubs.asm).
; The code writes nothing into itself either way.
VARBASE		EQU	PNL_VARS	;E900-F4FF is the panel's; the calculator's follows

		IF	ROMBUILD
; In the firmware the block begins with its three entries, and the panel
; has no loop of its own: the firmware's own front-panel monitor has the
; keypad after a reset, and one of its keys opens the panel.
;	PRESET	after a reset: the panel is off
;	PTURN	whenever the firmware is waiting for a character: one turn
;		of the panel, if it is on
;	PASK	the monitor's key: turn it on (it starts at the next turn,
;		since the key comes in an interrupt)
; SYS, End in the menu goes back to the monitor by a soft reset.
		JP	PRESET
		JP	PTURN
		JP	PASK
; And then what other blocks of the image may call (api.inc, which has
; the rules for each).  The order is fixed.
PSERVICES	JP	HEX2
		JP	HEX4
		JP	HEXDIG
		JP	DEC2
		JP	JUMPTAB
		JP	SAY
		JP	SAYQ
		JP	ERR
		JP	ASK
		JP	BLANK
		JP	RDHL
		JP	WRHL
		JP	DIS
		JP	TOGGLE
		JP	OPENMENU
		JP	GOADDR
		JP	OPENHELPN
		JP	SHOWAT
		JP	PASKT
PSERVEND

; The state is a value RAM is unlikely to hold by chance: the firmware
; looks at it before every character it reads (ZMCV15.ASM, FWP_POLL).
P_OFF		EQU	0
P_ON		EQU	5AH
P_ASKED		EQU	0A5H		;from the keypad
P_ASKEDT	EQU	0A6H		;from the terminal: the display is written there

PRESET		XOR	A
		LD	(PSTATE),A
		RET
PASK		LD	C,P_ASKED
		JR	PASK1
PASKT		LD	C,P_ASKEDT
PASK1		LD	A,(PSTATE)
		CP	P_ON
		RET	Z
		LD	A,C
		LD	(PSTATE),A
		RET
; A turn.  CY when the panel has the console: the firmware then reads no
; character for itself.  A turn inside a turn is a program the panel is
; running that wants a character, and the console is that program's.
PTURN		LD	A,(PSTATE)
		CP	P_ON
		JR	Z,PTURN2
		CP	P_ASKED
		JR	Z,PTURN1
		CP	P_ASKEDT
		JR	Z,PTURN1
		OR	A
		RET
PTURN1		PUSH	AF
		LD	A,P_ON
		LD	(PSTATE),A
		CALL	PINIT
		POP	AF
		SUB	P_ASKED
		LD	(TERMON),A
PTURN2		LD	A,(PBUSY)
		OR	A
		RET	NZ
		INC	A
		LD	(PBUSY),A
		CALL	PPOLL
		XOR	A
		LD	(PBUSY),A
		SCF
		RET
		ELSE
START		LD	SP,STACK
		CALL	PINIT
MAIN		CALL	PPOLL
		JR	MAIN
		ENDIF

; Start: the stubs into RAM, the keys and the display from the firmware,
; every variable as it should begin.
PINIT		LD	HL,STUBSRC	;the stubs that must run from RAM
		LD	DE,STUBRAM
		LD	BC,STUBLEN
		LDIR
		IF	ROMBUILD = 0
		LD	A,(HW_LIST)	;with the SIO board, the ROM at 0000: the
		AND	02H		;SD menu runs a file with RAM there
		JR	Z,START1
		XOR	A
		LD	(RRSTATE),A
		OUT	(RAMROM),A
		ENDIF
START1		XOR	A
		CALL	VLED_UPDATE
		LD	(VIEW),A
		LD	(PBUSY),A
		LD	(TERMON),A
		LD	(NOTIMER),A
		LD	A,(HW_LIST)	;without the front panel board there is no
		RRCA			;1 ms interrupt, so no clock
		JR	C,START2
		LD	A,1
		LD	(NOTIMER),A
START2		XOR	A
		LD	(ESCST),A
		LD	(SLASH),A
		LD	(LASTOUT),A
		LD	(LASTOUT+1),A
		LD	(MSGON),A
		LD	(UNDON),A
		LD	(UNDOI),A
		LD	(HOFF),A
		LD	(BACKS),A
		LD	(FOLLOWS),A
		LD	(MARKON),A
		LD	(SDOK),A
		LD	(FUSED),A
		LD	(FWAS),A
		LD	(FLEN),A
		LD	(FTEXT),A
		LD	(MKEEP),A
		LD	(LOOKV),A
		LD	(LOMODE),A
		LD	(LOPAGE),A
		LD	(RNGSET),A
		LD	(FILLB),A
		LD	(CWAY),A
		LD	(CGRP),A
		LD	(CMN),A
		INC	A
		LD	(BEEPON),A
		XOR	A
		CALL	DINIT
		LD	A,0FFH
		LD	(NIB),A
		LD	HL,FREE
		LD	(ADDR),HL
		IF	ROMBUILD
		CALL	CALCHERE
		CALL	Z,CALC_INIT
		ENDIF
		LD	HL,S_HELLO
		LD	DE,1000
		JP	SAY

; One turn: draw, and take a key if there is one.  The keys and the
; display are taken again each turn: in the firmware, its SD start gives
; them back to the old monitor (ZMCV15.ASM, GSC_INIT).
PPOLL		XOR	A
		CALL	VLED_UPDATE
		CALL	DRAW
		CALL	MIRROR
		CALL	FWATCH
		CALL	VIC_KEY
		JP	NZ,PRESS
		JP	TERMIN

;----------------------------------------------------------------------
; A key: C = as the ROM gives it, B = 0-F.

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
PRESS		LD	C,A
		CP	8FH
		JR	NZ,PRESS1
		XOR	A		;the ROM holds this F as down, and would
		LD	(KEYDOWN),A	;lose the next key
		LD	A,(KEYSCAN)
		OR	A
		JR	Z,PRESS0
		LD	A,90H
		LD	(KEY_PRES_EV),A
		LD	(FUSED),A
		RET
PRESS0		LD	HL,FUSED
		LD	A,(HL)
		LD	(HL),0
		OR	A
		RET	NZ
		JR	PRESS2
PRESS1		AND	10H
		LD	(FUSED),A
		JR	Z,PRESS2
		LD	HL,KEY_PRES_EV
		RES	4,(HL)
		INC	HL		;KEYDOWN: let another key count while F
		LD	(HL),0		;stays down
PRESS2		LD	A,C
		AND	0FH
		LD	B,A
		XOR	A
		LD	(MSGON),A	;a key clears what was said
		LD	A,(VIEW)
		LD	HL,KEYS
		JP	JUMPTAB

KEYS		DW	BYTEKEY,MENUKEY,ENTRYKEY,CODEKEY,READKEY,DBGKEY,LISTKEY,BYTEKEY,STRKEY,LINEKEY,CHKEY,CALCKEY

; Is it shifted?  NC when F was held.
SHIFTED		LD	A,C
		CP	90H
		RET

;----------------------------------------------------------------------
; Byte view.

BYTEKEY		CALL	SHIFTED
		JR	NC,BYTECMD
		LD	A,(NIB)
		INC	A
		JR	NZ,BYTELOW
		LD	A,B		;the high digit: wait for the low one
		LD	(NIB),A
		RET
BYTELOW		DEC	A
		RLCA
		RLCA
		RLCA
		RLCA
		OR	B
		LD	HL,(ADDR)
		CALL	STORE
		INC	HL
		JP	SETADDR

; The code view's keys are all commands; the byte view's are when shifted.
CODEKEY
BYTECMD		LD	A,B
		LD	HL,CMDS
		JP	JUMPTAB

CMDS		DW	GOMARK,GOTO,DOWN,UNDO,LEFT,OPENMENU,RIGHT,OPENHELP
		DW	UP,BPCODE,FIND,BACK,TOGGLE,FOLLOW,MARK,CHOPEN

; Z in the code view.
INCODE		LD	A,(VIEW)
		CP	V_CODE
		RET

SETADDR		LD	(ADDR),HL
NONIB		LD	A,0FFH
		LD	(NIB),A
		RET

; Go to HL, forgetting the way back up; GOKEEP keeps it.  The line keeps
; its slide, but no further than the start of the instruction.
GOADDR		XOR	A
		LD	(BACKS),A
GOKEEP		LD	(ADDR),HL
		LD	A,(HOFF)
		CP	OP_COL+1
		JR	C,NONIB
		LD	A,OP_COL
		LD	(HOFF),A
		JR	NONIB

; Down: the next byte, or the next instruction, remembering this one.
DOWN		CALL	INCODE
		JR	NZ,BDOWN
		LD	HL,(ADDR)
		PUSH	HL
		CALL	DIS
		POP	DE
		PUSH	DE
		LD	HL,BACKS
		CALL	SPUSH
		POP	HL
		LD	A,(DLEN)
		LD	E,A
		LD	D,0
		ADD	HL,DE
		JR	GOKEEP
BNEXT		LD	HL,(ADDR)
		INC	HL
		JR	GOADDR
; A row on: 16 bytes, or the text view's 7 characters.
BDOWN		CALL	BROW
		LD	HL,(ADDR)
		ADD	HL,DE
		JR	GOADDR
BUP		CALL	BROW
		LD	HL,(ADDR)
		OR	A
		SBC	HL,DE
		JP	GOADDR
BROW		LD	A,(VIEW)
		CP	V_TEXT
		LD	DE,7
		RET	Z
		LD	DE,16
		RET

; Up: the byte before, or the instruction before: the one come down
; from, or else the first of 1 to 4 bytes back that ends here.
UP		CALL	INCODE
		JR	NZ,BUP
		LD	HL,BACKS
		CALL	SPOP
		EX	DE,HL
		JR	NC,GOKEEP
		LD	B,1
UP1		PUSH	BC
		LD	HL,(ADDR)
		LD	A,L
		SUB	B
		LD	L,A
		LD	A,H
		SBC	A,0
		LD	H,A
		PUSH	HL
		CALL	DIS
		POP	HL
		POP	BC
		LD	A,(DLEN)
		CP	B
		JR	Z,GOKEEP
		INC	B
		LD	A,B
		CP	5
		JR	C,UP1
		LD	HL,(ADDR)
		DEC	HL
		JP	GOKEEP
BPREV		LD	HL,(ADDR)
		DEC	HL
		JP	GOADDR

; Right and left: the next and previous byte, or slide the code line.
RIGHT		CALL	INCODE
		JR	NZ,BNEXT
CRIGHT		CALL	HMAX
		LD	C,A
		LD	A,(HOFF)
		CP	C
		RET	NC		;its end is showing
		INC	A
		LD	(HOFF),A
		RET
LEFT		CALL	INCODE
		JR	NZ,BPREV
CLEFT		CALL	HMAX
		LD	C,A
		LD	A,(HOFF)
		CP	C
		JR	C,LEFT1
		LD	A,C
LEFT1		OR	A
		RET	Z
		DEC	A
		LD	(HOFF),A
		RET

; A = how far the code line can slide.
HMAX		CALL	MKLINE
		SUB	7
		RET	NC
		XOR	A
		RET

; Follow a jump, call or restart.
FOLLOW		LD	HL,(ADDR)
		CALL	DIS
		LD	A,(DHAS)
		OR	A
		JR	NZ,FOLLOW1
		LD	HL,S_NOJP
		JP	SAYQ
FOLLOW1		LD	DE,(ADDR)
		LD	HL,FOLLOWS
		CALL	SPUSH
		LD	HL,(DTARG)
		CALL	GOADDR
		LD	HL,S_TO
		JR	SAYADDR

; B: drop a half-typed byte, or come back from a jump followed.
BACK		LD	A,(NIB)
		INC	A
		JR	Z,BACK1
		CALL	NONIB
		LD	HL,S_CANCEL
		JP	SAYQ
BACK1		LD	HL,FOLLOWS
		CALL	SPOP
		JR	NC,BACK2
		LD	HL,S_NOBACK
		JP	SAYQ
BACK2		EX	DE,HL
		CALL	GOADDR
		LD	A,(LOOKV)	;from a list's look: back to the list
		OR	A
		JR	Z,BACK3
		XOR	A
		LD	(LOOKV),A
		LD	A,V_LIST
		LD	(VIEW),A
		RET
BACK3		LD	HL,S_FROM
; Say the three characters at HL, then the address: "-> 8010".
SAYADDR		LD	DE,MSGBUF
		LD	BC,3
		LDIR
		LD	HL,(ADDR)
		CALL	HEX4
		XOR	A
		LD	(DE),A
		LD	HL,MSGBUF
		JP	SAYQ

; The mark: E sets it, 0 goes there (and B comes back).
MARK		CALL	INCODE
		JP	NZ,ERR
		LD	HL,(ADDR)
		LD	(MARKA),HL
		LD	A,1
		LD	(MARKON),A
		LD	HL,S_PT
		JR	SAYADDR
GOMARK		CALL	INCODE
		JP	NZ,ERR
		LD	A,(MARKON)
		OR	A
		JR	NZ,GOMARK1
		LD	HL,S_NOPT
		JP	SAYQ
GOMARK1		LD	DE,(ADDR)
		LD	HL,FOLLOWS
		CALL	SPUSH
		LD	HL,(MARKA)
		CALL	GOADDR
		LD	HL,S_PT
		JR	SAYADDR

; C: the next view: byte, text, code, debug, and round.
TOGGLE		CALL	NONIB
		XOR	A
		LD	(LOOKV),A
		CALL	TOGGLE1
		LD	A,(MSGON)	;unless the view had something to say
		OR	A
		RET	NZ
		LD	A,(VIEW)
		LD	HL,S_VBYTE
		OR	A
		JP	Z,SAYQ
		LD	HL,S_VTEXT
		CP	V_TEXT
		JP	Z,SAYQ
		LD	HL,S_VCODE
		CP	V_CODE
		JP	Z,SAYQ
		LD	HL,S_VDBG
		CP	V_DBG
		JP	Z,SAYQ
		LD	HL,S_VCALC
		JP	SAYQ
TOGGLE1		LD	A,(VIEW)
		OR	A
		JP	Z,TEXTV
		CP	V_TEXT
		JR	Z,CODEV
		CP	V_CODE
		JP	Z,DBGV
		IF	ROMBUILD
		CP	V_DBG		;after the debug view the calculator, if the
		JR	NZ,BYTEV	;image has one
		CALL	CALCHERE
		JR	NZ,BYTEV
		LD	A,V_CALC
		LD	(VIEW),A
		RET
		ENDIF

BYTEV		XOR	A
		LD	(VIEW),A
		RET

; For another block (api.inc, PNL_SHOW): the byte view at HL.
SHOWAT		CALL	GOADDR
		JR	BYTEV

; The calculator's block (api.inc): a key and the display go to it while
; it is the view.
		IF	ROMBUILD
; Z when the image has a calculator.
CALCHERE	LD	HL,(CALC_MAGIC)
		LD	DE,'Z' + 256*'C'
		OR	A
		SBC	HL,DE
		RET
CALCKEY		JP	CALC_KEY
DRAWCALC	JP	CALC_DRAW
		ELSE
CALCKEY		JP	ERR		;the RAM program has no calculator
DRAWCALC	RET
		ENDIF
CODEV		LD	A,V_CODE
		LD	(VIEW),A
		RET

;----------------------------------------------------------------------
; The ways back: a count, then up to STACK_N addresses.  When it is
; full the oldest falls off.

; Push DE on the one at HL.
SPUSH		LD	A,(HL)
		CP	STACK_N
		JR	C,SPUSH1
		PUSH	DE
		PUSH	HL
		INC	HL
		LD	D,H
		LD	E,L
		INC	HL
		INC	HL
		LD	BC,2*STACK_N-2
		LDIR
		POP	HL
		POP	DE
		DEC	(HL)
SPUSH1		LD	A,(HL)
		INC	(HL)
		CALL	SSLOT
		LD	(HL),E
		INC	HL
		LD	(HL),D
		RET

; Pop the one at HL into DE; CY when it is empty.
SPOP		LD	A,(HL)
		OR	A
		SCF
		RET	Z
		DEC	(HL)
		DEC	A
		CALL	SSLOT
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		OR	A
		RET

; HL = place A of the one at HL.
SSLOT		INC	HL
		ADD	A,A
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		RET

;----------------------------------------------------------------------
; Undo: a ring of UNDO_MAX changes, three bytes each: the address, then
; the byte it held.

; Store A at HL, remembering what was there.  HL is kept.
STORE		CALL	OWNMEM		;not on the panel itself
		JR	NC,STORE0
		PUSH	HL
		LD	HL,S_HELLO
		CALL	SAYQ
		POP	HL
		RET
STORE0		PUSH	HL
		PUSH	AF
		LD	A,(UNDON)
		CP	UNDO_MAX
		JR	NC,STORE1
		INC	A
		LD	(UNDON),A
STORE1		LD	A,(UNDOI)
		LD	E,A
		INC	A
		AND	UNDO_MAX-1
		LD	(UNDOI),A
		CALL	UNDOSLOT
		POP	AF
		POP	DE		;DE = where
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	C,A
		EX	DE,HL		;HL = where, DE = the slot's last byte
		CALL	RDHL
		LD	(DE),A		;what was there
		LD	A,C
		JP	WRHL

; CY when HL is in the panel's own memory: the program and its
; variables in RAM, or in the firmware its variables.  A is kept.
OWNMEM		PUSH	HL
		PUSH	DE
		LD	DE,OWN_LO
		OR	A
		SBC	HL,DE
		CCF
		JR	NC,OWNMEM1	;below it
		LD	DE,OWN_HI-OWN_LO
		OR	A
		SBC	HL,DE
OWNMEM1		POP	DE
		POP	HL
		RET

; HL = slot E of the ring.
UNDOSLOT	LD	D,0
		LD	H,D
		LD	L,E
		ADD	HL,HL
		ADD	HL,DE
		LD	DE,UNDOS
		ADD	HL,DE
		RET

UNDO		LD	A,(UNDON)
		OR	A
		JR	NZ,UNDO1
		LD	HL,S_NOUNDO
		JP	SAYQ
UNDO1		DEC	A
		LD	(UNDON),A
		LD	A,(UNDOI)
		DEC	A
		AND	UNDO_MAX-1
		LD	(UNDOI),A
		LD	E,A
		CALL	UNDOSLOT
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		INC	HL
		LD	A,(HL)
		EX	DE,HL
		CALL	WRHL
		CALL	GOKEEP
		LD	HL,S_UNDO	;"undo 12": how many are left
		LD	DE,MSGBUF
		LD	BC,5
		LDIR
		LD	A,(UNDON)
		CALL	DEC2
		XOR	A
		LD	(DE),A
		LD	HL,MSGBUF
		JP	SAYQ

;----------------------------------------------------------------------
; Entry: "Ad 8100".  The first digit typed starts a new value.

; Go to an address.
GOTO		LD	HL,(ADDR)
		LD	DE,L_AD
		LD	BC,GOTOOK
; HL = the value it starts with, DE = its two-letter label, BC = what to
; do with it (the value in EVAL).
ASK		LD	(EVAL),HL
		LD	(ELABEL),DE
		LD	(EDONE),BC
		XOR	A
		LD	(EDIG),A
		CALL	NONIB
		LD	A,(VIEW)
		LD	(EBACK),A
		LD	A,V_ENTRY
		LD	(VIEW),A
		RET

GOTOOK		XOR	A
		LD	(FOLLOWS),A	;a new place: no way back
		LD	HL,(EVAL)
		JP	GOADDR

ENTRYKEY	CALL	SHIFTED
		JR	NC,ENTRYCMD
		LD	HL,0
		LD	A,(EDIG)
		OR	A
		JR	Z,ENTRY1
		LD	HL,(EVAL)
ENTRY1		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		LD	A,L
		OR	B
		LD	L,A
		LD	(EVAL),HL
		LD	A,1
		LD	(EDIG),A
		RET

ENTRYCMD	LD	A,B
		CP	0DH
		JR	Z,ENTRYOK
		CP	0BH
		JR	Z,ENTRYCAN
		CP	07H
		JP	Z,OPENHELP
		CP	04H
		JP	NZ,ERR
		LD	HL,(EVAL)	;rub out a digit
		LD	B,4
ENTRYRUB	SRL	H
		RR	L
		DJNZ	ENTRYRUB
		LD	(EVAL),HL
		RET

ENTRYOK		LD	A,(EBACK)
		LD	(VIEW),A
		LD	HL,(EDONE)
		JP	(HL)

ENTRYCAN	LD	A,(EBACK)
		LD	(VIEW),A
		LD	HL,S_CANCEL
		JP	SAYQ

;----------------------------------------------------------------------
; The menu: a tree walked one list at a time.
;
; A list open in the menu is one of three kinds:
;	LV_LIST	a list in the program, at LP
;	LV_DOMS	HELP's domains, the .HLP files on the card
;	LV_NODE	a heading in the open domain, number LP (or ROOT): its
;		lines of text, then the headings under it (help.asm)
; A list in the program is a count, then its items, ITEM_LEN bytes each:
;	DB kind		K_DO: run the routine; K_SUB: a sub-menu; K_HELP:
;			HELP's domains
;	DW where	the routine, or the sub-menu's list
;	DB name		six characters
; LEVELS holds, for each list open, its kind, LP and the item it is on.
; MLOOK works out the item the menu is on, once, after each move: its
; name into MNAME, MKIDS 1 when it has items of its own, and the list's
; length into MCOUNT; DRAWMENU only shows them.

LV_LIST		EQU	0
LV_DOMS		EQU	1
LV_NODE		EQU	2
K_DO		EQU	0
K_SUB		EQU	1
K_HELP		EQU	2
K_SET		EQU	3
LV_SET		EQU	3
K_HEX		EQU	4		;the card's .HEX files (load.asm)
LV_HEX		EQU	4
HELP_I		EQU	4		;HELP's place in M_TOP
ITEM_LEN	EQU	9
LEVEL_LEN	EQU	4
DEPTH_MAX	EQU	8
NAME_W		EQU	6		;the digits beside the mark

; F in the menu or the reader leaves it as it is, and it opens again
; there; backing out of the top, or doing an item, starts it afresh.
OPENMENU	LD	A,(VIEW)
		LD	(MBACK),A
		XOR	A
		LD	(LOOKV),A
		CALL	NONIB
		LD	A,(MKEEP)
		OR	A
		JR	Z,OPENNEW
		DEC	A
		JR	NZ,OPENREAD
		LD	A,V_MENU
		LD	(VIEW),A
		JP	MLOOK
OPENREAD	LD	A,V_READ
		LD	(VIEW),A
		JP	RLOAD
OPENNEW		LD	A,V_MENU
		LD	(VIEW),A
		XOR	A
		LD	(DEPTH),A
		LD	HL,LEVELS
		LD	(HL),LV_LIST
		INC	HL
		LD	DE,M_TOP
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	(HL),A
		JP	MLOOK

; HL = this level's record in LEVELS.
LEVEL		LD	A,(DEPTH)
		ADD	A,A
		ADD	A,A
		LD	L,A
		LD	H,0
		LD	DE,LEVELS
		ADD	HL,DE
		RET

; LK, LP, LI = this level's kind, list and item.
GETLV		CALL	LEVEL
		LD	A,(HL)
		LD	(LK),A
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		LD	(LP),DE
		INC	HL
		LD	A,(HL)
		LD	(LI),A
		RET

; Open a list below this one: kind A, LP = DE, on its first item.
MPUSH		LD	B,A
		LD	A,(DEPTH)
		CP	DEPTH_MAX-1
		JP	NC,ERR
		INC	A
		LD	(DEPTH),A
		PUSH	DE
		CALL	LEVEL
		POP	DE
		LD	(HL),B
		INC	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	(HL),0
		JP	MLOOK

; Work out the item the menu is on.
MLOOK		XOR	A
		LD	(MOFF),A
		CALL	GETLV
		LD	A,(LK)
		LD	HL,MLOOKS
		JP	JUMPTAB
MLOOKS		DW	MLLIST,MLDOMS,MLNODE,MLSET,MLHEX

; A setting's values (sys.asm): the list is as long as it has values,
; and each is named by the setting.
MLSET		LD	HL,(LP)
		LD	A,(HL)
		LD	(MCOUNT),A
		XOR	A
		LD	(MKIDS),A
		LD	DE,5
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	A,(LI)
		JP	(HL)

MLLIST		CALL	MITEM
		LD	A,(HL)		;kind
		OR	A
		JR	Z,MLLIST1
		LD	A,1
MLLIST1		LD	(MKIDS),A
		INC	HL
		INC	HL
		INC	HL
		LD	DE,MNAME
		LD	BC,NAME_W
		LDIR
		XOR	A
		LD	(DE),A
		RET

MLDOMS		LD	A,1
MLDOMS1		LD	(MKIDS),A
		LD	A,(NDOMS)
		LD	(MCOUNT),A
		LD	A,(LI)
		JP	DOMNAME
; A .HEX file: nothing under it.
MLHEX		XOR	A
		JR	MLDOMS1

MLNODE		LD	A,(LP)
		LD	C,0FFH
		CALL	HKIDS
		LD	(MCOUNT),A
		LD	A,(LI)
		LD	C,A
		LD	A,(LP)
		JP	HITEM

; HL = the item of a list in the program; MCOUNT = the list's length.
MITEM		LD	HL,(LP)
		LD	A,(HL)
		LD	(MCOUNT),A
		INC	HL
		LD	DE,ITEM_LEN
		LD	A,(LI)
MITEM1		OR	A
		RET	Z
		ADD	HL,DE
		DEC	A
		JR	MITEM1

; With F, 4 and 6 slide the name; without, the keys walk the tree.
MENUKEY		CALL	SHIFTED
		JR	C,MENUKEY1
		LD	A,B
		CP	4
		JR	Z,MLEFT
		CP	6
		JR	Z,MRIGHT
MENUKEY1	LD	A,B
		LD	HL,MENUCMDS
		JP	JUMPTAB

MENUCMDS	DW	ERR,ERR,MDOWN,ERR,MOUT,MDO,MIN,OPENHELP
		DW	MUP,ERR,ERR,MLEAVE,ERR,MDO,ERR,MHIDE

MRIGHT		LD	HL,MNAME	;A = how far the name can slide
		XOR	A
		LD	BC,LBUF_LEN
		CPIR
		LD	A,LBUF_LEN-1-NAME_W
		SUB	C
		RET	C
		RET	Z
		LD	C,A
		LD	A,(MOFF)
		CP	C
		RET	NC
		INC	A
		LD	(MOFF),A
		RET
MLEFT		LD	A,(MOFF)
		OR	A
		RET	Z
		DEC	A
		LD	(MOFF),A
		RET

MDOWN		LD	A,(LI)
		INC	A
		LD	HL,MCOUNT
		CP	(HL)
		RET	NC		;the last stays the last
		JR	MSETI
MUP		LD	A,(LI)
		OR	A
		RET	Z
		DEC	A
MSETI		PUSH	AF
		CALL	LEVEL
		INC	HL
		INC	HL
		INC	HL
		POP	AF
		LD	(HL),A
		JP	MLOOK

; Into the item's own list, if it has one.  A heading of HELP without
; headings under it opens its text instead.
MIN		LD	A,(LK)
		CP	LV_NODE
		JP	Z,MINODE
		LD	A,(MKIDS)
		OR	A
		RET	Z
		LD	A,(LK)
		LD	HL,MINS
		JP	JUMPTAB
MINS		DW	MILIST,MIDOMS,MINODE,MINONE,MINONE
MINONE		RET

MILIST		CALL	MITEM
		LD	A,(HL)
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		CP	K_HELP
		JR	Z,MIHELP
		CP	K_SET
		JR	Z,MISET
		CP	K_HEX
		JR	Z,MIHEX
		LD	A,LV_LIST
		JP	MPUSH
MIHEX		CALL	HEXDOMS		;Z when there are none
		JP	Z,MLOOK
		LD	A,LV_HEX
		JP	MPUSH
; A setting: its values, on the one it has now.
MISET		PUSH	DE
		LD	A,LV_SET
		CALL	MPUSH
		POP	HL
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		CALL	JPHL
		JP	MSETI
MIHELP		CALL	HDOMS		;Z when there are none
		JP	Z,MLOOK
		LD	A,LV_DOMS
		JP	MPUSH

; A domain: open its file, and go in at its top.  A file with one top
; heading goes straight in to the headings under that one; its text is
; the domain's, read with D or 5 on the domain.
MIDOMS		CALL	MDTOP
		JP	Z,MLOOK
		LD	E,A
		LD	D,0
		LD	A,LV_NODE
		JP	MPUSH

; Open the domain the menu is on.  Z when it could not; else A = the
; heading its list hangs from: its one top heading, or ROOT.
MDTOP		LD	A,(LI)
		CALL	HOPEN
		RET	Z
		LD	A,ROOT
		LD	C,0FFH
		CALL	HKIDS
		DEC	A
		LD	A,ROOT
		JR	NZ,MDTOP1
		LD	C,0
		CALL	HKIDS
MDTOP1		LD	B,A
		OR	1		;NZ
		LD	A,B
		RET

; D or 5 on a domain: its text, or else into it.
MDODOM		CALL	MDTOP
		JP	Z,MLOOK
		PUSH	AF
		CALL	HTEXT
		POP	BC
		OR	A
		JR	Z,MIDOMS
		LD	A,B
		JP	READOPEN

; The text of the heading the menu is on, or else into it.
MREAD		LD	A,(MCHILD)
		CALL	HTEXT
		OR	A
		JR	Z,MREAD1
		LD	A,(MCHILD)
		JP	READOPEN
MREAD1		LD	A,(MKIDS)
		OR	A
		RET	Z
		LD	A,(MCHILD)
		LD	E,A
		LD	D,0
		LD	A,LV_NODE
		JP	MPUSH

MINODE		LD	A,(MKIDS)
		OR	A
		JR	Z,MREAD
		LD	A,(MCHILD)
		LD	E,A
		LD	D,0
		LD	A,LV_NODE
		JP	MPUSH

MOUT		LD	A,(DEPTH)
		OR	A
		RET	Z
		DEC	A
		LD	(DEPTH),A
		JP	MLOOK

MLEAVE		LD	A,(DEPTH)
		OR	A
		JR	NZ,MOUT
MCLOSE		XOR	A
MCLOSE1		LD	(MKEEP),A
		LD	A,(MBACK)
		LD	(VIEW),A
		RET
MHIDE		LD	A,1		;F: leave it, to open here again
		JR	MCLOSE1
RHIDE		LD	A,2		;and from the reader
		JR	MCLOSE1

; 7: help on this view: its page in the PANEL domain (PANEL.HLP, from
; docs/handbook/08-panel.md).  Without that file it is the list of
; domains; without the page, the domain's list.
OPENHELP	LD	A,(VIEW)
		LD	L,A
		ADD	A,A
		ADD	A,L
		ADD	A,A		;*6
		LD	E,A
		LD	D,0
		LD	HL,HVTAB
		ADD	HL,DE
; And for another block (api.inc, PNL_HELP): the page named at HL.
OPENHELPN	LD	(HNAMEP),HL
		LD	A,(VIEW)
		LD	(HVIEW),A
		LD	A,(MBACK)
		PUSH	AF
		XOR	A
		LD	(MKEEP),A
		CALL	OPENMENU
		POP	BC
		LD	A,(HVIEW)	;from the menu itself: it goes back to
		CP	V_MENU		;where the menu did
		JR	Z,OPENH0
		CP	V_READ
		JR	NZ,OPENH1
OPENH0		LD	A,B
		LD	(MBACK),A
OPENH1		LD	A,HELP_I
		CALL	MSETI
		CALL	MIN
		LD	A,(LK)
		CP	LV_DOMS
		RET	NZ
		LD	C,0		;the PANEL domain
OPENH2		LD	A,(NDOMS)
		CP	C
		RET	Z
		LD	A,C
		PUSH	BC
		CALL	DOMAT
		LD	HL,S_PANEL
		LD	B,8
OPENH3		LD	A,(DE)
		CP	(HL)
		JR	NZ,OPENH4
		INC	HL
		INC	DE
		DJNZ	OPENH3
OPENH4		POP	BC
		JR	Z,OPENH5
		INC	C
		JR	OPENH2
OPENH5		LD	A,C
		CALL	MSETI
		CALL	MIDOMS
		LD	A,(LK)
		CP	LV_NODE
		RET	NZ
		LD	C,0		;the view's page
OPENH6		LD	A,(MCOUNT)
		CP	C
		JR	Z,OPENH7
		LD	A,C
		PUSH	BC
		CALL	MSETI
		CALL	HVMATCH
		POP	BC
		JP	Z,MREAD
		INC	C
		JR	OPENH6
OPENH7		XOR	A
		JP	MSETI

; Z when the heading the menu is on is the page asked for: the name at
; HNAMEP, six characters, or fewer up to a space or a 0.
HVMATCH		LD	DE,(HNAMEP)
		LD	HL,MNAME
		LD	B,6
HVMATCH1	LD	A,(DE)
		CP	' '
		JR	Z,HVMATCH2
		OR	A
		JR	Z,HVMATCH2
		CP	(HL)
		RET	NZ
		INC	HL
		INC	DE
		DJNZ	HVMATCH1
HVMATCH2	LD	A,(HL)
		OR	A
		RET

; The page for each view, in the views' order.
HVTAB		DB	"BYTE  ","TREE  ","ENTRY ","CODE  ","READER"
		DB	"DEBUG ","REGS  ","ASCII ","FIND  ","LINES ","INST  ","CALC  "
S_PANEL		DB	"PANEL   "

; D or 5: run it, read it, or go into it.
MDO		LD	A,(LK)
		CP	LV_NODE
		JP	Z,MREAD
		CP	LV_DOMS
		JP	Z,MDODOM
		CP	LV_SET
		JR	Z,MSETDO
		CP	LV_HEX
		JP	Z,MHEXDO
		CALL	MITEM
		LD	A,(HL)
		CP	K_DO
		JP	NZ,MIN
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		PUSH	DE
		CALL	MCLOSE
		POP	HL
		JP	(HL)
; Set the setting to the value the menu is on, and back out to it.
MSETDO		LD	HL,(LP)
		INC	HL
		INC	HL
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	A,(LI)
		CALL	JPHL
		JP	MOUT

;----------------------------------------------------------------------
; The reader: the text under a heading of HELP, a line at a time, on all
; seven digits.  2 and 8 move down and up the lines, 6 and 4 slide a long
; line a window at a time (with F, a character), 4 at a line's start or B
; goes back to the heading, F leaves the menu.

READ_W		EQU	7

; Read heading A's text.
READOPEN	LD	(RWHO),A
		CALL	HTEXT
		LD	(RCOUNT),A
		XOR	A
		LD	(RLINE),A
		LD	A,V_READ
		LD	(VIEW),A
RLOAD		LD	HL,0
		LD	(RSKIP),HL
		XOR	A
		LD	(ROFF),A
		LD	(RSHOWN),A
RLOADS		LD	A,(RLINE)
		LD	B,A
		LD	A,(RWHO)
		JP	HLINE

READKEY		LD	A,B
		LD	HL,READCMDS
		JP	JUMPTAB

READCMDS	DW	ERR,ERR,RDOWN,ERR,RLEFT,RBACK,RRIGHT,OPENHELP
		DW	RUP,ERR,ERR,RBACK,ERR,RINTO,ERR,RHIDE

RDOWN		LD	A,(RLINE)
		INC	A
		LD	HL,RCOUNT
		CP	(HL)
		JR	NC,RINTO	;past the last line: on into the headings
		LD	(RLINE),A
		XOR	A
		LD	(ROFF),A
		LD	(RSHOWN),A
		LD	H,A
		LD	L,A
		LD	(RSKIP),HL
		JP	HNEXT
; D, or 2 at the last line: the headings under the one being read, when
; it has some.  Its text is only its first lines; the rest is in them.
RINTO		LD	A,(MKIDS)
		OR	A
		RET	Z
		CALL	RBACK
		JP	MIN
RUP		LD	A,(RLINE)
		OR	A
		RET	Z
		DEC	A
		LD	(RLINE),A
		JR	RLOAD

; B = how far a key slides: a window, or with F a character.
RSTEP		LD	B,READ_W
		CALL	SHIFTED
		RET	C
		LD	B,1
		RET

; The line may be longer than MNAME holds: MNAME has it from character
; RSKIP on, and the window is ROFF along that.
RRIGHT		CALL	RSTEP
		LD	HL,(RLEN)	;DE = how far the line can slide
		LD	DE,READ_W
		OR	A
		SBC	HL,DE
		RET	C
		RET	Z
		EX	DE,HL
		CALL	RABS
		LD	C,B
		LD	B,0
		ADD	HL,BC
		PUSH	HL
		OR	A
		SBC	HL,DE
		POP	HL
		JR	C,RGO
		EX	DE,HL
		JR	RGO
RLEFT		CALL	RSTEP
		CALL	RABS
		LD	A,H
		OR	L
		JR	Z,RLEFT2
		PUSH	BC
		LD	C,B
		LD	B,0
		OR	A
		SBC	HL,BC
		POP	BC
		JR	NC,RGO
		LD	HL,0
; The window to character HL of the line: within what MNAME has, or else
; the line is read again from 28 characters before it.
RGO		PUSH	HL
		LD	DE,(RSKIP)
		OR	A
		SBC	HL,DE
		JR	C,RGO1
		LD	A,H
		OR	A
		JR	NZ,RGO1
		LD	A,L
		CP	LBUF_LEN-1-READ_W
		JR	NC,RGO1
		LD	(ROFF),A
		POP	HL
		RET
RGO1		POP	HL
		LD	DE,28
		OR	A
		SBC	HL,DE
		LD	A,E
		JR	NC,RGO2
		ADD	HL,DE		;near its start: from the start
		LD	A,L
		LD	HL,0
RGO2		LD	(ROFF),A
		LD	(RSKIP),HL
		JP	RLOADS
; HL = where the window is in the line.
RABS		LD	HL,(RSKIP)
		LD	A,(ROFF)
		ADD	A,L
		LD	L,A
		RET	NC
		INC	H
		RET
RLEFT2		CALL	SHIFTED
		RET	NC
RBACK		LD	A,V_MENU
		LD	(VIEW),A
		JP	MLOOK

;----------------------------------------------------------------------
; Run.

; Go: run the code at the address under the debugger, on a fresh stack,
; so a key stops it and a RET comes back.
GO		CALL	MDEBUG
		CALL	DSTACK
		JP	DRUN

JPHL		JP	(HL)

; Back to the monitor, as F+E does it: a jump to 0000 with SOFT_RST_FLAG
; set to FE is a soft reset (ZMCV15.ASM 631-665), which gives the keys and
; the display back to the firmware.  Without the flag it is a hard reset.
SYS		DI
		LD	A,0FEH
		LD	(SOFT_RST_FLAG),A
		JP	0000H

;----------------------------------------------------------------------
; The display.  Each view writes seven characters into TXT and its lamps
; into ANN; a character with bit 7 set is drawn as its segments.

DRAW		CALL	BLANK
		XOR	A
		LD	(ANN),A
		LD	A,(VIEW)
		LD	HL,DRAWS
		CALL	JUMPTAB
		CALL	PEEK
		LD	A,(MSGON)
		OR	A
		JR	Z,DRAWOUT
		LD	A,(NOTIMER)
		OR	A
		JR	Z,DRAWTIMED
		LD	HL,MSGON	;no clock: it shows for one turn, which
		LD	A,(HL)		;writes it to the terminal
		LD	(HL),2
		CP	2
		JR	NZ,DRAWMSG
		LD	(HL),0
		JR	DRAWOUT
DRAWTIMED	LD	HL,(TICS)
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

DRAWOUT		LD	A,(KEYSCAN)
		AND	0F0H
		CP	90H
		JR	NZ,DRAWOUT1
		LD	HL,ANN
		SET	AN_SHIFT,(HL)
DRAWOUT1	LD	HL,TXT
		LD	DE,LED_DISPLAY
		LD	B,7
DRAWOUT2	LD	A,(HL)
		OR	A
		JP	M,DRAWOUT3	;segments
		PUSH	HL
		SUB	' '
		IF	ROMBUILD
		LD	HL,(FW_FONT)	;the firmware's own (api.inc)
		ELSE
		LD	HL,FONT
		ENDIF
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		LD	A,(HL)
		POP	HL
DRAWOUT3	LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWOUT2
		LD	HL,ANN
		DI
		LD	A,(LED_ANBAR)
		PUSH	HL
		LD	HL,BEEPON	;the beeper is the firmware's, unless it
		AND	(HL)		;is turned off
		POP	HL
		OR	(HL)
		OR	TX
		LD	(LED_ANBAR),A
		EI
		RET

DRAWS		DW	DRAWBYTE,DRAWMENU,DRAWENTRY,DRAWCODE,DRAWREAD,DRAWDBG,DRAWLIST,DRAWTEXT,DRAWSTR,DRAWLINE,DRAWCH,DRAWCALC

; "8100 LD A,05", slid HOFF along, but never so far that its end leaves
; the right-hand digit.
DRAWCODE	LD	HL,ANN
		SET	AN_CODE,(HL)
		CALL	HMAX
		LD	C,A
		LD	A,(HOFF)
		CP	C
		JR	C,DRAWCODE0
		LD	A,C
		JR	DRAWCODE1
DRAWCODE0	LD	HL,ANN		;more of the line to the right
		SET	AN_ALTER,(HL)
DRAWCODE1	LD	HL,LINE
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		LD	DE,TXT
		LD	B,7
DRAWCODE2	LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWCODE2
		RET

; The code line for ADDR into LINE, up to a 0; A = its length.  O and I
; are drawn o and i, so they don't read as 0 and 1.
MKLINE		LD	HL,(ADDR)
		CALL	DIS
		LD	HL,(ADDR)
		LD	DE,LINE
		CALL	HEX4
		PUSH	DE		;after the address: a bar for a breakpoint,
		LD	C,' '		;a low bar for PC, both for both
		LD	DE,(ADDR)
		CALL	BPFIND
		JR	NZ,MKLINE0
		LD	C,TX + SEG_G
MKLINE0		LD	HL,(RPC)
		OR	A
		SBC	HL,DE
		JR	NZ,MKLINE0B
		LD	A,C
		CP	' '
		LD	C,TX + SEG_D
		JR	Z,MKLINE0B
		LD	C,TX + SEG_G + SEG_D
MKLINE0B	POP	DE
		LD	A,C
		LD	(DE),A
		INC	DE
		LD	HL,DTXT
		LD	C,OP_COL
MKLINE1		LD	A,(HL)
		OR	A
		JR	Z,MKLINE3
		CP	'O'
		JR	NZ,MKLINE2
		LD	A,'o'
MKLINE2		CP	'I'
		JR	NZ,MKLINE2A
		LD	A,'i'
MKLINE2A	LD	(DE),A
		INC	HL
		INC	DE
		INC	C
		JR	MKLINE1
MKLINE3		LD	(DE),A
		LD	A,C
		RET

BLANK		LD	HL,TXT
		LD	B,7
BLANK1		LD	(HL),' '
		INC	HL
		DJNZ	BLANK1
		RET

; "8100 3E", or "8100 3_" with half a byte typed, the _ blinking.
DRAWBYTE	LD	HL,(ADDR)
		LD	DE,TXT
		CALL	HEX4
		LD	A,(LOMODE)	;an r after an address in the low RAM
		OR	A
		JR	Z,DRAWBYTE0
		LD	A,H
		CP	80H
		JR	NC,DRAWBYTE0
		LD	A,'r'
		LD	(DE),A
DRAWBYTE0	INC	DE
		LD	A,(NIB)
		CP	0FFH
		JR	Z,DRAWBYTE1
		CALL	HEXDIG
		LD	HL,ANN
		SET	AN_ALTER,(HL)
		LD	A,(TICS+1)	;256 ms on, 256 off
		AND	01H
		RET	Z
		LD	A,'_'
		LD	(DE),A
		RET
DRAWBYTE1	CALL	RDHL
		JP	HEX2

; "Ad 8100".
DRAWENTRY	LD	HL,ANN
		SET	AN_ENTRY,(HL)
		LD	HL,(ELABEL)
		LD	DE,TXT
		LDI
		LDI
		INC	DE
		LD	HL,(EVAL)
		JP	HEX4

; The left digit marks the item's place in the tree; the six after it
; are its name.
;	-	an item of the top list		(G)
;	,-	the first of a sub-menu		(E G)
;	|-	one in the middle		(E F G)
;	'-	the last			(F G)
; with C lit too when the item has a sub-menu of its own.
DRAWMENU	LD	HL,ANN
		SET	AN_MENU,(HL)
		LD	E,TX + SEG_G
		LD	A,(DEPTH)
		OR	A
		JR	Z,DRAWMENU2
		LD	A,(MCOUNT)
		LD	C,A
		LD	A,(LI)
		OR	A
		JR	Z,DRAWMENU1
		SET	2,E		;F: a line from the item above
DRAWMENU1	INC	A
		CP	C
		JR	NC,DRAWMENU2
		SET	1,E		;E: a line on down to the next
DRAWMENU2	LD	A,(MKIDS)
		OR	A
		JR	Z,DRAWMENU3
		SET	6,E		;C: items of its own
DRAWMENU3	LD	A,E
		LD	(TXT),A
		LD	A,(MOFF)	;the name, slid MOFF along
		LD	HL,MNAME
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		LD	DE,TXT+1
		LD	B,NAME_W
DRAWMENU4	LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWMENU4
		LD	A,(HL)		;more of it to the right?
		OR	A
		RET	Z
		LD	HL,ANN
		SET	AN_ALTER,(HL)
		RET

; The reader: no mark, the line on all seven digits, slid ROFF along.
DRAWREAD	LD	HL,ANN
		SET	AN_MENU,(HL)
		SET	AN_CODE,(HL)
		LD	A,(ROFF)
		LD	HL,MNAME
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		LD	DE,TXT
		LD	B,READ_W
DRAWREAD1	LD	A,(HL)
		OR	A
		JR	Z,DRAWREAD2
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWREAD1
DRAWREAD2	CALL	RABS		;more of the line to the right?
		LD	DE,READ_W
		ADD	HL,DE
		EX	DE,HL
		LD	HL,(RLEN)
		OR	A
		SBC	HL,DE
		RET	C
		RET	Z
		LD	HL,ANN
		SET	AN_ALTER,(HL)
		RET

; F held, past a repeat or a shifted key, shows where a view without an
; address is: "Ad 8600", or in the reader the line of how many, "03 - 14".
PEEK		LD	A,(KEYSCAN)
		CP	90H
		RET	NZ
		LD	A,(FUSED)
		OR	A
		RET	Z
		LD	A,(VIEW)
		CP	V_TEXT
		JR	Z,PEEKAD
		CP	V_LINE
		JR	Z,PEEKAD
		CP	V_READ
		RET	NZ
		CALL	BLANK
		CALL	RABS		;slid into a line: the window of how
		LD	A,H		;many, "2 oF 18"
		OR	L
		JR	Z,PEEKLN
		LD	DE,READ_W+6
		ADD	HL,DE
		CALL	DIV7
		PUSH	AF
		LD	HL,(RLEN)
		LD	DE,6
		ADD	HL,DE
		CALL	DIV7
		CALL	PEEKN
		LD	DE,TXT+5
		CALL	DEC2
		LD	HL,(L_OF)
		LD	(TXT+2),HL
		POP	AF
		CALL	PEEKN
		CP	10
		LD	DE,TXT
		JP	NC,DEC2
		ADD	A,'0'
		LD	(DE),A
		RET
; A = HL / 7, 255 at the most.
DIV7		XOR	A
		LD	DE,7
DIV7A		OR	A
		SBC	HL,DE
		RET	C
		INC	A
		JR	NZ,DIV7A
		DEC	A
		RET
L_OF		DB	"oF"
PEEKLN		LD	A,(RLINE)
		INC	A
		CALL	PEEKN
		LD	DE,TXT
		CALL	DEC2
		LD	A,'-'
		LD	(TXT+3),A
		LD	A,(RCOUNT)
		CALL	PEEKN
		LD	DE,TXT+5
		JP	DEC2
PEEKN		CP	100
		RET	C
		LD	A,99
		RET
PEEKAD		CALL	BLANK
		LD	HL,(L_AD)
		LD	(TXT),HL
		LD	HL,(ADDR)
		LD	DE,TXT+3
		JP	HEX4

;----------------------------------------------------------------------
; Saying something: the string at HL, up to a 0, for DE milliseconds.

SAY		LD	(MSGP),HL
		LD	HL,(TICS)
		ADD	HL,DE
		LD	(MSGT),HL
		LD	A,1
		LD	(MSGON),A
		RET

SAYQ		LD	DE,800
		JR	SAY

ERR		LD	HL,S_ERR
		LD	DE,600
		JR	SAY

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

; A (0-99) as two decimal digits at DE; DE moves past them.
DEC2		LD	C,'0'
DEC2A		CP	10
		JR	C,DEC2B
		SUB	10
		INC	C
		JR	DEC2A
DEC2B		LD	B,A
		LD	A,C
		LD	(DE),A
		INC	DE
		LD	A,B
		ADD	A,'0'
		LD	(DE),A
		INC	DE
		RET

;----------------------------------------------------------------------
; The menu tree.

M_TOP		DB	5
		DB	K_SUB
		DW	M_EDIT
		DB	"Edit  "
		DB	K_SUB
		DW	M_FIND
		DB	"Find  "
		DB	K_SUB
		DW	M_RUN
		DB	"run   "
		DB	K_SUB
		DW	M_SYS
		DB	"SYS   "
		DB	K_HELP
		DW	0
		DB	"HELP  "

M_SYS		DB	9
		DB	K_SET
		DW	SET_LO
		DB	"Lo    "
		DB	K_SET
		DW	SET_PAGE
		DB	"PAGE  "
		DB	K_SET
		DW	SET_PORT
		DB	"Port  "
		DB	K_SET
		DW	SET_BAUD
		DB	"bAud  "
		DB	K_SET
		DW	SET_BEEP
		DB	"bEEP  "
		DB	K_HEX
		DW	0
		DB	"LoAd  "
		DB	K_DO
		DW	SDBOOT
		DB	"boot  "
		DB	K_DO
		DW	HARD
		DB	"rESEt "
		DB	K_DO
		DW	SYS
		DB	"End   "

M_EDIT		DB	8
		DB	K_DO
		DW	BYTEV
		DB	"bYtE  "
		DB	K_DO
		DW	TEXTV
		DB	"AScii "
		DB	K_DO
		DW	LINEV
		DB	"LinES "
		DB	K_DO
		DW	CODEV
		DB	"diS   "
		DB	K_DO
		DW	GOTO
		DB	"Goto  "
		DB	K_DO
		DW	UNDO
		DB	"undo  "
		DB	K_DO
		DW	CHOPEN
		DB	"inSt  "
		DB	K_SUB
		DW	M_RANGE
		DB	"rAnGE "

M_RANGE		DB	6
		DB	K_DO
		DW	RFROM
		DB	"From  "
		DB	K_DO
		DW	RTO
		DB	"to    "
		DB	K_DO
		DW	RFILL
		DB	"FiLL  "
		DB	K_DO
		DW	RCOPY
		DB	"coPY  "
		DB	K_DO
		DW	RDIFF
		DB	"diFF  "
		DB	K_DO
		DW	RSUM
		DB	"SuM   "

M_FIND		DB	3
		DB	K_DO
		DW	FINDBYTE
		DB	"bYtE  "
		DB	K_DO
		DW	FINDSTR
		DB	"StrinG"
		DB	K_DO
		DW	FIND
		DB	"AGAin "

M_RUN		DB	6
		DB	K_DO
		DW	GO
		DB	"Go    "
		DB	K_DO
		DW	MDEBUG
		DB	"dEbuG "
		DB	K_DO
		DW	MHERE
		DB	"HErE  "
		DB	K_DO
		DW	MTRACE
		DB	"trAcE "
		DB	K_DO
		DW	MSPY
		DB	"SPY   "
		DB	K_DO
		DW	BPLIST
		DB	"bPtS  "

;----------------------------------------------------------------------
; Words.

S_HELLO		DB	"PAnEL",0
S_VBYTE		DB	"bYtE",0
S_VTEXT		DB	"AScii",0
S_VCODE		DB	"codE",0
S_VDBG		DB	"dEbuG",0
S_VCALC		DB	"cALc",0
S_ERR		DB	"Err",0
S_CANCEL	DB	"Cancel",0
S_NOUNDO	DB	"no undo",0
S_UNDO		DB	"undo "
S_RET		DB	"rEt",0
S_NOJP		DB	"no JP",0
S_NOBACK	DB	"no bAck",0
S_NOPT		DB	"no Pt",0
S_TO		DB	"-> "
S_FROM		DB	"<- "
S_PT		DB	"Pt "
L_AD		DB	"Ad"

		INCLUDE	"dis.asm"
		INCLUDE	"help.asm"
		INCLUDE	"debug.asm"
		INCLUDE	"find.asm"
		INCLUDE	"sys.asm"
		INCLUDE	"range.asm"
		INCLUDE	"choose.asm"
		INCLUDE	"term.asm"
		INCLUDE	"load.asm"
		INCLUDE	"stubs.asm"

		IF	ROMBUILD = 0
; The firmware's font, ASCII 20-7F (ZMCV15.ASM 7070), bits 0-6 the
; segments D E F B A G C, bit 7 the TX line.
FONT		DB	080H,086H,08CH,0BCH,0D5H,0A8H,0A9H,084H,097H,0D9H,094H,0A6H,0C1H,0A0H,081H,0AAH
		DB	0DFH,0C8H,0BBH,0F9H,0ECH,0F5H,0F7H,0D8H,0FFH,0FCH,091H,0D1H,083H,0A1H,0C1H,0BAH
		DB	0FBH,0FEH,0E7H,097H,0EBH,0B7H,0B6H,0D7H,0EEH,0C8H,0CBH,0AEH,087H,0EAH,0DEH,0DFH
		DB	0BEH,0FCH,0A2H,0F5H,096H,0CFH,0CFH,0CFH,0E0H,0EDH,09BH,097H,0E4H,0D9H,09CH,081H
		DB	088H,0FBH,0E7H,0A3H,0EBH,0BFH,0B6H,0FDH,0E6H,0C0H,0CBH,0AEH,086H,0EAH,0E2H,0E3H
		DB	0BEH,0FCH,0A2H,0F5H,0A7H,0C3H,0C3H,0C3H,0E0H,0EDH,09BH,097H,086H,0D9H,090H,0EBH
		ENDIF

;----------------------------------------------------------------------
; Variables: after the code, or in RAM of their own.

CODEEND
		IF	ROMBUILD
		IF	(CODEEND-1) / CALC_ORG
		ERROR	the panel's block runs into the calculator's (api.inc, CALC_ORG)
		ENDIF
		ORG	VARBASE
		ENDIF
		INCLUDE	"vars.asm"

; Where the stubs run.
MAPIN		EQU	STUBRAM + (MAPIN_S - STUBSRC)
MAPOUT		EQU	STUBRAM + (MAPOUT_S - STUBSRC)
RDHL		EQU	STUBRAM + (RDHL_S - STUBSRC)
WRHL		EQU	STUBRAM + (WRHL_S - STUBSRC)
LDIRV		EQU	STUBRAM + (LDIRV_S - STUBSRC)
LDDRV		EQU	STUBRAM + (LDDRV_S - STUBSRC)
SGO		EQU	STUBRAM + (SGO_S - STUBSRC)
HGO		EQU	STUBRAM + (HGO_S - STUBSRC)

VAREND

; The places api.inc gives must be the ones things are at.
		IF	ROMBUILD
		IF	PSERVICES - PNL_HEX2
		ERROR	api.inc: the panel's table has moved
		ENDIF
		IF	PSERVEND - PNL_TABLE_END
		ERROR	api.inc: the panel's table has changed length
		ENDIF
		IF	PSTATE - PNL_STATE
		ERROR	api.inc: PNL_STATE
		ENDIF
		IF	VIEW - PNL_VIEW
		ERROR	api.inc: PNL_VIEW
		ENDIF
		IF	ADDR - PNL_ADDR
		ERROR	api.inc: PNL_ADDR
		ENDIF
		IF	ANN - PNL_ANN
		ERROR	api.inc: PNL_ANN
		ENDIF
		IF	TXT - PNL_TXT
		ERROR	api.inc: PNL_TXT
		ENDIF
		IF	EVAL - PNL_EVAL
		ERROR	api.inc: PNL_EVAL
		ENDIF
		IF	MSGBUF - PNL_MSGBUF
		ERROR	api.inc: PNL_MSGBUF
		ENDIF
		IF	DLEN - PNL_DLEN
		ERROR	api.inc: PNL_DLEN
		ENDIF
		IF	DHAS - PNL_DHAS
		ERROR	api.inc: PNL_DHAS
		ENDIF
		IF	DTARG - PNL_DTARG
		ERROR	api.inc: PNL_DTARG
		ENDIF
		IF	DTXT - PNL_DTXT
		ERROR	api.inc: PNL_DTXT
		ENDIF
		IF	AN_SHIFT - PNL_AN_SHIFT
		ERROR	api.inc: the lamps' bits
		ENDIF
		ENDIF

; Where the editor starts: the page after the program and its variables.
		IF	ROMBUILD
FREE		EQU	8000H
OWN_LO		EQU	VARBASE		;what the panel keeps for itself (OWNMEM)
OWN_HI		EQU	VAREND
		ELSE
FREE		EQU	(VAREND + 0FFH) & 0FF00H
OWN_LO		EQU	8000H
OWN_HI		EQU	FREE
		ENDIF
