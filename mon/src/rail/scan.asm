; scan.asm -- part of rail.asm: the start, the display's scan and the way out.

START		DI
		LD	SP,STACK
		LD	A,(HW_LIST)	;with the SIO board, the ROM at 0000, for
		AND	02H		;the way out
		JR	Z,START1
		XOR	A
		LD	(RRSTATE),A
		OUT	(RAMROM),A
START1		LD	HL,VARS		;everything 0
		LD	DE,VARS+1
		LD	BC,VARSEND-VARS-1
		LD	(HL),0
		LDIR
		LD	HL,PLA		;both sets of planes dark
		CALL	DARK
		LD	HL,PLB
		CALL	DARK
		LD	A,PLA/256
		LD	(FRONT),A
		LD	A,PLB/256
		LD	(SPARE),A
		LD	HL,SEQ		;the fifteen rounds, eight writes each
		LD	DE,SEQTAB
		LD	C,15
START2		LD	A,(HL)
		INC	HL
		LD	B,8
START3		LD	(DE),A
		INC	DE
		DJNZ	START3
		DEC	C
		JR	NZ,START2
		CALL	NEWGAME

; Wait until no key has been down for 64 ms, so the key that started
; this is not taken as one of ours.
WAITUP		LD	B,64
WAIT1		LD	A,TX
		OUT	(P40),A
		LD	C,0
WAIT2		DEC	C
		JR	NZ,WAIT2
		IN	A,(P40)
		AND	KEYS
		CP	KEYS
		JR	NZ,WAITUP
		DJNZ	WAIT1

; A cycle of the scan, then a slice of the work with the display dark.
; A write steps the panel's column counter and lights the new column,
; so the byte for column n+1 goes out when a read says n.
MAIN		LD	A,(FRONT)
		LD	H,A
		LD	D,SEQTAB/256
		LD	E,119
SCAN1		LD	A,(DE)		;7   this write's plane
		LD	B,A		;4
		IN	A,(P40)		;11  the column lit now
		INC	A		;4
		AND	7		;7
		OR	B		;4
		LD	L,A		;4
		LD	A,(HL)		;7
		OUT	(P40),A		;11
		DEC	E		;4
		JP	P,SCAN1		;10  73 in all
		LD	A,TX
		OUT	(P40),A
		LD	A,(SLICE)
		INC	A
		CP	NSLICE
		JR	C,MAIN1
		XOR	A
MAIN1		LD	(SLICE),A
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,SLICES
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		CALL	JPHL
		CALL	ROUTEN
		JP	MAIN
JPHL		JP	(HL)

NSLICE		EQU	11
SLICES		DW	S_KEYS,S_MOVE0,S_MOVE1,S_CLEAR,S_SUM0,S_SUM1
		DW	S_SEG0,S_SEG1,S_SEG2,S_SEG3,S_LAMPS

; Fill the 32 bytes of planes at HL with dark.
DARK		LD	B,32
DARK1		LD	(HL),TX
		INC	HL
		DJNZ	DARK1
		RET

;----------------------------------------------------------------------
; The keys.  Eight writes step through the columns; each read gives a
; column's two rows.  Key k below 8 is row 0 of column k, key 8+k row 1.
; A key counts once it has read down on two tics running.
S_KEYS		LD	HL,0		;L: keys 0-7 down, H: keys 8-E
		LD	C,0		;F
		LD	B,8
KEY1		LD	A,TX
		OUT	(P40),A
		LD	A,12		;let the key lines settle, 190 T
KEY1A		DEC	A
		JR	NZ,KEY1A
		IN	A,(P40)
		LD	E,A
		AND	7
		LD	D,1		;D = this column's bit
		JR	Z,KEY3
KEY2		SLA	D
		DEC	A
		JR	NZ,KEY2
KEY3		BIT	3,E
		JR	NZ,KEY4
		LD	A,L
		OR	D
		LD	L,A
KEY4		BIT	4,E
		JR	NZ,KEY5
		LD	A,H
		OR	D
		LD	H,A
KEY5		BIT	5,E
		JR	Z,KEY6
		LD	C,1
