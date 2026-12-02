; choose.asm -- writing an instruction by choosing it.
;
; F in the code view (or Edit, inSt) opens the chooser on the address
; being looked at.  There are two ways through it, and A goes between
; them, staying on the same instruction:
;
;	by name	a group of mnemonics (8 2) and its mnemonics (4 6); D or
;		5 goes into one, where 8 and 2 change the first operand,
;		4 and 6 the second, and 9 goes to the next sort of
;		operand; D or 5 takes it
;	by octal the opcode as x y z: 8 2 change y, 4 6 change z, 1 3 the
;		quarter of the table and the CB and ED tables
;
; 0 swaps HL for IX and for IY.  Taking an instruction asks for the
; values it needs, writes it over what is at the address (with NOPs
; after it if that was longer), and moves on.  It is written a byte at a
; time through STORE, so undo takes it back a byte at a time.
;
; Nothing is listed here but the mnemonics: an instruction's text comes
; from the disassembler, run on the bytes the chooser would write.

CW_TOP		EQU	0
CW_FORMS	EQU	1
CW_OCT		EQU	2
FL_MAX		EQU	104		;forms listed for a mnemonic: LD has 96
CG_N		EQU	10		;groups

;----------------------------------------------------------------------
; Opening and leaving.

CHOPEN		LD	A,(VIEW)
		LD	(CRET),A
		CALL	CSYNC
		XOR	A
		LD	(COFF),A
		LD	A,(CWAY)	;as it was last used, but not inside a list
		CP	CW_FORMS
		JR	NZ,CHOPEN1
		XOR	A
		LD	(CWAY),A
CHOPEN1		LD	A,V_CHOOSE
		LD	(VIEW),A
		RET

CHCANCEL	LD	A,(CRET)
		LD	(VIEW),A
		LD	HL,S_CANCEL
		JP	SAYQ

; The octal way starts on the instruction at the address.
CSYNC		XOR	A
		LD	(CIDX),A
		LD	(CPAGE),A
		LD	HL,(ADDR)
		CALL	RDHL
		LD	C,1
		CP	0DDH
		JR	Z,CSYNC1
		INC	C
		CP	0FDH
		JR	NZ,CSYNC2
CSYNC1		LD	A,C
		LD	(CIDX),A
		INC	HL
		CALL	RDHL
CSYNC2		CP	0CBH
		JR	NZ,CSYNC3
		LD	A,1
		LD	(CPAGE),A
		INC	HL
		LD	A,(CIDX)
		OR	A
		JR	Z,CSYNC4
		INC	HL		;past the displacement
		JR	CSYNC4
CSYNC3		CP	0EDH
		JR	NZ,CSYNC5
		LD	A,2
		LD	(CPAGE),A
		XOR	A
		LD	(CIDX),A
		INC	HL
CSYNC4		CALL	RDHL
CSYNC5		LD	(COP),A
		RET

;----------------------------------------------------------------------
; The bytes for what is chosen, and its text.

; CBUF = the instruction CIDX, CPAGE, COP with its values 0; then the
; disassembler's DTXT, DLEN and DHAS are its.
CBUILD		LD	HL,CBUF
		LD	B,6
CBUILD0		LD	(HL),0
		INC	HL
		DJNZ	CBUILD0
		LD	HL,CBUF
		LD	A,(CPAGE)
		CP	2
		JR	Z,CBUILD2	;ED: no index
		LD	A,(CIDX)
		OR	A
		JR	Z,CBUILD2
		DEC	A
		LD	A,0DDH
		JR	Z,CBUILD1
		LD	A,0FDH
CBUILD1		LD	(HL),A
		INC	HL
CBUILD2		LD	A,(CPAGE)
		OR	A
		JR	Z,CBUILD5
		DEC	A
		JR	NZ,CBUILD4
		LD	(HL),0CBH
		INC	HL
		LD	A,(CIDX)
		OR	A
		JR	Z,CBUILD5
		INC	HL		;DD CB d op
		JR	CBUILD5
CBUILD4		LD	(HL),0EDH
		INC	HL
CBUILD5		LD	A,(COP)
		LD	(HL),A
		LD	HL,CBUF
		JP	DIS

; Z when DTXT's mnemonic is the one at DE.
CTOK		LD	HL,DTXT
CTOK1		LD	A,(DE)
		OR	A
		JR	Z,CTOK2
		CP	(HL)
		RET	NZ
		INC	HL
		INC	DE
		JR	CTOK1
CTOK2		LD	A,(HL)
		OR	A
		RET	Z
		CP	' '
		RET

;----------------------------------------------------------------------
; The groups.  Each: how many mnemonics, its name (6), the mnemonics.

; HL = group A.
CGAT		LD	HL,CGTAB
		OR	A
		RET	Z
		LD	C,A
