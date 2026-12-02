;======================================================================
; real.asm - IEEE 754 double precision for the calculator
;
; A real in memory is its eight bytes, low byte first.  The work is done
; in two accumulators, FA and FB, eleven bytes each (FLEN):
;	+0..+7	the mantissa, low byte first, the leading 1 at the top
;		of +7: 64 bits, eleven more than a real keeps
;	+8, +9	the exponent as IEEE has it (1-2046); 0 is the number 0
;	+10	the sign: 0, or 80h
; FUNPA and FUNPB bring a real in, and FPACK rounds FA to one: to the
; nearest, and to the even one of two as near, so add, subtract,
; multiply and divide give what IEEE says they should.  The functions
; work in the accumulators' 64 bits throughout, their constants and the
; places they keep things (FT1-FT5) being accumulators too, and are
; rounded once, when FPACK stores what they made.
;
; A result too big, a divide by 0 or a bad argument sets FERR; nothing
; clears it but the caller.  Too small is 0.  Every routine may change
; every register but IX and IY, and none uses the alternate set.
;
; The file that includes this one defines:
;	FA FB FT1-FT5 (11 each), FPR (9), FE16 (2), FERR FSTK FCNT FSCF
;	FFLG FDEG FND FSGN FFE (1 each), FK FDEXP FDP (2 each), FDIG
;	(17), FDW (17)
;======================================================================

FLEN		EQU	11

;----------------------------------------------------------------------
; Load and store.

; FA, or FB, = the accumulator at HL.
FLDA		XOR	A
		LD	(FSTK),A
		LD	DE,FA
		JR	FCP
FLDB		LD	DE,FB
FCP		LD	BC,FLEN
		LDIR
		RET

; The accumulator at HL = FA.
FSTA		EX	DE,HL
		LD	HL,FA
		JR	FCP

; FA = FB, and FB = FA.
FCPBA		LD	HL,FB
		LD	DE,FA
		JR	FCP
FCPAB		LD	HL,FA
		LD	DE,FB
		JR	FCP

FSWAP		LD	HL,FA
		LD	DE,FB
		LD	B,FLEN
FSWAP1		LD	A,(DE)
		LD	C,(HL)
		LD	(HL),A
		LD	A,C
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	FSWAP1
		RET

; FA, or FB, = the real at HL, its eight bytes.
FUNPA		LD	DE,FA
		JR	FUNPK
FUNPB		LD	DE,FB
FUNPK		PUSH	DE
		XOR	A
		LD	(FSTK),A
		LD	(DE),A		;the fraction goes in a byte up, then three
		INC	DE		;bits more: eleven in all
		LD	BC,6
		LDIR
		LD	A,(HL)		;byte 6: the fraction's top four bits and
		LD	C,A		;the exponent's low four
		AND	0FH
		OR	10H		;the 1 that IEEE leaves out
		LD	(DE),A
		INC	DE
		INC	HL
		LD	B,(HL)		;byte 7: the sign and the exponent's top seven
		LD	A,C
		RRCA
		RRCA
		RRCA
		RRCA
		AND	0FH
		LD	C,A
		LD	A,B
		ADD	A,A
		ADD	A,A
		ADD	A,A
		ADD	A,A
		OR	C
		LD	C,A		;the exponent's low byte
		LD	(DE),A
		INC	DE
		LD	A,B
		RRCA
		RRCA
		RRCA
		RRCA
		AND	07H
		LD	(DE),A		;and its high
		INC	DE
		LD	L,A
		LD	A,B
		AND	80H
		LD	(DE),A
		LD	A,L
		POP	HL		;the accumulator
		LD	B,A
		OR	C
		JR	Z,FZH		;0, and the smallest numbers: 0
		LD	A,B
		CP	7
		JR	NZ,FUNPK1
		LD	A,C
		INC	A
		JR	NZ,FUNPK1
		LD	A,1		;an infinity or not a number
		LD	(FERR),A
		RET
FUNPK1		LD	C,3
FUNPK2		PUSH	HL
		LD	B,8
		OR	A
FUNPK3		RL	(HL)
		INC	HL
		DJNZ	FUNPK3
		POP	HL
		DEC	C
		JR	NZ,FUNPK2
		RET

; FA = 0; or the accumulator at HL.
FZERO		LD	HL,FA
FZH		LD	B,FLEN
FZH1		LD	(HL),0
		INC	HL
		DJNZ	FZH1
		RET

; The real at HL = FA, rounded to 53 bits: to the nearest, and when two
; are as near, to the even one.  FSTK says whether the last sum lost
; anything below FA's 64 bits.  FA is kept.
FPACK		LD	DE,(FA+8)
		LD	A,D
		OR	E
		JR	NZ,FPACK1
		LD	B,8
FPACK0		LD	(HL),0
		INC	HL
		DJNZ	FPACK0
		RET
FPACK1		PUSH	HL
		LD	HL,FA
		LD	DE,FPR
		LD	BC,8
		LDIR
		LD	A,(FSTK)
		LD	C,A		;what is below, other than a half
		LD	B,3		;down three: FPR+1 on is the 53 bits, and
FPACK2		PUSH	BC		;FPR the eight after them
		LD	HL,FPR+7
		LD	B,8
		OR	A
FPACK2A		RR	(HL)
		DEC	HL
		DJNZ	FPACK2A
		POP	BC
		JR	NC,FPACK3
		LD	C,1
FPACK3		DJNZ	FPACK2
		LD	A,(FPR)
		CP	80H
		JR	C,FPACK6	;under a half
		JR	NZ,FPACK4	;over
		LD	A,C		;a half: up if there is more below it,
		OR	A
		JR	NZ,FPACK4
		LD	A,(FPR+1)	;else to the even one
		RRA
		JR	NC,FPACK6
FPACK4		LD	HL,FPR+1
		LD	B,7
FPACK5		INC	(HL)
		JR	NZ,FPACK6
		INC	HL
		DJNZ	FPACK5
FPACK6		LD	DE,(FA+8)
		LD	A,(FPR+7)
		BIT	5,A		;1.111... became 10.000...
		JR	Z,FPACK7
		INC	DE
FPACK7		LD	HL,2046
		OR	A
		SBC	HL,DE
		JR	NC,FPACK8
		LD	A,1		;too big
		LD	(FERR),A
FPACK8		POP	HL
		PUSH	DE
		EX	DE,HL
		LD	HL,FPR+1
		LD	BC,6
		LDIR
		EX	DE,HL		;HL = the real's byte 6
		POP	BC		;the exponent
		LD	A,C
		ADD	A,A
		ADD	A,A
		ADD	A,A
		ADD	A,A
		LD	E,A
		LD	A,(FPR+7)
		AND	0FH
		OR	E
		LD	(HL),A
		INC	HL
		LD	A,C
		RRCA
		RRCA
		RRCA
		RRCA
		AND	0FH
		LD	E,A
		LD	A,B
		ADD	A,A
		ADD	A,A
		ADD	A,A
		ADD	A,A
		OR	E
		AND	7FH
		LD	E,A
		LD	A,(FA+10)
		OR	E
		LD	(HL),A
		RET

