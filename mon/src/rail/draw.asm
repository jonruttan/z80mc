; draw.asm -- part of rail.asm: the picture: the views, the segments, the lamps.

;----------------------------------------------------------------------
; The picture.  Each step a consist stands on adds its vehicle's weight
; to its segment's sum; a segment's level is half its sum, 15 at most.
; The engine is 4 a step, so a segment full of engine is 15; the cars
; are 3, 2 and 1.
; Track with nothing on it glows at level 1: the loop always, and a
; siding while its points are set for it, so the display shows which
; way a backing train will go.
S_CLEAR		LD	HL,SUM
		LD	B,MAXSEG
CLEAR1		LD	(HL),0
		INC	HL
		DJNZ	CLEAR1
		LD	A,(SPARE)
		LD	H,A
		LD	L,0
		CALL	DARK
		CALL	ROUTE0
		LD	A,(SOLVED)	;the clock, while the puzzle is open: a tic
		OR	A		;is 9/256 of a second
		JR	NZ,CLEAR1B
		LD	A,(TFRAC)
		ADD	A,9
		LD	(TFRAC),A
		JR	NC,CLEAR1B
		LD	HL,(TSECS)
		INC	HL
		LD	(TSECS),HL
CLEAR1B		CALL	CHECK
		XOR	A		;words on the digits, not the track: the figures
		LD	(TEXTON),A	;while F is held, or something being said
		LD	A,(FDOWN)
		OR	A
		JR	Z,CLEAR2
		CALL	READOUT
		LD	HL,RDBUF
		JR	CLEAR3
CLEAR2	LD	A,(SAYT)
		OR	A
		RET	Z
		DEC	A
		LD	(SAYT),A
		JR	NZ,CLEAR2A
		LD	A,(REDEAL)	;said: a lost level is dealt again
		OR	A
		JP	NZ,NEWGAME
		LD	A,(SAYQ+2)	;or the next thing waiting to be said
		OR	A
		RET	Z
		LD	(SAYT),A
		LD	HL,(SAYQ)
		LD	(SAYP),HL
		LD	HL,SAYQ+3
		LD	DE,SAYQ
		LD	BC,9
		LDIR
		XOR	A
		LD	(SAYQ+11),A
		LD	(TLIVE),A
CLEAR2A	LD	A,(TLIVE)	;D's time, or 5's fuel, kept up to date
		DEC	A
		CALL	Z,FMTNOW
		LD	A,(TLIVE)
		CP	2
		CALL	Z,FFNOW
		LD	HL,(SAYP)
CLEAR3	LD	A,1
		LD	(TEXTON),A
		LD	A,(SPARE)	;each pattern into all four planes: full
		LD	D,A
		LD	E,0
		LD	B,7
CLEAR4	LD	A,(HL)
		INC	HL
		OR	TX
		PUSH	DE
		LD	C,4
CLEAR5	LD	(DE),A
		PUSH	AF
		LD	A,E
		ADD	A,8
		LD	E,A
		POP	AF
		DEC	C
		JR	NZ,CLEAR5
		POP	DE
		INC	E
		DJNZ	CLEAR4
		RET

S_SUM0	LD	A,1
		CALL	SUMC
		LD	A,2
		JR	SUMC
S_SUM1	LD	A,3
		CALL	SUMC
		LD	A,4
; Add consist A's weights, unless it is blinking and this is the dark
; half of the blink.
SUMC	CALL	RECIX
		LD	A,(IX+C_N)
		OR	A
		RET	Z
		LD	A,(IX+C_ALARM)
		OR	A
		JR	Z,SUMC1
		LD	A,(TICK)
		AND	8
		RET	NZ
SUMC1	XOR	A		;what the land does to it is worked out on the way
		LD	(TKIND),A
		LD	(TGK),A
		LD	(TBENDS),A
		INC	A
		LD	(TFIRST),A
		LD	A,0FFH
		LD	(TSEG),A
		CALL	STEPSX		;which way is towards the head, at its head
		LD	A,(HL)
		INC	HL
		LD	B,(HL)
		CALL	HEADUP
		LD	(TINC),A
		PUSH	IX
		POP	HL
		LD	DE,C_VEH
		ADD	HL,DE
		EX	DE,HL	;DE = its vehicles
		CALL	STEPSX	;HL = its steps
		LD	A,(IX+C_N)
