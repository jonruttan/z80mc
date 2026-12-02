; meet.asm -- part of rail.asm: consists meeting: coupling, knocks, uncoupling.

; Consist IX, moving (DIRF: 1 ahead, 0 back), has met consist C at step
; E.  WB is the other's speed turned to run the way IX's does, CLOSE the
; speed IX gains on it.  Slow, they couple; fast, IX knocks it on, half
; of a full bounce; a car just uncoupled is pushed.
CONTACT	LD	A,C
		LD	(OTHID),A
		CALL	RECIY
		CALL	STEPSY
		LD	A,(HL)
		CP	E
		LD	A,0	;which end of it: 0 its head, 1 its tail
		JR	Z,CONT1
		INC	A
CONT1	LD	HL,DIRF	;its tail ahead of us, or its head behind:
		CP	(HL)	;it runs the way we do
		LD	A,1
		JR	Z,CONT2
		XOR	A
CONT2	LD	(SAME),A
		LD	L,(IY+C_V)
		LD	H,(IY+C_VH)
		OR	A
		CALL	Z,NEGHL
		LD	(WB),HL
		EX	DE,HL
		LD	L,(IX+C_V)
		LD	H,(IX+C_VH)
		OR	A
		SBC	HL,DE
		LD	(CLOSE),HL
		LD	A,(DIRF)
		OR	A
		CALL	Z,NEGHL
		BIT	7,H	;it is getting away: nothing
		RET	NZ
		LD	A,H
		OR	L
		RET	Z
		PUSH	HL
		CALL	MASSX
		LD	(MA),A
		CALL	MASSY
		LD	(MB),A
		LD	L,(IX+C_V)	;U = the speed of the two as one
		LD	H,(IX+C_VH)
		LD	A,(MA)
		CALL	MULS
		PUSH	HL
		LD	HL,(WB)
		LD	A,(MB)
		CALL	MULS
		POP	DE
		ADD	HL,DE
		LD	A,(MA)
		LD	C,A
		LD	A,(MB)
		ADD	A,C
		LD	C,A
		LD	(MT),A
		CALL	SDIV
		LD	(U),HL
		POP	HL
		CALL	ISLIFT
		JR	Z,CONT3
		LD	DE,COUPLE+1
		OR	A
		SBC	HL,DE
		JR	NC,KNOCK
		LD	A,(IX+C_NOSE)	;gently: the engine's consist couples;
		OR	(IY+C_NOSE)	;two loose cuts only push, so that cars
		JP	NZ,MERGE	;left touching stay as they were left
		JR	CONT3
KNOCK		LD	(IY+C_ALARM),KNOCKT	;a knock
		LD	A,8
		LD	(BEEPT),A
		LD	A,(FLAGS)
		AND	F_GLASS
		CALL	NZ,LOSE
		LD	HL,(CLOSE)
		LD	A,(MT)
		LD	C,A
		CALL	SDIV
		LD	(Q),HL
		LD	A,(MB)
		CALL	MULS
		SRA	H
		RR	L
		EX	DE,HL
		LD	HL,(U)
		OR	A
		SBC	HL,DE
		LD	(IX+C_V),L
		LD	(IX+C_VH),H
		LD	HL,(Q)
		LD	A,(MA)
		CALL	MULS
		SRA	H
		RR	L
		LD	DE,(U)
		ADD	HL,DE
		JR	CONT4
CONT3	LD	HL,(U)	;a push: both at the one speed
		LD	(IX+C_V),L
		LD	(IX+C_VH),H
CONT4	LD	A,(SAME)
		OR	A
		CALL	Z,NEGHL
		LD	(IY+C_V),L
		LD	(IY+C_VH),H
		RET

; Z when the two that have met are the pair just uncoupled.  HL kept.
ISLIFT	LD	A,(LIFTON)
		OR	A
		JR	Z,ISLIFT2
		LD	A,(LIFTA)
		LD	B,A
		LD	A,(LIFTB)
		LD	C,A
		LD	A,(CURID)
		LD	D,A
		LD	A,(OTHID)
		LD	E,A
		LD	A,B
		CP	D
		JR	NZ,ISLIFT1
		LD	A,C
		CP	E
		RET
ISLIFT1	LD	A,B
		CP	E
		RET	NZ
		LD	A,C
		CP	D
		RET
ISLIFT2	INC	A
		RET

; Consist IY becomes part of IX, at the end IX met it with.
MERGE	LD	A,2
		LD	(BEEPT),A
		LD	A,(SAME)
		OR	A
		CALL	Z,REVY
		LD	HL,(U)
		LD	(IX+C_V),L
		LD	(IX+C_VH),H
		XOR	A
		LD	(LIFTON),A
		LD	(IX+C_ALARM),A
		LD	A,(IX+C_NOSE)
		OR	(IY+C_NOSE)
		LD	(IX+C_NOSE),A
		CALL	STEPSY	;its steps are ours now
		CALL	LENY
		LD	B,A
