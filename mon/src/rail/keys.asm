; keys.asm -- part of rail.asm: the keys, the levels, the puzzle's check and the time.

;----------------------------------------------------------------------
; Deal the level: nothing on the track, then its record's settings, a
; draw of which car stands for each placeholder, its goal (or one drawn
; at random), and its consists stood where the record says.
NEWGAME	LD	HL,CONS
		LD	DE,CONS+1
		LD	BC,GAMEEND-CONS-1
		LD	(HL),0
		LDIR
		LD	HL,OCC
		LD	B,0
NEWG1	LD	(HL),0
		INC	HL
		DJNZ	NEWG1
		CALL	LEVREC
		INC	HL		;past its name
		INC	HL
		LD	E,(HL)		;its layout
		INC	HL
		LD	D,(HL)
		INC	HL
		PUSH	HL
		EX	DE,HL
		CALL	LAYSET
		POP	HL
		LD	DE,PULL		;the pull, the hills' pull, the flags, the land
		LD	BC,10		;and the four masses
		LDIR
		PUSH	HL
		CALL	RAND6		;which car stands for each placeholder
		LD	DE,PERM+1
		LD	BC,3
		LDIR
		LD	A,ENGINE
		LD	(PERM+4),A
		POP	HL
		LD	DE,GOALL		;the goal
		LD	B,9
NEWG2	LD	A,(HL)
		INC	HL
		CALL	MAPCAR
		LD	(DE),A
		INC	DE
		DJNZ	NEWG2
		PUSH	HL
		LD	A,(FLAGS)
		AND	F_DRAW
		CALL	NZ,DRAWGOAL
		POP	HL
		LD	B,(HL)		;the consists
		INC	HL
		LD	C,1
NEWG3	PUSH	BC
		LD	A,C
		LD	(CURID),A
		CALL	RECIX
		LD	A,(HL)
		INC	HL
		LD	(NEWSTEP),A		;its head's step
		LD	A,(HL)
		INC	HL
		LD	(IX+C_NOSE),A
		LD	A,(HL)
		INC	HL
		LD	(IX+C_N),A
		LD	B,A
		PUSH	HL
		PUSH	IX
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		EX	DE,HL
		POP	HL
NEWG4	LD	A,(HL)
		INC	HL
		CALL	MAPCAR
		LD	(DE),A
		INC	DE
		DJNZ	NEWG4
		PUSH	HL
		CALL	STEPSX		;its steps run down the numbers from its head
		CALL	LENX
		LD	B,A
		LD	A,(NEWSTEP)
NEWG5	LD	(HL),A
		INC	HL
		LD	E,A
		LD	D,OCC/256
		PUSH	AF
		LD	A,(CURID)
		LD	(DE),A
		POP	AF
		DEC	A
		DJNZ	NEWG5
		POP	HL
		POP	BC
		INC	C
		DJNZ	NEWG3
		RET

; Take the layout at HL as the track: its segments, their table, the
; links' table, the three sidings and the loop's length.
LAYSET	LD	A,(HL)
		LD	(NSEG),A
		INC	HL
		LD	DE,SEGP
		LD	BC,11
		LDIR
		RET

; HL = this level's record.
LEVREC	LD	A,(LEVEL)
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,LEVELS
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		RET

; A = the car that stands for placeholder A in this deal; 0 stays 0 and
; the engine the engine.  HL, DE kept.
MAPCAR	OR	A
		RET	Z
		PUSH	HL
		PUSH	DE
		LD	E,A
		LD	D,0
		LD	HL,PERM
		ADD	HL,DE
		LD	A,(HL)
		POP	DE
		POP	HL
		RET

; A goal drawn at random: one car or two for the left siding, the rest
; for the right.  With a third siding, the cars in an order drawn and
; shared out as one of SHAPES says.
DRAWGOAL	LD	HL,GOALL
		LD	B,9
