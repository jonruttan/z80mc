; move.asm -- part of rail.asm: the physics: speeds, the land, stepping along the layout.

;----------------------------------------------------------------------
; The physics, two consists a slice.  A notch asks for a speed; the
; engine pulls its consist towards it, the harder the lighter the
; consist, and never holds it back.  Rolling and the brake take a fixed
; amount off, drag a 128th of the speed.
S_MOVE0	LD	HL,TICK
		INC	(HL)
		CALL	LIFTCHK
		LD	A,1
		CALL	MOVEC
		LD	A,2
		JP	MOVEC
S_MOVE1	LD	A,3
		CALL	MOVEC
		LD	A,4

; Consist A: its speed, then along the track.
MOVEC	LD	(CURID),A
		CALL	RECIX
		LD	A,(IX+C_N)
		OR	A
		RET	Z
		LD	A,(IX+C_ALARM)
		OR	A
		JR	Z,MOVE0
		DEC	(IX+C_ALARM)
MOVE0	LD	L,(IX+C_V)
		LD	H,(IX+C_VH)
		LD	A,(IX+C_NOSE)
		OR	A
		JR	Z,MOVE3	;no engine
		LD	B,A
		LD	A,(NOTCH)
		OR	A
		JR	Z,MOVE3
		BIT	7,B	;the engine faces the tail: ahead is back
		JR	Z,MOVE0A	;along the list
		NEG
MOVE0A	OR	A
		JP	M,MOVE1
		CALL	WANTED	;towards the head
		PUSH	HL
		OR	A
		SBC	HL,DE
		POP	HL
		JP	P,MOVE3	;as fast as asked
		CALL	ACCEL
		ADD	HL,DE
		CALL	FUELUP
		JR	MOVE3
MOVE1	NEG		;towards the tail
		CALL	WANTED
		ADD	HL,DE	;above 0 while slower than asked
		LD	A,H
		OR	L
		JR	Z,MOVE2
		BIT	7,H
		JR	NZ,MOVE2
		OR	A
		SBC	HL,DE
		CALL	ACCEL
		OR	A
		SBC	HL,DE
		CALL	FUELUP
		JR	MOVE3
MOVE2	OR	A
		SBC	HL,DE
MOVE3	LD	A,(GRAV)		;the hills: a quarter of the level's figure a
		OR	A		;tic for each step's mass times its steepness,
		JR	Z,MOVE3B	;shared over the whole consist
		LD	A,(IX+C_GK)
		OR	A
		JR	Z,MOVE3B
		PUSH	HL
		LD	L,A
		LD	H,0
		BIT	7,A
		JR	Z,MOVE3A
		DEC	H
MOVE3A	LD	A,(GRAV)
		CALL	MULS
		SRA	H
		RR	L
		SRA	H
		RR	L
		PUSH	HL
		CALL	MASSX
		LD	C,A
		POP	HL
		CALL	SDIV
		EX	DE,HL
		POP	HL
		ADD	HL,DE
MOVE3B	LD	A,(IX+C_BENDS)		;rolling, and 7 more for each corner
		LD	E,A
		ADD	A,A
		ADD	A,A
		ADD	A,A
		SUB	E
		ADD	A,ROLL
		LD	E,A
		LD	D,0
		LD	A,(IX+C_NOSE)		;the brake is the engine's
		OR	A
		JR	Z,MOVE4
		LD	A,(BRAKE)
		OR	A
		JR	Z,MOVE4
		PUSH	HL
		LD	HL,BRK
		ADD	HL,DE
		EX	DE,HL
		POP	HL
MOVE4	BIT	7,H
		JR	NZ,MOVE5
		OR	A		;down towards 0
		SBC	HL,DE
		JR	NC,MOVE6
		LD	HL,0
		JR	MOVE6
MOVE5	ADD	HL,DE	;up towards 0
		JR	NC,MOVE6
		LD	HL,0
MOVE6	LD	A,L	;DE = the speed / 128
		ADD	A,A
		LD	A,H
		ADC	A,A
		LD	E,A
		SBC	A,A
		LD	D,A
		OR	A
		SBC	HL,DE
		LD	(IX+C_V),L
		LD	(IX+C_VH),H

		EX	DE,HL	;along the track: a step for each 4096
		LD	L,(IX+C_P)
		LD	H,(IX+C_PH)
		ADD	HL,DE
MOVE7	BIT	7,H
		JR	NZ,MOVE9
		LD	A,H
		CP	ONE
		JR	C,MOVE11
		PUSH	HL
		CALL	FWD
		POP	HL
		JR	C,MOVE8
		LD	A,H
		SUB	ONE
		LD	H,A
		JR	MOVE7