KEY6		DJNZ	KEY1
		LD	DE,(KPREV)
		LD	(KPREV),HL
		LD	A,L
		AND	E
		LD	L,A
		LD	A,H
		AND	D
		LD	H,A		;HL = the keys down
		LD	DE,(KHELD)
		LD	(KHELD),HL
		LD	A,E
		CPL
		AND	L
		LD	E,A
		LD	A,D
		CPL
		AND	H
		LD	D,A		;DE = the keys newly down

		LD	A,C		;F+E: out
		LD	(FDOWN),A
		OR	A
		JR	Z,KEY7
		BIT	6,H
		JP	NZ,LEAVE
KEY7		XOR	A		;2: the brake, while it is down
		BIT	2,L
		JR	Z,KEY8
		INC	A
KEY8		LD	(BRAKE),A
		BIT	2,E		;and it shuts the throttle
		CALL	NZ,SHUT
		BIT	0,E		;0: coast
		CALL	NZ,SHUT
		BIT	1,E		;1: the left points
		JR	Z,KEY9
		LD	A,(PTL)
		XOR	1
		LD	(PTL),A
KEY9		BIT	3,E		;3: the right points
		JR	Z,KEY10
		LD	A,(PTR)
		XOR	1
		LD	(PTR),A
KEY10	BIT	7,E		;7: the level before
		JR	Z,KEY10E
		PUSH	HL
		PUSH	DE
		CALL	LEVPREV
		POP	DE
		POP	HL
KEY10E	BIT	1,D		;9: the next level
		JR	Z,KEY10F
		PUSH	HL
		PUSH	DE
		CALL	LEVNEXT
		POP	DE
		POP	HL
KEY10F	BIT	3,D		;B: the level dealt again
		JR	Z,KEY10B
		PUSH	HL
		PUSH	DE
		CALL	NEWGAME
		POP	DE
		POP	HL
KEY10B	BIT	5,D		;D: the time so far, then the best
		JR	Z,KEY10H
		PUSH	HL
		PUSH	DE
		CALL	SAYTIME
		POP	DE
		POP	HL
KEY10H	BIT	5,E		;5: the fuel so far, then the least
		JR	Z,KEY10I
		PUSH	HL
		PUSH	DE
		CALL	SAYFUEL
		POP	DE
		POP	HL
KEY10I	BIT	2,D		;A: the track bright and the stock dark, or back
		JR	Z,KEY10G
		PUSH	HL
		PUSH	DE
		CALL	INVTOG
		POP	DE
		POP	HL
KEY10G	BIT	4,D		;C: the next view, and its name
		JR	Z,KEY10C
		PUSH	HL
		PUSH	DE
		LD	A,(VIEW)
		INC	A
		CP	NVIEW
		JR	C,KEY10D
		XOR	A
KEY10D	LD	(VIEW),A
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,VNAMES
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	A,45
		CALL	SAY
		POP	DE
		POP	HL
KEY10C	BIT	0,D	;8: uncouple
		JR	Z,KEY10A
		PUSH	HL
		PUSH	DE
		CALL	UNCPL
		POP	DE
		POP	HL
KEY10A	LD	A,L	;4 and 6: the throttle, repeating while held
		AND	50H
		JR	NZ,KEY11
		LD	(REP),A
		RET
KEY11		LD	A,E
		AND	50H
		JR	Z,KEY12
		XOR	A		;newly down: a notch now
		LD	(REP),A
		JR	KEY13
KEY12		LD	A,(REP)		;held: after 14 tics, a notch every 6
		INC	A
		LD	(REP),A
		CP	14
		RET	C
		SUB	6
		LD	(REP),A
KEY13		BIT	6,L
		CALL	NZ,MORE
		BIT	4,L
		CALL	NZ,LESS
		RET

SHUT		XOR	A
		LD	(NOTCH),A
		RET
MORE		LD	A,(NOTCH)
		CP	8
		RET	Z
		INC	A
		LD	(NOTCH),A
		RET
LESS		LD	A,(NOTCH)
		CP	0F8H
		RET	Z
		DEC	A
		LD	(NOTCH),A
		RET

; Back to the monitor, by a soft reset.
LEAVE		LD	A,0FEH
		LD	(SOFT_RST_FLAG),A
		JP	0000H
