; find.asm -- the text view, and finding bytes and strings.
;
; The text view shows memory as seven characters from the address, with
; the byte view's keys.  A byte that is no character is drawn as a low
; bar.
;
; A search is for the bytes in FPAT, from the byte after the address
; round to the address again.  With none it is for the next string: four
; or more characters in a row, after the one the address is in.

FPAT_N		EQU	16
STR_MIN		EQU	4		;the shortest run that counts as a string

;----------------------------------------------------------------------
; The text view.

TEXTV		LD	A,V_TEXT
		LD	(VIEW),A
		RET

; Half a byte typed shows as the byte view does, so it can be read.
DRAWTEXT	LD	A,(NIB)
		INC	A
		JP	NZ,DRAWBYTE
		LD	HL,ANN
		SET	AN_ENTRY,(HL)
		SET	AN_CODE,(HL)
		LD	HL,(ADDR)
		LD	DE,TXT
		LD	B,7
DRAWTEXT1	CALL	RDHL
		CALL	ISCHAR
		JR	C,DRAWTEXT2
		LD	A,'_'
DRAWTEXT2	LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWTEXT1
		RET

;----------------------------------------------------------------------
; The line view: the text view for a block of text with line ends.  It
; shows from the address to the line's end, F+2 and F+8 go to the next
; line and the one before, and F+6 and F+4 along it.  The block is from
; the address the view was opened at to a 00 or 1A; a line ends with a
; line feed (a carriage return before it is not shown).

LINEV		LD	HL,(ADDR)
		LD	(BLOCK),HL
		LD	A,V_LINE
		LD	(VIEW),A
		RET

LINEKEY		CALL	SHIFTED
		JP	C,BYTEKEY
		LD	A,B
		CP	2
		JR	Z,LNEXT
		CP	8
		JR	Z,LPREV
		JP	BYTECMD

; The next line: after the next line feed, unless the block ends first.
LNEXT		LD	HL,(ADDR)
LNEXT1		CALL	RDHL
		OR	A
		RET	Z
		CP	1AH
		RET	Z
		INC	HL
		CP	0AH
		JR	NZ,LNEXT1
		JP	GOADDR

; The start of this line, or from there the start of the one before.
LPREV		LD	HL,(ADDR)
		CALL	ATBLOCK
		RET	Z
		DEC	HL
		CALL	RDHL
		CP	0AH
		JR	NZ,LPREV1
		CALL	ATBLOCK		;at a line's start: back over its line feed
		JR	Z,LPREV3
		DEC	HL
LPREV1		CALL	RDHL
		CP	0AH
		JR	Z,LPREV2
		CALL	ATBLOCK
		JR	Z,LPREV3
		DEC	HL
		JR	LPREV1
LPREV2		INC	HL
LPREV3		JP	GOADDR

; Z when HL is the block's start.
ATBLOCK		PUSH	HL
		LD	DE,(BLOCK)
		OR	A
		SBC	HL,DE
		POP	HL
		RET

; The line from the address: its end shows as an upper bar, the block's
; as two bars.
DRAWLINE	LD	A,(NIB)
		INC	A
		JP	NZ,DRAWBYTE
		LD	HL,ANN
		SET	AN_ENTRY,(HL)
		SET	AN_CODE,(HL)
		SET	AN_MENU,(HL)
		LD	HL,(ADDR)
		LD	DE,TXT
		LD	B,7
DRAWLINE1	CALL	RDHL
		CP	0DH
		JR	Z,DRAWLINE3
		CP	0AH
		JR	Z,DRAWLINE3
		OR	A
		JR	Z,DRAWLINE4
		CP	1AH
		JR	Z,DRAWLINE4
		CALL	ISCHAR
		JR	C,DRAWLINE2
		LD	A,'_'
DRAWLINE2	LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWLINE1
		RET
DRAWLINE3	LD	A,TX + SEG_A
		LD	(DE),A
		RET
DRAWLINE4	LD	A,TX + SEG_A + SEG_D
		LD	(DE),A
		RET

; CY when A is a character, 20 to 7E.
ISCHAR		CP	20H
		CCF
		RET	NC
		CP	7FH
		RET

;----------------------------------------------------------------------
; Asking what to find.

; A byte: "by 00".
FINDBYTE	LD	HL,(FPAT)
		LD	H,0
		LD	DE,L_BY
		LD	BC,FINDB1
		JP	ASK
FINDB1		LD	A,(EVAL)
		LD	(FPAT),A
		XOR	A
		LD	(FTEXT),A
		INC	A
		LD	(FLEN),A
		JP	FIND

; A string, typed as its bytes, two digits each; they show as text as
; they go in.  F+4 rubs one out, F+D looks for it, F+B cancels.  With
; nothing typed, F+D looks for the next string there is.
FINDSTR		XOR	A
		LD	(FLEN),A
		CALL	NONIB
		LD	A,(VIEW)
		LD	(SBACK),A
		LD	A,V_STR
		LD	(VIEW),A
		RET

STRKEY		CALL	SHIFTED
		JR	NC,STRCMD
		LD	A,(NIB)
		INC	A
		JR	NZ,STRKEY1
		LD	A,B
		LD	(NIB),A
		RET