MOVE8	LD	HL,0FFFH	;something ahead
		JR	MOVE11
MOVE9	PUSH	HL
		CALL	BACK
		POP	HL
		JR	C,MOVE10
		LD	A,H
		ADD	A,ONE
		LD	H,A
		JR	MOVE7
MOVE10	LD	HL,0	;something behind
MOVE11	LD	(IX+C_P),L
		LD	(IX+C_PH),H
		RET

; DE = the speed notch A (1-8) asks for.  HL kept.
WANTED	PUSH	HL
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,WANT
		ADD	HL,DE
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		POP	HL
		RET

; The engine has pulled this tic: its work, the pull times the speed
; HL, into FUELA, while the puzzle is open.  The pull is 256 at most.
; All kept.
FUELUP	PUSH	AF
		PUSH	HL
		PUSH	DE
		PUSH	BC
		LD	A,(SOLVED)
		OR	A
		JR	NZ,FUELUP9
		BIT	7,H
		CALL	NZ,NEGHL
		LD	A,(PULL+1)	;256: the speed as it is
		OR	A
		JR	NZ,FUELUP3
		EX	DE,HL		;below: the speed times the pull, over 256
		LD	HL,0
		LD	C,L
		LD	A,(PULL)
		LD	B,8
FUELUP1	ADD	HL,HL		;C:HL the product
		RL	C
		ADD	A,A
		JR	NC,FUELUP2
		ADD	HL,DE
		JR	NC,FUELUP2
		INC	C
FUELUP2	DJNZ	FUELUP1
		LD	L,H
		LD	H,C
FUELUP3	LD	DE,(FUELA)
		ADD	HL,DE
		LD	(FUELA),HL
		JR	NC,FUELUP9
		LD	HL,(FUELA+2)
		INC	HL
		LD	(FUELA+2),HL
FUELUP9	POP	BC
		POP	DE
		POP	HL
		POP	AF
		RET

; DE = what the engine adds a tic to consist IX: the level's pull over
; the consist's mass.  HL kept.
ACCEL	PUSH	HL
		CALL	MASSX
		LD	C,A
		LD	HL,(PULL)
		CALL	UDIV
		EX	DE,HL
		POP	HL
		RET
; A = the mass of consist IX, or IY: its vehicles' masses, as the level
; gives them.  All four together must be 5 or less, or a speed times a
; mass no longer fits 16 bits.
MASSX	PUSH	IX
		POP	HL
		JR	MASS
MASSY	PUSH	IY
		POP	HL
MASS	LD	B,(HL)
		LD	DE,C_VEH
		ADD	HL,DE
		LD	C,0
MASS1	LD	A,(HL)
		INC	HL
		CALL	MASSOF
		ADD	A,C
		LD	C,A
		DJNZ	MASS1
		LD	A,C
		RET

; A = the mass of a vehicle of weight A (1-4).  HL, DE kept.
MASSOF	PUSH	HL
		PUSH	DE
		LD	E,A
		LD	D,0
		LD	HL,MASST-1
		ADD	HL,DE
		LD	A,(HL)
		POP	DE
		POP	HL
		RET
; IX, or IY = the record of consist A (1-4).  HL, DE, BC kept.
RECIX	PUSH	HL
		CALL	RECHL
		PUSH	HL
		POP	IX
		POP	HL
		RET
RECIY	PUSH	HL
		CALL	RECHL
		PUSH	HL
		POP	IY
		POP	HL
		RET
RECHL	PUSH	DE
		DEC	A
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,CTAB
		ADD	HL,DE
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		EX	DE,HL
		POP	DE
		RET

; HL = the steps of consist IX, or IY.  DE, BC kept.
STEPSX	PUSH	IX
		POP	HL
		JR	STEPS
STEPSY	PUSH	IY
		POP	HL
STEPS	PUSH	DE
		LD	DE,C_STEPS
		ADD	HL,DE
		POP	DE
		RET

; A = how many steps consist IX, or IY, stands on.
LENX	LD	A,(IX+C_N)
		JR	LEN
LENY	LD	A,(IY+C_N)
LEN	ADD	A,A
		ADD	A,A
		ADD	A,A
		RET

; HL = -HL.
NEGHL	XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
		RET

; HL = HL times A (1-5).
MULS	LD	D,H
		LD	E,L
MULS1	DEC	A
		RET	Z
		ADD	HL,DE
		JR	MULS1

; HL = HL / C, signed HL, C 1-5.
SDIV	BIT	7,H
		JR	Z,UDIV
		CALL	NEGHL
		CALL	UDIV
		JP	NEGHL