SUMC2	PUSH	AF
		LD	A,(DE)
		LD	C,A
		CALL	MASSOF
		LD	(TMASS),A
		LD	A,(VIEW)		;trAin: every vehicle at its own weight
		OR	A
		JR	Z,SUMC3
		LD	A,C		;the engine always
		CP	ENGINE
		JR	Z,SUMC3
		LD	C,0		;GoAL, HiLLS, routE: no cars
		LD	A,(VIEW)
		CP	4
		JR	NZ,SUMC3
		LD	C,1		;coUPLE: loose stock dim, the engine's cars bright
		LD	A,(IX+C_NOSE)
		OR	A
		JR	Z,SUMC3
		LD	C,3
SUMC3
		INC	DE
		PUSH	DE
		CALL	SUMVEH
		POP	DE
		POP	AF
		DEC	A
		JR	NZ,SUMC2
		LD	A,(TGK)
		LD	(IX+C_GK),A
		LD	A,(TBENDS)
		LD	(IX+C_BENDS),A
		RET

; Add weight C for the eight steps at HL, and work out the land under
; them.  HL moves past them.
SUMVEH	LD	B,8
SUMVEH1	LD	A,(HL)
		INC	HL
		LD	D,A		;the step
		RRCA
		RRCA
		RRCA
		AND	1FH		;its segment
		LD	E,A
		LD	A,(TSEG)
		CP	E
		CALL	NZ,NEWSEG
		LD	A,(TKIND)
		OR	A
		CALL	NZ,ONHILL
		LD	D,0
		PUSH	HL
		LD	HL,SUM
		ADD	HL,DE
		LD	A,(HL)
		ADD	A,C
		LD	(HL),A
		POP	HL
		DJNZ	SUMVEH1
		RET

; The consist has come onto segment E, at step D (HL is past it in the
; list).  TKIND is the segment's slope in this level's land: 0 level,
; above 0 down is up the numbers, below 0 down them.  TINC is 1 when the
; consist's head is up the numbers here.  A change between a level
; segment and an upright one is a corner.
NEWSEG	PUSH	HL
		PUSH	BC
		LD	A,E
		LD	(TSEG),A
		PUSH	HL
		LD	B,0
		LD	C,E
		LD	A,E
		PUSH	DE
		CALL	SEGAT
		POP	DE
		INC	HL
		INC	HL
		LD	A,(HL)
		AND	F_UP
		PUSH	AF
		LD	HL,(LANDP)
		ADD	HL,BC
		LD	C,(HL)		;C = its sort
		POP	AF
		LD	B,A		;B = 1 for an upright
		POP	HL
		LD	A,(TFIRST)
		OR	A
		JR	Z,NEWSEG1
		XOR	A		;its first step: nothing to compare with
		LD	(TFIRST),A
		JR	NEWSEG4
NEWSEG1	LD	A,D		;the step before it in the list is beyond one of
		AND	7		;this segment's ends: towards the head is up the
		CP	7		;numbers if that is the high end
		LD	A,0
		JR	NZ,NEWSEG2
		INC	A
NEWSEG2	LD	(TINC),A
		LD	A,(TUP)
		CP	B
		JR	Z,NEWSEG4
		LD	HL,TBENDS
		INC	(HL)
NEWSEG4	LD	A,B
		LD	(TUP),A
		LD	A,C
		LD	(TKIND),A
		POP	BC
		POP	HL
		RET
; A = 1 when a consist with its head at step A and the step behind it
; at B has its head up the numbers: B just below, or B beyond the low
; end of A's segment.
HEADUP	LD	C,A
		DEC	A
		CP	B
		LD	A,1
		RET	Z
		LD	A,C
		INC	A
		CP	B
		LD	A,0
		RET	Z
		LD	A,C
		AND	7
		LD	A,0
		RET	NZ
		INC	A
		RET