DRAWG1	LD	(HL),0
		INC	HL
		DJNZ	DRAWG1
		LD	A,(SIDES+5)
		OR	A
		JR	NZ,DRAW3
		CALL	RAND6
		PUSH	HL
		CALL	RAND
		POP	HL
		AND	10H
		LD	A,(HL)
		LD	(GOALL),A
		INC	HL
		LD	A,(HL)
		INC	HL
		JR	Z,DRAWG2
		LD	(GOALL+1),A
		LD	A,(HL)
		LD	(GOALR),A
		RET
DRAWG2	LD	(GOALR),A
		LD	A,(HL)
		LD	(GOALR+1),A
		RET
DRAW3	CALL	RAND6		;HL = the order
		PUSH	HL
		CALL	RAND		;which shape, 0-8
		RRCA
		RRCA
		AND	0FH
DRAW3A	CP	9
		JR	C,DRAW3B
		SUB	9
		JR	DRAW3A
DRAW3B	LD	C,A
		ADD	A,A
		ADD	A,C
		LD	E,A
		LD	D,0
		LD	HL,SHAPES
		ADD	HL,DE
		EX	DE,HL		;DE = how many for each siding
		POP	HL
		LD	IX,GOALL
		LD	C,3
DRAW3C	LD	A,(DE)
		INC	DE
		PUSH	IX
		OR	A
		JR	Z,DRAW3E
		LD	B,A
DRAW3D	LD	A,(HL)
		INC	HL
		LD	(IX+0),A
		INC	IX
		DJNZ	DRAW3D
DRAW3E	POP	IX
		INC	IX
		INC	IX
		INC	IX
		DEC	C
		JR	NZ,DRAW3C
		RET

; The level before, or the next: dealt, and its name shown.
LEVNEXT	LD	A,(LEVEL)
		INC	A
		CP	NLEV
		JR	C,LEVSET
		XOR	A
		JR	LEVSET
LEVPREV	LD	A,(LEVEL)
		OR	A
		JR	NZ,LEVPRE1
		LD	A,NLEV
LEVPRE1	DEC	A
LEVSET	LD	(LEVEL),A
		CALL	NEWGAME
		CALL	LEVREC
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	A,60
		CALL	SAY
		CALL	BESTAT
		CALL	SAYBEST
		CALL	BESTFAT
		JP	SAYLEAST

; A knock in a level where that loses: say so, and deal it again when
; that has been said.
LOSE	LD	A,2
		LD	(SOLVED),A
		LD	A,1
		LD	(REDEAL),A
		LD	HL,M_LOST
		LD	A,75
		JP	SAY
; A = a number that is hard to guess: the refresh register moves with
; every instruction, so it depends on when the keys were pressed.
RAND	LD	A,(RND)
		LD	B,A
		ADD	A,A
		ADD	A,A
		ADD	A,B
		INC	A
		LD	B,A
		LD	A,R
		ADD	A,B
		LD	(RND),A
		RET

; HL = one of the six orders of the three cars, drawn at random.
RAND6	CALL	RAND
		RRCA
		RRCA
		RRCA
		AND	7
		CP	6
		JR	C,RAND61
		SUB	6
RAND61	LD	E,A
		ADD	A,A
		ADD	A,E
		LD	E,A
		LD	D,0
		LD	HL,ORDERS
		ADD	HL,DE
		RET

; Show the seven patterns at HL for A tics, and nothing waiting after.
SAY	LD	(SAYP),HL
		LD	(SAYT),A
		XOR	A
		LD	(TLIVE),A
		LD	(SAYQ+2),A
		LD	(SAYQ+5),A
		LD	(SAYQ+8),A
		LD	(SAYQ+11),A
		RET

; The seven patterns at HL for A tics, once what is being said, and
; what is waiting, have been: four things may wait.  All kept.
QSAY	PUSH	BC
		PUSH	HL
		LD	HL,SAYQ+2	;the first free place: its tics 0
		LD	B,4
QSAY1	LD	C,A
		LD	A,(HL)
		OR	A
		LD	A,C
		JR	Z,QSAY2
		INC	HL
		INC	HL
		INC	HL
		DJNZ	QSAY1
		POP	HL		;no room: not said
		POP	BC
		RET