CGAT1		LD	B,(HL)		;past this one: its name, its mnemonics
		LD	DE,7
		ADD	HL,DE
CGAT2		LD	A,(HL)
		INC	HL
		OR	A
		JR	NZ,CGAT2
		DJNZ	CGAT2
		DEC	C
		JR	NZ,CGAT1
		RET

; HL = the chosen mnemonic's name; A = how many its group has.
CMNAT		LD	A,(CGRP)
		CALL	CGAT
		LD	C,(HL)
		LD	DE,7
		ADD	HL,DE
		LD	A,(CMN)
		OR	A
		JR	Z,CMNAT3
		LD	B,A
CMNAT1		LD	A,(HL)
		INC	HL
		OR	A
		JR	NZ,CMNAT1
		DJNZ	CMNAT1
CMNAT3		LD	A,C
		RET

; List the chosen mnemonic's forms: every opcode of the main, CB and ED
; tables whose text has that mnemonic.  The ED table has the same
; instruction at several places; only the documented one is taken.
CFORMS		LD	HL,S_LIST
		LD	DE,100
		CALL	SAY
		CALL	DRAW
		XOR	A
		LD	(MSGON),A
		LD	(FCOUNT),A
		LD	(CIDX),A
		LD	(CPAGE),A
		LD	(COP),A
		CALL	CMNAT		;a jump, call or return has conditions, and
		LD	A,(HL)		;C is one of them there
		INC	HL
		LD	C,(HL)
		INC	HL
		LD	B,(HL)
		CP	'J'
		JR	Z,CFORMS0
		CP	'C'
		JR	NZ,CFORMS0A
		LD	A,C
		CP	'A'
		JR	CFORMS0
CFORMS0A	CP	'R'
		JR	NZ,CFORMS0
		LD	A,B
		CP	'T'
CFORMS0		LD	A,0
		JR	NZ,CFORMS0B
		INC	A
CFORMS0B	LD	(CCOND),A
CFORMS1		CALL	CFOK
		JR	NZ,CFORMS3
		CALL	CBUILD
		CALL	CMNAT
		EX	DE,HL
		CALL	CTOK
		JR	NZ,CFORMS3
		LD	A,(FCOUNT)
		CP	FL_MAX
		JR	NC,CFORMS3
		CALL	FLAT
		LD	A,(CPAGE)
		LD	(HL),A
		INC	HL
		LD	A,(COP)
		LD	(HL),A
		CALL	CKEYS		;where its operands come in their order
		LD	A,(FCOUNT)
		CALL	CKAT
		LD	(HL),D
		CALL	CK2
		LD	(HL),E
		LD	HL,FCOUNT
		INC	(HL)
CFORMS3		LD	HL,COP
		INC	(HL)
		JR	NZ,CFORMS1
		LD	HL,CPAGE
		INC	(HL)
		LD	A,(HL)
		CP	3
		JR	C,CFORMS1
		CALL	CFSORT
		XOR	A
; Go to form A of the list.
CFSET		LD	(FI),A
		CALL	FLAT
		LD	A,(HL)
		LD	(CPAGE),A
		INC	HL
		LD	A,(HL)
		LD	(COP),A
		XOR	A
		LD	(COFF),A
		RET

; The forms are put in order by their first operand and then their
; second, so 8 and 2 go through the first and 4 and 6 through the
; second.  An operand's rank is its sort in the top two bits, 00 a
; register or a condition, 40 memory, 80 a number, and its place in
; that below: CRTAB for a name, the value for a number.

; D, E = the ranks of the two operands of the instruction in DTXT; 0
; where there is none, so the form without one comes first.
CKEYS		LD	HL,DTXT
CKEYS1		LD	A,(HL)
		OR	A
		JR	Z,CKEYS3
		INC	HL
		CP	' '
		JR	NZ,CKEYS1
		CALL	CRANK
		PUSH	AF
		LD	A,(HL)
		CP	','
		LD	A,0
		JR	NZ,CKEYS2
		INC	HL
		CALL	CRANK
CKEYS2		LD	E,A
		POP	AF
		LD	D,A
		RET
CKEYS3		LD	DE,0
		RET

; A = the rank of the operand at HL, which moves on to its , or end.
CRANK		LD	C,0
		LD	A,(HL)
		CP	'('
		JR	NZ,CRANK1
		INC	HL
		LD	C,40H		;memory
CRANK1		LD	A,(HL)
		CP	'9'+1
		JR	NC,CRANK3
		SUB	'0'		;a number: 00 08 10 ... 38 in their order
		JR	NC,CRANK2
		XOR	A
CRANK2		ADD	A,A
		LD	B,A
		INC	HL
		LD	A,(HL)
		CP	'8'
		LD	A,B
		JR	NZ,CRANK2A
		INC	A
CRANK2A		OR	80H
		JR	CRANK6
