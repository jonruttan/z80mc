;======================================================================
; real.asm - IEEE 754 single precision for the calculator
;
; A real in memory is its four bytes, low byte first.  The work is done
; in two accumulators, FA and FB, six bytes each:
;	+0..+3	the mantissa, low byte first, the leading 1 at the top
;		of +3; +0 holds eight bits past the 24 a real keeps
;	+4	the exponent as IEEE has it (1-254); 0 is the number 0
;	+5	the sign: 0, or 80h
; A result too big, a divide by 0 or a bad argument sets FERR; nothing
; clears it but the caller.  Too small is 0.  Every routine may change
; every register.
;
; The file that includes this one defines:
;	FA FB (6 each), FPR (5), FE16 (2), FERR (1), FT1-FT4 (4 each),
;	FT5 (4), FK (2), FFLG (1), FDEXP (1), FDIG (10), FDEG (1), FND (1)
;======================================================================

;----------------------------------------------------------------------
; Load and store.

; FA, or FB, = the real at HL.
FLDA		LD	DE,FA
		JR	FUNPK
FLDB		LD	DE,FB
FUNPK		XOR	A
		LD	(DE),A		;nothing past the 24 bits
		INC	DE
		LD	A,(HL)
		LD	(DE),A
		INC	DE
		INC	HL
		LD	A,(HL)
		LD	(DE),A
		INC	DE
		INC	HL
		LD	A,(HL)
		LD	C,A
		OR	80H		;the 1 that IEEE leaves out
		LD	(DE),A
		INC	DE
		INC	HL
		LD	A,(HL)
		LD	B,A
		RL	C		;the exponent's low bit
		RLA
		LD	(DE),A
		INC	DE
		LD	C,A
		LD	A,B
		AND	80H
		LD	(DE),A
		LD	A,C
		INC	A
		JR	NZ,FUNPK1
		LD	A,1		;an infinity or not a number
		LD	(FERR),A
		RET
FUNPK1		DEC	A
		RET	NZ
		EX	DE,HL		;0, and the smallest numbers: 0
		LD	(HL),A
		LD	B,5
FUNPK2		DEC	HL
		LD	(HL),A
		DJNZ	FUNPK2
		RET

; The real at HL = FA, rounded to 24 bits.  FA is kept.
FSTA		LD	A,(FA+4)
		OR	A
		JR	NZ,FSTA1
		LD	B,4
FSTA0		LD	(HL),0
		INC	HL
		DJNZ	FSTA0
		RET
FSTA1		LD	C,A		;the exponent
		LD	DE,(FA+1)
		LD	A,(FA+3)
		LD	B,A
		LD	A,(FA)
		RLA			;half or more past the end: round up
		JR	NC,FSTA2
		INC	DE
		LD	A,D
		OR	E
		JR	NZ,FSTA2
		INC	B
		JR	NZ,FSTA2
		LD	B,80H		;1.111... became 10.000...
		INC	C
FSTA2		LD	A,C
		INC	A
		JR	NZ,FSTA3
		LD	A,1
		LD	(FERR),A
FSTA3		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		LD	A,C
		SRL	A
		LD	C,A
		LD	A,B
		RLA			;the exponent's low bit in, the 1 out
		RRCA
		LD	(HL),A
		INC	HL
		LD	A,(FA+5)
		OR	C
		LD	(HL),A
		RET

; FA = FB, and FB = FA.
FCPBA		LD	HL,FB
		LD	DE,FA
		JR	FCP6
FCPAB		LD	HL,FA
		LD	DE,FB
FCP6		LD	BC,6
		LDIR
		RET

FSWAP		LD	HL,FA
		LD	DE,FB
		LD	B,6
FSWAP1		LD	A,(DE)
		LD	C,(HL)
		LD	(HL),A
		LD	A,C
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	FSWAP1
		RET

; FA's mantissa one place right, or left.  B and C are kept.
FSHRA		LD	HL,FA+3
		SRL	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		RET
FSHLA		LD	HL,FA
		SLA	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		RET

;----------------------------------------------------------------------
; Add and subtract.

; FA = FA - FB.  FB is changed.
FSUB		LD	HL,FB+5
		LD	A,(HL)
		XOR	80H
		LD	(HL),A
; FA = FA + FB.  FB is changed.
FADD		LD	A,(FB+4)
		OR	A
		RET	Z
		LD	A,(FA+4)
		OR	A
		JR	Z,FCPBA
		LD	HL,FB+4
		CP	(HL)
		CALL	C,FSWAP		;FA is to have the greater exponent
		LD	A,(FA+4)
		LD	HL,FB+4
		SUB	(HL)		;how far FB slides right to line up
		JR	Z,FADD4
		CP	32
		RET	NC		;too small to count
		LD	B,A
FADD3		LD	HL,FB+3
		SRL	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DJNZ	FADD3
FADD4		LD	A,(FA+5)
		LD	HL,FB+5
		XOR	(HL)
		JR	NZ,FADD6
		LD	HL,FA		;the same sign: add
		LD	DE,FB
		LD	B,4
		OR	A
FADD5		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FADD5
		RET	NC
		LD	HL,FA+3		;one bit too many: right, exponent up
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		LD	HL,FA+4
		INC	(HL)
		LD	A,(HL)
		INC	A
		RET	NZ
FOVER		LD	A,1
		LD	(FERR),A
		RET
FADD6		LD	DE,FA		;different signs: take away
		LD	HL,FB
		LD	B,4
		OR	A
FADD7		LD	A,(DE)
		SBC	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	FADD7
		JR	NC,FNORM
		LD	HL,FA		;FB was the greater: the other sign
		LD	B,4
		OR	A