; A step on a slope A: above 0, down is up the numbers; below, down
; them; the size its steepness.  The step's mass times the steepness is
; added to the pull when down is towards the head, taken off when not.
ONHILL	PUSH	HL
		PUSH	BC
		LD	C,A
		OR	A
		JP	P,ONHILL1
		NEG
ONHILL1	LD	B,A
		XOR	A
		LD	HL,TMASS
ONHILL2	ADD	A,(HL)
		DJNZ	ONHILL2
		LD	B,A		;B = mass times steepness
		LD	A,(TINC)	;bit 7: the head is up the numbers
		RRCA
		XOR	C		;set: down is towards the head
		LD	HL,TGK
		LD	A,(HL)
		JP	M,ONHILL3
		SUB	B
		JR	ONHILL4
ONHILL3	ADD	A,B
ONHILL4	LD	(HL),A
		POP	BC
		POP	HL
		RET

; routE.  From the end of the engine's consist that leads, each step
; adds 3 while the train would still be rolling with the throttle shut,
; 1 beyond, as far as a buffer, the next vehicle or 60 steps.  It is
; followed 6 steps after every slice, into RSUM; once a tic, if the
; following is done, RSUM becomes RSHOW, which the picture adds in, and
; it starts again.
ROUTE0	LD	A,(VIEW)
		CP	3
		JR	Z,ROUTE0A
		XOR	A
		LD	(RT_ON),A
		RET
ROUTE0A	LD	A,(RT_ON)
		OR	A
		RET	NZ
		LD	HL,RSUM
		LD	DE,RSHOW
		LD	BC,MAXSEG
		LDIR
		LD	HL,RSUM
		LD	B,MAXSEG
ROUTE0B	LD	(HL),0
		INC	HL
		DJNZ	ROUTE0B
		LD	A,60
		LD	(RT_N),A
		CALL	FINDENG
		RET	Z
		LD	L,(IX+C_V)
		LD	H,(IX+C_VH)
		LD	A,H
		OR	L
		JR	Z,ROUTE1
		LD	A,H		;moving: the way it is going
		JR	ROUTE3
ROUTE1	LD	A,(NOTCH)		;standing: the way the throttle points, or
		OR	A		;ahead
		JR	Z,ROUTE2
		XOR	(IX+C_NOSE)
		JR	ROUTE3
ROUTE2	LD	A,(IX+C_NOSE)
ROUTE3	RLCA			;bit 7 clear: its head leads
		AND	1
		XOR	1
		LD	(RT_DIR),A
		BIT	7,H
		CALL	NZ,NEGHL
		ADD	HL,HL		;how far it would roll: a 32nd of its speed,
		ADD	HL,HL		;less a quarter of that, in steps
		ADD	HL,HL
		LD	A,H
		LD	B,A
		SRL	A
		SRL	A
		LD	C,A
		LD	A,B
		SUB	C
		LD	(RT_LEFT),A
		CALL	STEPSX
		LD	A,(RT_DIR)
		OR	A
		JR	Z,ROUTE4
		LD	A,(HL)
		INC	HL
		LD	B,(HL)
		JR	ROUTE5
ROUTE4	CALL	LENX
		DEC	A
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	A,(HL)
		DEC	HL
		LD	B,(HL)
ROUTE5	LD	(RT_CUR),A
		LD	A,B
		LD	(RT_PREV),A
		LD	A,1
		LD	(RT_ON),A
		RET

; Follow the route 6 steps more.
ROUTEN	LD	A,(RT_ON)
		OR	A
		RET	Z
		LD	B,6
ROUTEN1	PUSH	BC
		LD	A,(RT_PREV)
		LD	B,A
		LD	A,(RT_CUR)
		CALL	NEXT
		JR	C,ROUTEN3
		LD	E,A
		LD	H,OCC/256
		LD	L,A
		LD	A,(HL)
		OR	A
		JR	NZ,ROUTEN3
		LD	A,(RT_CUR)
		LD	(RT_PREV),A
		LD	A,E
		LD	(RT_CUR),A
		LD	C,1
		LD	A,(RT_LEFT)
		OR	A
		JR	Z,ROUTEN2
		DEC	A
		LD	(RT_LEFT),A
		LD	C,3
