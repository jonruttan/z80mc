;======================================================================
; realmod.asm - the calculator's reals: what core.asm calls when a real
; is typed, shown or worked on; the scientific functions, constants and
; conversions with their lists; and real.asm, the arithmetic.
; noreal.asm stands in for this file where there are no reals.
;======================================================================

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
RSTORE1		LD	HL,(FA+8)	;Z and S from what came out
		LD	A,H
		OR	L
		LD	B,F_Z
		JR	Z,RSTORE2
		LD	A,(FA+10)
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
		LD	(FA+10),A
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
		CALL	FUNPA
		CALL	FINT
		CALL	FFIX
		JR	C,XFAIL
		CALL	FHIZ
		JR	NZ,XFAIL
		LD	HL,(FA)
		LD	A,(FA+10)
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
		LD	(FA+10),A
		JP	SETXR
XREAL1		CALL	FLT16
		JP	SETXR

; Conv > iEEE > bitS: the real as a single precision one, its four
; bytes as two words, the high in X.  No good if a single cannot hold it.
XBITS		LD	A,(CST)
		OR	A
		JR	Z,XFAIL
		LD	A,(CSIZE)
		CP	8
		JR	Z,XFAIL
		LD	HL,CST+1
		CALL	FUNPA
		XOR	A
		LD	(FERR),A
		LD	HL,FT5
		CALL	FPACKS
		LD	A,(FERR)
		OR	A
		JR	NZ,XFAIL
		LD	HL,(FT5+2)
		PUSH	HL
		LD	HL,(FT5)
		CALL	SETX
		POP	HL
		JP	PUSHW

; Conv > iEEE > FLoAt: back again, the single those two words are.
XFLOAT		LD	A,(CST)
		LD	HL,CST+E_LEN
		OR	(HL)
		JR	NZ,XFAIL
		LD	A,(CSIZE)
		CP	8
		JR	Z,XFAIL
		CALL	GETX
		LD	(FT5+2),HL
		CALL	GETY
		LD	(FT5),HL
		XOR	A
		LD	(FERR),A
		LD	HL,FT5
		CALL	FUNPS
		LD	A,(FERR)	;an infinity is not a number here
		OR	A
		JP	NZ,XFAIL
		CALL	POP1
		JP	SETXR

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
		LD	A,D		;sixteen digits at most
		CP	16
		JP	NC,TOOBIG
		JR	RDIGA
RDIG2		LD	A,E		;and three in the exponent
		CP	3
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
		CALL	FUNPA
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JR	Z,QCONV1
		LD	DE,8
		ADD	HL,DE
		LD	(FA+8),HL
QCONV1		CALL	FNEAR
		CALL	FFIX
		RET	C
		CALL	FHIZ
		JR	NZ,QCONVX
		LD	HL,(FA)
		LD	A,(FA+10)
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

; X = FA, a real.
SETXR		LD	HL,CST
		LD	(HL),1
		INC	HL
		CALL	FPACK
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
		JP	NZ,FUNPA
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		EX	DE,HL
		JP	FLT16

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

; r: a real on its line.
DLR1		LD	A,(CTYP)
		OR	A
		JR	Z,DLR2
		CALL	RTEXT		;typing: the last six typed
		LD	A,255
		LD	(CSLIDE),A
		LD	C,0
		JP	DLR3
DLR2		LD	HL,CST
		CALL	RDEC
		LD	A,16		;every digit, for the terminal
		LD	DE,RFULL
		CALL	FFMT
		LD	HL,RFULL
		LD	(WFULL),HL
		XOR	A
		LD	(RFE),A
		LD	A,16
		LD	DE,RTXT
		CALL	FFMT
		LD	HL,RTXT		;written out, with more before the point
		LD	B,0		;than there are places: as d.dddEnn, or
DLR2W		LD	A,(HL)		;its first six would read as a number
		OR	A		;that it is not
		JR	Z,DLR2X
		CP	'.'
		JR	Z,DLR2X
		CP	'E'
		JR	Z,DLR20
		INC	HL
		INC	B
		JR	DLR2W