FADD8		LD	A,0
		SBC	A,(HL)
		LD	(HL),A
		INC	HL
		DJNZ	FADD8
		LD	A,(FA+5)
		XOR	80H
		LD	(FA+5),A
; Bring FA's leading 1 to the top.
FNORM		LD	HL,FA
		LD	A,(HL)
		INC	HL
		OR	(HL)
		INC	HL
		OR	(HL)
		INC	HL
		OR	(HL)
		JR	Z,FZERO
FNORM1		LD	A,(FA+3)
		OR	A
		RET	M
		CALL	FSHLA
		INC	HL
		DEC	(HL)
		JR	NZ,FNORM1
FZERO		LD	HL,FA
		LD	B,6
FZERO1		LD	(HL),0
		INC	HL
		DJNZ	FZERO1
		RET

;----------------------------------------------------------------------
; Multiply and divide.

; FA's sign = the two signs together.
FSIGNS		LD	HL,FA+5
		LD	A,(FB+5)
		XOR	(HL)
		LD	(HL),A
		RET

; FA's exponent = FE16, if it is one.
FSETE		LD	HL,(FE16)
		LD	A,H
		OR	A
		JP	M,FZERO
		JR	NZ,FOVER
		LD	A,L
		OR	A
		JR	Z,FZERO
		INC	A
		JR	Z,FOVER
		DEC	A
		LD	(FA+4),A
		RET

; FA = FA x FB.  FB is changed.
FMUL		LD	A,(FA+4)
		OR	A
		RET	Z
		LD	A,(FB+4)
		OR	A
		JR	Z,FZERO
		CALL	FSIGNS
		LD	A,(FA+4)
		LD	L,A
		LD	H,0
		LD	A,(FB+4)
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	DE,-126
		ADD	HL,DE
		LD	(FE16),HL
		LD	HL,0
		LD	(FPR),HL
		LD	(FPR+2),HL
		LD	C,32
FMUL1		LD	HL,FB+3		;the multiplier's next bit
		SRL	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		JR	NC,FMUL3
		LD	HL,FPR
		LD	DE,FA
		LD	B,4
		OR	A
FMUL2		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FMUL2
FMUL3		LD	HL,FPR+3	;halve it, the carry coming in
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	C
		JR	NZ,FMUL1
		LD	HL,(FPR)
		LD	(FA),HL
		LD	HL,(FPR+2)
		LD	(FA+2),HL
		BIT	7,H
		JP	NZ,FSETE
		CALL	FSHLA		;the product was under 2
		LD	HL,(FE16)
		DEC	HL
		LD	(FE16),HL
		JP	FSETE

; FA = FA / FB.  FB is kept.
FDIV		LD	A,(FB+4)
		OR	A
		JP	Z,FOVER
		LD	A,(FA+4)
		OR	A
		RET	Z
		CALL	FSIGNS
		LD	A,(FA+4)
		LD	L,A
		LD	H,0
		LD	A,(FB+4)
		LD	E,A
		LD	D,0
		OR	A
		SBC	HL,DE
		LD	DE,127
		ADD	HL,DE
		LD	(FE16),HL
		LD	HL,FA		;what is left to divide, five bytes
		LD	DE,FPR
		LD	BC,4
		LDIR
		XOR	A
		LD	(DE),A
		CALL	FDSUB		;less than the divisor: start a bit up
		PUSH	AF
		CALL	FDADD
		POP	AF
		JR	NC,FDIV1
		CALL	FDSHL
		LD	HL,(FE16)
		DEC	HL
		LD	(FE16),HL
FDIV1		LD	C,32
FDIV2		CALL	FDSUB
		JR	NC,FDIV3
		CALL	FDADD		;too much: put it back
		SCF
FDIV3		CCF			;the quotient's next bit
		LD	HL,FA
		RL	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		CALL	FDSHL
		DEC	C
		JR	NZ,FDIV2
		JP	FSETE

FDSUB		LD	HL,FPR
		LD	DE,FB
		LD	B,4
		OR	A
FDSUB1		LD	A,(HL)
		EX	DE,HL
		SBC	A,(HL)
		EX	DE,HL
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FDSUB1
		LD	A,(HL)
		SBC	A,0
		LD	(HL),A
		RET
FDADD		LD	HL,FPR
		LD	DE,FB
		LD	B,4
		OR	A
FDADD1		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FDADD1
		LD	A,(HL)
		ADC	A,0
		LD	(HL),A
		RET
FDSHL		LD	HL,FPR
		SLA	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		INC	HL
		RL	(HL)
		RET

;----------------------------------------------------------------------
; Compare, whole parts and whole numbers.

; FA against FB without their signs: Z when equal, CY when FA is less.
FCMPM		LD	DE,FA+4
		LD	HL,FB+4
		LD	B,5
FCMPM1		LD	A,(DE)
		CP	(HL)
		RET	NZ
		DEC	HL
		DEC	DE
		DJNZ	FCMPM1
		RET

; FA against FB: Z when equal, CY when FA is less.
FCMP		LD	A,(FA+5)
		LD	HL,FB+5
		XOR	(HL)
		JR	Z,FCMP1
		LD	A,(FA+5)	;different signs: the negative is less
		RLA
		LD	A,1
		INC	A		;NZ, and the carry kept
		RET
FCMP1		CALL	FCMPM
		RET	Z
		PUSH	AF
		LD	A,(FA+5)
		OR	A
		JR	Z,FCMP2
		POP	AF
		CCF			;both negative: the other way about
		JR	FCMP3
FCMP2		POP	AF
FCMP3		LD	A,1
		INC	A
		RET