QSAY2	LD	(HL),A
		POP	BC		;the patterns
		DEC	HL
		LD	(HL),B
		DEC	HL
		LD	(HL),C
		LD	H,B
		LD	L,C
		POP	BC
		RET

; D: the time since the deal, counting on while it shows, then the
; level's best.
SAYTIME	CALL	FMTNOW
		LD	HL,TBUF
		LD	A,90
		CALL	SAY
		LD	A,1
		LD	(TLIVE),A
		CALL	BESTAT
		JP	SAYBEST
FMTNOW	LD	HL,(TSECS)
		LD	DE,TBUF
		LD	A,P_T
		JP	FMTIME

; A: the track's levels turned over, or back, and which it is now.
INVTOG	LD	A,(INVERT)
		XOR	1
		LD	(INVERT),A
		LD	HL,M_INVERT
		JR	NZ,INVTOG1
		LD	HL,M_PLAIN
INVTOG1	LD	A,45
		JP	SAY

; 5: the fuel since the deal, counting on while it shows, then the
; level's least.
SAYFUEL	CALL	FFNOW
		LD	HL,FBUF
		LD	A,90
		CALL	SAY
		LD	A,2
		LD	(TLIVE),A
		CALL	BESTFAT
		JP	SAYLEAST
FFNOW	CALL	FUELNOW
		LD	DE,FBUF
		XOR	A
		JP	FMTFUEL

; HL = the fuel since the deal: FUELA in 4096ths, 65535 at most.
FUELNOW	LD	A,(FUELA+3)
		CP	10H
		JR	C,FUELN1
		LD	HL,0FFFFH
		RET
FUELN1	PUSH	BC
		LD	HL,(FUELA+2)
		LD	A,(FUELA+1)
		LD	B,4
FUELN2	ADD	A,A
		ADC	HL,HL
		DJNZ	FUELN2
		POP	BC
		RET

; HL = where this level's least fuel is kept.
BESTFAT	LD	A,(LEVEL)
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,BESTF
		ADD	HL,DE
		RET

; The least fuel kept at HL, said after what is being said: bF   98.
; Nothing if there is none yet.
SAYLEAST	LD	E,(HL)
		INC	HL
		LD	D,(HL)
		LD	A,D
		OR	E
		RET	Z
		EX	DE,HL
		LD	DE,LBUF
		LD	A,P_B
		CALL	FMTFUEL
		LD	HL,LBUF
		LD	A,90
		JP	QSAY

; HL fuel as seven patterns at DE: the pattern A (b for the least yet,
; or 0), F, and the fuel, 9999 at most: bF  142.
FMTFUEL	LD	(DE),A
		INC	DE
		LD	A,P_F
		LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		INC	DE
		PUSH	DE
		EX	DE,HL
		LD	HL,9999
		OR	A
		SBC	HL,DE
		EX	DE,HL
		POP	DE
		JR	NC,FMTF1
		LD	HL,9999
FMTF1	LD	BC,1000
		CALL	FDIG
		LD	BC,100
		CALL	FDIG
		LD	BC,10
		CALL	FDIG
		LD	A,L
		CALL	DIGIT
		LD	(DE),A
		RET
; The figure of HL in BCs at DE, HL left the rest: blank while it and
; the figures before it are 0.
FDIG	XOR	A
FDIG1	OR	A
		SBC	HL,BC
		JR	C,FDIG2
		INC	A
		JR	FDIG1
FDIG2	ADD	HL,BC
		OR	A
		JR	NZ,FDIG3
		DEC	DE
		LD	A,(DE)
		INC	DE
		OR	A
		JR	Z,FDIG4		;a leading 0: blank
		XOR	A
FDIG3	CALL	DIGIT
FDIG4	LD	(DE),A
		INC	DE
		RET

; HL = where this level's best time is kept.
BESTAT	LD	A,(LEVEL)
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,BEST
		ADD	HL,DE
		RET