; FA = the single precision real at HL, its four bytes.
FUNPS		PUSH	HL
		CALL	FZERO
		POP	HL
		XOR	A
		LD	(FSTK),A
		LD	A,(HL)
		LD	(FA+5),A
		INC	HL
		LD	A,(HL)
		LD	(FA+6),A
		INC	HL
		LD	A,(HL)
		LD	C,A
		OR	80H
		LD	(FA+7),A
		INC	HL
		LD	A,(HL)
		LD	B,A
		RL	C		;the exponent's low bit
		RLA
		LD	E,A
		OR	A
		JP	Z,FZERO
		INC	A
		JR	NZ,FUNPS1
		LD	A,1		;an infinity or not a number
		LD	(FERR),A
		RET
FUNPS1		LD	A,B
		AND	80H
		LD	(FA+10),A
		LD	D,0
		LD	HL,1023-127
		ADD	HL,DE
		LD	(FA+8),HL
		RET

; The single at HL = FA, rounded to 24 bits as FPACK rounds.  Too big
; for a single sets FERR; too small is 0.  FA is kept.
FPACKS		PUSH	HL
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JR	Z,FPACKS0
		LD	DE,127-1023
		ADD	HL,DE
		BIT	7,H
		JR	NZ,FPACKS0	;too small
		LD	A,H
		OR	L
		JR	NZ,FPACKS1
FPACKS0		POP	HL
		XOR	A
		LD	B,4
FPACKSZ		LD	(HL),A
		INC	HL
		DJNZ	FPACKSZ
		RET
FPACKS1		LD	(FE16),HL
		LD	HL,FA		;what is below the 24 bits and the eight
		LD	B,4		;after them
		LD	A,(FSTK)
FPACKS2		OR	(HL)
		INC	HL
		DJNZ	FPACKS2
		LD	C,A
		LD	A,(HL)		;those eight
		LD	HL,(FA+5)
		LD	DE,(FA+7)	;E = the top byte
		CP	80H
		JR	C,FPACKS5
		JR	NZ,FPACKS3
		LD	A,C
		OR	A
		JR	NZ,FPACKS3
		BIT	0,L
		JR	Z,FPACKS5
FPACKS3		INC	HL
		LD	A,H
		OR	L
		JR	NZ,FPACKS5
		INC	E
		JR	NZ,FPACKS5
		LD	E,80H
		PUSH	HL
		LD	HL,(FE16)
		INC	HL
		LD	(FE16),HL
		POP	HL
FPACKS5		LD	B,E		;B, H, L = the 24 bits
		LD	DE,(FE16)
		LD	A,D
		OR	A
		JR	NZ,FPACKS6
		LD	A,E
		INC	A
		JR	NZ,FPACKS7
FPACKS6		LD	A,1		;too big
		LD	(FERR),A
FPACKS7		LD	A,E		;the exponent
		EX	DE,HL
		POP	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		INC	HL
		SRL	A
		LD	C,A
		LD	A,B
		RLA			;the exponent's low bit in, the 1 out
		RRCA
		LD	(HL),A
		INC	HL
		LD	A,(FA+10)
		OR	C
		LD	(HL),A
		RET

; FA's mantissa one place right, or left.  B and C are kept.  CY is the
; bit that went.
FSHRA		LD	HL,FA+7
		SRL	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
		DEC	HL
		RR	(HL)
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
; Add and subtract.

; FA = FA - FB.  FB is changed.
FSUB		LD	HL,FB+10
		LD	A,(HL)
		XOR	80H
		LD	(HL),A
; FA = FA + FB.  FB is changed.
FADD		XOR	A
		LD	(FSTK),A
		LD	HL,(FB+8)
		LD	A,H
		OR	L
		RET	Z
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JP	Z,FCPBA
		LD	DE,(FB+8)
		OR	A
		SBC	HL,DE
		JR	NC,FADD1
		CALL	FSWAP		;FA is to have the greater exponent
		LD	HL,(FA+8)
		LD	DE,(FB+8)
		OR	A
		SBC	HL,DE
FADD1		LD	C,0		;C: something slid out of FB
		LD	A,H		;HL: how far FB slides right to line up
		OR	A
		JR	NZ,FADD2
		LD	A,L
		OR	A
		JR	Z,FADD5
		CP	64
		JR	C,FADD3
FADD2		LD	HL,FB		;all of it: FB is less than a last place
		LD	B,8
FADD2A		LD	(HL),0
		INC	HL
		DJNZ	FADD2A
		LD	C,1
		JR	FADD5
FADD3		LD	B,A
FADD4		PUSH	BC
		LD	HL,FB+7
		LD	B,8
		OR	A
FADD4A		RR	(HL)
		DEC	HL
		DJNZ	FADD4A
		POP	BC
		JR	NC,FADD4B
		LD	C,1
FADD4B		DJNZ	FADD4
FADD5		LD	A,C
		LD	(FSTK),A
		LD	A,(FA+10)
		LD	HL,FB+10
		XOR	(HL)
		JR	NZ,FADD8
		LD	HL,FA		;the same sign: add
		LD	DE,FB
		LD	B,8
		OR	A
FADD6		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FADD6
		RET	NC
		LD	HL,FA+7		;one bit too many: right, exponent up
		LD	B,8
FADD7		RR	(HL)
		DEC	HL
		DJNZ	FADD7
		JR	NC,FADD7A
		LD	A,1
		LD	(FSTK),A
FADD7A		LD	HL,(FA+8)
		INC	HL
		LD	(FA+8),HL
		LD	DE,2047
		OR	A
		SBC	HL,DE
		RET	C
FOVER		LD	A,1
		LD	(FERR),A
		RET
FADD8		LD	A,C		;different signs: take away, and what slid
		RRA			;out is borrowed for, so that FA is the
		LD	DE,FA		;answer cut short, with more below it
		LD	HL,FB
		LD	B,8
FADD9		LD	A,(DE)
		SBC	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	FADD9
		JR	NC,FNORM
		LD	HL,FA		;FB was the greater: the other sign
		LD	B,8
		OR	A
FADD10		LD	A,0
		SBC	A,(HL)
		LD	(HL),A
		INC	HL
		DJNZ	FADD10
		LD	A,(FA+10)
		XOR	80H
		LD	(FA+10),A
; Bring FA's leading 1 to the top.
FNORM		LD	HL,FA
		LD	B,8
		XOR	A
FNORM0		OR	(HL)
		INC	HL
		DJNZ	FNORM0
		JP	Z,FZERO
		LD	C,0		;how far it goes
FNORM1		LD	A,(FA+7)
		OR	A
		JR	NZ,FNORM2
		LD	HL,FA+6		;a byte at a time
		LD	DE,FA+7
		PUSH	BC
		LD	BC,7
		LDDR
		POP	BC
		XOR	A
		LD	(FA),A
		LD	A,C
		ADD	A,8
		LD	C,A
		JR	FNORM1
FNORM2		JP	M,FNORM4
FNORM3		CALL	FSHLA
		INC	C
		LD	A,(FA+7)
		OR	A
		JP	P,FNORM3