; FA = its whole part, toward 0.
FINT		LD	A,(FA+4)
		OR	A
		RET	Z
		SUB	127
		JP	C,FZERO
		LD	C,A
		LD	A,31
		SUB	C
		RET	C
		RET	Z
		LD	C,A		;the bits below the point go
		LD	B,A
FINT1		CALL	FSHRA
		DJNZ	FINT1
		LD	B,C
FINT2		CALL	FSHLA
		DJNZ	FINT2
		RET

; FA's mantissa = its whole part as a 32-bit number; CY if it is too
; big.  The exponent and sign are left.
FFIX		LD	A,(FA+4)
		OR	A
		RET	Z
		SUB	127
		JR	NC,FFIX1
		LD	HL,0
		LD	(FA),HL
		LD	(FA+2),HL
		OR	A
		RET
FFIX1		LD	C,A
		LD	A,31
		SUB	C
		RET	C
		RET	Z
		LD	B,A
FFIX2		CALL	FSHRA
		DJNZ	FFIX2
		OR	A
		RET

; FA = HL, a whole number without a sign.
FLT16		LD	(FA),HL
		LD	HL,0
		LD	(FA+2),HL
		XOR	A
		LD	(FA+5),A
; FA = its mantissa read as a 32-bit whole number; the sign is as set.
FFLT		LD	A,158
		LD	(FA+4),A
		JP	FNORM

;----------------------------------------------------------------------
; Little things for the functions.

; FA = FA with the real at HL: added, taken away, times, divided by.
FADDM		CALL	FLDB
		JP	FADD
FSUBM		CALL	FLDB
		JP	FSUB
FMULM		CALL	FLDB
		JP	FMUL
FDIVM		CALL	FLDB
		JP	FDIV

FNEG		LD	A,(FA+4)
		OR	A
		RET	Z
		LD	A,(FA+5)
		XOR	80H
		LD	(FA+5),A
		RET

; FA = A, a whole number with a sign.
FLTS8		LD	B,0
		OR	A
		JP	P,FLTS81
		NEG
		LD	B,80H
FLTS81		LD	L,A
		LD	H,0
		PUSH	BC
		CALL	FLT16
		POP	BC
		LD	A,(FA+4)
		OR	A
		RET	Z
		LD	A,B
		LD	(FA+5),A
		RET

; A polynomial at HL (how many, then the numbers, the highest power's
; first), in the real at FT2.
FPOLY		LD	B,(HL)
		INC	HL
		PUSH	BC
		PUSH	HL
		CALL	FLDA
		POP	HL
		POP	BC
		JR	FPOLY2
FPOLY1		PUSH	BC
		PUSH	HL
		LD	HL,FT2
		CALL	FMULM
		POP	HL
		PUSH	HL
		CALL	FADDM
		POP	HL
		POP	BC
FPOLY2		INC	HL
		INC	HL
		INC	HL
		INC	HL
		DJNZ	FPOLY1
		RET

; FA = FT1 less FT3 times the two reals at HL, one after the other.
FRANGE		PUSH	HL
		PUSH	HL
		LD	HL,FT3
		CALL	FLDA
		POP	HL
		CALL	FMULM
		CALL	FCPAB
		LD	HL,FT1
		CALL	FLDA
		CALL	FSUB
		LD	HL,FT1
		CALL	FSTA
		LD	HL,FT3
		CALL	FLDA
		POP	HL
		LD	DE,4
		ADD	HL,DE
		CALL	FMULM
		CALL	FCPAB
		LD	HL,FT1
		CALL	FLDA
		JP	FSUB

; FA = FA + or - a half (its own sign), then its whole part: the nearest
; whole number.  It is left at FT3 too.
FNEAR		LD	HL,F_HALF
		CALL	FLDB
		LD	A,(FA+5)
		LD	(FB+5),A
		CALL	FADD
		CALL	FINT
		LD	HL,FT3
		JP	FSTA

;----------------------------------------------------------------------
; Roots, logs and powers.

; FA = its square root, by Newton's rule from half the exponent.
FSQRT		LD	A,(FA+4)
		OR	A
		RET	Z
		LD	A,(FA+5)
		OR	A
		JP	NZ,FOVER
		LD	HL,FT1
		CALL	FSTA
		LD	A,(FA+4)
		SUB	127
		SRA	A
		ADD	A,127
		LD	(FA+4),A
		LD	B,5
FSQRT1		PUSH	BC
		LD	HL,FT3
		CALL	FSTA
		CALL	FCPAB
		LD	HL,FT1
		CALL	FLDA
		CALL	FDIV
		LD	HL,FT3
		CALL	FADDM
		LD	HL,FA+4
		DEC	(HL)		;halved
		POP	BC
		DJNZ	FSQRT1
		RET

; FA = ln FA.  x is m times 2 to the k, m about 1; z = (m-1)/(m+1);
; ln m = 2z(1 + z2/3 + z4/5 + z6/7 + z8/9).
FLN		LD	A,(FA+4)
		OR	A
		JP	Z,FOVER
		LD	A,(FA+5)
		OR	A
		JP	NZ,FOVER
		LD	A,(FA+4)
		SUB	127
		LD	(FK),A
		LD	A,127
		LD	(FA+4),A
		LD	HL,(FA+2)
		LD	DE,0B505H	;root 2 or more: halve it
		OR	A
		SBC	HL,DE
		JR	C,FLN1
		LD	A,126
		LD	(FA+4),A
		LD	HL,FK
		INC	(HL)