STRKEY1		DEC	A
		RLCA
		RLCA
		RLCA
		RLCA
		OR	B
		LD	C,A
		CALL	NONIB
		LD	A,(FLEN)
		CP	FPAT_N
		JP	NC,ERR
		LD	E,A
		LD	D,0
		LD	HL,FPAT
		ADD	HL,DE
		LD	(HL),C
		INC	A
		LD	(FLEN),A
		RET

STRCMD		LD	A,B
		CP	0DH
		JR	Z,STROK
		CP	0BH
		JR	Z,STRCAN
		CP	07H
		JP	Z,OPENHELP
		CP	04H
		JP	NZ,ERR
		LD	A,(NIB)		;rub out half a byte, or a whole one
		INC	A
		JP	NZ,NONIB
		LD	A,(FLEN)
		OR	A
		RET	Z
		DEC	A
		LD	(FLEN),A
		RET
STRCAN		LD	A,(SBACK)
		LD	(VIEW),A
		LD	HL,S_CANCEL
		JP	SAYQ
STROK		CALL	NONIB
		LD	A,1
		LD	(FTEXT),A
		LD	A,(SBACK)
		LD	(VIEW),A
		JP	FIND

; "St" with nothing typed; else the last six characters, and half a byte
; as its digit.
DRAWSTR		LD	HL,ANN
		SET	AN_ENTRY,(HL)
		LD	A,(FLEN)
		OR	A
		JR	NZ,DRAWSTR1
		LD	HL,(L_ST)
		LD	(TXT),HL
		LD	DE,TXT+3
		JR	DRAWSTR4
DRAWSTR1	LD	C,A		;C = how many show: six at the most
		CP	7
		JR	C,DRAWSTR2
		LD	C,6
DRAWSTR2	SUB	C		;from character FLEN - C
		LD	E,A
		LD	D,0
		LD	HL,FPAT
		ADD	HL,DE
		LD	DE,TXT
		LD	B,C
DRAWSTR3	LD	A,(HL)
		CALL	ISCHAR
		JR	C,DRAWSTR3A
		LD	A,'_'
DRAWSTR3A	LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWSTR3
DRAWSTR4	LD	A,(NIB)
		CP	0FFH
		RET	Z
		LD	HL,ANN
		SET	AN_ALTER,(HL)
		JP	HEXDIG

;----------------------------------------------------------------------
; Finding.

; A, or F+A: find the next.
FIND		LD	HL,S_FIND
		LD	DE,100
		CALL	SAY
		CALL	DRAW
		XOR	A
		LD	(MSGON),A
		LD	A,(FLEN)
		OR	A
		JR	Z,FINDNEXT
		LD	HL,(ADDR)
		LD	BC,0FFFFH
FIND1		INC	HL
		PUSH	HL
		PUSH	BC
		LD	DE,FPAT
		LD	A,(FLEN)
		LD	B,A
FIND2		CALL	RDHL
		LD	C,A
		LD	A,(DE)
		CP	C
		JR	NZ,FIND3
		INC	HL
		INC	DE
		DJNZ	FIND2
		POP	BC
		POP	HL
		PUSH	HL		;not the pattern itself
		LD	DE,FPAT
		OR	A
		SBC	HL,DE
		POP	HL
		JR	Z,FIND4
		CALL	GOADDR
		LD	A,(FTEXT)	;a string asked for as a string shows as text
		OR	A
		RET	Z
		LD	HL,FPAT
		LD	A,(FLEN)
		LD	B,A
FIND2A		LD	A,(HL)
		CALL	ISCHAR
		RET	NC
		INC	HL
		DJNZ	FIND2A
		LD	A,(VIEW)
		CP	V_LINE
		RET	Z
		JP	TEXTV
FIND3		POP	BC
		POP	HL
FIND4		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,FIND1
FINDNONE	LD	HL,S_NONE
		JP	SAYQ

; The next string: past the characters the address is in, then on to
; where STR_MIN of them stand in a row.  It shows as text.
FINDNEXT	LD	HL,(ADDR)
		LD	BC,0FFFFH
FINDN1		CALL	RDHL
		CALL	ISCHAR
		JR	NC,FINDN2
		INC	HL
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,FINDN1
		JR	FINDNONE
FINDN2		PUSH	HL
		LD	E,STR_MIN
FINDN3		CALL	RDHL
		CALL	ISCHAR
		JR	NC,FINDN4
		INC	HL
		DEC	E
		JR	NZ,FINDN3
		POP	HL
		CALL	GOADDR
		JP	TEXTV
FINDN4		POP	HL
		INC	HL
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,FINDN2
		JR	FINDNONE

S_FIND		DB	"Find",0
S_NONE		DB	"nonE",0
L_BY		DB	"by"
L_ST		DB	"St"

FLEN		DS	1		;bytes to find; 0: the next string
FPAT		DS	FPAT_N
SBACK		DS	1		;the view to go back to
FTEXT		DS	1		;the bytes to find were asked for as a string
BLOCK		DS	2		;the line view: where its text starts