MERGE1	LD	E,(HL)
		INC	HL
		LD	D,OCC/256
		LD	A,(CURID)
		LD	(DE),A
		DJNZ	MERGE1
		CALL	STEPSY	;the steps
		EX	DE,HL
		CALL	STEPSX
		CALL	LENX
		LD	B,A
		CALL	LENY
		LD	C,A
		CALL	SPLICE
		PUSH	IY	;the vehicles
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		PUSH	HL
		PUSH	IX
		POP	HL
		ADD	HL,DE
		POP	DE
		LD	B,(IX+C_N)
		LD	C,(IY+C_N)
		CALL	SPLICE
		LD	A,(IX+C_N)
		ADD	A,(IY+C_N)
		LD	(IX+C_N),A
		LD	(IY+C_N),0
		RET

; Join the C bytes at DE to the B bytes at HL: in front of them when
; moving ahead (DIRF), after them when moving back.
SPLICE	LD	A,(DIRF)
		OR	A
		JR	Z,SPLICE2
		PUSH	DE
		PUSH	HL
		PUSH	BC
		LD	E,B
		LD	D,0
		ADD	HL,DE
		DEC	HL	;our last byte
		LD	D,H
		LD	E,L
		LD	A,C
		ADD	A,E
		LD	E,A
		JR	NC,SPLICE1
		INC	D
SPLICE1	LD	C,B	;ours up, to make room
		LD	B,0
		LDDR
		POP	BC
		POP	DE
		POP	HL
		LD	B,0
		LDIR
		RET
SPLICE2	PUSH	DE
		LD	E,B
		LD	D,0
		ADD	HL,DE
		EX	DE,HL
		POP	HL
		LD	B,0
		LDIR
		RET

; Turn consist IY end for end.
REVY	CALL	STEPSY
		CALL	LENY
		CALL	REVB
		PUSH	IY
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		LD	A,(IY+C_N)
		CALL	REVB
		XOR	A
		SUB	(IY+C_NOSE)
		LD	(IY+C_NOSE),A
		LD	L,(IY+C_V)
		LD	H,(IY+C_VH)
		CALL	NEGHL
		LD	(IY+C_V),L
		LD	(IY+C_VH),H
		RET

; Reverse the A bytes at HL.
REVB	LD	E,A
		LD	D,0
		EX	DE,HL
		ADD	HL,DE
		DEC	HL
		EX	DE,HL	;HL the first, DE the last
		SRL	A
		RET	Z
		LD	B,A
REVB1	LD	A,(DE)
		LD	C,(HL)
		LD	(HL),A
		LD	A,C
		LD	(DE),A
		INC	HL
		DEC	DE
		DJNZ	REVB1
		RET

; IX = the consist with the engine, A its number.  Z: there is none.
FINDENG	LD	C,1
FINDEN1	LD	A,C
		CALL	RECIX
		LD	A,(IX+C_N)
		OR	A
		JR	Z,FINDEN2
		LD	A,(IX+C_NOSE)
		OR	A
		JR	Z,FINDEN2
		LD	A,C
		RET
FINDEN2	INC	C
		LD	A,C
		CP	5
		JR	NZ,FINDEN1
		XOR	A
		RET

; Uncouple the car farthest from the engine.  It becomes a consist of
; its own, at the same speed, and is not coupled again until a gap has
; opened between the two.
UNCPL	CALL	FINDENG
		RET	Z
		LD	(LIFTA),A
		LD	A,(IX+C_N)
		CP	2
		RET	C
		LD	C,1	;a record not in use: IY, and NEWID
UNCPL1	LD	A,C
		CALL	RECIY
		LD	A,(IY+C_N)
		OR	A
		JR	Z,UNCPL2
		INC	C
		JR	UNCPL1
UNCPL2	LD	A,C
		LD	(NEWID),A
		PUSH	IX	;B = where the engine is in the consist
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		LD	B,0
UNCPL3	LD	A,(HL)
		CP	ENGINE
		JR	Z,UNCPL4
		INC	HL
		INC	B
		JR	UNCPL3
UNCPL4	LD	A,(IX+C_N)
		DEC	A
		SUB	B	;the vehicles behind it
		CP	B
		JR	C,UNCPL5
		LD	A,(IX+C_N)	;the last car: its head faces us
		DEC	A
		LD	E,A
		LD	D,0
		PUSH	IX
		POP	HL
		LD	BC,C_VEH
		ADD	HL,BC
		ADD	HL,DE
		LD	A,(HL)
		PUSH	AF
		CALL	LENX
		SUB	8
		LD	E,A
		CALL	STEPSX
		ADD	HL,DE
		POP	AF
		CALL	NEWCAR
		DEC	(IX+C_N)
		XOR	A
		JR	UNCPL6