FLN1		LD	HL,FT1
		CALL	FSTA
		LD	HL,F_ONE
		CALL	FADDM
		LD	HL,FT3
		CALL	FSTA		;m+1
		LD	HL,FT1
		CALL	FLDA
		LD	HL,F_ONE
		CALL	FSUBM
		LD	HL,FT3
		CALL	FDIVM		;z
		LD	HL,FT1
		CALL	FSTA
		CALL	FCPAB
		CALL	FMUL
		LD	HL,FT2
		CALL	FSTA
		LD	HL,P_LN
		CALL	FPOLY
		LD	HL,FT1
		CALL	FMULM
		LD	HL,FA+4
		LD	A,(HL)
		OR	A
		JR	Z,FLN2
		INC	(HL)		;doubled
FLN2		LD	HL,FT1
		CALL	FSTA
		LD	A,(FK)
		CALL	FLTS8
		LD	HL,F_LN2
		CALL	FMULM
		LD	HL,FT1
		JP	FADDM

; FA = e to the FA.  x = k ln 2 + r; e to the r by its series; then the
; exponent goes up by k.
FEXP		LD	HL,FT1
		CALL	FSTA
		LD	HL,F_88
		CALL	FLDB
		CALL	FCMPM
		JR	C,FEXP1
		LD	A,(FA+5)
		OR	A
		JP	Z,FOVER
		JP	FZERO
FEXP1		LD	HL,F_RLN2
		CALL	FMULM
		CALL	FNEAR
		CALL	FFIX
		LD	A,(FA)
		LD	B,A
		LD	A,(FA+5)
		OR	A
		LD	A,B
		JR	Z,FEXP2
		NEG
FEXP2		LD	(FK),A
		LD	HL,F_LN2A
		CALL	FRANGE
		LD	HL,FT2
		CALL	FSTA
		LD	HL,P_EXP
		CALL	FPOLY
		LD	A,(FA+4)
		LD	L,A
		LD	H,0
		LD	A,(FK)
		LD	E,A
		RLA
		SBC	A,A
		LD	D,A
		ADD	HL,DE
		LD	(FE16),HL
		JP	FSETE

; FA = log to base 10, and 10 to the FA.
FLOG		CALL	FLN
		LD	HL,F_RLN10
		JP	FMULM
; 10 to the x: 10 to x's nearest whole number, by multiplying, times
; e to the rest times ln 10.
FALOG		LD	HL,FT1
		CALL	FSTA
		CALL	FNEAR
		CALL	FFIX
		JR	C,FALOG1
		LD	HL,(FA+1)
		LD	A,H
		OR	L
		LD	HL,FA+3
		OR	(HL)
		JR	NZ,FALOG1
		LD	A,(FA)
		CP	50
		JR	C,FALOG2
FALOG1		LD	A,(FA+5)
		OR	A
		JP	Z,FOVER
		JP	FZERO
FALOG2		LD	(FDEXP),A
		LD	A,(FA+5)
		LD	(FFLG),A
		LD	HL,FT3
		CALL	FLDB
		LD	HL,FT1
		CALL	FLDA
		CALL	FSUB
		LD	HL,F_LN10
		CALL	FMULM
		CALL	FEXP
FALOG3		LD	A,(FDEXP)
		OR	A
		RET	Z
		DEC	A
		LD	(FDEXP),A
		LD	HL,F_TEN
		CALL	FLDB
		LD	A,(FFLG)
		OR	A
		JR	NZ,FALOG4
		CALL	FMUL
		JR	FALOG3
FALOG4		CALL	FDIV
		JR	FALOG3

; FA = FA to the power FB.
; A whole power up to 255 is multiplied out, so 2 to the 10 is 1024
; exactly and a negative number can be raised; any other is
; e to the (x ln y).
FPOW		LD	HL,FT4
		CALL	FSTA
		CALL	FCPBA
		LD	HL,FT5
		CALL	FSTA
		CALL	FINT
		LD	HL,FT5
		CALL	FLDB
		CALL	FCMPM
		JR	NZ,FPOW2
		CALL	FFIX
		JR	C,FPOW2
		LD	HL,(FA+1)
		LD	A,H
		OR	L
		LD	HL,FA+3
		OR	(HL)
		JR	NZ,FPOW2
		LD	A,(FA)
		LD	(FK),A
		LD	HL,F_ONE
		CALL	FLDA
FPOWI		LD	A,(FK)
		OR	A
		JR	Z,FPOWJ
		DEC	A
		LD	(FK),A
		LD	HL,FT4
		CALL	FMULM
		JR	FPOWI
FPOWJ		LD	A,(FT5+3)
		RLA
		RET	NC
		CALL	FCPAB		;a negative power: 1 over it
		LD	HL,F_ONE
		CALL	FLDA
		JP	FDIV
FPOW2		LD	HL,FT4
		CALL	FLDA
		LD	A,(FA+4)
		OR	A
		JR	NZ,FPOW1
		LD	A,(FT5+3)	;0 to the x
		RLA
		JP	C,FOVER
		RET
FPOW1		CALL	FLN
		LD	HL,FT5
		CALL	FMULM
		JP	FEXP

; FA = FA factorial: a whole number from 0 to 34.
FFACT		LD	HL,FT1
		CALL	FSTA
		CALL	FINT
		LD	HL,FT1
		CALL	FLDB
		CALL	FCMP
		JP	NZ,FOVER
		LD	A,(FA+5)
		OR	A
		JP	NZ,FOVER
		CALL	FFIX
		JP	C,FOVER
		LD	HL,(FA+1)
		LD	A,H
		OR	L
		LD	HL,FA+3
		OR	(HL)
		JP	NZ,FOVER
		LD	A,(FA)
		CP	35
		JP	NC,FOVER
		LD	(FK),A
		LD	HL,F_ONE
		CALL	FLDA
FFACT1		LD	A,(FK)
		CP	2
		RET	C
		CALL	FSWAP
		LD	A,(FK)
		LD	L,A
		LD	H,0
		CALL	FLT16
		CALL	FMUL
		LD	HL,FK
		DEC	(HL)
		JR	FFACT1