CRANK3		LD	D,A		;a name: its two letters in CRTAB
		INC	HL
		LD	A,(HL)
		CP	'A'
		JR	NC,CRANK3A
		LD	A,' '
CRANK3A		LD	E,A
		PUSH	HL
		LD	HL,CRTAB
		LD	B,0
		LD	A,(CCOND)
		OR	A
		JR	Z,CRANK4
		LD	HL,CRTAB+2*CR_COND
		LD	B,CR_COND
CRANK4		LD	A,(HL)
		INC	HL
		CP	D
		JR	NZ,CRANK5
		LD	A,(HL)
		CP	E
		JR	Z,CRANK5A
CRANK5		INC	HL
		INC	B
		LD	A,B
		CP	CR_N
		JR	C,CRANK4
		LD	B,3FH		;not a name it knows: last
CRANK5A		POP	HL
		LD	A,B
CRANK6		BIT	6,C
		JR	Z,CRANK7
		CP	80H		;(nn) after the registers that point
		JR	C,CRANK6A
		LD	A,3EH
CRANK6A		AND	3FH
		OR	40H
CRANK7		LD	B,A
CRANK8		LD	A,(HL)
		OR	A
		JR	Z,CRANK9
		CP	','
		JR	Z,CRANK9
		INC	HL
		JR	CRANK8
CRANK9		LD	A,B
		RET
CR_COND		EQU	16		;the conditions begin here
CR_N		EQU	24
CRTAB		DB	"A B C D E H L HLBCDESPIXIYAFI R "
		DB	"NZZ NCC POPEP M "

; Sort the forms on their two ranks: a bubble sort, as there are few.
CFSORT		LD	A,(FCOUNT)
		CP	2
		RET	C
CFSORT1		LD	A,(FCOUNT)
		DEC	A
		LD	B,A
		LD	HL,FKEYS
		LD	DE,FLIST
		XOR	A
		LD	(CMOVED),A
CFSORT2		PUSH	BC
		LD	A,(HL)
		INC	HL
		CP	(HL)
		DEC	HL
		JR	C,CFSORT6
		JR	NZ,CFSORT3
		PUSH	HL		;the same first: by the second
		CALL	CK2
		LD	A,(HL)
		INC	HL
		CP	(HL)
		POP	HL
		JR	C,CFSORT6
		JR	Z,CFSORT6
CFSORT3		CALL	CFSWAP		;the two change places: the ranks,
		PUSH	HL
		CALL	CK2
		CALL	CFSWAP
		LD	H,D		;and the forms
		LD	L,E
		INC	HL
		INC	HL
		LD	B,2
CFSORT4		LD	A,(DE)
		LD	C,(HL)
		LD	(HL),A
		LD	A,C
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	CFSORT4
		DEC	DE
		DEC	DE
		POP	HL
		LD	A,1
		LD	(CMOVED),A
CFSORT6		INC	HL
		INC	DE
		INC	DE
		POP	BC
		DJNZ	CFSORT2
		LD	A,(CMOVED)
		OR	A
		JR	NZ,CFSORT1
		RET
CFSWAP		LD	A,(HL)
		INC	HL
		LD	C,(HL)
		LD	(HL),A
		DEC	HL
		LD	(HL),C
		RET

; HL = form A's first rank; CK2 moves HL from a first rank to its second.
CKAT		LD	HL,FKEYS
		ADD	A,L
		LD	L,A
		RET	NC
		INC	H
		RET
CK2		PUSH	DE
		LD	DE,FL_MAX
		ADD	HL,DE
		POP	DE
		RET

; HL = entry A of the list.
FLAT		LD	L,A
		LD	H,0
		ADD	HL,HL
		LD	DE,FLIST
		ADD	HL,DE
		RET

; Z when CPAGE, COP is an opcode to list.
CFOK		LD	A,(CPAGE)
		OR	A
		JR	NZ,CFOK1
		LD	A,(COP)		;main: not the prefixes
		CP	0CBH
		JR	Z,CFNO
		CP	0EDH
		JR	Z,CFNO
		AND	0DFH
		CP	0DDH
		JR	Z,CFNO
		XOR	A
		RET
CFOK1		DEC	A
		RET	Z		;CB: all of it
		LD	A,(COP)		;ED
		AND	0C0H
		CP	40H
		JR	Z,CFOK2
		CP	80H
		JR	NZ,CFNO
		LD	A,(COP)		;the block instructions: y 4-7, z 0-3
		AND	24H
		CP	20H
		RET
CFOK2		LD	A,(COP)		;x = 1: by EDMAP, a bit for each y of each z
		AND	7
		LD	E,A
		LD	D,0
		LD	HL,EDMAP
		ADD	HL,DE
		LD	C,(HL)
		LD	A,(COP)
		RRCA
		RRCA
		RRCA
		AND	7
		INC	A
		LD	B,A
		LD	A,C