UNCPL5	LD	A,(IX+C_VEH)	;the first car: its tail faces us
		CALL	STEPSX
		CALL	NEWCAR
		CALL	STEPSX	;ours down over it
		LD	D,H
		LD	E,L
		LD	BC,8
		ADD	HL,BC
		CALL	LENX
		SUB	8
		LD	C,A
		LD	B,0
		LDIR
		PUSH	IX
		POP	HL
		LD	BC,C_VEH
		ADD	HL,BC
		LD	D,H
		LD	E,L
		INC	HL
		LD	A,(IX+C_N)
		DEC	A
		LD	C,A
		LD	B,0
		LDIR
		DEC	(IX+C_N)
		LD	A,1
UNCPL6	LD	(LIFTEND),A
		LD	A,(NEWID)
		LD	(LIFTB),A
		LD	A,1
		LD	(LIFTON),A
		RET

; Make consist IY (NEWID) one car of weight A, standing on the eight
; steps at HL, at consist IX's speed.
NEWCAR	LD	(IY+C_VEH),A
		LD	(IY+C_GK),0
		LD	(IY+C_BENDS),0
		LD	(IY+C_N),1
		LD	(IY+C_NOSE),0
		LD	(IY+C_ALARM),0
		LD	A,(IX+C_V)
		LD	(IY+C_V),A
		LD	A,(IX+C_VH)
		LD	(IY+C_VH),A
		LD	A,(IX+C_P)
		LD	(IY+C_P),A
		LD	A,(IX+C_PH)
		LD	(IY+C_PH),A
		PUSH	HL
		CALL	STEPSY
		EX	DE,HL
		POP	HL
		LD	B,8
NEWCAR1	LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		PUSH	HL
		LD	H,OCC/256
		LD	L,A
		LD	A,(NEWID)
		LD	(HL),A
		POP	HL
		DJNZ	NEWCAR1
		RET

; The pair just uncoupled count as apart once the step beyond the car's
; end is not the engine's consist.
LIFTCHK	LD	A,(LIFTON)
		OR	A
		RET	Z
		LD	A,(LIFTB)
		CALL	RECIY
		LD	A,(IY+C_N)
		DEC	A
		JR	NZ,LIFTCH3
		CALL	STEPSY
		LD	A,(LIFTEND)
		OR	A
		JR	NZ,LIFTCH1
		LD	A,(HL)
		INC	HL
		LD	B,(HL)
		JR	LIFTCH2
LIFTCH1	LD	DE,7
		ADD	HL,DE
		LD	A,(HL)
		DEC	HL
		LD	B,(HL)
LIFTCH2	CALL	NEXT
		JR	C,LIFTCH3
		LD	H,OCC/256
		LD	L,A
		LD	A,(LIFTA)
		CP	(HL)
		RET	Z
LIFTCH3	XOR	A
		LD	(LIFTON),A
		RET

; The step after A for something that came to A from B.  Carry: a
; buffer.  Inside a segment the steps run on; at its ends the layout's
; links say where, and a link with points goes the other way when they
; are set.  A link is only taken leaving a segment, so points are passed
; straight coming the other way.  B, HL and DE kept.
NEXT		LD	C,A
		AND	7
		JR	Z,NEXTLO
		CP	7
		JR	Z,NEXTHI
		LD	A,C		;inside: on, away from B
		DEC	A
		CP	B
		JR	NZ,NEXT1
		ADD	A,2
NEXT1		OR	A
		RET
NEXTLO		LD	A,C		;the low end: out of it if B is above
		INC	A
		CP	B
		JR	NZ,NEXT1
		PUSH	DE
		LD	E,0
		JR	NEXTEND
NEXTHI		LD	A,C		;the high end: out of it if B is below
		DEC	A
		CP	B
		JR	NZ,NEXT1
		PUSH	DE
		LD	E,3
NEXTEND		PUSH	HL
		LD	A,C		;the link: 6 bytes a segment, 3 an end
		RRCA
		RRCA
		AND	3EH
		LD	L,A
		ADD	A,A
		ADD	A,L
		ADD	A,E
		LD	E,A
		LD	D,0
		LD	HL,(LINKP)
		ADD	HL,DE
		LD	E,(HL)		;E = where it leads
		INC	HL
		LD	A,(HL)		;its points: 0, 1 left, 2 right, or P_BUF
		INC	HL
		LD	D,(HL)		;D = where when they are set
		OR	A
		JR	Z,NEXTE2
		CP	P_BUF
		JR	Z,NEXTBUF
		DEC	A
		LD	A,(PTL)
		JR	Z,NEXTE1
		LD	A,(PTR)
NEXTE1		OR	A
		JR	Z,NEXTE2
		LD	E,D
NEXTE2		LD	A,E
		OR	A
		POP	HL
		POP	DE
		RET
NEXTBUF		POP	HL
		POP	DE
		SCF
		RET