FNORM4		LD	HL,(FA+8)
		LD	B,0
		OR	A
		SBC	HL,BC
		JP	C,FZERO
		JP	Z,FZERO
		LD	(FA+8),HL
		RET

;----------------------------------------------------------------------
; Multiply and divide.

; FA's sign = the two signs together.
FSIGNS		LD	HL,FA+10
		LD	A,(FB+10)
		XOR	(HL)
		LD	(HL),A
		RET

; FA's exponent = FE16, if it is one.
FSETE		LD	HL,(FE16)
		BIT	7,H
		JP	NZ,FZERO
		LD	A,H
		OR	L
		JP	Z,FZERO
		LD	DE,2047
		OR	A
		SBC	HL,DE
		JP	NC,FOVER
		ADD	HL,DE
		LD	(FA+8),HL
		RET

; FA = FA x FB.  FB is kept.  A byte of FB at a time, lowest first: for
; each of its bits FA is added in or not, and the product goes down a
; place.
FMUL		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		LD	DE,(FB+8)
		LD	A,D
		OR	E
		JP	Z,FZERO
		ADD	HL,DE
		LD	DE,-1022
		ADD	HL,DE
		LD	(FE16),HL
		CALL	FSIGNS
		LD	HL,FPR
		LD	B,8
		XOR	A
FMUL0		LD	(HL),A
		INC	HL
		DJNZ	FMUL0
		LD	(FSTK),A
		LD	HL,FB
		LD	A,8
FMUL1		LD	(FCNT),A
		LD	A,(HL)
		INC	HL
		PUSH	HL
		OR	A
		JR	NZ,FMUL3
		LD	HL,FSTK		;a byte of 0s: down eight at once
		LD	A,(FPR)
		OR	(HL)
		LD	(HL),A
		LD	HL,FPR+1
		LD	DE,FPR
		LD	BC,7
		LDIR
		XOR	A
		LD	(DE),A
		JR	FMUL8
FMUL3		LD	C,A
		LD	B,8
FMUL4		SRL	C
		PUSH	BC
		JR	NC,FMUL6
		LD	HL,FPR
		LD	DE,FA
		LD	B,8
		OR	A
FMUL5		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FMUL5
FMUL6		LD	HL,FPR+7	;halve it, the carry coming in
		LD	B,8
FMUL7		RR	(HL)
		DEC	HL
		DJNZ	FMUL7
		JR	NC,FMUL7A
		LD	A,1
		LD	(FSTK),A
FMUL7A		POP	BC
		DJNZ	FMUL4
FMUL8		POP	HL
		LD	A,(FCNT)
		DEC	A
		JR	NZ,FMUL1
		LD	HL,FPR
		LD	DE,FA
		LD	BC,8
		LDIR
		LD	A,(FA+7)
		OR	A
		JP	M,FSETE
		CALL	FSHLA		;the product was under 2
		LD	HL,(FE16)
		DEC	HL
		LD	(FE16),HL
		JP	FSETE

; FA = FA / FB.  FB is kept.
FDIV		LD	DE,(FB+8)
		LD	A,D
		OR	E
		JP	Z,FOVER
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		OR	A
		SBC	HL,DE
		LD	DE,1023
		ADD	HL,DE
		LD	(FE16),HL
		CALL	FSIGNS
		LD	HL,FA		;what is left to divide, nine bytes
		LD	DE,FPR
		LD	BC,8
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
FDIV1		LD	C,64
FDIV2		CALL	FDSUB
		JR	NC,FDIV3
		CALL	FDADD		;too much: put it back
		SCF
FDIV3		CCF			;the quotient's next bit
		LD	HL,FA
		LD	B,8
FDIV4		RL	(HL)
		INC	HL
		DJNZ	FDIV4
		CALL	FDSHL
		DEC	C
		JR	NZ,FDIV2
		LD	HL,FPR		;anything left over is below the 64 bits
		LD	B,9
		XOR	A
FDIV5		OR	(HL)
		INC	HL
		DJNZ	FDIV5
		LD	(FSTK),A
		JP	FSETE

FDSUB		LD	HL,FPR
		LD	DE,FB
		LD	B,8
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
		LD	B,8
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
		LD	B,9
		OR	A
FDSHL1		RL	(HL)
		INC	HL
		DJNZ	FDSHL1
		RET

;----------------------------------------------------------------------
; Compare, whole parts and whole numbers.

; FA against FB without their signs: Z when equal, CY when FA is less.
FCMPM		LD	DE,FA+9
		LD	HL,FB+9
		LD	B,10
FCMPM1		LD	A,(DE)
		CP	(HL)
		RET	NZ
		DEC	HL
		DEC	DE
		DJNZ	FCMPM1
		RET

; FA against FB: Z when equal, CY when FA is less.
FCMP		LD	A,(FA+10)
		LD	HL,FB+10
		XOR	(HL)
		JR	Z,FCMP1
		LD	A,(FA+10)	;different signs: the negative is less
		RLA
		LD	A,1
		INC	A		;NZ, and the carry kept
		RET
FCMP1		CALL	FCMPM
		RET	Z
		PUSH	AF
		LD	A,(FA+10)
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
FINT		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		LD	DE,-1023
		ADD	HL,DE
		JP	NC,FZERO	;under 1
		LD	A,H
		OR	A
		RET	NZ
		LD	A,63
		SUB	L
		RET	C
		RET	Z
		LD	C,A		;that many bits below the point go
		LD	HL,FA
FINT1		LD	A,C
		SUB	8
		JR	C,FINT2
		LD	C,A
		LD	(HL),0
		INC	HL
		JR	FINT1
FINT2		LD	A,C
		OR	A
		RET	Z
		LD	B,A
		LD	A,0FFH
FINT3		ADD	A,A
		DJNZ	FINT3
		AND	(HL)
		LD	(HL),A
		RET

; FA's mantissa = its whole part as a 64-bit number; CY if it is too
; big.  The exponent and sign are left.
FFIX		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		LD	DE,-1023
		ADD	HL,DE
		JR	C,FFIX1
		LD	HL,FA		;under 1
		LD	B,8
		XOR	A
FFIX0		LD	(HL),A
		INC	HL
		DJNZ	FFIX0
		RET
FFIX1		LD	A,H
		OR	A
		SCF
		RET	NZ
		LD	A,63
		SUB	L
		RET	C
		RET	Z
		LD	C,A
FFIX2		LD	A,C
		SUB	8
		JR	C,FFIX3
		LD	C,A
		PUSH	BC
		LD	HL,FA+1		;a byte at a time
		LD	DE,FA
		LD	BC,7
		LDIR
		XOR	A
		LD	(DE),A
		POP	BC
		JR	FFIX2
FFIX3		LD	A,C
		OR	A
		RET	Z
		LD	B,A
FFIX4		CALL	FSHRA
		DJNZ	FFIX4
		OR	A
		RET

; Z when FA's mantissa, a whole number, fits in sixteen bits.
FHIZ		LD	HL,FA+2
		LD	B,6
		XOR	A