; FA = the part of FA after the point.
FFRAC		LD	HL,FT1
		CALL	FSTA
		CALL	FINT
		CALL	FCPAB
		LD	HL,FT1
		CALL	FLDA
		JP	FSUB

; FA = what is left of FA divided by FB.
FREM		CALL	FSWAP
		LD	HL,FT2
		CALL	FSTA
		CALL	FSWAP
		LD	HL,FT1
		CALL	FSTA
		CALL	FDIV
		CALL	FINT
		LD	HL,FT2
		CALL	FMULM
		CALL	FCPAB
		LD	HL,FT1
		CALL	FLDA
		JP	FSUB

;----------------------------------------------------------------------
; Angles, in radians.

; FA = FA less the nearest multiple of a right angle, so it is within
; half of one; FK = that multiple's last two bits.  When FDEG is not 0
; FA comes in degrees, and still goes out in radians.
FRED		LD	HL,FT1
		CALL	FSTA
		LD	HL,F_2PI
		LD	A,(FDEG)
		OR	A
		JR	Z,FRED0
		LD	HL,F_R90
FRED0		CALL	FMULM
		CALL	FNEAR
		CALL	FFIX
		JP	C,FOVER
		LD	HL,(FA+2)
		LD	A,H
		OR	L
		JP	NZ,FOVER
		LD	A,(FA)
		LD	B,A
		LD	A,(FA+5)
		OR	A
		LD	A,B
		JR	Z,FRED1
		NEG
FRED1		AND	3
		LD	(FK),A
		LD	A,(FDEG)
		OR	A
		LD	HL,F_PIHA
		JP	Z,FRANGE
		LD	HL,F_90A	;degrees: what is left is exact, so
		CALL	FRANGE		;sin 180 is 0 and no more
		LD	HL,F_D2R
		JP	FMULM

FSIN		XOR	A
		JR	FSC
FCOS		LD	A,1
FSC		PUSH	AF
		CALL	FRED
		POP	AF
		LD	HL,FK
		ADD	A,(HL)
		AND	3
		LD	(HL),A
		LD	HL,FT1
		CALL	FSTA
		CALL	FCPAB
		CALL	FMUL
		LD	HL,FT2
		CALL	FSTA
		LD	A,(FK)
		RRA
		JR	C,FSC1
		LD	HL,P_SIN
		CALL	FPOLY
		LD	HL,FT1
		CALL	FMULM
		JR	FSC2
FSC1		LD	HL,P_COS
		CALL	FPOLY
FSC2		LD	A,(FK)
		AND	2
		RET	Z
		JP	FNEG

FTAN		LD	HL,FT4
		CALL	FSTA
		CALL	FCOS
		LD	HL,FT5
		CALL	FSTA
		LD	HL,FT4
		CALL	FLDA
		CALL	FSIN
		LD	HL,FT4
		CALL	FSTA
		LD	HL,(FT4+1)	;the sine within a last place of the
		LD	DE,(FT5+1)	;cosine: half a right angle, and 1
		OR	A
		SBC	HL,DE
		JR	NZ,FTAN1
		LD	A,(FT4+3)
		LD	HL,FT5+3
		XOR	(HL)
		AND	7FH
		JR	NZ,FTAN1
		LD	A,(FT4)
		LD	HL,FT5
		SUB	(HL)
		INC	A
		CP	3
		JR	NC,FTAN1
		LD	A,(FT4+3)
		LD	HL,FT5+3
		XOR	(HL)
		AND	80H
		PUSH	AF
		LD	HL,F_ONE
		CALL	FLDA
		POP	AF
		LD	(FA+5),A
		RET
FTAN1		LD	HL,FT5
		JP	FDIVM

; FA = the angle whose tangent is FA.  Over 1: a right angle less the
; angle of 1/x.  Over tan 15: 30 degrees more than the angle of
; (x root 3 - 1)/(x + root 3).  Then the series.
FATAN		LD	A,(FA+5)
		AND	80H
		LD	(FFLG),A
		XOR	A
		LD	(FA+5),A
		LD	HL,F_ONE
		CALL	FLDB
		CALL	FCMPM
		JR	C,FATAN1
		JR	Z,FATAN1
		CALL	FSWAP
		CALL	FDIV
		LD	HL,FFLG
		SET	0,(HL)
FATAN1		LD	HL,F_T15
		CALL	FLDB
		CALL	FCMPM
		JR	C,FATAN2
		LD	HL,FFLG
		SET	1,(HL)
		LD	HL,FT1
		CALL	FSTA
		LD	HL,F_RT3
		CALL	FADDM
		LD	HL,FT3
		CALL	FSTA
		LD	HL,FT1
		CALL	FLDA
		LD	HL,F_RT3
		CALL	FMULM
		LD	HL,F_ONE
		CALL	FSUBM
		LD	HL,FT3
		CALL	FDIVM
FATAN2		LD	HL,FT1
		CALL	FSTA
		CALL	FCPAB
		CALL	FMUL
		LD	HL,FT2
		CALL	FSTA
		LD	HL,P_ATAN
		CALL	FPOLY
		LD	HL,FT1
		CALL	FMULM
		LD	A,(FFLG)
		BIT	1,A
		JR	Z,FATAN3
		LD	HL,F_PI6
		CALL	FADDM
FATAN3		LD	A,(FFLG)
		BIT	0,A
		JR	Z,FATAN4
		CALL	FNEG
		LD	HL,F_PIH
		CALL	FADDM
FATAN4		LD	A,(FFLG)
		AND	80H
		RET	Z
		JP	FNEG

