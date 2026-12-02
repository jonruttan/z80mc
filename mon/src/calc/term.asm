;======================================================================
; term.asm -- the calculator from a terminal, a line at a time.
;
; A terminal has a whole line to type on and to read, so there the
; calculator takes a line of numbers and words, does them in turn, and
; writes X out in full:
;
;	2> 12 34 +
;	h 002E  u 46  d 46  b 0000 0000 0010 1110  c 2E '.'  F ------
;	1> 2 sqrt
;	r 1.414213562373095  h 3FF6A09E667F3BCD  F ------
;
; A number pushes: 12 (decimal), $1F 0x1F 1Fh (hex), %101 0b101 (binary),
; 0o17 (octal), 'A (a character), 1.5 2e10 (a real; and a whole number
; too big for a word).  A word is an operation by the name the tree
; shows it under, in either case, with W and V typed for the display's
; u and K for its h: add, swap, peek (bYtE's list is PEEh), 16bit.
; + - * / are add, sub, prod and div, and a few have another name
; (TALIAS): sqrt, exp, pow, mod, not, peek, poke.  Where two have one name the
; first in the tree is meant, and list.name says which: conv.real.  A
; list's name with a point after it (arith.) lists it, and ? lists the
; lists.  help and a name says what the name does.  .s is the stack.
; enter, dup, undo and again are the keys F+D, F+3 and F+A.
;
; Tab changes to the keys, as they were before there were lines: each
; character a key of the keypad, and the display written as it changes
; (core.asm, SERIN and MIRROR).  Tab again comes back.  Esc drops the
; line being typed.
;
; calc.asm includes this and sets TERM; without it the terminal has the
; keys only.
;======================================================================

TLINE_MAX	EQU	78

; At the start: say so, and ask for a line.
TINIT		LD	HL,T_HELLO
		CALL	TPUTS

; A new line to type on, with how many numbers the stack has.
TPROMPT		LD	A,(TMODE)	;not when the keys have just been asked for
		OR	A
		RET	NZ
		CALL	TCRLF
		LD	A,(CDEPTH)
		LD	L,A
		LD	H,0
		LD	DE,NUMBUF
		CALL	UDEC
		LD	HL,NUMBUF
		CALL	TPUTS
		LD	A,'>'
		CALL	PUT_CHAR
		CALL	TSP
		XOR	A
		LD	(TLEN),A
		RET

; The string at HL, up to its 0; HL is left on the 0.
TPUTS		LD	A,(HL)
		OR	A
		RET	Z
		CALL	PUT_CHAR
		INC	HL
		JR	TPUTS
TCRLF		LD	A,0DH
		CALL	PUT_CHAR
		LD	A,0AH
		JP	PUT_CHAR
TSP2		LD	A,' '
		CALL	PUT_CHAR
TSP		LD	A,' '
		JP	PUT_CHAR

; B characters at HL, runs of spaces as one and none at the end; with D
; not 0 a space goes first.  A character that is segments is a bar.
TSQ		LD	A,(HL)
		INC	HL
		CP	' '
		JR	NZ,TSQ1
		LD	D,1
		JR	TSQ3
TSQ1		LD	E,A
		LD	A,D
		OR	A
		JR	Z,TSQ2
		LD	A,' '
		CALL	PUT_CHAR
		LD	D,0
TSQ2		LD	A,E
		BIT	7,A
		JR	Z,TSQ2A
		LD	A,'-'
TSQ2A		CALL	PUT_CHAR
TSQ3		DJNZ	TSQ
		RET

;----------------------------------------------------------------------
; A character from the terminal, in C (core.asm, SERIN).

TCHAR		LD	A,C
		CP	09H
		JR	NZ,TCHAR1
		XOR	A		;Tab: the keys, or lines again
		LD	(ESCST),A
		LD	HL,TMODE
		LD	A,(HL)
		XOR	1
		LD	(HL),A
		JR	Z,TCHAR0
TKEYS		LD	HL,T_KEYS
		CALL	TPUTS
		LD	A,0FFH		;and the display is written afresh
		LD	(LASTOUT),A
		RET
TCHAR0		LD	HL,T_LINE
		CALL	TPUTS
		JP	TPROMPT
TCHAR1		LD	A,(TMODE)
		OR	A
		JP	NZ,SERKEY
		LD	A,(ESCST)
		OR	A
		JR	Z,TCHAR4
		DEC	A
		JR	NZ,TCHAR2
		LD	A,C		;after Esc: an arrow begins Esc [
		CP	'['
		JR	NZ,TCHAR3
		LD	A,2
		LD	(ESCST),A
		RET
TCHAR2		XOR	A		;and this ends it: lines have no arrows
		LD	(ESCST),A
		RET
TCHAR3		PUSH	BC		;Esc, then a key of its own
		CALL	TCANCEL
		POP	BC
TCHAR4		LD	A,C
		CP	1BH
		JR	NZ,TCHAR5
		LD	A,1
		LD	(ESCST),A
		LD	HL,(TICS)
		LD	(ESCT),HL
		RET
TCHAR5		CP	0DH
		JP	Z,TEXEC
		CP	08H
		JR	Z,TRUB
		CP	7FH
		JR	Z,TRUB
		CP	' '
		RET	C
		LD	HL,TLEN
		LD	A,(HL)
		CP	TLINE_MAX
		RET	NC
		INC	(HL)
		LD	E,A
		LD	D,0
		LD	HL,TBUF
		ADD	HL,DE
		LD	(HL),C
		LD	A,C
		JP	PUT_CHAR
TRUB		LD	HL,TLEN
		LD	A,(HL)
		OR	A
		RET	Z
		DEC	(HL)
		LD	HL,T_RUB
		JP	TPUTS

; Esc with nothing after it for 50 ms drops the line (core.asm, ESCTIME).
TESCT		LD	A,(ESCST)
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
TCANCEL		XOR	A
		LD	(ESCST),A
		LD	HL,T_DROP
		CALL	TPUTS
		JP	TPROMPT

;----------------------------------------------------------------------
; Return: the line's numbers and words, in turn.  The first that cannot
; be done says why, and the rest are left.

TEXEC		LD	HL,TLEN
		LD	E,(HL)
		LD	D,0
		LD	HL,TBUF
		ADD	HL,DE
		LD	(HL),0
		LD	A,(CTYP)	;a number half typed on the keypad ends,
		OR	A		;or goes
		JR	Z,TEXEC0
		CALL	ENDTYP
		CALL	C,DROPTYP
TEXEC0		XOR	A
		LD	(THELPF),A
		LD	(TQUIET),A
		LD	(CSLIDE),A
		LD	HL,TBUF
TEXEC1		LD	A,(HL)
		CP	' '
		JR	NZ,TEXEC2
		INC	HL
		JR	TEXEC1
TEXEC2		OR	A
		JR	Z,TEXEC6
		LD	(TTOK),HL
TEXEC3		INC	HL
		LD	A,(HL)
		OR	A
		JR	Z,TEXEC4
		CP	' '
		JR	NZ,TEXEC3
		LD	(HL),0
		INC	HL
TEXEC4		LD	(TNEXT),HL
		XOR	A
		LD	(MSGON),A
		LD	(TFAIL),A
		CALL	TTOKEN
		LD	A,(TFAIL)
		OR	A
		JP	NZ,TPROMPT
		CALL	TERRQ
		JP	C,TPROMPT
		LD	HL,(TNEXT)
		JR	TEXEC1
TEXEC6		LD	A,(THELPF)	;help with no name after it
		OR	A
		CALL	NZ,TWORDS
		LD	A,(TQUIET)
		OR	A
		CALL	Z,TSHOWX
		JP	TPROMPT

; CY when the calculator has said that something could not be done: it
; is written here too.
TERRQ		LD	A,(MSGON)
		OR	A
		RET	Z
		LD	HL,(MSGP)
		LD	DE,S_ERR
		CALL	TEQ
		JR	Z,TERRP
		LD	DE,S_NOTR
		CALL	TEQ
		JR	Z,TERRP
		LD	DE,S_BIG
		CALL	TEQ
		JR	Z,TERRP
		LD	DE,S_NOKEY
		CALL	TEQ
		JR	Z,TERRP
		OR	A
		RET
TERRP		PUSH	HL
		CALL	TCRLF
		LD	A,'?'
		CALL	PUT_CHAR
		CALL	TSP
		POP	HL
		CALL	TPUTS
		SCF
		RET
TEQ		PUSH	HL
		OR	A
		SBC	HL,DE
		POP	HL
		RET

; Not a number and not a word: "? what".
TUNK		CALL	TCRLF
		LD	A,'?'
		CALL	PUT_CHAR
		CALL	TSP
		LD	HL,(TTOK)
		CALL	TPUTS
TFAILED		LD	A,1
		LD	(TFAIL),A
		RET
; A number that does not fit.
TBIGF		LD	HL,S_BIG
		CALL	TERRP
		JR	TFAILED

;----------------------------------------------------------------------
; One number or word, at TTOK, ended by a 0.

TTOKEN		LD	HL,(TTOK)
		LD	A,(THELPF)	;after help it is a name, whatever it is
		OR	A
		JP	NZ,TWORD
		LD	D,H		;DE = its last character, B = how many
		LD	E,L
		LD	B,0
TTOK1		INC	B
		INC	DE
		LD	A,(DE)
		OR	A
		JR	NZ,TTOK1
		DEC	DE
		LD	A,(HL)
		CP	27H		;'A
		JP	Z,TCHR
		CP	'$'
		JR	NZ,TTOK2
		INC	HL
		LD	A,4
		JP	TRADIX
TTOK2		CP	'%'
		JR	NZ,TTOK3
		INC	HL
		LD	A,1
		JP	TRADIX
TTOK3		LD	C,A
		LD	A,B
		DEC	A
		JR	NZ,TTOK5
		LD	A,C		;one character
		LD	HL,I_ADD
		CP	'+'
		JP	Z,TDOITEM
		LD	HL,I_SUB
		CP	'-'
		JP	Z,TDOITEM
		LD	HL,I_PROD
		CP	'*'
		JP	Z,TDOITEM
		LD	HL,I_DIV
		CP	'/'
		JP	Z,TDOITEM
		CP	'?'
		JP	Z,TWORDS
		LD	HL,(TTOK)
TTOK5		LD	A,C
		CP	'.'
		JR	NZ,TTOK6
		INC	HL
		LD	A,(HL)
		DEC	HL
		OR	20H
		CP	's'
		JR	NZ,TTOK7
		LD	A,B
		CP	2
		JP	Z,TSTACK	;.s
		JP	TWORD
TTOK6		CP	'-'
		JR	NZ,TTOK8
TTOK7		INC	HL		;- or . and then a digit: a number
		LD	A,(HL)
		DEC	HL
		CP	'.'
		JP	Z,TDEC
		CALL	TISDIG
		JP	C,TWORD
		JP	TDEC
TTOK8		CALL	TISDIG
		JP	C,TWORD
		LD	A,(DE)		;a digit first.  With h at the end: hex
		OR	20H
		CP	'h'
		JR	NZ,TTOK10
		PUSH	HL
TTOK9		LD	C,(HL)
		CALL	HEXVAL
		JR	C,TTOK9A
		INC	HL
		LD	A,L
		CP	E
		JR	NZ,TTOK9
		LD	A,H
		CP	D
		JR	NZ,TTOK9
		XOR	A		;all hex digits up to the h
		LD	(DE),A
		POP	HL
		LD	A,4
		JP	TRADIX
TTOK9A		POP	HL
TTOK10		LD	A,(HL)		;0x, 0b, 0o
		CP	'0'
		JP	NZ,TDEC
		INC	HL
		LD	A,(HL)
		INC	HL
		OR	20H
		LD	C,4
		CP	'x'
		JR	Z,TTOK11
		LD	C,1
		CP	'b'
		JR	Z,TTOK11
		LD	C,3
		CP	'o'
		JP	NZ,TDEC
TTOK11		LD	A,(HL)		;with nothing after it, it is no number
		OR	A
		JP	Z,TDEC
		LD	A,C
		JP	TRADIX

; NC when A is a digit.
TISDIG		CP	'0'
		RET	C
		CP	'9'+1
		CCF
		RET

; 'A: the character's code.
TCHR		INC	HL
		LD	L,(HL)
		LD	H,0
		JR	TPUSHW

; The digits at HL, each of A bits: hex, octal or binary.  What is not a
; number of that sort may yet be a word.
TRADIX		LD	(TBITS),A
		LD	DE,0
		LD	A,(HL)
		OR	A
		JP	Z,TWORD
TRAD1		LD	A,(HL)
		OR	A
		JR	Z,TRAD5
		LD	C,A
		CALL	HEXVAL
		JP	C,TWORD
		LD	C,A		;the digit: under 2 to the bits?
		LD	A,(TBITS)
		LD	B,A
		LD	A,1
TRAD2		ADD	A,A
		DJNZ	TRAD2
		DEC	A
		CP	C
		JP	C,TWORD
		LD	A,(TBITS)
		LD	B,A
TRAD3		EX	DE,HL
		ADD	HL,HL
		EX	DE,HL
		JP	C,TBIGF
		DJNZ	TRAD3
		LD	A,E
		OR	C
		LD	E,A
		INC	HL
		JR	TRAD1
TRAD5		EX	DE,HL
		LD	A,(CSIZE)
		CP	8
		JR	NZ,TPUSHW
		LD	A,H
		OR	A
		JP	NZ,TBIGF
; Push the word HL.
TPUSHW		PUSH	HL
		CALL	SNAP
		POP	HL
		CALL	MASKHL
		CALL	PUSHW
		LD	A,1
		LD	(CLIFT),A
		RET

; A decimal number.  A whole one that a word holds is a word; any other
; is a real.
TDEC		LD	HL,(TTOK)
		LD	C,0
		LD	A,(HL)
		CP	'-'
		JR	NZ,TDEC0
		INC	C
		INC	HL
TDEC0		EX	DE,HL
		LD	HL,0
TDEC1		LD	A,(DE)
		OR	A
		JR	Z,TDEC5
		CALL	TISDIG
		JP	C,TREAL
		SUB	'0'
		PUSH	AF
		CALL	MUL10
		OR	A
		JR	NZ,TDEC2
		POP	AF
		ADD	A,L
		LD	L,A
		JR	NC,TDEC1A
		INC	H
		JP	Z,TREAL
TDEC1A		INC	DE
		JR	TDEC1
TDEC2		POP	AF
		JP	TREAL
TDEC5		LD	A,C
		OR	A
		JR	Z,TDEC8
		LD	A,(CSIZE)	;with a sign: down to -32768, or -128
		CP	8
		JR	Z,TDEC6
		LD	DE,8001H
		OR	A
		SBC	HL,DE
		JP	NC,TREAL
		ADD	HL,DE
		JR	TDEC7
TDEC6		LD	A,H
		OR	A
		JP	NZ,TREAL
		LD	A,L
		CP	81H
		JP	NC,TREAL
TDEC7		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
		JR	TPUSHW
TDEC8		LD	A,(CSIZE)
		CP	8
		JR	NZ,TPUSHW
		LD	A,H
		OR	A
		JR	Z,TPUSHW

; A real: the number as it is written, read by real.asm.  What has other
; than a number's characters may yet be a word (10to, 16bit).
TREAL		LD	HL,(TTOK)
		LD	DE,RTXT
		LD	B,24
TREAL1		LD	A,(HL)
		OR	A
		JR	Z,TREAL4
		CP	'e'
		JR	NZ,TREAL2
		LD	A,'E'
TREAL2		CP	'.'
		JR	Z,TREAL3
		CP	'-'
		JR	Z,TREAL3
		CP	'E'
		JR	Z,TREAL3
		CALL	TISDIG
		JP	C,TWORD
TREAL3		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	TREAL1
		JP	TBIGF
TREAL4		LD	(DE),A
		LD	(FERR),A
		LD	HL,RTXT
		CALL	FIN
		LD	A,(FERR)
		OR	A
		JP	NZ,TBIGF
		CALL	SNAP
		CALL	PUSHR
		LD	A,1
		LD	(CLIFT),A
		RET

;----------------------------------------------------------------------
; Words.

; A as the names are compared: a capital, with U for W and V and H for
; K, as the display has them.
TFOLD		CP	'a'
		JR	C,TFOLD1
		CP	'z'+1
		JR	NC,TFOLD1
		SUB	20H
TFOLD1		CP	'W'
		JR	Z,TFOLD2
		CP	'V'
		JR	Z,TFOLD2
		CP	'K'
		RET	NZ
		LD	A,'H'
		RET
TFOLD2		LD	A,'U'
		RET

; The word at TTOK: one of the few kept here, or a name in the tree.
; "list.name" is the name in that list, and "list." the list itself.
TWORD		LD	HL,(TTOK)
		LD	DE,TNAME
		LD	B,15
		LD	C,0		;C: a point has been met
		PUSH	HL
		LD	HL,0
		LD	(TPART),HL
		POP	HL
TWORD1		LD	A,(HL)
		OR	A
		JR	Z,TWORD3
		CP	'.'
		JR	NZ,TWORD2
		LD	A,C		;the first point, after something: the
		OR	A		;name is in two
		JR	NZ,TWORD1A
		LD	A,B
		CP	15
		JR	Z,TWORD1A
		INC	C
		XOR	A
		LD	(DE),A
		INC	DE
		LD	(TPART),DE
		INC	HL
		DEC	B
		JR	TWORD1
TWORD1A		LD	A,'.'
TWORD2		CALL	TFOLD
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	TWORD1
		JP	TUNK		;longer than any name
TWORD3		LD	(DE),A
		LD	HL,(TPART)
		LD	A,H
		OR	L
		JR	NZ,TWORD6
		LD	A,(THELPF)
		OR	A
		JR	NZ,TWORD4
		LD	HL,TWTAB	;the words kept here
TWORD3A		LD	A,(HL)
		OR	A
		JR	Z,TWORD4
		LD	DE,TNAME
TWORD3B		LD	A,(DE)
		CP	(HL)
		JR	NZ,TWORD3C
		INC	HL
		INC	DE
		OR	A
		JR	NZ,TWORD3B
		LD	A,(HL)		;the same: its routine
		INC	HL
		LD	H,(HL)
		LD	L,A
		JP	(HL)
TWORD3C		LD	A,(HL)		;on to the next
		INC	HL
		OR	A
		JR	NZ,TWORD3C
		INC	HL
		INC	HL
		JR	TWORD3A
TWORD4		LD	HL,TALIAS	;another name for one in the tree?
TWORD4A		LD	A,(HL)
		OR	A
		JR	Z,TWORD4F
		LD	DE,TNAME
TWORD4B		LD	A,(DE)
		CP	(HL)
		JR	NZ,TWORD4C
		INC	HL
		INC	DE
		OR	A
		JR	NZ,TWORD4B
		LD	DE,TNAME	;the same: the tree's name for it
TWORD4E		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		OR	A
		JR	NZ,TWORD4E
		JR	TWORD4F
TWORD4C		LD	A,(HL)		;on past this name and the tree's
		INC	HL
		OR	A
		JR	NZ,TWORD4C
TWORD4D		LD	A,(HL)
		INC	HL
		OR	A
		JR	NZ,TWORD4D
		JR	TWORD4A
TWORD4F		LD	DE,TNAME	;an operation of that name, anywhere
		LD	HL,M_TOP
		LD	C,0
		CALL	TFIND
		JP	C,TDOITEM
		LD	DE,TNAME	;else a list
		LD	HL,M_TOP
		LD	C,1
		CALL	TFIND
		JP	C,TLIST
		JP	TUNK
TWORD6		LD	DE,TNAME	;list.name: the list first
		LD	HL,M_TOP
		LD	C,1
		CALL	TFIND
		JP	NC,TUNK
		LD	DE,(TPART)
		LD	A,(DE)
		OR	A
		JP	Z,TLIST		;"list."
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		PUSH	HL
		LD	C,0
		CALL	TFIND
		POP	DE
		JP	C,TDOITEM
		EX	DE,HL
		LD	DE,(TPART)
		LD	C,1
		CALL	TFIND
		JP	C,TLIST
		JP	TUNK

; Look in the list at HL, and the lists in it, for the name at DE: an
; operation (C = 0) or a list (C = 1).  CY and HL = its item when it is
; there.  DE and C are kept.
TFIND		LD	B,(HL)
		INC	HL
TFIND1		PUSH	BC
		PUSH	HL
		LD	A,(HL)
		CP	K_SUB
		JR	Z,TFIND2
		LD	A,C
		OR	A
		JR	NZ,TFIND4
		CALL	TNCMP
		JR	Z,TFIND5
		JR	TFIND4
TFIND2		LD	A,C
		OR	A
		JR	Z,TFIND3
		CALL	TNCMP
		JR	Z,TFIND5
TFIND3		INC	HL		;into it
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		CALL	TFIND
		JR	C,TFIND6
TFIND4		POP	HL
		POP	BC
		PUSH	DE
		LD	DE,ITEM_LEN
		ADD	HL,DE
		POP	DE
		DJNZ	TFIND1
		OR	A
		RET
TFIND5		POP	HL
		POP	BC
		SCF
		RET
TFIND6		POP	BC		;found further in: HL is that item
		POP	BC
		SCF
		RET

; Z when the item at HL has the name at DE: the item's spaces are left
; out.  HL, DE and BC are kept.
TNCMP		PUSH	HL
		PUSH	DE
		PUSH	BC
		LD	BC,5
		ADD	HL,BC
		LD	B,6
TNCMP1		LD	A,(HL)
		CP	' '
		JR	Z,TNCMP2
		CALL	TFOLD
		LD	C,A
		LD	A,(DE)
		CP	C
		JR	NZ,TNCMP3
		INC	DE
TNCMP2		INC	HL
		DJNZ	TNCMP1
		LD	A,(DE)		;and the name used up
		OR	A
TNCMP3		POP	BC
		POP	DE
		POP	HL
		RET

; Do the item at HL, as D in the tree does; after help, say what it is.
TDOITEM		LD	A,(THELPF)
		OR	A
		JR	NZ,THELPI
		LD	A,(HL)
		CP	K_HLP
		JR	NZ,TDOIT1
		INC	HL		;a page of the manual
		JR	THELPT
TDOIT1		CALL	DOITEM
		LD	A,(VIEW)	;LooK opens a view on the keypad: here
		CP	V_LOOK		;the stack is written out
		RET	NZ
		CALL	MCLOSE
		JP	TSTACK
THELPI		INC	HL
		INC	HL
		INC	HL
THELPT		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		XOR	A
		LD	(THELPF),A
		INC	A
		LD	(TQUIET),A
; The text at HL: lines, each ended by a 0, and a 0 after the last.
		CALL	TCRLF
TTEXT		LD	A,(HL)
		OR	A
		RET	Z
		CALL	TPUTS
		INC	HL
		LD	A,(HL)
		OR	A
		RET	Z
		LD	A,','
		CALL	PUT_CHAR
		CALL	TSP
		JR	TTEXT

; The list that the item at HL is: its names, a point after a list's.
TLIST		LD	A,(THELPF)
		OR	A
		JR	NZ,THELPI
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
TLISTM		LD	A,1
		LD	(TQUIET),A
		CALL	TCRLF
		LD	B,(HL)
		INC	HL
TLIST1		PUSH	BC
		PUSH	HL
		LD	C,(HL)
		LD	DE,5
		ADD	HL,DE
		LD	B,6
		LD	D,0
		PUSH	BC
		CALL	TSQ
		POP	BC
		LD	A,C
		CP	K_SUB
		JR	NZ,TLIST2
		LD	A,'.'
		CALL	PUT_CHAR
TLIST2		CALL	TSP2
		POP	HL
		LD	DE,ITEM_LEN
		ADD	HL,DE
		POP	BC
		DJNZ	TLIST1
		RET

; ? and help alone: how a line is written, and the lists.
TWORDS		XOR	A
		LD	(THELPF),A
		CALL	TCRLF
		LD	HL,T_HOW
		CALL	TPUTS
		LD	HL,M_TOP
		JR	TLISTM

; The words that are not in the tree.
TWHELP		LD	A,1
		LD	(THELPF),A
		LD	(TQUIET),A
		RET
TWKEYS		LD	A,1
		LD	(TMODE),A
		LD	(TFAIL),A	;the rest of the line is left
		JP	TKEYS
TWTAB		DB	"ENTER",0
		DW	ENTER
		DB	"DUP",0
		DW	ENTER
		DB	"UNDO",0
		DW	UNDO
		DB	"AGAIN",0
		DW	AGAIN
		DB	"HELP",0
		DW	TWHELP
		DB	"UNSIGNED",0	;the dEC line: dec is the tree's dEC, one less
		DW	SETL1
		DB	"HEYS",0	;keys, as it is compared
		DW	TWKEYS
		DB	0

; Other names for the tree's, each as it is compared and then the
; tree's: sqrt is root, and peek and poke are PEEh's bYtE and Put bY.
TALIAS		DB	"SQRT",0,"ROOT",0
		DB	"SQR",0,"SQUARE",0
		DB	"EXP",0,"ETO",0
		DB	"ALOG",0,"10TO",0
		DB	"LOG10",0,"LOG",0
		DB	"POU",0,"RAISE",0
		DB	"INU",0,"RECIP",0
		DB	"MUL",0,"PROD",0
		DB	"MOD",0,"REST",0
		DB	"NOT",0,"CPL",0
		DB	"PEEH",0,"BYTE",0
		DB	"POHE",0,"PUTBY",0
		DB	"SHL",0,"SLA",0
		DB	"SHR",0,"SRL",0
		DB	0

;----------------------------------------------------------------------
; Writing numbers out.

; .s: the stack, the deepest first and X, place 0, last.
TSTACK		LD	A,1
		LD	(TQUIET),A
		LD	A,(CDEPTH)
		OR	A
		JR	NZ,TSTACK1
		CALL	TCRLF
		LD	HL,T_EMPTY
		JP	TPUTS
TSTACK1		LD	B,A
TSTACK2		PUSH	BC
		CALL	TCRLF
		POP	BC
		PUSH	BC
		LD	A,B
		DEC	A
		PUSH	AF
		LD	L,A
		LD	H,0
		LD	DE,NUMBUF
		CALL	UDEC
		LD	HL,NUMBUF
		CALL	TPUTS
		LD	A,':'
		CALL	PUT_CHAR
		CALL	TSP
		POP	AF
		CALL	ENTRY
		LD	A,(HL)
		OR	A
		JR	Z,TSTACK3
		CALL	RDEC		;a real
		LD	A,16
		LD	DE,RTXT
		CALL	FFMT
		LD	HL,RTXT
		CALL	TPUTS
		JR	TSTACK5
TSTACK3		INC	HL		;a word: in hex, and as it counts
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		EX	DE,HL
		PUSH	HL
		LD	DE,NUMBUF
		LD	A,(CSIZE)
		CP	8
		JR	Z,TSTACK4
		LD	A,H
		CALL	HEX2
TSTACK4		LD	A,L
		CALL	HEX2
		XOR	A
		LD	(DE),A
		LD	HL,NUMBUF
		CALL	TPUTS
		LD	A,'h'
		CALL	PUT_CHAR
		CALL	TSP2
		POP	HL
		LD	DE,NUMBUF
		CALL	UDEC
		LD	HL,NUMBUF
		CALL	TPUTS
TSTACK5		POP	BC
		DJNZ	TSTACK2
		RET

; X, every way it is read, on one line: a word as the h, u, d, b, c and
; F lines have it, and as the line in use has it if that is another; a
; real as its r, h and F lines.
TSHOWX		CALL	TCRLF
		LD	A,(CDEPTH)
		OR	A
		JR	NZ,TSHOWX1
		LD	HL,T_EMPTY
		JP	TPUTS
TSHOWX1		LD	A,(CST)
		OR	A
		JR	Z,TSHOWX2
		LD	A,L_R
		CALL	TLINE
		CALL	TSP2
		LD	A,L_H
		CALL	TLINE
		CALL	TSP2
		LD	A,L_F
		JR	TLINE
TSHOWX2		LD	A,L_H
		CALL	TLINE
		CALL	TSP2
		LD	A,L_U
		CALL	TLINE
		CALL	TSP2
		LD	A,L_D
		CALL	TLINE
		CALL	TSP2
		CALL	TBIN
		CALL	TSP2
		LD	A,L_C
		CALL	TLINE
		CALL	TSP2
		LD	A,L_F
		CALL	TLINE
		LD	A,(CLINE)
		CP	L_O
		JR	Z,TSHOWX3
		CP	L_I
		JR	Z,TSHOWX3
		CP	L_Q
		RET	NZ
TSHOWX3		PUSH	AF
		CALL	TSP2
		POP	AF

; X as line A shows it: the line's own routine draws it, and what it
; drew is written, all of it where the display would slide.
TLINE		PUSH	AF
		CALL	BLANK
		LD	HL,0
		LD	(WFULL),HL
		XOR	A
		LD	(CSLIDE),A
		POP	AF
		LD	HL,LINEDRAW
		CALL	JUMPTAB
		LD	A,(TXT)
		CALL	PUT_CHAR
		LD	HL,(WFULL)
		LD	A,H
		OR	L
		JR	Z,TLINE1
		CALL	TSP
		JP	TPUTS
TLINE1		LD	HL,TXT+1
		LD	B,6
		LD	D,1
		JP	TSQ

; X in binary, every bit, four at a time.
TBIN		LD	A,'b'
		CALL	PUT_CHAR
		CALL	GETX
		LD	A,(CSIZE)
		CP	8
		JR	Z,TBIN1
		LD	A,H
		CALL	TBIN2
TBIN1		LD	A,L
TBIN2		LD	C,A
		LD	B,8
TBIN3		LD	A,B
		CP	8
		JR	Z,TBIN4
		CP	4
		JR	NZ,TBIN5
TBIN4		CALL	TSP
TBIN5		RLC	C
		LD	A,'0'
		ADC	A,0
		CALL	PUT_CHAR
		DJNZ	TBIN3
		RET

T_HELLO		DB	0DH,0AH,"CALC  ? for the words, Tab for the keys",0
T_KEYS		DB	0DH,0AH,"keys: 0-9 a-f, /x is F+x, Return F+D, Esc F+B.  Tab for lines",0
T_LINE		DB	0DH,0AH,"lines",0
T_RUB		DB	08H,' ',08H,0
T_DROP		DB	" \\",0
T_EMPTY		DB	"empty",0
T_HOW		DB	"12  $1F  %101  'A  1.5e3  push.   + - * /   enter undo again   .s  the stack",0DH,0AH
		DB	"name  does it.   list.  lists it.   help name   Tab  the keys.   The lists:",0DH,0AH,0