; The best time kept at HL, said after what is being said: b  3 25.
; Nothing if there is none yet.
SAYBEST	LD	E,(HL)
		INC	HL
		LD	D,(HL)
		LD	A,D
		OR	E
		RET	Z
		EX	DE,HL
		LD	DE,BBUF
		LD	A,P_B
		CALL	FMTIME
		LD	HL,BBUF
		LD	A,90
		JP	QSAY

; HL seconds as seven patterns at DE: the pattern A, the minutes and
; the seconds, t  3 25.  99 59 at most.
FMTIME	LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		INC	DE
		PUSH	DE
		LD	C,60
		CALL	UDIV		;HL the minutes, A the seconds
		LD	B,A
		LD	A,H
		OR	A
		JR	NZ,FMTIME1
		LD	A,L
		CP	100
		JR	C,FMTIME2
FMTIME1	LD	A,99
		LD	B,59
FMTIME2	POP	DE
		CALL	TENS
		LD	L,A
		LD	A,H
		OR	A
		JR	Z,FMTIME3	;no tens of minutes: blank
		CALL	DIGIT
FMTIME3	LD	(DE),A
		INC	DE
		LD	A,L
		CALL	DIGIT
		LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		INC	DE
		LD	A,B
		CALL	TENS
		LD	L,A
		LD	A,H
		CALL	DIGIT
		LD	(DE),A
		INC	DE
		LD	A,L
		CALL	DIGIT
		LD	(DE),A
		RET

; A (0-99) split: H the tens, A the units.
TENS	LD	H,0
TENS1	SUB	10
		JR	C,TENS2
		INC	H
		JR	TENS1
TENS2	ADD	A,10
		RET

; Is the puzzle done?  Nothing may be moving (STILLX) and the engine must stand
; alone.  SIDE and DIST say, for each car by its weight, the siding it
; stands wholly in (1 to 3, or 0 none) and how far its nearer
; end is from the buffer; each siding must then hold its goal's cars,
; nearest the buffer first, and no others.
CHECK	LD	A,(SOLVED)
		OR	A
		RET	NZ
		LD	A,(FLAGS)
		AND	F_TURN
		JP	NZ,CHECKT
		LD	(SIDE+1),A
		LD	(SIDE+2),A
		LD	(SIDE+3),A
		LD	C,1
CHECK1	LD	A,C
		CALL	RECIX
		LD	A,(IX+C_N)
		OR	A
		JR	Z,CHECK8
		CALL	STILLX
		RET	NZ
		LD	A,(IX+C_NOSE)
		OR	A
		JR	Z,CHECK2
		LD	A,(IX+C_N)
		DEC	A
		RET	NZ
CHECK2	PUSH	BC
		PUSH	IX
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		EX	DE,HL	;DE = its vehicles
		CALL	STEPSX	;HL = its steps
		LD	B,(IX+C_N)
CHECK3	LD	A,(DE)
		INC	DE
		PUSH	DE
		PUSH	BC
		LD	C,A	;the vehicle's weight
		LD	A,(HL)	;its two ends
		LD	DE,7
		ADD	HL,DE
		LD	B,(HL)
		INC	HL
		CP	B
		JR	NC,CHECK4
		LD	D,A
		LD	A,B
		LD	B,D
CHECK4	LD	D,A	;D the higher end, B the lower
		LD	A,C
		CP	ENGINE
		JR	Z,CHECK7
		PUSH	HL
		LD	HL,SIDES	;wholly in which siding?
		LD	E,1
CHECK5	LD	A,(HL)		;not if it starts short of the first step
		INC	HL
		DEC	A
		CP	B
		JR	NC,CHECK5A
		LD	A,(HL)		;or runs past the buffer's
		CP	D
		JR	C,CHECK5A
		SUB	D		;how far from its buffer
		JR	CHECK6
CHECK5A	INC	HL
		INC	E
		LD	A,E
		CP	4
		JR	C,CHECK5
		POP	HL
		JR	CHECK7