CFOK3		RRCA
		DJNZ	CFOK3
		JR	NC,CFNO
		XOR	A
		RET
CFNO		OR	1
		RET
EDMAP		DB	0BFH,0BFH,0FFH,0CFH,01H,03H,0DH,3FH

;----------------------------------------------------------------------
; Keys.

CHKEY		CALL	SHIFTED
		JR	C,CHKEY1
		LD	A,B
		CP	4
		JP	Z,CSLEFT
		CP	6
		JP	Z,CSRIGHT
CHKEY1		LD	A,B
		CP	0FH
		JP	Z,CHCANCEL
		CP	0AH
		JP	Z,CHWAY
		CP	07H
		JP	Z,OPENHELP
		XOR	A
		LD	(COFF),A
		LD	A,(CWAY)
		LD	HL,CHWAYS
		CALL	JUMPTAB2
		LD	A,B
		JP	JUMPTAB

; HL = entry A of the table of words at HL.
JUMPTAB2	ADD	A,A
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		RET

CHWAYS		DW	CTOPCMDS,CFRMCMDS,COCTCMDS
CTOPCMDS	DW	ERR,ERR,CGDOWN,ERR,CMLEFT,CENTER,CMRIGHT,ERR
		DW	CGUP,ERR,ERR,CHCANCEL,ERR,CENTER,ERR,ERR
CFRMCMDS	DW	CSWAP,ERR,CROWDN,ERR,CFLEFT,CTAKE,CFRIGHT,ERR
		DW	CROWUP,CSORT,ERR,CFBACK,ERR,CTAKE,ERR,ERR
COCTCMDS	DW	CSWAP,CQPREV,CYDOWN,CQNEXT,CZLEFT,CTAKE,CZRIGHT,ERR
		DW	CYUP,ERR,ERR,CHCANCEL,ERR,CTAKE,ERR,ERR

; A: the other way, on the same instruction where there is one.
CHWAY		XOR	A
		LD	(COFF),A
		LD	A,(CWAY)
		CP	CW_OCT
		JR	Z,CHWAY1
		CP	CW_FORMS	;from the names: the octal way, on the form
		JR	Z,CHWAY0	;if one is showing
		CALL	CSYNC
CHWAY0		LD	A,CW_OCT
		LD	(CWAY),A
		LD	HL,S_OCTAL
		JP	SAYQ
CHWAY1		CALL	CBUILD		;from octal: the names, on its mnemonic
		XOR	A
		LD	(CWAY),A
		LD	C,0		;C = group
CHWAY2		LD	A,C
		PUSH	BC
		CALL	CGAT
		POP	BC
		LD	B,(HL)		;B = its mnemonics left
		LD	DE,7
		ADD	HL,DE
		LD	E,0		;E = which
CHWAY3		PUSH	HL
		PUSH	DE
		PUSH	BC
		EX	DE,HL
		CALL	CTOK
		POP	BC
		POP	DE
		POP	HL
		JR	Z,CHWAY5
CHWAY4		LD	A,(HL)		;the next mnemonic
		INC	HL
		OR	A
		JR	NZ,CHWAY4
		INC	E
		DJNZ	CHWAY3
		INC	C
		LD	A,C
		CP	CG_N
		JR	C,CHWAY2
		JR	CHWAY6		;none: stay where the names were
CHWAY5		LD	A,C
		LD	(CGRP),A
		LD	A,E
		LD	(CMN),A
CHWAY6		LD	HL,S_NAMES
		JP	SAYQ

; The names: 8 and 2 a group, 4 and 6 a mnemonic in it.
CGDOWN		LD	A,(CGRP)
		INC	A
		CP	CG_N
		RET	NC
		JR	CGSET
CGUP		LD	A,(CGRP)
		OR	A
		RET	Z
		DEC	A
CGSET		LD	(CGRP),A
		XOR	A
		LD	(CMN),A
		LD	A,(CGRP)	;say the group's name
		CALL	CGAT
		INC	HL
		LD	DE,MSGBUF
		LD	BC,6
		LDIR
		XOR	A
		LD	(DE),A
		LD	HL,MSGBUF
		LD	DE,500
		JP	SAY
CMRIGHT		CALL	CMNAT
		LD	C,A
		LD	A,(CMN)
		INC	A
		CP	C
		RET	NC
		LD	(CMN),A
		RET
CMLEFT		LD	A,(CMN)
		OR	A
		RET	Z
		DEC	A
		LD	(CMN),A
		RET

; D or 5 on a mnemonic: its forms, or the instruction if it has but one.
CENTER		CALL	CFORMS
		LD	A,(FCOUNT)
		OR	A
		JP	Z,ERR
		DEC	A
		JP	Z,CTAKE
		LD	A,CW_FORMS
		LD	(CWAY),A
		RET