DLR2X		LD	A,B
		CP	7
		JR	C,DLR20
		LD	A,(CSLIDE)	;slid: every digit, as it is written
		OR	A
		JP	NZ,DLR2S
		LD	A,80H
		LD	(RFE),A
		LD	A,16+80H
		LD	DE,RTXT
		CALL	FFMT
DLR20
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
DLR2E		LD	HL,RFE
		OR	(HL)
		LD	DE,RTXT
		CALL	FFMT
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

; The digits of the real in the place at HL, for FFMT to write out.
; They are worked out only when the place is not the one last asked
; for: the display is drawn over and over, and this is the slow part.
RDEC		PUSH	HL
		LD	DE,RKEY
		LD	B,E_LEN
RDEC1		LD	A,(DE)
		CP	(HL)
		JR	NZ,RDEC2
		INC	HL
		INC	DE
		DJNZ	RDEC1
		POP	HL
		RET
RDEC2		POP	HL
		PUSH	HL
		LD	DE,RKEY
		LD	BC,E_LEN
		LDIR
		POP	HL
		INC	HL
		CALL	FUNPA
		JP	FDEC

; LooK: the real in the place at HL, as much of it as fits.
LOOKR		CALL	RDEC
		LD	A,16
		LD	DE,RTXT
		CALL	FFMT
		LD	HL,RTXT
		LD	DE,TXT+2
		LD	B,5
LOOKR1		LD	A,(HL)
		OR	A
		RET	Z
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	LOOKR1
		RET

; An item of the reals': A = its type.
RITEM		CP	K_R1
		JP	Z,DOR1
		CP	K_R2
		JP	Z,DOR2
		CALL	ROPEN		;a real, pushed
		RET	C
		LD	HL,(RFN)
		CALL	FLDA
		CALL	PUSHR
		JP	DOFIN

;----------------------------------------------------------------------
; The lists.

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
RC_E		DB	09BH,04AH,0BBH,0A2H,058H,054H,0F8H,0ADH,000H,004H,000H
RC_RT2		DB	084H,064H,0DEH,0F9H,033H,0F3H,004H,0B5H,0FFH,003H,000H
RC_PHI		DB	00BH,03EH,0A5H,0BFH,0DCH,0BCH,01BH,0CFH,0FFH,003H,000H
RC_C		DB	000H,000H,000H,000H,050H,0C2H,0F3H,08EH,01BH,004H,000H
RC_G		DB	099H,02AH,018H,095H,0D4H,009H,0E8H,09CH,002H,004H,000H
RC_Q		DB	088H,09BH,0B2H,060H,048H,0D1H,026H,0BDH,0C0H,003H,000H
RC_CLOC		DB	000H,000H,000H,000H,000H,000H,024H,0F4H,014H,004H,000H
RC_TICMS	DB	03BH,0DFH,04FH,08DH,097H,06EH,012H,083H,0FFH,003H,000H
RC_1P8		DB	066H,066H,066H,066H,066H,066H,066H,0E6H,0FFH,003H,000H
RC_32		DB	000H,000H,000H,000H,000H,000H,000H,080H,004H,004H,000H
RC_2P54		DB	05CH,08FH,0C2H,0F5H,028H,05CH,08FH,0A2H,000H,004H,000H
RC_QTR		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FDH,003H,000H

M_SET		DB	2
		ITM	K_SUB,M_SIZE,H_SIZE,"SizE  "
		ITM	K_SUB,M_ANG,H_ANG,"AnGLE "

M_ANG		DB	2
		ITM	K_FN,SETDEGS,H_ANG,"dEG   "
		ITM	K_FN,SETRADS,H_ANG,"rAd   "


O_INT		OPN	CS,0,XINT,0
O_REAL		OPN	CS,0,XREAL,0
O_BITS		OPN	CS,0,XBITS,0
O_FLOAT		OPN	CS,0,XFLOAT,0

		INCLUDE	"real.asm"