FHIZ1		OR	(HL)
		INC	HL
		DJNZ	FHIZ1
		RET

; FA = HL, a whole number without a sign.
FLT16		PUSH	HL
		CALL	FZERO
		POP	HL
		LD	(FA),HL
; FA = its mantissa read as a 64-bit whole number; the sign is as set.
FFLT		LD	HL,1023+63
		LD	(FA+8),HL
		XOR	A
		LD	(FSTK),A
		JP	FNORM

; FA = HL, a whole number with a sign.
FLTS16		BIT	7,H
		JR	Z,FLT16
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
		CALL	FLT16
		LD	A,80H
		LD	(FA+10),A
		RET

;----------------------------------------------------------------------
; Little things for the functions.

; FA = FA with the accumulator at HL: added, taken away, times, divided
; by.
FADDM		CALL	FLDB
		JP	FADD
FSUBM		CALL	FLDB
		JP	FSUB
FMULM		CALL	FLDB
		JP	FMUL
FDIVM		CALL	FLDB
		JP	FDIV

FNEG		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		LD	A,(FA+10)
		XOR	80H
		LD	(FA+10),A
		RET

; FA doubled, and halved.
FDBL		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		INC	HL
		LD	(FA+8),HL
		RET
FHALVE		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		DEC	HL
		LD	(FA+8),HL
		RET

; A polynomial at HL (how many, then the numbers, the highest power's
; first), in the number at FT2.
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
FPOLY2		LD	DE,FLEN
		ADD	HL,DE
		DJNZ	FPOLY1
		RET

; FA = FT1 less FT3 times the two numbers at HL, one after the other.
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
		LD	DE,FLEN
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
		LD	A,(FA+10)
		LD	(FB+10),A
		CALL	FADD
		CALL	FINT
		LD	HL,FT3
		JP	FSTA

;----------------------------------------------------------------------
; Roots, logs and powers.

; FA = its square root, by Newton's rule from half the exponent.
FSQRT		LD	HL,(FA+8)
		LD	A,H
		OR	L
		RET	Z
		LD	A,(FA+10)
		OR	A
		JP	NZ,FOVER
		LD	HL,FT1
		CALL	FSTA
		LD	HL,(FA+8)
		LD	DE,-1023
		ADD	HL,DE
		SRA	H
		RR	L
		LD	DE,1023
		ADD	HL,DE
		LD	(FA+8),HL
		LD	B,7
FSQRT1		PUSH	BC
		LD	HL,FT3
		CALL	FSTA
		CALL	FCPAB
		LD	HL,FT1
		CALL	FLDA
		CALL	FDIV
		LD	HL,FT3
		CALL	FADDM
		CALL	FHALVE
		POP	BC
		DJNZ	FSQRT1
		RET

; FA = ln FA.  x is m times 2 to the k, m about 1; z = (m-1)/(m+1);
; ln m = 2z(1 + z2/3 + z4/5 + ...).
FLN		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JP	Z,FOVER
		LD	A,(FA+10)
		OR	A
		JP	NZ,FOVER
		LD	DE,-1023
		ADD	HL,DE
		LD	(FK),HL
		LD	HL,1023
		LD	(FA+8),HL
		LD	HL,(FA+6)
		LD	DE,0B505H	;root 2 or more: halve it
		OR	A
		SBC	HL,DE
		JR	C,FLN1
		LD	HL,1022
		LD	(FA+8),HL
		LD	HL,(FK)
		INC	HL
		LD	(FK),HL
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
		CALL	FDBL
		LD	HL,FT1
		CALL	FSTA
		LD	HL,(FK)
		CALL	FLTS16
		LD	HL,F_LN2
		CALL	FMULM
		LD	HL,FT1
		JP	FADDM

; FA = e to the FA.  x = k ln 2 + r; e to the r by its series; then the
; exponent goes up by k.
FEXP		LD	HL,FT1
		CALL	FSTA
		LD	HL,F_EMAX
		CALL	FLDB
		CALL	FCMPM
		JR	C,FEXP1
		LD	A,(FA+10)
		OR	A
		JP	Z,FOVER
		JP	FZERO
FEXP1		LD	HL,F_RLN2
		CALL	FMULM
		CALL	FNEAR
		CALL	FFIX
		LD	HL,(FA)
		LD	A,(FA+10)
		OR	A
		JR	Z,FEXP2
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
FEXP2		LD	(FK),HL
		LD	HL,F_LN2A
		CALL	FRANGE
		LD	HL,FT2
		CALL	FSTA
		LD	HL,P_EXP
		CALL	FPOLY
		LD	HL,(FA+8)
		LD	DE,(FK)
		ADD	HL,DE
		LD	(FE16),HL
		JP	FSETE

; FA = log to base 10, and 10 to the FA.
FLOG		CALL	FLN
		LD	HL,F_RLN10
		JP	FMULM
; 10 to the x: e to (what is left of x after its nearest whole number,
; times ln 10), then up or down by that whole power of ten.
FALOG		LD	HL,FT1
		CALL	FSTA
		CALL	FNEAR
		CALL	FFIX
		JR	C,FALOG1
		CALL	FHIZ
		JR	NZ,FALOG1
		LD	HL,(FA)
		LD	A,H
		CP	2
		JR	C,FALOG2
FALOG1		LD	A,(FA+10)
		OR	A
		JP	Z,FOVER
		JP	FZERO
FALOG2		LD	A,(FA+10)
		OR	A
		JR	Z,FALOG3
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
FALOG3		PUSH	HL
		LD	HL,FT3
		CALL	FLDB
		LD	HL,FT1
		CALL	FLDA
		CALL	FSUB
		LD	HL,F_LN10
		CALL	FMULM
		CALL	FEXP
		POP	HL
		JP	FS10

; FA = FA to the power FB.
; A whole power up to 255 is made by squaring and multiplying, so 2 to
; the 10 is 1024 exactly and a negative number can be raised; any other
; is e to the (x ln y).  A big answer is good to a last place or two:
; what is lost in the 64 bits grows with the power.
FPOW		LD	HL,FT4
		CALL	FSTA
		CALL	FCPBA
		LD	HL,FT5
		CALL	FSTA
		CALL	FINT
		LD	HL,FT5
		CALL	FLDB
		CALL	FCMPM
		JP	NZ,FPOW2
		CALL	FFIX
		JP	C,FPOW2
		CALL	FHIZ
		JP	NZ,FPOW2
		LD	HL,(FA)
		LD	(FK),HL
		LD	HL,FT4		;ten to it: by the powers of ten kept
		CALL	FLDA
		LD	HL,F_TEN
		CALL	FLDB
		CALL	FCMP
		JR	NZ,FPOWH
		LD	HL,F_ONE
		CALL	FLDA
		LD	HL,(FK)
		LD	A,(FT5+10)
		OR	A
		JP	Z,FS10
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
		JP	FS10
FPOWH		LD	A,(FK+1)	;over 255: the long way
		OR	A
		JP	NZ,FPOW2
		LD	HL,F_ONE
		CALL	FLDA
		LD	HL,FT1		;the answer so far
		CALL	FSTA