CFBACK		XOR	A
		LD	(CWAY),A
		LD	(CIDX),A
		RET

; The forms: 4 and 6 through the second operand, 8 and 2 through the
; first, and 9 to the next sort of operand.

CFRIGHT		LD	A,(FI)
		CALL	CKAT
		LD	C,(HL)
		LD	A,(FI)
		INC	A
		LD	HL,FCOUNT
		CP	(HL)
		RET	NC
		LD	E,A
		CALL	CKAT
		LD	A,(HL)
		CP	C
		RET	NZ		;the first operand's last
		LD	A,E
		JR	CFGO
CFLEFT		LD	A,(FI)
		OR	A
		RET	Z
		CALL	CKAT
		LD	C,(HL)
		DEC	HL
		LD	A,(HL)
		CP	C
		RET	NZ
		LD	A,(FI)
		DEC	A
CFGO		PUSH	AF
		XOR	A
		LD	(CIDX),A
		POP	AF
		JP	CFSET

; 2: the next first operand.
CROWDN		LD	A,(FI)
		LD	E,A
		CALL	CKAT
		LD	C,(HL)
CROWDN1		INC	E
		LD	A,(FCOUNT)
		CP	E
		RET	Z		;this is the last
		LD	A,E
		CALL	CKAT
		LD	A,(HL)
		CP	C
		JR	Z,CROWDN1
		JR	CGROUP
; 8: the one before: back to its last form, then to its first.
CROWUP		LD	A,(FI)
		LD	E,A
		CALL	CKAT
		LD	C,(HL)
CROWUP1		LD	A,E
		OR	A
		RET	Z		;this is the first
		DEC	E
		DEC	HL
		LD	A,(HL)
		CP	C
		JR	Z,CROWUP1
		LD	C,A
CROWUP2		LD	A,E
		OR	A
		JR	Z,CGROUP
		DEC	HL
		LD	A,(HL)
		CP	C
		JR	NZ,CGROUP
		DEC	E
		JR	CROWUP2
; To the first operand whose forms begin at E: the form with the second
; operand that is showing, if it has that one, or else its first.
CGROUP		LD	A,(FI)
		CALL	CKAT
		CALL	CK2
		LD	B,(HL)		;B = the second operand showing
		LD	A,E
		CALL	CKAT
		LD	C,(HL)
		LD	D,E		;D = the form to try
CGROUP1		PUSH	HL
		CALL	CK2
		LD	A,(HL)
		POP	HL
		CP	B
		JR	Z,CGROUP2
		INC	D
		INC	HL
		LD	A,(FCOUNT)
		CP	D
		JR	Z,CGROUP3
		LD	A,(HL)
		CP	C
		JR	Z,CGROUP1
CGROUP3		LD	D,E
CGROUP2		LD	A,D
		JR	CFGO

; 9: the next sort of second operand (a register, memory, a number) of
; this first operand; if it has but one sort, the next sort of first.
CSORT		LD	A,(FI)
		LD	E,A
		CALL	CKAT
		LD	C,(HL)
		CALL	CK2
		LD	B,(HL)
CSORT1		CALL	CSTEP
		JR	Z,CSORT2
		LD	A,E
		CALL	CKAT
		LD	A,(HL)
		CP	C
		JR	NZ,CSORT1
		CALL	CK2
		LD	A,(HL)
		XOR	B
		AND	0C0H
		JR	Z,CSORT1
		LD	A,E
		JP	CFGO
CSORT2		CALL	CSTEP
		JP	Z,ERR
		LD	A,E
		CALL	CKAT
		LD	A,(HL)
		XOR	C
		AND	0C0H
		JR	Z,CSORT2
		LD	A,E
		JP	CFGO
; E to the next form, round from the last to the first; Z when that is
; the one showing.
CSTEP		INC	E
		LD	A,(FCOUNT)
		CP	E
		JR	NZ,CSTEP1
		LD	E,0
CSTEP1		LD	A,(FI)
		CP	E
		RET

; 0: HL, then IX, then IY, where the instruction has one.
CSWAP		LD	B,3
CSWAP1		LD	A,(CIDX)
		INC	A
		CP	3
		JR	C,CSWAP2
		XOR	A
CSWAP2		LD	(CIDX),A
		OR	A
		RET	Z		;back on HL
		PUSH	BC
		CALL	CBUILD
		POP	BC
		LD	A,(DTXT+3)	;NOP*: the prefix does nothing here
		CP	'*'
		RET	NZ
		DJNZ	CSWAP1
		RET

; The octal way.  y is bits 3-5 of the opcode, z bits 0-2, x bits 6-7.
CYDOWN		LD	A,(COP)
		ADD	A,8
		JR	CYSET