; FA = the angle whose sine is FA: the angle whose tangent is
; x / root((1-x)(1+x)).
FASIN		LD	HL,FT4
		CALL	FSTA
		LD	HL,F_ONE
		CALL	FADDM
		LD	HL,FT5
		CALL	FSTA
		LD	HL,F_ONE
		CALL	FLDA
		LD	HL,FT4
		CALL	FSUBM
		LD	HL,FT5
		CALL	FMULM
		LD	A,(FA+5)
		OR	A
		JP	NZ,FOVER	;outside -1 to 1
		LD	A,(FA+4)
		OR	A
		JR	NZ,FASIN1
		LD	HL,F_PIH	;1 or -1: a right angle
		CALL	FLDA
		LD	A,(FT4+3)
		AND	80H
		LD	(FA+5),A
		RET
FASIN1		CALL	FSQRT
		CALL	FCPAB
		LD	HL,FT4
		CALL	FLDA
		CALL	FDIV
		JP	FATAN

FACOS		CALL	FASIN
		CALL	FNEG
		LD	HL,F_PIH
		JP	FADDM

;----------------------------------------------------------------------
; Decimal out.

; FA in decimal at DE, ended by a 0: seven digits at most, the 0s at the
; end dropped.  From 0.001 up to 9999999 it is written out; outside that
; as d.dddEnn.  FA is lost.
FOUT		LD	A,7
; The same rounded to A digits, 1 to 7, for a number that is written
; d.dddEnn.
FOUTN		LD	(FND),A
		LD	A,(FA+4)
		OR	A
		JR	NZ,FOUT1
		LD	A,'0'
		LD	(DE),A
		INC	DE
		JP	FOUTZ
FOUT1		LD	A,(FA+5)
		OR	A
		JR	Z,FOUT2
		LD	A,'-'
		LD	(DE),A
		INC	DE
		XOR	A
		LD	(FA+5),A
FOUT2		PUSH	DE
		LD	A,(FND)
		CP	7
		JR	NZ,FOUTF
		LD	A,(FA+4)	;a whole number under 2 to the 32: all of it
		CP	127+32
		JR	NC,FOUTF
		LD	HL,FT1
		CALL	FSTA
		CALL	FINT
		LD	HL,FT1
		CALL	FLDB
		CALL	FCMPM
		PUSH	AF
		CALL	FCPBA
		POP	AF
		JR	NZ,FOUTF
		CALL	FFIX
		CALL	FDIGS
		POP	DE
		LD	HL,FDIG
		LD	B,9		;the 0s in front go, but not the last digit
FOUTI		LD	A,(HL)
		CP	'0'
		JR	NZ,FOUTI1
		INC	HL
		DJNZ	FOUTI
FOUTI1		INC	B
		LD	C,B
		CALL	FOUTC
		JP	FOUTZ
FOUTF		XOR	A
		LD	(FDEXP),A
FOUT3		CALL	FP10N		;down to under 10 to the digits wanted
		CALL	FLDB
		CALL	FCMPM
		JR	C,FOUT4
		LD	HL,F_TEN
		CALL	FDIVM
		LD	HL,FDEXP
		INC	(HL)
		JR	FOUT3
FOUT4		CALL	FP10N		;up to a tenth of that or over
		DEC	HL
		DEC	HL
		DEC	HL
		DEC	HL
		CALL	FLDB
		CALL	FCMPM
		JR	NC,FOUT5
		LD	HL,F_TEN
		CALL	FMULM
		LD	HL,FDEXP
		DEC	(HL)
		JR	FOUT4
FOUT5		LD	A,(FND)		;fewer than seven digits: half a unit of
		CP	7		;the seventh goes on first, so that what
		JR	Z,FOUT5A	;shows agrees with the seven: 1.4999999
		LD	HL,FT1		;is 1.5, and so 2
		CALL	FSTA
		LD	A,(FND)
		LD	E,A
		LD	A,7
		SUB	E
		ADD	A,A
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,F_P10
		ADD	HL,DE
		PUSH	HL
		LD	HL,F_HALF
		CALL	FLDA
		POP	HL
		CALL	FDIVM
		LD	HL,FT1
		CALL	FADDM
FOUT5A		LD	HL,F_HALF
		CALL	FADDM
		CALL	FFIX		;a whole number of that many digits, or
		CALL	FDIGS		;one more when it rounded up
		LD	A,(FND)
		LD	E,A
		LD	A,9
		SUB	E
		LD	E,A
		LD	D,0
		LD	HL,FDIG
		ADD	HL,DE		;the digit before them
		LD	A,(HL)
		CP	'0'
		JR	NZ,FOUT8
		INC	HL
		JR	FOUT9
FOUT8		LD	A,(FDEXP)
		INC	A
		LD	(FDEXP),A
FOUT9		LD	(FK),HL		;the digits
		LD	A,(FND)
		LD	C,A		;how many, without the 0s at the end
		DEC	A
		LD	E,A
		LD	D,0
		ADD	HL,DE
FOUT10		LD	A,(HL)
		CP	'0'
		JR	NZ,FOUT11
		DEC	HL
		DEC	C
		LD	A,C
		DEC	A
		JR	NZ,FOUT10
FOUT11		POP	DE
		LD	HL,(FK)
		LD	A,(FND)
		DEC	A
		LD	B,A
		LD	A,(FDEXP)
		ADD	A,B		;the first digit's power of ten
		LD	(FDEXP),A
		CP	7
		JR	C,FOUTP
		CP	0FDH
		JR	NC,FOUTS
		LD	A,(HL)		;d.dddEnn
		LD	(DE),A
		INC	HL
		INC	DE
		DEC	C
		JR	Z,FOUTE
		LD	A,'.'
		LD	(DE),A
		INC	DE
		CALL	FOUTC