FPOWI		LD	A,(FK)
		OR	A
		JR	Z,FPOWJ
		SRL	A
		LD	(FK),A
		JR	NC,FPOWK
		LD	HL,FT1
		CALL	FLDA
		LD	HL,FT4
		CALL	FMULM
		LD	HL,FT1
		CALL	FSTA
FPOWK		LD	A,(FK)
		OR	A
		JR	Z,FPOWJ
		LD	HL,FT4		;the next square
		CALL	FLDA
		CALL	FCPAB
		CALL	FMUL
		LD	HL,FT4
		CALL	FSTA
		JR	FPOWI
FPOWJ		LD	HL,FT1
		CALL	FLDA
		LD	A,(FT5+10)
		OR	A
		RET	Z
		CALL	FCPAB		;a negative power: 1 over it
		LD	HL,F_ONE
		CALL	FLDA
		JP	FDIV
FPOW2		LD	HL,FT4
		CALL	FLDA
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JR	NZ,FPOW1
		LD	A,(FT5+10)	;0 to the x
		OR	A
		JP	NZ,FOVER
		RET
FPOW1		CALL	FLN
		LD	HL,FT5
		CALL	FMULM
		JP	FEXP

; FA = FA factorial: a whole number from 0 to 170.
FFACT		LD	HL,FT1
		CALL	FSTA
		CALL	FINT
		LD	HL,FT1
		CALL	FLDB
		CALL	FCMP
		JP	NZ,FOVER
		LD	A,(FA+10)
		OR	A
		JP	NZ,FOVER
		CALL	FFIX
		JP	C,FOVER
		CALL	FHIZ
		JP	NZ,FOVER
		LD	A,(FA+1)
		OR	A
		JP	NZ,FOVER
		LD	A,(FA)
		CP	171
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
		CALL	FHIZ
		JP	NZ,FOVER
		LD	A,(FA)
		LD	B,A
		LD	A,(FA+10)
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
		LD	HL,FT5
		JP	FDIVM

; FA = the angle whose tangent is FA.  Over 1: a right angle less the
; angle of 1/x.  Over tan 15: 30 degrees more than the angle of
; (x root 3 - 1)/(x + root 3).  Then the series.
FATAN		LD	A,(FA+10)
		AND	80H
		LD	(FFLG),A
		XOR	A
		LD	(FA+10),A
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
		LD	A,(FA+10)
		OR	A
		JP	NZ,FOVER	;outside -1 to 1
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JR	NZ,FASIN1
		LD	HL,F_PIH	;1 or -1: a right angle
		CALL	FLDA
		LD	A,(FT4+10)
		LD	(FA+10),A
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
; Powers of ten.

; FA = FA times ten to the HL, a whole number with a sign: by the powers
; 1, 2, 4 ... 256 that make it up, multiplying to go up and dividing to
; go down.
FS10		LD	A,H
		AND	80H
		LD	(FSCF),A
		JR	Z,FS10A
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
FS10A		LD	A,H
		CP	2
		JR	C,FS10B
		LD	A,(FSCF)	;past any real
		OR	A
		JP	Z,FOVER
		JP	FZERO
FS10B		LD	DE,X_P10
FS10C		LD	A,H
		OR	L
		RET	Z
		SRL	H
		RR	L
		JR	NC,FS10F
		PUSH	HL
		PUSH	DE
		EX	DE,HL
		CALL	FLDB
		LD	A,(FSCF)
		OR	A
		JR	NZ,FS10D
		CALL	FMUL
		JR	FS10E
FS10D		CALL	FDIV
FS10E		POP	DE
		POP	HL
FS10F		EX	DE,HL
		LD	BC,FLEN
		ADD	HL,BC
		EX	DE,HL
		JR	FS10C

;----------------------------------------------------------------------
; Decimal out.

; FA in decimal at DE, ended by a 0: sixteen digits at most, the 0s at
; the end dropped.  From 0.001 up to sixteen digits before the point it
; is written out; outside that as d.dddEnnn.  FA is lost.
FOUT		LD	A,16
; The same rounded to A digits, 1 to 16.
FOUTN		PUSH	AF
		PUSH	DE
		CALL	FDEC
		POP	DE
		POP	AF
		JP	FFMT

; FA's sixteen digits: FDP = where they are, FDEXP = the first one's
; power of ten, FSGN = '-' or 0.  FA is lost.  FFMT writes them out, as
; often as it is asked.
FDEC		XOR	A
		LD	(FSGN),A
		LD	HL,(FA+8)
		LD	A,H
		OR	L
		JR	NZ,FDEC1
		LD	HL,FDIG		;0: sixteen of them
		LD	(FDP),HL
		LD	B,16
FDEC0		LD	(HL),'0'
		INC	HL
		DJNZ	FDEC0
		LD	HL,0
		LD	(FDEXP),HL
		RET
FDEC1		LD	A,(FA+10)
		OR	A
		JR	Z,FDEC2
		LD	A,'-'
		LD	(FSGN),A
		XOR	A
		LD	(FA+10),A
FDEC2		LD	DE,-1023	;about how many tens: 77/256 of the twos
		ADD	HL,DE
		LD	A,H
		AND	80H
		LD	C,A
		JR	Z,FDEC2A
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
FDEC2A		PUSH	BC
		LD	D,H
		LD	E,L
		ADD	HL,HL
		ADD	HL,HL
		LD	B,H
		LD	C,L
		ADD	HL,HL
		ADD	HL,BC
		ADD	HL,DE		;13 times
		EX	DE,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,DE		;77 times, the carry its seventeenth bit
		LD	L,H
		LD	H,0
		RL	H
		POP	BC
		LD	A,C
		OR	A
		JR	Z,FDEC2B
		LD	A,H		;a power under 0: one further down
		CPL
		LD	H,A
		LD	A,L
		CPL
		LD	L,A
FDEC2B		LD	(FDEXP),HL
		EX	DE,HL
		LD	HL,15
		OR	A
		SBC	HL,DE
		CALL	FS10		;to sixteen digits before the point,
FDEC3		LD	HL,X_1E16	;or one out either way
		CALL	FLDB
		CALL	FCMPM
		JR	C,FDEC4
		LD	HL,F_TEN
		CALL	FDIVM
		LD	HL,(FDEXP)
		INC	HL
		LD	(FDEXP),HL
		JR	FDEC3
FDEC4		LD	HL,X_1E15
		CALL	FLDB
		CALL	FCMPM
		JR	NC,FDEC5
		LD	HL,F_TEN
		CALL	FMULM
		LD	HL,(FDEXP)
		DEC	HL
		LD	(FDEXP),HL
		JR	FDEC4
FDEC5		LD	HL,F_HALF
		CALL	FADDM
		CALL	FFIX
		CALL	FDIGS
		LD	HL,FDIG
		LD	A,(HL)
		CP	'0'
		JR	NZ,FDEC6
		INC	HL
		JR	FDEC7
FDEC6		LD	DE,(FDEXP)	;it rounded up to seventeen
		INC	DE
		LD	(FDEXP),DE
FDEC7		LD	(FDP),HL
		RET