CYUP		LD	A,(COP)
		SUB	8
CYSET		AND	38H
		LD	C,A
		LD	A,(COP)
		AND	0C7H
		OR	C
		LD	(COP),A
		RET
CZRIGHT		LD	A,(COP)
		INC	A
		JR	CZSET
CZLEFT		LD	A,(COP)
		DEC	A
CZSET		AND	07H
		LD	C,A
		LD	A,(COP)
		AND	0F8H
		OR	C
		LD	(COP),A
		RET

; 1 and 3: the quarter before and after: main 0-3, CB 0-3, ED 1 and 2.
CQNEXT		CALL	CQGET
		INC	A
		CP	10
		JR	C,CQSET
		XOR	A
		JR	CQSET
CQPREV		CALL	CQGET
		SUB	1
		JR	NC,CQSET
		LD	A,9
CQSET		LD	C,A		;C = the quarter: its table and x
		CP	8
		JR	C,CQSET1
		SUB	7		;8, 9: ED 1, 2
		LD	B,A
		LD	A,2
		JR	CQSET2
CQSET1		AND	3
		LD	B,A
		LD	A,C
		RRCA
		RRCA
		AND	1
CQSET2		LD	(CPAGE),A
		LD	A,B
		RRCA
		RRCA
		LD	B,A
		LD	A,(COP)
		AND	3FH
		OR	B
		LD	(COP),A
		RET
; A = the quarter the opcode is in.
CQGET		LD	A,(COP)
		RLCA
		RLCA
		AND	3
		LD	B,A
		LD	A,(CPAGE)
		CP	2
		JR	Z,CQGET1
		ADD	A,A
		ADD	A,A
		ADD	A,B
		RET
CQGET1		LD	A,B
		CP	2
		LD	A,9
		RET	Z
		DEC	A
		RET

; With F, 4 and 6 slide the line.
CSRIGHT		LD	A,(CMORE)
		OR	A
		RET	Z
		LD	HL,COFF
		INC	(HL)
		RET
CSLEFT		LD	A,(COFF)
		OR	A
		RET	Z
		DEC	A
		LD	(COFF),A
		RET

;----------------------------------------------------------------------
; Taking an instruction: ask for its values, then write it.

P_NONE		EQU	0
P_BYTE		EQU	1		;a byte: n or d
P_WORD		EQU	2		;nn
P_GOTO		EQU	3		;where a jump goes: nn, or how far
P_DN		EQU	4		;d then n

CTAKE		CALL	CBUILD
		LD	A,(DLEN)
		LD	(CLEN),A
		LD	C,1		;C = the bytes that are not values
		LD	A,(CPAGE)
		OR	A
		JR	Z,CTAKE1
		INC	C
CTAKE1		CP	2
		JR	Z,CTAKE2
		LD	A,(CIDX)
		OR	A
		JR	Z,CTAKE2
		INC	C
CTAKE2		LD	A,(CPAGE)	;DD CB d op: the value is the third byte
		DEC	A
		JR	NZ,CTAKE3
		LD	A,(CIDX)
		OR	A
		JR	Z,CTAKE3
		LD	A,2
		LD	(CPOS),A
		LD	DE,L_D
		JR	CASKB
CTAKE3		LD	A,C
		LD	(CPOS),A
		LD	A,(DLEN)
		SUB	C		;A = the values' bytes
		JP	Z,CCOMMIT
		JP	C,ERR		;a prefix that does nothing here
		LD	B,A
		LD	A,(DHAS)
		OR	A
		JR	Z,CTAKE4
		LD	A,P_GOTO	;a jump: ask where to
		LD	(CPLAN),A
		LD	A,B
		LD	(CNV),A
		LD	HL,(ADDR)
		LD	DE,L_AD
		JR	CASK
CTAKE4		LD	A,B
		DEC	A
		JR	Z,CTAKE5
		LD	A,(CIDX)	;two: nn, or LD (IX+d),n
		OR	A
		JR	Z,CTAKEW
		LD	A,(COP)
		CP	36H
		JR	NZ,CTAKEW
		LD	A,P_DN
		LD	(CPLAN),A
		LD	DE,L_D
		JR	CASK0
CTAKEW		LD	A,P_WORD
		LD	(CPLAN),A
		LD	DE,L_NN
		JR	CASK0
CTAKE5		LD	DE,L_N		;one: n, or with IX or IY it is d
		LD	A,(CIDX)
		OR	A
		JR	Z,CASKB
		LD	DE,L_D
CASKB		LD	A,P_BYTE
		LD	(CPLAN),A
CASK0		LD	HL,0
CASK		LD	BC,CGOT
		JP	ASK