FOUTE		LD	A,'E'
		LD	(DE),A
		INC	DE
		LD	A,(FDEXP)
		OR	A
		JP	P,FOUTE1
		NEG
		LD	B,A
		LD	A,'-'
		LD	(DE),A
		INC	DE
		LD	A,B
FOUTE1		LD	B,'0'-1
FOUTE2		INC	B
		SUB	10
		JR	NC,FOUTE2
		ADD	A,10+'0'
		LD	C,A
		LD	A,B
		CP	'0'
		JR	Z,FOUTE3
		LD	(DE),A
		INC	DE
FOUTE3		LD	A,C
		LD	(DE),A
		INC	DE
		JR	FOUTZ
FOUTP		LD	B,A		;0 to 6: that many and one before the point
		INC	B
FOUTP1		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		LD	A,C
		OR	A
		JR	Z,FOUTP2
		DEC	C
FOUTP2		DJNZ	FOUTP1
		LD	A,C
		OR	A
		JR	Z,FOUTZ
		LD	A,'.'
		LD	(DE),A
		INC	DE
		CALL	FOUTC
		JR	FOUTZ
FOUTS		NEG			;-1 to -3: 0.00ddd
		LD	B,A
		LD	A,'0'
		LD	(DE),A
		INC	DE
		LD	A,'.'
		LD	(DE),A
		INC	DE
		DEC	B
		JR	Z,FOUTS2
FOUTS1		LD	A,'0'
		LD	(DE),A
		INC	DE
		DJNZ	FOUTS1
FOUTS2		CALL	FOUTC
FOUTZ		XOR	A
		LD	(DE),A
		RET
FOUTC		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DEC	C
		JR	NZ,FOUTC
		RET

; HL = 10 to the FND, a real.
FP10N		LD	A,(FND)
		ADD	A,A
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,F_P10
		ADD	HL,DE
		RET

; FDIG = the ten digits of FA's mantissa, a 32-bit whole number.
FDIGS		LD	HL,FPW10
		LD	DE,FDIG
		LD	B,10
FDIGS1		LD	C,'0'-1
FDIGS2		INC	C
		PUSH	HL
		PUSH	DE
		LD	DE,FA
		PUSH	BC
		LD	B,4
		OR	A
FDIGS3		LD	A,(DE)
		SBC	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	FDIGS3
		POP	BC
		POP	DE
		POP	HL
		JR	NC,FDIGS2
		PUSH	HL		;one too many: put it back
		PUSH	DE
		LD	DE,FA
		PUSH	BC
		LD	B,4
		OR	A
FDIGS4		LD	A,(DE)
		ADC	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	FDIGS4
		POP	BC
		POP	DE
		POP	HL
		LD	A,C
		LD	(DE),A
		INC	DE
		INC	HL
		INC	HL
		INC	HL
		INC	HL
		DJNZ	FDIGS1
		RET

;----------------------------------------------------------------------
; Decimal in.

; FA's mantissa, a 32-bit whole number, times ten.
FM10		LD	HL,FA
		LD	DE,FPR
		LD	BC,4
		LDIR
		CALL	FSHLA
		CALL	FSHLA
		LD	HL,FA
		LD	DE,FPR
		LD	B,4
		OR	A
FM101		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FM101
		JP	FSHLA

; FA = the number written at HL, ended by a 0: -ddd.dddE-dd, at most
; nine digits before the E.  The digits make a whole number, which is
; then multiplied or divided once by a power of ten.
FIN		XOR	A
		LD	(FFLG),A	;bit 0: past the point; bit 1: negative
		LD	(FDEXP),A	;the digits after the point
		PUSH	HL
		LD	HL,0
		LD	(FA),HL
		LD	(FA+2),HL
		POP	HL
		LD	A,(HL)
		CP	'-'
		JR	NZ,FIN1
		INC	HL
		LD	A,2
		LD	(FFLG),A
FIN1		LD	A,(HL)
		CP	'.'
		JR	NZ,FIN2
		LD	A,(FFLG)
		OR	1
		LD	(FFLG),A
		INC	HL
		JR	FIN1
FIN2		SUB	'0'
		JR	C,FIN5
		CP	10
		JR	NC,FIN5
		PUSH	HL
		PUSH	AF
		CALL	FM10
		POP	AF
		LD	HL,FA
		ADD	A,(HL)
		LD	(HL),A
		JR	NC,FIN3
		INC	HL
		INC	(HL)
		JR	NZ,FIN3
		INC	HL
		INC	(HL)
		JR	NZ,FIN3
		INC	HL
		INC	(HL)
FIN3		POP	HL
		LD	A,(FFLG)
		RRA
		JR	NC,FIN4
		LD	A,(FDEXP)
		INC	A
		LD	(FDEXP),A
FIN4		INC	HL
		JR	FIN1
FIN5		LD	B,0		;the exponent
		LD	A,(HL)
		CP	'E'
		JR	NZ,FIN8
		INC	HL
		LD	C,0
		LD	A,(HL)
		CP	'-'
		JR	NZ,FIN6
		INC	HL
		LD	C,1
FIN6		LD	A,(HL)
		SUB	'0'
		JR	C,FIN7
		CP	10
		JR	NC,FIN7
		LD	D,A
		LD	A,B
		ADD	A,A
		ADD	A,A
		ADD	A,B
		ADD	A,A
		ADD	A,D
		LD	B,A
		INC	HL
		JR	FIN6
FIN7		LD	A,C
		OR	A
		JR	Z,FIN8
		LD	A,B
		NEG
		LD	B,A