; The digits FDEC found, at DE, ended by a 0, rounded to A of them, 1 to
; 16.  They are rounded as decimal digits, so that fewer agree with
; more: 1.4999 is 1.5 at two, and 1 at one.  With 80h added to A the
; number is written d.dddEnnn whatever its size.
FFMT		LD	B,A
		AND	80H
		LD	(FFE),A
		LD	A,B
		AND	7FH
		LD	(FND),A
		PUSH	DE
		LD	HL,(FDP)
		LD	DE,FDW+1
		LD	BC,16
		LDIR
		LD	A,'0'		;a place for one more in front
		LD	(FDW),A
		LD	HL,(FDEXP)
		LD	(FE16),HL
		LD	A,(FND)
		CP	16
		JR	NC,FFMT4
		LD	E,A
		LD	D,0
		LD	HL,FDW+1
		ADD	HL,DE		;the first digit to go
		LD	A,(HL)
		CP	'5'
		PUSH	AF
		LD	A,16
		SUB	E
		LD	B,A
FFMT1		LD	(HL),'0'
		INC	HL
		DJNZ	FFMT1
		POP	AF
		JR	C,FFMT4
		LD	HL,FDW
		ADD	HL,DE		;the last one kept: up one
FFMT2		INC	(HL)
		LD	A,(HL)
		CP	'9'+1
		JR	C,FFMT4
		LD	(HL),'0'
		DEC	HL
		JR	FFMT2
FFMT4		LD	HL,FDW
		LD	A,(HL)
		CP	'0'
		JR	NZ,FFMT5
		INC	HL
		JR	FFMT6
FFMT5		LD	DE,(FE16)	;9.99 became 10.0
		INC	DE
		LD	(FE16),DE
FFMT6		LD	(FK),HL		;the digits
		LD	A,(FND)
		LD	C,A		;how many, without the 0s at the end
		DEC	A
		LD	E,A
		LD	D,0
		ADD	HL,DE
FFMT7		LD	A,C
		DEC	A
		JR	Z,FFMT8
		LD	A,(HL)
		CP	'0'
		JR	NZ,FFMT8
		DEC	HL
		DEC	C
		JR	FFMT7
FFMT8		POP	DE
		LD	A,(FSGN)
		OR	A
		JR	Z,FFMT9
		LD	(DE),A
		INC	DE
FFMT9		LD	A,(FFE)
		OR	A
		JR	NZ,FFMTE
		LD	HL,(FE16)	;the first digit's power of ten
		LD	A,H
		OR	A
		JR	NZ,FFMT10
		LD	A,L
		CP	16
		JR	C,FFMTP
		JR	FFMTE
FFMT10		INC	A
		JR	NZ,FFMTE
		LD	A,L
		CP	0FDH
		JR	NC,FFMTS
FFMTE		LD	HL,(FK)		;d.dddEnnn
		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DEC	C
		JR	Z,FFMTE1
		LD	A,'.'
		LD	(DE),A
		INC	DE
		CALL	FOUTC
FFMTE1		LD	A,'E'
		LD	(DE),A
		INC	DE
		LD	HL,(FE16)
		BIT	7,H
		JR	Z,FFMTE2
		LD	A,'-'
		LD	(DE),A
		INC	DE
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
FFMTE2		LD	BC,-100
		LD	A,'0'-1
FFMTE3		INC	A
		ADD	HL,BC
		JR	C,FFMTE3
		SBC	HL,BC
		LD	B,A		;the hundreds
		CP	'0'
		JR	Z,FFMTE4
		LD	(DE),A
		INC	DE
FFMTE4		LD	A,L
		LD	C,'0'-1
FFMTE5		INC	C
		SUB	10
		JR	NC,FFMTE5
		ADD	A,10+'0'
		LD	L,A		;the ones
		LD	A,C
		CP	'0'
		JR	NZ,FFMTE6
		LD	A,B
		CP	'0'
		JR	Z,FFMTE7
		LD	A,C
FFMTE6		LD	(DE),A
		INC	DE
FFMTE7		LD	A,L
		LD	(DE),A
		INC	DE
		JR	FOUTZ
FFMTP		LD	B,L		;0 to 15: that many and one before the point
		INC	B
		LD	HL,(FK)
FFMTP1		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		LD	A,C
		OR	A
		JR	Z,FFMTP2
		DEC	C
FFMTP2		DJNZ	FFMTP1
		LD	A,C
		OR	A
		JR	Z,FOUTZ
		LD	A,'.'
		LD	(DE),A
		INC	DE
		CALL	FOUTC
		JR	FOUTZ
FFMTS		NEG			;-1 to -3: 0.00ddd
		LD	B,A
		LD	A,'0'
		LD	(DE),A
		INC	DE
		LD	A,'.'
		LD	(DE),A
		INC	DE
		LD	HL,(FK)
		DEC	B
		JR	Z,FFMTS2
FFMTS1		LD	A,'0'
		LD	(DE),A
		INC	DE
		DJNZ	FFMTS1
FFMTS2		CALL	FOUTC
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

; FDIG = the seventeen digits of FA's mantissa, a whole number under
; ten to the seventeen.
FDIGS		LD	HL,FPW10
		LD	DE,FDIG
		LD	B,17
FDIGS1		LD	C,'0'-1
FDIGS2		INC	C
		PUSH	HL
		PUSH	DE
		PUSH	BC
		LD	DE,FA
		LD	B,8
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
		PUSH	BC
		LD	DE,FA
		LD	B,8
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
		LD	A,8
		ADD	A,L
		LD	L,A
		JR	NC,FDIGS5
		INC	H
FDIGS5		DJNZ	FDIGS1
		RET

;----------------------------------------------------------------------
; Decimal in.

; FA's mantissa, a 64-bit whole number, times ten.
FM10		LD	HL,FA
		LD	DE,FPR
		LD	BC,8
		LDIR
		CALL	FSHLA
		CALL	FSHLA
		LD	HL,FA
		LD	DE,FPR
		LD	B,8
		OR	A
FM101		LD	A,(DE)
		ADC	A,(HL)
		LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	FM101
		JP	FSHLA

; FA = the number written at HL, ended by a 0: -ddd.dddE-ddd, at most
; nineteen digits before the E.  The digits make a whole number, which
; then goes up or down by a power of ten.
FIN		XOR	A
		LD	(FFLG),A	;bit 0: past the point; bit 1: negative
		LD	(FDEXP),A	;the digits after the point
		PUSH	HL
		CALL	FZERO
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
		LD	B,7
FIN2A		INC	HL
		INC	(HL)
		JR	NZ,FIN3
		DJNZ	FIN2A
FIN3		POP	HL
		LD	A,(FFLG)
		RRA
		JR	NC,FIN4
		LD	A,(FDEXP)
		INC	A
		LD	(FDEXP),A
FIN4		INC	HL
		JR	FIN1
FIN5		LD	DE,0		;the exponent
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
		PUSH	HL
		LD	H,D
		LD	L,E
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,DE
		ADD	HL,HL
		LD	E,A
		LD	D,0
		ADD	HL,DE
		EX	DE,HL
		POP	HL
		INC	HL
		JR	FIN6