CHECK6	LD	B,0
		LD	HL,DIST
		ADD	HL,BC
		LD	(HL),A
		LD	HL,SIDE
		ADD	HL,BC
		LD	(HL),E
		POP	HL
CHECK7	POP	BC
		POP	DE
		DJNZ	CHECK3
		POP	BC
CHECK8	INC	C
		LD	A,C
		CP	5
		JP	NZ,CHECK1
		LD	HL,GOALL	;each siding as its goal
		LD	E,1
CHECK9	PUSH	HL
		CALL	CKSIDE
		POP	HL
		RET	NZ
		INC	HL
		INC	HL
		INC	HL
		INC	E
		LD	A,E
		CP	4
		JR	C,CHECK9
CHECKOK	LD	A,1
		LD	(SOLVED),A
		LD	A,20
		LD	(BEEPT),A
		LD	HL,M_DONE
		LD	A,60
		CALL	SAY
		CALL	BESTAT		;then the time: b if it is the level's best
		LD	E,(HL)		;yet, kept; t if not, and the best after it
		INC	HL
		LD	D,(HL)
		DEC	HL
		LD	A,D
		OR	E
		JR	Z,DONE1		;no best yet
		PUSH	HL
		EX	DE,HL
		LD	DE,(TSECS)
		SCF			;the best less the time less 1: carry
		SBC	HL,DE		;unless this was faster
		POP	HL
		JR	C,DONE2
DONE1	LD	DE,(TSECS)
		LD	(HL),E
		INC	HL
		LD	(HL),D
		LD	HL,(TSECS)
		LD	DE,TBUF
		LD	A,P_B
		CALL	FMTIME
		LD	HL,TBUF
		LD	A,115
		CALL	QSAY
		JR	DONEF
DONE2	PUSH	HL
		LD	HL,(TSECS)
		LD	DE,TBUF
		LD	A,P_T
		CALL	FMTIME
		LD	HL,TBUF
		LD	A,90
		CALL	QSAY
		POP	HL
		CALL	SAYBEST
DONEF	CALL	BESTFAT		;then the fuel: bF if it is the level's least
		LD	E,(HL)		;yet, kept; F if not, and the least after it
		INC	HL
		LD	D,(HL)
		DEC	HL
		LD	A,D
		OR	E
		JR	Z,DONEF1	;no least yet
		PUSH	HL
		CALL	FUELNOW
		EX	DE,HL
		SCF			;the least less the fuel less 1: carry
		SBC	HL,DE		;unless this took less
		POP	HL
		JR	C,DONEF2
DONEF1	PUSH	HL
		CALL	FUELNOW
		EX	DE,HL
		POP	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		CALL	FUELNOW
		LD	DE,FBUF
		LD	A,P_B
		CALL	FMTFUEL
		LD	HL,FBUF
		LD	A,115
		JP	QSAY
DONEF2	PUSH	HL
		CALL	FUELNOW
		LD	DE,FBUF
		XOR	A
		CALL	FMTFUEL
		LD	HL,FBUF
		LD	A,90
		CALL	QSAY
		POP	HL
		JP	SAYLEAST

; A turn level is done when nothing moves and the engine, with all
; three cars coupled, stands wholly on the loop facing anticlockwise:
; down the loop's numbers.
CHECKT	CALL	FINDENG
		RET	Z
		LD	A,(IX+C_N)
		CP	4
		RET	NZ
		CALL	STILLX
		RET	NZ
		CALL	STEPSX		;every step on the loop
		LD	A,(LOOPS)
		LD	C,A
		LD	B,32
CHECKT1	LD	A,(HL)
		CP	C
		RET	NC
		INC	HL
		DJNZ	CHECKT1
		PUSH	IX		;E = 8 times the engine's place in it
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		LD	E,0
CHECKT2	LD	A,(HL)
		CP	ENGINE
		JR	Z,CHECKT3
		INC	HL
		LD	A,E
		ADD	A,8
		LD	E,A
		JR	CHECKT2