UDIV	XOR	A
		LD	B,16
UDIV1	ADD	HL,HL
		RLA
		CP	C
		JR	C,UDIV2
		SUB	C
		INC	L
UDIV2	DJNZ	UDIV1
		RET

; Consist IX a step on, head first.  Carry: it did not move.
FWD	LD	A,1
		LD	(DIRF),A
		CALL	STEPSX
		LD	A,(HL)
		INC	HL
		LD	B,(HL)
		LD	(CURSTEP),A
		CALL	NEXT
		JR	C,BUFFER
		CALL	CORNER
		RET	C
		CALL	TRYSTEP
		RET	C
		LD	(NEWSTEP),A
		CALL	STEPSX
		CALL	LENX
		DEC	A
		LD	C,A
		LD	B,0
		ADD	HL,BC	;its last step, which it leaves
		LD	E,(HL)
		LD	D,OCC/256
		XOR	A
		LD	(DE),A
		LD	D,H
		LD	E,L
		DEC	HL
		LDDR
		LD	A,(NEWSTEP)	;DE is its first step now
		LD	(DE),A
MOVED	LD	H,OCC/256
		LD	L,A
		LD	A,(CURID)
		LD	(HL),A
		OR	A
		RET

; A buffer, or its own tail: it stops.
BUFFER	XOR	A
		LD	(IX+C_V),A
		LD	(IX+C_VH),A
		SCF
		RET

; Consist IX a step back, tail first.  Carry: it did not move.
BACK	XOR	A
		LD	(DIRF),A
		CALL	STEPSX
		CALL	LENX
		DEC	A
		LD	C,A
		LD	B,0
		ADD	HL,BC
		LD	A,(HL)
		DEC	HL
		LD	B,(HL)
		LD	(CURSTEP),A
		CALL	NEXT
		JR	C,BUFFER
		CALL	CORNER
		RET	C
		CALL	TRYSTEP
		RET	C
		LD	(NEWSTEP),A
		CALL	STEPSX
		LD	E,(HL)	;its first step, which it leaves
		LD	D,OCC/256
		XOR	A
		LD	(DE),A
		LD	D,H
		LD	E,L
		INC	HL
		CALL	LENX
		DEC	A
		LD	C,A
		LD	B,0
		LDIR
		LD	A,(NEWSTEP)	;DE is its last step now
		LD	(DE),A
		JR	MOVED

; Consist IX is about to go from CURSTEP to step A.  If that is round a
; corner and it is going too fast, it comes off: carry.  If not, no
; carry and A kept.
CORNER	LD	E,A
		CALL	UPRIGHT
		LD	B,A
		LD	A,(CURSTEP)
		CALL	UPRIGHT
		CP	B
		LD	A,E
		RET	Z
		LD	L,(IX+C_V)
		LD	H,(IX+C_VH)
		BIT	7,H
		CALL	NZ,NEGHL
		LD	BC,CMAX
		OR	A
		SBC	HL,BC
		LD	A,E
		CCF
		RET	NC
		XOR	A
		LD	(IX+C_V),A
		LD	(IX+C_VH),A
		LD	(IX+C_ALARM),DERAILT
		LD	A,(IX+C_NOSE)
		OR	A
		JR	Z,CORNER1
		XOR	A
		LD	(NOTCH),A
CORNER1	LD	A,8
		LD	(BEEPT),A
		SCF
		RET

; A = 1 when step A is on an upright, 0 when not.
UPRIGHT		CALL	SEGFL
		AND	F_UP
		RET

; A = the flags of step A's segment.  HL, DE kept.
SEGFL		PUSH	HL
		PUSH	DE
		RRCA
		RRCA
		RRCA
		AND	1FH
		CALL	SEGAT
		INC	HL
		INC	HL
		LD	A,(HL)
		POP	DE
		POP	HL
		RET

; HL = segment A's entry in the layout: its column, its bit, its flags.
SEGAT		LD	E,A
		ADD	A,A
		ADD	A,E
		LD	E,A
		LD	D,0
		LD	HL,(SEGP)
		ADD	HL,DE
		RET
; Is step A free?  No carry: it is, A kept.  Carry: something stands
; there, and if it is another consist the two have met.
TRYSTEP	LD	E,A
		LD	H,OCC/256
		LD	L,A
		LD	A,(HL)
		OR	A
		LD	A,E
		RET	Z
		LD	A,(HL)
		LD	HL,CURID
		CP	(HL)
		JP	Z,BUFFER
		LD	C,A
		CALL	CONTACT
		SCF
		RET