FIN7		LD	A,C
		OR	A
		JR	Z,FIN8
		XOR	A
		SUB	E
		LD	E,A
		SBC	A,A
		SUB	D
		LD	D,A
FIN8		LD	A,(FDEXP)
		LD	L,A
		LD	H,0
		EX	DE,HL
		OR	A
		SBC	HL,DE		;the power of ten to go by
		PUSH	HL
		LD	A,(FFLG)
		AND	2
		RRCA
		RRCA
		LD	(FA+10),A
		CALL	FFLT
		POP	HL
		LD	A,H
		OR	L
		RET	Z
		JP	FS10

;----------------------------------------------------------------------
; Constants.  consts.py (test/) prints these.

F_ONE		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H	;1
F_HALF		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FEH,003H,000H
F_TEN		DB	000H,000H,000H,000H,000H,000H,000H,0A0H,002H,004H,000H
F_1E6		DB	000H,000H,000H,000H,000H,000H,024H,0F4H,012H,004H,000H
F_EMAX		DB	0ACH,079H,0CFH,0D1H,0F7H,017H,072H,0B1H,008H,004H,000H	;E to: past this is too big, or 0
F_LN2		DB	0ACH,079H,0CFH,0D1H,0F7H,017H,072H,0B1H,0FEH,003H,000H	;ln 2
F_RLN2		DB	0BCH,0F0H,017H,05CH,029H,03BH,0AAH,0B8H,0FFH,003H,000H	;1 / ln 2
F_LN10		DB	017H,0ACH,0A8H,0AAH,0DDH,08DH,05DH,093H,000H,004H,000H
F_RLN10		DB	095H,071H,028H,037H,0A9H,0D8H,05BH,0DEH,0FDH,003H,000H
F_PI		DB	035H,0C2H,068H,021H,0A2H,0DAH,00FH,0C9H,000H,004H,000H
F_PIH		DB	035H,0C2H,068H,021H,0A2H,0DAH,00FH,0C9H,0FFH,003H,000H	;a right angle
F_PI6		DB	023H,02CH,09BH,06BH,0C1H,091H,00AH,086H,0FEH,003H,000H
F_2PI		DB	02AH,015H,044H,04EH,06EH,083H,0F9H,0A2H,0FEH,003H,000H	;2 / pi
F_RT3		DB	09EH,053H,065H,0C2H,042H,0D7H,0B3H,0DDH,0FFH,003H,000H
F_T15		DB	08AH,0B1H,06AH,0F6H,0F4H,0A2H,030H,089H,0FDH,003H,000H	;tan 15 degrees
F_D2R		DB	0AEH,0C8H,0E9H,094H,012H,035H,0FAH,08EH,0F9H,003H,000H	;degrees to radians
F_R2D		DB	0C3H,0BDH,00FH,01EH,0D3H,0E0H,02EH,0E5H,004H,004H,000H
; ln 2 and a right angle in two parts, the first exact in 32 bits, so
; that taking a multiple away loses nothing.
F_LN2A		DB	000H,000H,000H,000H,0F7H,017H,072H,0B1H,0FEH,003H,000H
		DB	098H,0B3H,0E3H,0C9H,0ABH,079H,0CFH,0D1H,0DEH,003H,000H
F_R90		DB	00BH,0B6H,060H,00BH,0B6H,060H,00BH,0B6H,0F8H,003H,000H
F_90A		DB	000H,000H,000H,000H,000H,000H,000H,0B4H,005H,004H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,000H,000H,000H,000H
F_PIHA		DB	000H,000H,000H,000H,0A2H,0DAH,00FH,0C9H,0FFH,003H,000H
		DB	02EH,08AH,019H,013H,0D3H,008H,0A3H,085H,0DDH,003H,000H
; ln: 2z(1 + z2/3 + z4/5 ...), in z squared
P_LN		DB	13
		DB	00AH,0D7H,0A3H,070H,03DH,00AH,0D7H,0A3H,0FAH,003H,000H
		DB	064H,021H,00BH,059H,0C8H,042H,016H,0B2H,0FAH,003H,000H
		DB	00CH,0C3H,030H,00CH,0C3H,030H,00CH,0C3H,0FAH,003H,000H
		DB	05EH,043H,079H,00DH,0E5H,035H,094H,0D7H,0FAH,003H,000H
		DB	0F1H,0F0H,0F0H,0F0H,0F0H,0F0H,0F0H,0F0H,0FAH,003H,000H
		DB	089H,088H,088H,088H,088H,088H,088H,088H,0FBH,003H,000H
		DB	08AH,09DH,0D8H,089H,09DH,0D8H,089H,09DH,0FBH,003H,000H
		DB	08CH,02EH,0BAH,0E8H,0A2H,08BH,02EH,0BAH,0FBH,003H,000H
		DB	08EH,0E3H,038H,08EH,0E3H,038H,08EH,0E3H,0FBH,003H,000H
		DB	049H,092H,024H,049H,092H,024H,049H,092H,0FCH,003H,000H
		DB	0CDH,0CCH,0CCH,0CCH,0CCH,0CCH,0CCH,0CCH,0FCH,003H,000H
		DB	0ABH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0FDH,003H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H
; e to the r, in r
P_EXP		DB	17
		DB	08FH,0F8H,0C0H,09DH,039H,09FH,03FH,0D7H,0D2H,003H,000H
		DB	08FH,0F8H,0C0H,09DH,039H,09FH,03FH,0D7H,0D6H,003H,000H
		DB	006H,0E9H,0E4H,003H,046H,0A5H,0CBH,0C9H,0DAH,003H,000H
		DB	0E5H,04BH,068H,043H,09DH,030H,092H,0B0H,0DEH,003H,000H
		DB	0AAH,0BDH,0C4H,0C6H,07FH,0C7H,076H,08FH,0E2H,003H,000H
		DB	07FH,01CH,027H,0AAH,03FH,02BH,032H,0D7H,0E5H,003H,000H
		DB	097H,0E3H,0FAH,0C4H,0BBH,07DH,0F2H,093H,0E9H,003H,000H
		DB	07DH,09CH,039H,0B6H,02AH,01DH,0EFH,0B8H,0ECH,003H,000H
		DB	00DH,0D0H,000H,00DH,0D0H,000H,00DH,0D0H,0EFH,003H,000H
		DB	00DH,0D0H,000H,00DH,0D0H,000H,00DH,0D0H,0F2H,003H,000H
		DB	00BH,0B6H,060H,00BH,0B6H,060H,00BH,0B6H,0F5H,003H,000H
		DB	089H,088H,088H,088H,088H,088H,088H,088H,0F8H,003H,000H
		DB	0ABH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0FAH,003H,000H
		DB	0ABH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0FCH,003H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FEH,003H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H