ROUTEN2	LD	A,E
		RRCA
		RRCA
		RRCA
		AND	1FH
		LD	E,A
		LD	D,0
		LD	HL,RSUM
		ADD	HL,DE
		LD	A,(HL)
		ADD	A,C
		LD	(HL),A
		LD	HL,RT_N
		DEC	(HL)
		JR	Z,ROUTEN3
		POP	BC
		DJNZ	ROUTEN1
		RET
ROUTEN3	POP	BC
		XOR	A
		LD	(RT_ON),A
		RET
S_SEG0	LD	A,(VIEW)
		CP	1
		CALL	Z,GOALSUM
		LD	A,(VIEW)
		CP	2
		CALL	Z,HILLSUM
		LD	A,(VIEW)
		CP	3
		CALL	Z,ROUTSUM
		XOR	A
		JP	SEGS

; routE: the route last followed, added in.
ROUTSUM	LD	HL,RSHOW
		LD	DE,SUM
		LD	B,MAXSEG
ROUTS1	LD	A,(DE)
		ADD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	ROUTS1
		RET

; HiLLS: every segment at least as bright as it is high.
HILLSUM	LD	A,(NSEG)	;the heights follow the sorts
		LD	E,A
		LD	D,0
		LD	HL,(LANDP)
		ADD	HL,DE
		LD	DE,SUM
		LD	B,A
HILLS1	LD	A,(DE)
		CP	(HL)
		JR	NC,HILLS2
		LD	A,(HL)
		LD	(DE),A
HILLS2	INC	HL
		INC	DE
		DJNZ	HILLS1
		RET

; GoAL: each siding's segments as full of the car that is to stand
; there, the buffer's segment first.
GOALSUM	LD	A,(SIDES+1)
		LD	HL,GOALL
		CALL	GOALS0
		LD	A,(SIDES+3)
		LD	HL,GOALR
		CALL	GOALS0
		LD	A,(SIDES+5)
		LD	HL,GOAL3
GOALS0	OR	A		;no such siding
		RET	Z
		RRCA
		RRCA
		RRCA
		AND	1FH
		ADD	A,SUM&0FFH
		LD	E,A
		LD	A,SUM/256
		ADC	A,0
		LD	D,A
GOALS1	LD	B,3
GOALS2	LD	A,(HL)
		INC	HL
		ADD	A,A
		ADD	A,A
		ADD	A,A
		JR	Z,GOALS4
		EX	DE,HL
		CP	(HL)
		JR	C,GOALS3
		LD	(HL),A
GOALS3	EX	DE,HL
GOALS4	DEC	DE
		DJNZ	GOALS2
		RET

S_SEG1		LD	A,8
		JR	SEGS
S_SEG2		LD	A,16
		JR	SEGS
S_SEG3		LD	A,24

; Eight segments from A, as far as the layout has them: their levels
; into the planes not on show.
SEGS		LD	C,A
		LD	A,(TEXTON)
		OR	A
		RET	NZ
		LD	A,C
		LD	B,8
SEGS1		PUSH	BC
		PUSH	AF
		LD	HL,NSEG
		CP	(HL)
		JR	NC,SEGS5
		CALL	SEGAT
		INC	HL
		INC	HL
		BIT	3,(HL)		;F_TUN
		JR	NZ,SEGST
		POP	AF
		PUSH	AF
		LD	E,A
		LD	D,0
		LD	HL,SUM
		ADD	HL,DE
		LD	A,(HL)
		SRL	A
		CP	16
		JR	C,SEGS2
		LD	A,15
SEGS2		OR	A		;empty track shows at level 1, unless it
		JR	NZ,SEGS4	;glows only while points are set for it
		LD	A,E
		CALL	SEGAT
		INC	HL
		INC	HL
		LD	A,(HL)
		AND	F_GLOWL
		LD	A,(PTL)
		JR	NZ,SEGS2A
		LD	A,(HL)
		AND	F_GLOWR
		JR	Z,SEGS3
		LD	A,(PTR)
SEGS2A		OR	A
		JR	Z,SEGS4