; A value has been entered.
CGOT		LD	A,(CPOS)
		LD	E,A
		LD	D,0
		LD	HL,CBUF
		ADD	HL,DE		;HL = where it goes
		LD	DE,(EVAL)
		LD	A,(CPLAN)
		CP	P_BYTE
		JR	Z,CGOTB
		CP	P_WORD
		JR	Z,CGOTW
		CP	P_DN
		JR	Z,CGOTDN
		LD	A,(CNV)		;a jump: two bytes is the address,
		CP	2
		JR	Z,CGOTW
		PUSH	HL		;one is how far from the next instruction
		LD	HL,(ADDR)
		LD	A,(CLEN)
		LD	C,A
		LD	B,0
		ADD	HL,BC
		EX	DE,HL
		OR	A
		SBC	HL,DE		;HL = how far
		LD	A,L
		ADD	A,A		;its sign must fill the high byte
		SBC	A,A
		CP	H
		EX	DE,HL
		POP	HL
		JR	Z,CGOTB
		LD	HL,S_FAR
		JP	SAYQ
CGOTDN		LD	(HL),E		;d; now n
		LD	HL,CPOS
		INC	(HL)
		LD	DE,L_N
		JR	CASKB
CGOTW		LD	(HL),E
		INC	HL
		LD	(HL),D
		JR	CCOMMIT
CGOTB		LD	(HL),E

; Write it over what is at the address, with NOPs to the end of an
; instruction that was longer, and move on.
CCOMMIT		LD	HL,(ADDR)
		CALL	DIS
		LD	A,(DLEN)
		LD	(COLD),A
		LD	HL,(ADDR)
		LD	DE,CBUF
		LD	A,(CLEN)
		LD	B,A
CCOMMIT1	PUSH	BC
		PUSH	DE
		LD	A,(DE)
		CALL	STORE
		POP	DE
		POP	BC
		INC	HL
		INC	DE
		DJNZ	CCOMMIT1
		LD	A,(CLEN)
		LD	C,A
		LD	A,(COLD)
		SUB	C
		JR	C,CCOMMIT3
		JR	Z,CCOMMIT3
		LD	B,A
CCOMMIT2	PUSH	BC
		XOR	A
		CALL	STORE
		POP	BC
		INC	HL
		DJNZ	CCOMMIT2
CCOMMIT3	PUSH	HL
		LD	A,(CRET)
		LD	(VIEW),A
		POP	HL
		JP	GOADDR

;----------------------------------------------------------------------
; The display: the mnemonic, the form, or "176 LD A,(HL)" with dd, Fd,
; cb or Ed before the octal.

DRAWCH		LD	HL,ANN
		SET	AN_ENTRY,(HL)
		SET	AN_MENU,(HL)
		LD	DE,CLINE
		LD	A,(CWAY)
		OR	A
		JR	NZ,DRAWCH1
		PUSH	DE
		CALL	CMNAT		;the mnemonic
		POP	DE
		JR	DRAWCH5
DRAWCH1		PUSH	AF
		PUSH	DE
		CALL	CBUILD
		CALL	CPLACE
		POP	DE
		POP	AF
		CP	CW_OCT
		JR	NZ,DRAWCH4
		LD	A,(CPAGE)
		CP	2
		JR	Z,DRAWCH2
		LD	A,(CIDX)
		OR	A
		JR	Z,DRAWCH2
		DEC	A
		LD	HL,S_DD
		JR	Z,DRAWCH1A
		LD	HL,S_FD
DRAWCH1A	LDI
		LDI
DRAWCH2		LD	A,(CPAGE)
		OR	A
		JR	Z,DRAWCH3
		DEC	A
		LD	HL,S_CB
		JR	Z,DRAWCH2A
		LD	HL,S_ED
DRAWCH2A	LDI
		LDI
DRAWCH3		LD	A,(COP)		;x y z
		RLCA
		RLCA
		AND	3
		CALL	DRAWOCT
		LD	A,(COP)
		RRCA
		RRCA
		RRCA
		AND	7
		CALL	DRAWOCT
		LD	A,(COP)
		AND	7
		CALL	DRAWOCT
		LD	A,' '
		LD	(DE),A
		INC	DE
DRAWCH4		LD	HL,DTXT
DRAWCH5		LD	A,(HL)		;copy it, O and I as o and i
		LD	(DE),A
		OR	A
		JR	Z,DRAWCH7
		CP	'O'
		JR	NZ,DRAWCH6
		LD	A,'o'
DRAWCH6		CP	'I'
		JR	NZ,DRAWCH6A
		LD	A,'i'
DRAWCH6A	LD	(DE),A
		INC	HL
		INC	DE
		JR	DRAWCH5
DRAWCH7		LD	A,(COFF)	;seven of it, from COFF
		LD	HL,CLINE
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		LD	DE,TXT
		LD	B,7
		XOR	A
		LD	(CMORE),A