CHECKT3	CALL	STEPSX		;its nose's step, and the one behind it
		LD	D,0
		ADD	HL,DE
		LD	A,(IX+C_NOSE)
		DEC	A
		JR	Z,CHECKT4	;it faces the head
		LD	DE,7
		ADD	HL,DE
		LD	A,(HL)
		DEC	HL
		LD	B,(HL)
		JR	CHECKT5
CHECKT4	LD	A,(HL)
		INC	HL
		LD	B,(HL)
CHECKT5	CALL	HEADUP		;1: it faces up the numbers, clockwise
		OR	A
		RET	NZ
		JP	CHECKOK

; Z when consist IX is as good as standing: slower than 64.  Stock
; leaning down a slope on a car that stands against a buffer is nudged
; on a little every tic and never quite stops; it counts as standing.
STILLX	LD	L,(IX+C_V)
		LD	H,(IX+C_VH)
		BIT	7,H
		CALL	NZ,NEGHL
		LD	A,L
		AND	0C0H
		OR	H
		RET

; Z when siding E holds the cars of the goal at HL, in its order, and
; no others.
CKSIDE	LD	D,0	;the least the next car's distance may be
		LD	C,0	;how many the goal names
		LD	B,3
CKSIDE1	LD	A,(HL)
		INC	HL
		OR	A
		JR	Z,CKSIDE2
		PUSH	HL
		PUSH	BC
		LD	C,A
		LD	B,0
		LD	HL,SIDE
		ADD	HL,BC
		LD	A,(HL)
		CP	E
		JR	NZ,CKSIDE5
		LD	HL,DIST
		ADD	HL,BC
		LD	A,(HL)
		CP	D
		JR	C,CKSIDE5
		INC	A
		LD	D,A
		POP	BC
		POP	HL
		INC	C
		DJNZ	CKSIDE1
CKSIDE2	LD	HL,SIDE+1	;and as many stand there as it names
		LD	B,3
		LD	D,0
CKSIDE3	LD	A,(HL)
		INC	HL
		CP	E
		JR	NZ,CKSIDE4
		INC	D
CKSIDE4	DJNZ	CKSIDE3
		LD	A,D
		CP	C
		RET
CKSIDE5	POP	BC
		POP	HL
		XOR	A
		INC	A
		RET

; The seven patterns for F held: which way, the notch, and the speed in
; tenths of a segment a second.  A tic's speed is 1/115 of that.
READOUT	LD	HL,W_ST
		LD	A,(NOTCH)
		OR	A
		JR	Z,READ1
		LD	HL,W_AH
		JP	P,READ1
		LD	HL,W_BA
READ1	LD	A,(BRAKE)
		OR	A
		JR	Z,READ2
		LD	HL,W_BR
READ2	LD	DE,RDBUF
		LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		LD	A,(HL)
		LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		INC	DE
		LD	A,(NOTCH)
		OR	A
		JP	P,READ3
		NEG
READ3	OR	A
		JR	Z,READ4
		CALL	DIGIT
READ4	LD	(DE),A
		INC	DE
		XOR	A
		LD	(DE),A
		INC	DE
		PUSH	DE
		LD	HL,(ENGV)
		BIT	7,H
		CALL	NZ,NEGHL
		LD	C,115
		CALL	UDIV
		LD	A,H
		OR	A
		JR	NZ,READ5
		LD	A,L
		CP	100
		JR	C,READ6
READ5	LD	A,99
READ6	LD	B,0
READ7	SUB	10
		JR	C,READ8
		INC	B
		JR	READ7
READ8	ADD	A,10
		LD	C,A
		POP	DE
		LD	A,B
		CALL	DIGIT
		LD	(DE),A
		INC	DE
		LD	A,C
		CALL	DIGIT
		LD	(DE),A
		RET

; A = the pattern for digit A.  HL, DE kept.
DIGIT	PUSH	HL
		PUSH	DE
		LD	E,A
		LD	D,0
		LD	HL,DIGITS
		ADD	HL,DE
		LD	A,(HL)
		POP	DE
		POP	HL
		RET