SEGS3		LD	A,1
SEGS4		OR	A		;inverted: levels 1-15 shown as 15-1, so the
		JR	Z,SEGS4A	;track is bright and the stock dark; what is
		LD	C,A		;dark stays dark
		LD	A,(INVERT)
		OR	A
		LD	A,C
		JR	Z,SEGS4A
		LD	A,16
		SUB	C
SEGS4A		LD	C,A
		POP	AF
		PUSH	AF
		CALL	SEGAT
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		CALL	SETLEV
		POP	AF
		INC	A
		POP	BC
		DJNZ	SEGS1
		RET
SEGS5		POP	AF
		POP	BC
		RET
SEGST		POP	AF		;a tunnel: lit at 1, or at TUNLEV while any
		PUSH	AF		;of its steps is stood on, whatever the view
		ADD	A,A
		ADD	A,A
		ADD	A,A
		LD	L,A
		LD	H,OCC/256
		LD	B,8
SEGST1		LD	A,(HL)
		OR	A
		LD	A,TUNLEV
		JR	NZ,SEGS4
		INC	L
		DJNZ	SEGST1
		LD	A,1
		JR	SEGS4

; Level C for the bits D of column E, in the planes not on show.
SETLEV		LD	A,(SPARE)
		LD	H,A
		LD	L,E
		LD	B,4
SETLEV1		SRL	C
		JR	NC,SETLEV2
		LD	A,(HL)
		OR	D
		LD	(HL),A
SETLEV2		LD	A,L
		ADD	A,8
		LD	L,A
		DJNZ	SETLEV1
		RET

; The lamps, and the new picture on show.
S_LAMPS	CALL	FINDENG	;the engine's speed, above 0 ahead
		LD	L,(IX+C_V)
		LD	H,(IX+C_VH)
		BIT	7,(IX+C_NOSE)
		CALL	NZ,NEGHL
		LD	(ENGV),HL
		LD	A,(PTL)	;x1: the left points
		LD	D,40H
		CALL	LAMP
		LD	A,(NOTCH)	;x2: the throttle
		OR	A
		JP	P,LAMPS1
		NEG
LAMPS1		CALL	BRIGHT
		LD	D,20H
		CALL	SETLAMP
		LD	A,(NOTCH)	;x3: astern, asked for or rolling
		OR	A
		JR	NZ,LAMPS2
		LD	A,(ENGV+1)
LAMPS2		RLCA
		AND	1
		LD	D,10H
		CALL	LAMP
		LD	A,(BRAKE)	;x4: the brake
		LD	D,08H
		CALL	LAMP
		LD	HL,(ENGV)	;x5: the speed, as the notch that asks for it
		BIT	7,H
		JR	Z,LAMPS3
		XOR	A
		SUB	L
		LD	L,A
		SBC	A,A
		SUB	H
		LD	H,A
LAMPS3		LD	DE,70		;near enough counts
		ADD	HL,DE
		EX	DE,HL
		LD	HL,WANT+2
		LD	BC,0800H
LAMPS4		LD	A,E
		SUB	(HL)
		INC	HL
		LD	A,D
		SBC	A,(HL)
		INC	HL
		JR	C,LAMPS5
		INC	C
		DJNZ	LAMPS4
LAMPS5		LD	A,C
		CALL	BRIGHT
		LD	D,04H
		CALL	SETLAMP
		LD	A,(PTR)		;x6: the right points
		LD	D,02H
		CALL	LAMP
		LD	A,(BEEPT)		;the beeper is the seventh lamp's bit
		OR	A
		JR	Z,LAMPS6
		DEC	A
		LD	(BEEPT),A
		LD	A,15
		LD	D,01H
		CALL	SETLAMP
LAMPS6	LD	A,(FRONT)
		LD	B,A
		LD	A,(SPARE)
		LD	(FRONT),A
		LD	A,B
		LD	(SPARE),A
		RET

; Lamp D full when A is not 0.
LAMP		OR	A
		RET	Z
		LD	A,15
; Lamp D at level A.
SETLAMP		LD	C,A
		LD	E,7
		JP	SETLEV

; A = the level for notch A (0-8).
BRIGHT		LD	E,A
		LD	D,0
		LD	HL,NOTCHLEV
		ADD	HL,DE
		LD	A,(HL)
		RET