DRAWCH8		LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DRAWCH8
		LD	A,(HL)
		OR	A
		RET	Z
		LD	(CMORE),A	;more of it to the right
		LD	HL,ANN
		SET	AN_ALTER,(HL)
		RET
; Where the instruction in DTXT takes a value the disassembler has
; written the 0 the chooser gave it; say what goes there instead: n, nn,
; d after a +, or Ad where a jump goes.
CPLACE		LD	C,1		;C = the bytes that are not values
		LD	A,(CPAGE)
		OR	A
		JR	Z,CPLACE0
		INC	C
		CP	2
		JR	Z,CPLACE0A
CPLACE0		LD	A,(CIDX)
		OR	A
		JR	Z,CPLACE0A
		INC	C
CPLACE0A	LD	A,(DLEN)
		SUB	C
		RET	Z
		RET	C
		LD	HL,DTXT
		LD	D,H
		LD	E,L
		LD	C,0		;C = the character before
CPLACE1		LD	A,(HL)
		OR	A
		JR	Z,CPLACE9
		LD	A,C
		CP	' '
		JR	Z,CPLACE2
		CP	','
		JR	Z,CPLACE2
		CP	'('
		JR	Z,CPLACE2
		CP	'+'
		JR	NZ,CPLACE7
CPLACE2		PUSH	HL		;B = the hex digits that begin here
		LD	B,0
CPLACE3		LD	A,(HL)
		CALL	CISHEX
		JR	NC,CPLACE4
		INC	HL
		INC	B
		JR	CPLACE3
CPLACE4		POP	HL
		LD	A,B
		CP	4
		JR	Z,CPLACE5
		CP	2
		JR	NZ,CPLACE7
		LD	A,(HL)
		CP	'A'
		JR	NC,CPLACE7	;BC, DE, AF
		INC	HL
		INC	HL
		LD	A,C
		CP	'+'
		LD	A,'d'
		JR	Z,CPLACE6
		LD	A,'n'
		JR	CPLACE6
CPLACE5		INC	HL
		INC	HL
		INC	HL
		INC	HL
		LD	A,(DHAS)
		OR	A
		LD	A,'n'
		JR	Z,CPLACE5A
		LD	A,'A'
		LD	(DE),A
		INC	DE
		LD	A,'d'
		JR	CPLACE6
CPLACE5A	LD	(DE),A
		INC	DE
CPLACE6		LD	(DE),A
		INC	DE
		LD	C,A
		JR	CPLACE1
CPLACE7		LD	A,(HL)
		LD	(DE),A
		LD	C,A
		INC	HL
		INC	DE
		JR	CPLACE1
CPLACE9		LD	(DE),A
		RET
; CY when A is a hex digit.
CISHEX		CP	'0'
		CCF
		RET	NC
		CP	'9'+1
		RET	C
		CP	'A'
		CCF
		RET	NC
		CP	'F'+1
		RET

DRAWOCT		ADD	A,'0'
		LD	(DE),A
		INC	DE
		RET

CGTAB		DB	5,"LoAd  ","LD",0,"PUSH",0,"POP",0,"EX",0,"EXX",0
		DB	8,"brAnch","JP",0,"JR",0,"DJNZ",0,"CALL",0,"RET",0,"RST",0,"RETI",0,"RETN",0
		DB	9,"Arith ","ADD",0,"ADC",0,"SUB",0,"SBC",0,"INC",0,"DEC",0,"CP",0,"NEG",0,"DAA",0
		DB	4,"LoGic ","AND",0,"OR",0,"XOR",0,"CPL",0
		DB	3,"bit   ","BIT",0,"SET",0,"RES",0
		DB	8,"rot   ","RLCA",0,"RRCA",0,"RLA",0,"RRA",0,"RLC",0,"RRC",0,"RL",0,"RR",0
		DB	5,"ShiFt ","SLA",0,"SRA",0,"SRL",0,"RLD",0,"RRD",0
		DB	8,"bLoc  ","LDI",0,"LDIR",0,"LDD",0,"LDDR",0,"CPI",0,"CPIR",0,"CPD",0,"CPDR",0
		DB	10,"in out","IN",0,"OUT",0,"INI",0,"INIR",0,"IND",0,"INDR",0,"OUTI",0,"OTIR",0,"OUTD",0,"OTDR",0
		DB	7,"CPU   ","NOP",0,"HALT",0,"DI",0,"EI",0,"IM",0,"SCF",0,"CCF",0

S_LIST		DB	"LiSt",0
S_OCTAL		DB	"octAL",0
S_NAMES		DB	"nAnES",0
S_FAR		DB	"too FAr",0
S_DD		DB	"dd"
S_FD		DB	"Fd"
S_CB		DB	"cb"
S_ED		DB	"Ed"
L_N		DB	"n "
L_D		DB	"d "
L_NN		DB	"nn"