FIN8		LD	A,(FDEXP)
		LD	C,A
		LD	A,B
		SUB	C		;the power of ten to go by
		LD	(FDEXP),A
		OR	A
		JR	Z,FIN12
		LD	HL,FA		;the whole number, kept as it is
		LD	DE,FT3
		LD	BC,4
		LDIR
		LD	A,(FDEXP)
		OR	A
		JP	P,FIN9
		NEG
FIN9		LD	B,A
		PUSH	BC
		LD	HL,F_ONE
		CALL	FLDA
		POP	BC
FIN10		PUSH	BC
		LD	HL,F_TEN
		CALL	FMULM
		POP	BC
		DJNZ	FIN10
		LD	HL,FT1
		CALL	FSTA		;the power of ten
		LD	HL,FT3
		LD	DE,FA
		LD	BC,4
		LDIR
		CALL	FIN13
		LD	HL,FT1
		CALL	FLDB
		LD	A,(FDEXP)
		OR	A
		JP	M,FDIV
		JP	FMUL
FIN12		;no power of ten
FIN13		LD	A,(FFLG)
		AND	2
		RRCA
		RRCA
		LD	(FA+5),A
		JP	FFLT

;----------------------------------------------------------------------
; Constants.

F_ONE		DB	000H,000H,080H,03FH	;1
F_HALF		DB	000H,000H,000H,03FH
F_TEN		DB	000H,000H,020H,041H
F_1E6		DB	000H,024H,074H,049H
F_1E7		DB	080H,096H,018H,04BH
F_88		DB	000H,000H,0B0H,042H	;E to: past this is too big, or 0
F_LN2		DB	018H,072H,031H,03FH	;ln 2
F_RLN2		DB	03BH,0AAH,0B8H,03FH	;1 / ln 2
F_LN10		DB	08EH,05DH,013H,040H
F_RLN10		DB	0D9H,05BH,0DEH,03EH
F_PI		DB	0DBH,00FH,049H,040H
F_PIH		DB	0DBH,00FH,0C9H,03FH	;a right angle
F_PI6		DB	092H,00AH,006H,03FH
F_2PI		DB	083H,0F9H,022H,03FH	;2 / pi
F_RT3		DB	0D7H,0B3H,0DDH,03FH
F_T15		DB	0A3H,030H,089H,03EH	;tan 15 degrees
F_D2R		DB	035H,0FAH,08EH,03CH	;degrees to radians
F_R2D		DB	0E1H,02EH,065H,042H
; ln 2 and a right angle in two parts, the first exact in few bits, so
; that taking a multiple away loses nothing.
F_LN2A		DB	000H,080H,031H,03FH
		DB	083H,080H,05EH,0B9H
F_R90		DB	061H,00BH,036H,03CH
F_90A		DB	000H,000H,0B4H,042H
		DB	000H,000H,000H,000H
F_PIHA		DB	000H,000H,0C9H,03FH
		DB	022H,0AAH,0FDH,039H
; ln: 2z(1 + z2/3 + z4/5 ...), in z squared
P_LN		DB	5
		DB	039H,08EH,0E3H,03DH
		DB	025H,049H,012H,03EH
		DB	0CDH,0CCH,04CH,03EH
		DB	0ABH,0AAH,0AAH,03EH
		DB	000H,000H,080H,03FH
; e to the r, in r
P_EXP		DB	9
		DB	001H,00DH,0D0H,037H
		DB	001H,00DH,050H,039H
		DB	061H,00BH,0B6H,03AH
		DB	089H,088H,008H,03CH
		DB	0ABH,0AAH,02AH,03DH
		DB	0ABH,0AAH,02AH,03EH
		DB	000H,000H,000H,03FH
		DB	000H,000H,080H,03FH
		DB	000H,000H,080H,03FH
; sin r / r, in r squared
P_SIN		DB	5
		DB	01DH,0EFH,038H,036H
		DB	001H,00DH,050H,0B9H
		DB	089H,088H,008H,03CH
		DB	0ABH,0AAH,02AH,0BEH
		DB	000H,000H,080H,03FH
; cos r, in r squared
P_COS		DB	6
		DB	07EH,0F2H,093H,0B4H
		DB	001H,00DH,0D0H,037H
		DB	061H,00BH,0B6H,0BAH
		DB	0ABH,0AAH,02AH,03DH
		DB	000H,000H,000H,0BFH
		DB	000H,000H,080H,03FH
; atan x / x, in x squared
P_ATAN		DB	7
		DB	0D9H,089H,09DH,03DH
		DB	08CH,02EH,0BAH,0BDH
		DB	039H,08EH,0E3H,03DH
		DB	025H,049H,012H,0BEH
		DB	0CDH,0CCH,04CH,03EH
		DB	0ABH,0AAH,0AAH,0BEH
		DB	000H,000H,080H,03FH
; Powers of ten as reals, 1 to 10 000 000.
F_P10		DB	000H,000H,080H,03FH
		DB	000H,000H,020H,041H
		DB	000H,000H,0C8H,042H
		DB	000H,000H,07AH,044H
		DB	000H,040H,01CH,046H
		DB	000H,050H,0C3H,047H
		DB	000H,024H,074H,049H
		DB	080H,096H,018H,04BH
; Powers of ten, four bytes each, for the digits.
FPW10		DB	000H,0CAH,09AH,03BH
		DB	000H,0E1H,0F5H,005H
		DB	080H,096H,098H,000H
		DB	040H,042H,00FH,000H
		DB	0A0H,086H,001H,000H
		DB	010H,027H,000H,000H
		DB	0E8H,003H,000H,000H
		DB	064H,000H,000H,000H
		DB	00AH,000H,000H,000H
		DB	001H,000H,000H,000H