; sin r / r, in r squared
P_SIN		DB	11
		DB	05FH,08CH,0ABH,0E7H,0B6H,077H,0DCH,0B8H,0BDH,003H,000H
		DB	026H,0B9H,00AH,00AH,034H,0DAH,0A4H,097H,0C6H,003H,080H
		DB	059H,053H,06AH,085H,081H,03BH,096H,0CAH,0CEH,003H,000H
		DB	08FH,0F8H,0C0H,09DH,039H,09FH,03FH,0D7H,0D6H,003H,080H
		DB	0E5H,04BH,068H,043H,09DH,030H,092H,0B0H,0DEH,003H,000H
		DB	07FH,01CH,027H,0AAH,03FH,02BH,032H,0D7H,0E5H,003H,080H
		DB	07DH,09CH,039H,0B6H,02AH,01DH,0EFH,0B8H,0ECH,003H,000H
		DB	00DH,0D0H,000H,00DH,0D0H,000H,00DH,0D0H,0F2H,003H,080H
		DB	089H,088H,088H,088H,088H,088H,088H,088H,0F8H,003H,000H
		DB	0ABH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0FCH,003H,080H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H
; cos r, in r squared
P_COS		DB	12
		DB	0A3H,094H,0C2H,0BFH,06DH,0CBH,071H,086H,0B9H,003H,080H
		DB	03DH,028H,011H,010H,020H,05DH,0A1H,0F2H,0C1H,003H,000H
		DB	0DEH,0BBH,0ECH,0CBH,01DH,0C3H,013H,0B4H,0CAH,003H,080H
		DB	08FH,0F8H,0C0H,09DH,039H,09FH,03FH,0D7H,0D2H,003H,000H
		DB	006H,0E9H,0E4H,003H,046H,0A5H,0CBH,0C9H,0DAH,003H,080H
		DB	0AAH,0BDH,0C4H,0C6H,07FH,0C7H,076H,08FH,0E2H,003H,000H
		DB	097H,0E3H,0FAH,0C4H,0BBH,07DH,0F2H,093H,0E9H,003H,080H
		DB	00DH,0D0H,000H,00DH,0D0H,000H,00DH,0D0H,0EFH,003H,000H
		DB	00BH,0B6H,060H,00BH,0B6H,060H,00BH,0B6H,0F5H,003H,080H
		DB	0ABH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0FAH,003H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FEH,003H,080H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H
; atan x / x, in x squared
P_ATAN		DB	19
		DB	08AH,07CH,0D6H,00DH,0A6H,0C8H,067H,0DDH,0F9H,003H,000H
		DB	00FH,0EAH,0A0H,00EH,0EAH,0A0H,00EH,0EAH,0F9H,003H,080H
		DB	010H,03EH,0F8H,0E0H,083H,00FH,03EH,0F8H,0F9H,003H,000H
		DB	008H,021H,084H,010H,042H,008H,021H,084H,0FAH,003H,080H
		DB	08DH,0B0H,0DCH,0D3H,008H,0CBH,03DH,08DH,0FAH,003H,000H
		DB	05FH,042H,07BH,009H,0EDH,025H,0B4H,097H,0FAH,003H,080H
		DB	00AH,0D7H,0A3H,070H,03DH,00AH,0D7H,0A3H,0FAH,003H,000H
		DB	064H,021H,00BH,059H,0C8H,042H,016H,0B2H,0FAH,003H,080H
		DB	00CH,0C3H,030H,00CH,0C3H,030H,00CH,0C3H,0FAH,003H,000H
		DB	05EH,043H,079H,00DH,0E5H,035H,094H,0D7H,0FAH,003H,080H
		DB	0F1H,0F0H,0F0H,0F0H,0F0H,0F0H,0F0H,0F0H,0FAH,003H,000H
		DB	089H,088H,088H,088H,088H,088H,088H,088H,0FBH,003H,080H
		DB	08AH,09DH,0D8H,089H,09DH,0D8H,089H,09DH,0FBH,003H,000H
		DB	08CH,02EH,0BAH,0E8H,0A2H,08BH,02EH,0BAH,0FBH,003H,080H
		DB	08EH,0E3H,038H,08EH,0E3H,038H,08EH,0E3H,0FBH,003H,000H
		DB	049H,092H,024H,049H,092H,024H,049H,092H,0FCH,003H,080H
		DB	0CDH,0CCH,0CCH,0CCH,0CCH,0CCH,0CCH,0CCH,0FCH,003H,000H
		DB	0ABH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0AAH,0FDH,003H,080H
		DB	000H,000H,000H,000H,000H,000H,000H,080H,0FFH,003H,000H
; Ten to the 1, 2, 4, 8 ... 256, for going up or down by any power.
X_P10		DB	000H,000H,000H,000H,000H,000H,000H,0A0H,002H,004H,000H
		DB	000H,000H,000H,000H,000H,000H,000H,0C8H,005H,004H,000H
		DB	000H,000H,000H,000H,000H,000H,040H,09CH,00CH,004H,000H
		DB	000H,000H,000H,000H,000H,020H,0BCH,0BEH,019H,004H,000H
		DB	000H,000H,000H,004H,0BFH,0C9H,01BH,08EH,034H,004H,000H
		DB	09EH,0B5H,070H,02BH,0A8H,0ADH,0C5H,09DH,069H,004H,000H
		DB	0D5H,0A6H,0CFH,0FFH,049H,01FH,078H,0C2H,0D3H,004H,000H
		DB	0E0H,08CH,0E9H,080H,0C9H,047H,0BAH,093H,0A8H,005H,000H
		DB	08EH,0DEH,0F9H,09DH,0FBH,0EBH,07EH,0AAH,051H,007H,000H
; What sixteen digits lie between.
X_1E15		DB	000H,000H,000H,0A0H,031H,0A9H,05FH,0E3H,030H,004H,000H
X_1E16		DB	000H,000H,000H,004H,0BFH,0C9H,01BH,08EH,034H,004H,000H
; Powers of ten, eight bytes each, for the digits: 10 to the 16 down to 1.
FPW10		DB	000H,000H,0C1H,06FH,0F2H,086H,023H,000H
		DB	000H,080H,0C6H,0A4H,07EH,08DH,003H,000H
		DB	000H,040H,07AH,010H,0F3H,05AH,000H,000H
		DB	000H,0A0H,072H,04EH,018H,009H,000H,000H
		DB	000H,010H,0A5H,0D4H,0E8H,000H,000H,000H
		DB	000H,0E8H,076H,048H,017H,000H,000H,000H
		DB	000H,0E4H,00BH,054H,002H,000H,000H,000H
		DB	000H,0CAH,09AH,03BH,000H,000H,000H,000H
		DB	000H,0E1H,0F5H,005H,000H,000H,000H,000H
		DB	080H,096H,098H,000H,000H,000H,000H,000H
		DB	040H,042H,00FH,000H,000H,000H,000H,000H
		DB	0A0H,086H,001H,000H,000H,000H,000H,000H
		DB	010H,027H,000H,000H,000H,000H,000H,000H
		DB	0E8H,003H,000H,000H,000H,000H,000H,000H
		DB	064H,000H,000H,000H,000H,000H,000H,000H
		DB	00AH,000H,000H,000H,000H,000H,000H,000H
		DB	001H,000H,000H,000H,000H,000H,000H,000H
