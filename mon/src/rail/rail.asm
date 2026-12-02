; rail.asm -- a railway on the front panel's seven digits.  An engine and
; three cars that couple and uncouple, hills and corners, and a puzzle:
; put the cars in the sidings as GoAL shows.
;
;	x -l asm -- -C Z80 -o rail.hex rail.asm
;
; Load rail.hex with the monitor's H and start it with G8000, or put it
; on the SD card as RAIL.HEX and run it from there.
;
; Keys.
;	4, 6	the throttle, less and more: eight notches ahead, eight
;		astern.  Hold to keep going
;	0	coast: the throttle shut, no brake
;	2	the brake, while held; it shuts the throttle too
;	1, 3	throw the left points, the right points
;	8	uncouple the car farthest from the engine
;	C	the next view; it says which
;	D	the time since the deal, then the level's best
;	B	the level dealt again
;	7, 9	the level before, the next; it says which
;	F	held: the throttle and speed in figures, Ah 5 21 for
;		ahead, notch 5, 2.1 segments a second (bA astern, St
;		stopped, br the brake)
;	F+E	back to the monitor
;
; Lamps, left to right: the left points set for the siding; the
; throttle, brighter with each notch; astern; the brake; the speed,
; brighter as it rises; the right points.  The seventh is the beeper.
;
; The track.  The top and bottom rows of segments and the outer uprights
; of digits 1 and 7 are the main loop.  The middle segments of digits 1
; to 3 and 5 to 7 are two sidings, with a buffer at digit 4.  A train
; running ahead (clockwise) goes straight past both sets of points; it
; backs into a siding.
;
; The track is cut finer than the display: eight steps to a segment,
; segment n being steps 8n to 8n+7.  A vehicle is eight steps long.  The
; track is a layout, data (T_OVAL, near the end): each segment's place
; on the display, and where each of its ends leads, through points or
; to a buffer.  In the oval, 144 steps go round the loop (0 at the left
; of the top row, clockwise), 144-167 are the left siding from its
; points, 168-191 the right from its.
; A layout has up to three sidings for the puzzle; the oval has two,
; the fan three.
;
; The stock is in consists, up to four: each a run of vehicles coupled
; together, with one speed, kept as the list of the steps it stands on,
; head first, so its tail follows where its head went whatever the
; points do afterwards.  OCC says which consist stands on each step.
; The engine's consist couples to what it runs gently into; loose cars
; that meet gently push each other.  One that runs in hard knocks the
; other away, and the one knocked blinks for a moment.  A
; car just uncoupled is pushed, not coupled, until a gap has opened.
;
; The land.  The uprights at each end are hills: the top row is the
; summit and the bottom row the valley, so stock on an upright is pulled
; down it, and a car left there rolls off.  A land gives each segment a
; slope, gentle or steep, and is made for one layout.
;
; Tunnels.  A layout can draw several segments of track as one segment
; of the display.  What is in a tunnel is not shown: the segment glows
; at level 1 while it is empty and brighter while anything is in it.
; The mountain's tunnel is the two uprights of digit 7, standing for six
; segments of gently sloping track with the right points inside.  A consist bent round a
; corner drags.  One that comes to a corner faster than notch 7 runs
; comes off: it stops dead, blinks, and its throttle is shut.
;
; The views, which C goes round:
;	trAin	the stock, each vehicle at its own brightness
;	GoAL	each siding as it should end up
;	HiLLS	the track by its height, the higher the brighter
;	routE	the way ahead as the points are set, bright as far as
;		the train would roll with the throttle shut, to the
;		next buffer or vehicle, seven and a half segments
;		at most
;	coUPLE	the engine's own cars bright, loose stock dim
; The engine shows at full in all of them.
;
; The levels.  A level is a record of data (LEVELS, at the end): its
; layout, where the stock starts, the goal, what each vehicle weighs, how hard the
; engine pulls, how hard the hills do, the land, and whether a knock
; loses.  The cars in a record are placeholders: each deal draws which
; real car stands for each.
;	Sort	the cars behind the engine; a goal drawn at random
;	SHunt	the cars already in the sidings, to be rearranged
;	StEEP	a weak engine at the foot of the hills
;	diP	sidings that slope down to their buffers
;	GLASS	as SHunt, but knock a car and the level is lost
;	tunnEL	the mountain: the oval with a tunnel for its right side
;	turn	the cross: the middle row one line between the two sets
;		of points, a tunnel under digit 4.  Turn the train
;	FAn	the fan: a headshunt and three sidings off it, two sets
;		of points.  Turn the three cars end for end in the middle
;	SHort	the same, the headshunt holding the engine and two cars
;	SLoPE	the fan's sidings sloping to their buffers: a car in
;		each, all three to be gathered in the middle
;	SHuFFLE	the fan, a goal drawn over its three sidings
;
; The puzzle.  The cars are told apart by brightness: three quarters, a
; half and a quarter.  They start behind the engine in an order drawn
; at random, and so is the goal: which of them is to stand in each
; siding, counted from its buffer.  GoAL lights each siding as it should
; end up.  When the cars stand so, the engine has none coupled and
; nothing is moving, the display says donE, and then the time since
; the deal: b  3 25 when it is the level's best yet, t  5 00 and the
; best after it when not.  A level chosen says its best after its name,
; and D the time so far.
; The clock counts a tic as 9/256 of a second, a tic's length on
; average while playing; there is no other clock with interrupts off.
;
; The display.  Interrupts are off and the display is scanned here, a
; column every 73 T states (see mon/src/dim/dim.asm for why).  A
; segment's brightness is a number 0-15, kept as four planes of eight
; bytes, plane k holding bit k of every level.  Fifteen rounds make a
; cycle, plane 3 shown in eight of them, plane 2 in four, plane 1 in
; two and plane 0 in one, mixed so no plane's rounds bunch together.
; A cycle is 120 writes, 2.2 ms.
;
; The work is cut into eleven slices, one after each cycle with the
; display dark: the keys, the physics, then the next picture built into
; the planes not on show, which are swapped in at the last slice.
; Eleven slices are a tic, about 35 ms at 4 MHz (32 standing still,
; more with the physics busy).

P40		EQU	40H		;out: a column's segments; in: the column, the keys
SOFT_RST_FLAG	EQU	0FFDFH		;FE: the next reset is a soft one
RRSTATE		EQU	0FFD9H		;what the interrupt routine maps back at 0000
HW_LIST		EQU	0FF95H		;bit 1: the SIO board
RAMROM		EQU	0C1H		;the SIO board's latch: bit 0, RAM at 0000

TX		EQU	80H		;bit 7 of every byte out is the serial line, kept 1
KEYS		EQU	18H		;in: bits 3 and 4, each 0 when a key in this column is down

; The tables that must each start a page are at A000, clear of the
; program, its variables and its stack, which run up from 8000.
PLA		EQU	0A000H		;two sets of planes, each starting a page
PLB		EQU	0A100H
SEQTAB		EQU	0A200H		;for each write of a cycle, its plane's offset

; Speeds are in 1/4096 of a step a tic.
ROLL	EQU	4	;what rolling takes off a tic
BRK	EQU	160	;and the brake
ONE	EQU	10H	;the high byte of a whole step
COUPLE	EQU	2768	;meeting slower than this, they couple
KNOCKT	EQU	56	;tics a knocked consist blinks
DERAILT	EQU	90	;and one that has come off
CURVE	EQU	7	;what each corner it is bent round takes off a tic
CMAX	EQU	5500	;faster than this into a corner, it comes off
NVIEW	EQU	5
NLEV	EQU	11
F_GLASS	EQU	1	;a level's flags: a knock loses
F_DRAW	EQU	2	;the goal is drawn, not the record's
F_TURN	EQU	4	;the goal is to turn the train, not the sidings
P_T	EQU	27H	;t: a time
P_B	EQU	67H	;b: a best time

OCC	EQU	0A300H	;for each step, the consist on it (1-4) or 0; a page

; A consist.
C_N	EQU	0	;its vehicles; 0, not in use
C_V	EQU	1	;its speed, signed: above 0 is towards its head
C_VH	EQU	2
C_P	EQU	3	;how far into the next step, 0-4095
C_PH	EQU	4
C_NOSE	EQU	5	;1: an engine facing the head; FF: facing the tail; 0: none
C_ALARM	EQU	6	;tics left to blink
C_VEH	EQU	7	;each vehicle's weight, head first: 4 is the engine
C_STEPS	EQU	11	;the steps it stands on, head first, 8 a vehicle
C_GK	EQU	43	;the hills' pull on it: mass-steps, above 0 towards its head
C_BENDS	EQU	44	;the corners it is bent round
CSIZE	EQU	45
ENGINE	EQU	4

MAXSEG		EQU	32		;segments of track at most: 256 steps
F_UP		EQU	1		;a segment's flags: an upright, so a corner
F_GLOWL		EQU	2		;where it meets a level one; it glows only
F_GLOWR		EQU	4		;while the left, the right points are set
F_TUN		EQU	8		;a tunnel: what is on it is not shown
TUNLEV		EQU	5		;a tunnel with something in it shows at this
P_BUF		EQU	80H		;a segment end's points: a buffer, not a link

		ORG	8000H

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
		JR	Z,KEY10G
		PUSH	HL
		PUSH	DE
		CALL	SAYTIME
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
		JP	SAYBEST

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
		LD	(SAYQT),A
		LD	(SAYQ2T),A
		RET

; The seven patterns at HL for A tics, once what is being said, and
; one other thing at most, have been.
QSAY	PUSH	AF
		LD	A,(SAYQT)
		OR	A
		JR	NZ,QSAY1
		POP	AF
		LD	(SAYQP),HL
		LD	(SAYQT),A
		RET
QSAY1	POP	AF
		LD	(SAYQ2P),HL
		LD	(SAYQ2T),A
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
		JP	QSAY
DONE2	PUSH	HL
		LD	HL,(TSECS)
		LD	DE,TBUF
		LD	A,P_T
		CALL	FMTIME
		LD	HL,TBUF
		LD	A,90
		CALL	QSAY
		POP	HL
		JP	SAYBEST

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
		LD	A,(SAYQT)	;or the next thing waiting to be said
		OR	A
		RET	Z
		LD	(SAYT),A
		LD	HL,(SAYQP)
		LD	(SAYP),HL
		LD	HL,(SAYQ2P)
		LD	(SAYQP),HL
		LD	A,(SAYQ2T)
		LD	(SAYQT),A
		XOR	A
		LD	(SAYQ2T),A
		LD	(TLIVE),A
CLEAR2A	LD	A,(TLIVE)	;the time, D's, kept up to date
		OR	A
		CALL	NZ,FMTNOW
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
SEGS4		LD	C,A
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

;----------------------------------------------------------------------
; The offsets of the planes shown in a cycle's fifteen rounds.
SEQ		DB	24,16,24,8,24,16,24,0,24,16,24,8,24,16,24

; The speed each notch asks for, 0 to 8.
WANT		DW	0,282,704,1267,1971,2816,3784,4893,6160

; How a drawn goal shares the cars out over three sidings: how many in
; the first, the second and the third.  Never all three in the third,
; where they may start.
SHAPES		DB	1,1,1, 2,1,0, 1,2,0, 2,0,1, 0,2,1, 1,0,2, 0,1,2, 3,0,0, 0,3,0

; The six orders of the three cars, by weight.
ORDERS		DB	1,2,3, 1,3,2, 2,1,3, 2,3,1, 3,1,2, 3,2,1

; Patterns: bits 0-6 are segments D E F B A G C.
DIGITS		DB	5FH,48H,3BH,79H,6CH,75H,77H,58H,7FH,7CH
M_DONE		DB	6BH,63H,62H,37H,0,0,0		;donE
M_GOAL		DB	57H,63H,7EH,07H,0,0,0		;GoAL
M_TRAIN		DB	27H,22H,7EH,40H,62H,0,0		;trAin
M_HILLS		DB	6EH,40H,07H,07H,75H,0,0		;HiLLS
M_ROUTE		DB	22H,63H,43H,27H,37H,0,0		;routE
M_COUPLE	DB	23H,63H,4FH,3EH,07H,37H,0	;coUPLE
VNAMES		DW	M_TRAIN,M_GOAL,M_HILLS,M_ROUTE,M_COUPLE

; The lands, each for a layout.  First each segment's slope: 0 level;
; above 0, down is up the step numbers, below 0 down them; 1 gentle, 2
; steep (-1 is 0FFH, -2 0FEH).  Then each segment's height, as the sum
; that gives its level in HiLLS.
L_STD		DB	0,0,0,0,0,0,0, 2,2, 0,0,0,0,0,0,0, 0FEH,0FEH, 0,0,0,0,0,0	;the oval
		DB	20,20,20,20,20,20,20, 16,8, 4,4,4,4,4,4,4, 8,16, 12,12,12,12,12,12
L_DIP		DB	0,0,0,0,0,0,0, 2,2, 0,0,0,0,0,0,0, 0FEH,0FEH, 2,2,2,2,2,2	;the oval
		DB	20,20,20,20,20,20,20, 16,8, 4,4,4,4,4,4,4, 8,16, 12,10,8,12,10,8
L_CROSS		DB	0,0,0,0,0,0,0, 2,2, 0,0,0,0,0,0,0, 0FEH,0FEH	;the cross
		DB	0,0,0,0,0,0,0,0
		DB	20,20,20,20,20,20,20, 16,8, 4,4,4,4,4,4,4, 8,16
		DB	12,12,12,12,12,12,12,12
L_FAN		DB	0,0,0,0,0, 0, 0,0,0,0, 0,0,0,0,0,0, 0,0,0,0,0	;the fan: level
		DB	8,8,8,8,8, 8, 8,8,8,8, 8,8,8,8,8,8, 8,8,8,8,8
L_FNS		DB	0,0,0, 0, 0,0,0,0, 0,0,0,0,0,0, 0,0,0,0,0	;the short fan: level
		DB	8,8,8, 8, 8,8,8,8, 8,8,8,8,8,8, 8,8,8,8,8
L_FSLOPE	DB	0,0,0,0,0, 0, 1,1,1,1, 1,1,1,1,1,1, 1,1,1,1,1	;the fan: the sidings
		DB	12,12,12,12,12, 12, 11,10,9,8, 11,10,9,8,7,6, 11,10,9,8,7	;slope down to their buffers
L_MTN		DB	0,0,0,0,0,0,0, 1,1,1, 1,1,1, 0,0,0,0,0,0,0, 0FEH,0FEH	;the mountain
		DB	0,0,0, 0,0,0
		DB	20,20,20,20,20,20,20, 18,16,14, 12,10,8, 4,4,4,4,4,4,4, 8,16
		DB	12,12,12, 12,12,12

; The levels.  A record is:
;	its name's patterns (a word)
;	its layout (a word)
;	the engine's pull: what it adds a tic to a mass of 1 (a word)
;	the hills' pull, in quarters a tic for a step of mass 1 and
;	  steepness 1
;	flags: F_GLASS, F_DRAW, F_TURN
;	its land (a word)
;	the mass of cars 1, 2 and 3 and of the engine; 5 or less in all
;	the goal: three cars for each siding in turn, from its buffer;
;	  0, no more.  Not used with F_DRAW
;	how many consists, then for each: its head's step, 1 if it has
;	  the engine, how many vehicles, and the vehicles head first
;	  (4 the engine).  Its steps run down the numbers from its head.
; Cars 1-3 are placeholders: a deal draws which car each is.
LEVELS		DW	LEV1,LEV2,LEV3,LEV4,LEV5,LEV6,LEV7,LEV8,LEV9,LEV10,LEV11
LEV1		DW	M_SORT,T_OVAL,256
		DB	7,F_DRAW
		DW	L_STD
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	1, 39,1,4, 4,1,2,3
LEV2		DW	M_SHUNT,T_OVAL,256
		DB	7,0
		DW	L_STD
		DB	1,1,1,2, 3,0,0, 2,1,0, 0,0,0
		DB	4, 39,1,1,4, 167,0,1,1, 159,0,1,2, 191,0,1,3
LEV3		DW	M_STEEP,T_OVAL,130
		DB	7,F_DRAW
		DW	L_STD
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	1, 119,1,4, 4,1,2,3
LEV4		DW	M_DIP,T_OVAL,256
		DB	7,F_DRAW
		DW	L_DIP
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	1, 39,1,4, 4,1,2,3
LEV5		DW	M_GLASS,T_OVAL,256
		DB	7,F_GLASS
		DW	L_STD
		DB	1,1,1,2, 2,3,0, 1,0,0, 0,0,0
		DB	4, 39,1,1,4, 167,0,1,1, 159,0,1,2, 191,0,1,3
LEV6		DW	M_TUNNEL,T_MTN,256
		DB	7,F_DRAW
		DW	L_MTN
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	1, 39,1,4, 4,1,2,3
LEV7		DW	M_TURN,T_CROSS,256
		DB	7,F_TURN
		DW	L_CROSS
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	1, 39,1,4, 4,1,2,3
LEV8		DW	M_FAN,T_FAN,256		;the cars turned end for end in the middle
		DB	7,0
		DW	L_FAN
		DB	1,1,1,2, 0,0,0, 0,0,0, 3,2,1
		DB	4, 7,1,1,4, 79,0,1,1, 71,0,1,2, 63,0,1,3
LEV9		DW	M_SHORT,T_FNS,256		;the same, the headshunt holding two cars
		DB	7,0
		DW	L_FNS
		DB	1,1,1,2, 0,0,0, 0,0,0, 3,2,1
		DB	4, 7,1,1,4, 63,0,1,1, 55,0,1,2, 47,0,1,3
LEV10		DW	M_SLOPE,T_FAN,256		;one car in each siding, sloping to the buffers;
		DB	7,0			;all three to the middle
		DW	L_FSLOPE
		DB	1,1,1,2, 0,0,0, 0,0,0, 1,2,3
		DB	4, 7,1,1,4, 127,0,1,1, 167,0,1,2, 79,0,1,3
LEV11		DW	M_SHUFFLE,T_FAN,256		;a goal drawn over the three sidings
		DB	7,F_DRAW
		DW	L_FAN
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	4, 7,1,1,4, 79,0,1,1, 71,0,1,2, 63,0,1,3
M_SORT		DB	75H,63H,22H,27H,0,0,0		;Sort
M_SHUNT		DB	75H,6EH,43H,62H,27H,0,0		;SHunt
M_STEEP		DB	75H,27H,37H,37H,3EH,0,0		;StEEP
M_DIP		DB	6BH,40H,3EH,0,0,0,0		;diP
M_GLASS		DB	57H,07H,7EH,75H,75H,0,0		;GLASS
M_TUNNEL	DB	27H,43H,62H,62H,37H,07H,0	;tunnEL
M_TURN		DB	27H,43H,22H,62H,0,0,0		;turn
M_FAN		DB	36H,7EH,62H,0,0,0,0		;FAn
M_SHORT		DB	75H,6EH,63H,22H,27H,0,0		;SHort
M_SLOPE		DB	75H,07H,63H,3EH,37H,0,0		;SLoPE
M_SHUFFLE	DB	75H,6EH,43H,36H,36H,07H,37H	;SHuFFLE
M_LOST		DB	07H,63H,75H,27H,0,0,0		;LoSt
W_ST		DB	75H,27H				;St
W_AH		DB	7EH,66H				;Ah
W_BA		DB	67H,7EH				;bA
W_BR		DB	67H,22H				;br

; The consists' records.
CTAB		DW	CONS,CONS+CSIZE,CONS+CSIZE+CSIZE,CONS+CSIZE+CSIZE+CSIZE

; A lamp's level for each notch.
NOTCHLEV	DB	0,2,4,6,8,10,12,14,15

; The layouts.  A layout is:
;	how many segments of track it has, MAXSEG at most
;	its segments' table: for each, the column and bit it is drawn
;	  with, and its flags (F_UP, F_GLOWL, F_GLOWR)
;	its links' table: for each segment, where its low end leads and
;	  then its high end, each as three bytes: the step it leads to;
;	  its points (0 none, 1 the left, 2 the right, P_BUF a buffer);
;	  and the step it leads to while they are set
;	its three sidings for the puzzle, each as its first step and its
;	  buffer's step, numbered up to the buffer; 0,0 for none.  The
;	  first is the left points' siding, the second the right's
;	how many steps its loop has: they are 0 up to that, clockwise
; Segment n is steps 8n to 8n+7.

; The oval: the loop clockwise from the top left, 0-17; the left siding
; from its points, 18-20; the right, 21-23.  The points face so that a
; train backs in.
T_OVAL		DB	24
		DW	T_OVSEG,T_OVLNK
		DB	144,167, 168,191, 0,0
		DB	144
T_OVSEG	DB	0,10H,0		;0 A1
		DB	1,10H,0		;1 A2
		DB	2,10H,0		;2 A3
		DB	3,10H,0		;3 A4
		DB	4,10H,0		;4 A5
		DB	5,10H,0		;5 A6
		DB	6,10H,0		;6 A7
		DB	6,08H,F_UP		;7 B7
		DB	6,40H,F_UP		;8 C7
		DB	6,01H,0		;9 D7
		DB	5,01H,0		;10 D6
		DB	4,01H,0		;11 D5
		DB	3,01H,0		;12 D4
		DB	2,01H,0		;13 D3
		DB	1,01H,0		;14 D2
		DB	0,01H,0		;15 D1
		DB	0,02H,F_UP		;16 E1
		DB	0,04H,F_UP		;17 F1
		DB	0,20H,F_GLOWL		;18 G1
		DB	1,20H,F_GLOWL		;19 G2
		DB	2,20H,F_GLOWL		;20 G3
		DB	6,20H,F_GLOWR		;21 G7
		DB	5,20H,F_GLOWR		;22 G6
		DB	4,20H,F_GLOWR		;23 G5
T_OVLNK	DB	143,0,0, 8,0,0	;0 A1: steps 0-7
		DB	7,0,0, 16,0,0	;1 A2: steps 8-15
		DB	15,0,0, 24,0,0	;2 A3: steps 16-23
		DB	23,0,0, 32,0,0	;3 A4: steps 24-31
		DB	31,0,0, 40,0,0	;4 A5: steps 32-39
		DB	39,0,0, 48,0,0	;5 A6: steps 40-47
		DB	47,0,0, 56,0,0	;6 A7: steps 48-55
		DB	55,0,0, 64,0,0	;7 B7: steps 56-63
		DB	63,2,168, 72,0,0	;8 C7: steps 64-71
		DB	71,0,0, 80,0,0	;9 D7: steps 72-79
		DB	79,0,0, 88,0,0	;10 D6: steps 80-87
		DB	87,0,0, 96,0,0	;11 D5: steps 88-95
		DB	95,0,0, 104,0,0	;12 D4: steps 96-103
		DB	103,0,0, 112,0,0	;13 D3: steps 104-111
		DB	111,0,0, 120,0,0	;14 D2: steps 112-119
		DB	119,0,0, 128,0,0	;15 D1: steps 120-127
		DB	127,0,0, 136,0,0	;16 E1: steps 128-135
		DB	135,1,144, 0,0,0	;17 F1: steps 136-143
		DB	136,0,0, 152,0,0	;18 G1: steps 144-151
		DB	151,0,0, 160,0,0	;19 G2: steps 152-159
		DB	159,0,0, 0,P_BUF,0	;20 G3: steps 160-167
		DB	64,0,0, 176,0,0	;21 G7: steps 168-175
		DB	175,0,0, 184,0,0	;22 G6: steps 176-183
		DB	183,0,0, 0,P_BUF,0	;23 G5: steps 184-191

; The mountain: the oval with its right-hand side a tunnel, six segments
; long, drawn as the two uprights of digit 7.  The loop is 0-21, 176
; steps, clockwise from the top left, the tunnel 7-12 with the right
; points between 9 and 10; the left siding 22-24, the right 25-27.
T_MTN		DB	28
		DW	T_MTSEG,T_MTLNK
		DB	176,199, 200,223, 0,0
		DB	176
T_MTSEG	DB	0,10H,0	;0 A1
		DB	1,10H,0	;1 A2
		DB	2,10H,0	;2 A3
		DB	3,10H,0	;3 A4
		DB	4,10H,0	;4 A5
		DB	5,10H,0	;5 A6
		DB	6,10H,0	;6 A7
		DB	6,08H,F_UP+F_TUN	;7 B7 tunnel
		DB	6,08H,F_UP+F_TUN	;8 B7 tunnel
		DB	6,08H,F_UP+F_TUN	;9 B7 tunnel
		DB	6,40H,F_UP+F_TUN	;10 C7 tunnel
		DB	6,40H,F_UP+F_TUN	;11 C7 tunnel
		DB	6,40H,F_UP+F_TUN	;12 C7 tunnel
		DB	6,01H,0	;13 D7
		DB	5,01H,0	;14 D6
		DB	4,01H,0	;15 D5
		DB	3,01H,0	;16 D4
		DB	2,01H,0	;17 D3
		DB	1,01H,0	;18 D2
		DB	0,01H,0	;19 D1
		DB	0,02H,F_UP	;20 E1
		DB	0,04H,F_UP	;21 F1
		DB	0,20H,F_GLOWL	;22 G1
		DB	1,20H,F_GLOWL	;23 G2
		DB	2,20H,F_GLOWL	;24 G3
		DB	6,20H,F_GLOWR	;25 G7
		DB	5,20H,F_GLOWR	;26 G6
		DB	4,20H,F_GLOWR	;27 G5
T_MTLNK	DB	175,0,0, 8,0,0	;0 A1: steps 0-7
		DB	7,0,0, 16,0,0	;1 A2: steps 8-15
		DB	15,0,0, 24,0,0	;2 A3: steps 16-23
		DB	23,0,0, 32,0,0	;3 A4: steps 24-31
		DB	31,0,0, 40,0,0	;4 A5: steps 32-39
		DB	39,0,0, 48,0,0	;5 A6: steps 40-47
		DB	47,0,0, 56,0,0	;6 A7: steps 48-55
		DB	55,0,0, 64,0,0	;7 B7 tunnel: steps 56-63
		DB	63,0,0, 72,0,0	;8 B7 tunnel: steps 64-71
		DB	71,0,0, 80,0,0	;9 B7 tunnel: steps 72-79
		DB	79,2,200, 88,0,0	;10 C7 tunnel: steps 80-87
		DB	87,0,0, 96,0,0	;11 C7 tunnel: steps 88-95
		DB	95,0,0, 104,0,0	;12 C7 tunnel: steps 96-103
		DB	103,0,0, 112,0,0	;13 D7: steps 104-111
		DB	111,0,0, 120,0,0	;14 D6: steps 112-119
		DB	119,0,0, 128,0,0	;15 D5: steps 120-127
		DB	127,0,0, 136,0,0	;16 D4: steps 128-135
		DB	135,0,0, 144,0,0	;17 D3: steps 136-143
		DB	143,0,0, 152,0,0	;18 D2: steps 144-151
		DB	151,0,0, 160,0,0	;19 D1: steps 152-159
		DB	159,0,0, 168,0,0	;20 E1: steps 160-167
		DB	167,1,176, 0,0,0	;21 F1: steps 168-175
		DB	168,0,0, 184,0,0	;22 G1: steps 176-183
		DB	183,0,0, 192,0,0	;23 G2: steps 184-191
		DB	191,0,0, 0,P_BUF,0	;24 G3: steps 192-199
		DB	80,0,0, 208,0,0	;25 G7: steps 200-207
		DB	207,0,0, 216,0,0	;26 G6: steps 208-215
		DB	215,0,0, 0,P_BUF,0	;27 G5: steps 216-223

; The cross: the oval with its middle row one line from the left points
; to the right, through a tunnel under digit 4.  A train backed round
; the top, through the left points and along the middle, comes out down
; the right-hand side and round the bottom: turned.  The loop is 0-17,
; as the oval's; the middle line 18-25, left to right, the tunnel 21-22.
T_CROSS		DB	26
		DW	T_CRSEG,T_CRLNK
		DB	0,0, 0,0, 0,0
		DB	144
T_CRSEG	DB	0,10H,0	;0 A1
		DB	1,10H,0	;1 A2
		DB	2,10H,0	;2 A3
		DB	3,10H,0	;3 A4
		DB	4,10H,0	;4 A5
		DB	5,10H,0	;5 A6
		DB	6,10H,0	;6 A7
		DB	6,08H,F_UP	;7 B7
		DB	6,40H,F_UP	;8 C7
		DB	6,01H,0	;9 D7
		DB	5,01H,0	;10 D6
		DB	4,01H,0	;11 D5
		DB	3,01H,0	;12 D4
		DB	2,01H,0	;13 D3
		DB	1,01H,0	;14 D2
		DB	0,01H,0	;15 D1
		DB	0,02H,F_UP	;16 E1
		DB	0,04H,F_UP	;17 F1
		DB	0,20H,0	;18 G1
		DB	1,20H,0	;19 G2
		DB	2,20H,0	;20 G3
		DB	3,20H,F_TUN	;21 G4 tunnel
		DB	3,20H,F_TUN	;22 G4 tunnel
		DB	4,20H,0	;23 G5
		DB	5,20H,0	;24 G6
		DB	6,20H,0	;25 G7
T_CRLNK	DB	143,0,0, 8,0,0	;0 A1: steps 0-7
		DB	7,0,0, 16,0,0	;1 A2: steps 8-15
		DB	15,0,0, 24,0,0	;2 A3: steps 16-23
		DB	23,0,0, 32,0,0	;3 A4: steps 24-31
		DB	31,0,0, 40,0,0	;4 A5: steps 32-39
		DB	39,0,0, 48,0,0	;5 A6: steps 40-47
		DB	47,0,0, 56,0,0	;6 A7: steps 48-55
		DB	55,0,0, 64,0,0	;7 B7: steps 56-63
		DB	63,2,207, 72,0,0	;8 C7: steps 64-71
		DB	71,0,0, 80,0,0	;9 D7: steps 72-79
		DB	79,0,0, 88,0,0	;10 D6: steps 80-87
		DB	87,0,0, 96,0,0	;11 D5: steps 88-95
		DB	95,0,0, 104,0,0	;12 D4: steps 96-103
		DB	103,0,0, 112,0,0	;13 D3: steps 104-111
		DB	111,0,0, 120,0,0	;14 D2: steps 112-119
		DB	119,0,0, 128,0,0	;15 D1: steps 120-127
		DB	127,0,0, 136,0,0	;16 E1: steps 128-135
		DB	135,1,144, 0,0,0	;17 F1: steps 136-143
		DB	136,0,0, 152,0,0	;18 G1: steps 144-151
		DB	151,0,0, 160,0,0	;19 G2: steps 152-159
		DB	159,0,0, 168,0,0	;20 G3: steps 160-167
		DB	167,0,0, 176,0,0	;21 G4 tunnel: steps 168-175
		DB	175,0,0, 184,0,0	;22 G4 tunnel: steps 176-183
		DB	183,0,0, 192,0,0	;23 G5: steps 184-191
		DB	191,0,0, 200,0,0	;24 G6: steps 192-199
		DB	199,0,0, 64,0,0	;25 G7: steps 200-207

; The fan: a headshunt and three sidings, two sets of points.  The
; headshunt runs from its buffer at the right of digit 2's bottom, along
; the bottom, up digit 1's lower left and along the middle to the left
; points, 0-4.  Straight on, the middle row, 5, then the right points;
; straight on again the middle siding, 6-9.  The left points turn up
; digit 3's upper left to the top row, the top siding, 10-15; the right
; points down digit 4's lower left to the bottom row, the bottom siding,
; 16-20.  Ahead runs from the headshunt out to the sidings.
T_FAN		DB	21
		DW	T_FNSEG,T_FNLNK
		DB	80,127, 128,167, 48,79
		DB	0
T_FNSEG	DB	1,01H,0	;0 D2
		DB	0,01H,0	;1 D1
		DB	0,02H,F_UP	;2 E1
		DB	0,20H,0	;3 G1
		DB	1,20H,0	;4 G2
		DB	2,20H,0	;5 G3
		DB	3,20H,0	;6 G4
		DB	4,20H,0	;7 G5
		DB	5,20H,0	;8 G6
		DB	6,20H,0	;9 G7
		DB	2,04H,F_UP+F_GLOWL	;10 F3
		DB	2,10H,F_GLOWL	;11 A3
		DB	3,10H,F_GLOWL	;12 A4
		DB	4,10H,F_GLOWL	;13 A5
		DB	5,10H,F_GLOWL	;14 A6
		DB	6,10H,F_GLOWL	;15 A7
		DB	3,02H,F_UP+F_GLOWR	;16 E4
		DB	3,01H,F_GLOWR	;17 D4
		DB	4,01H,F_GLOWR	;18 D5
		DB	5,01H,F_GLOWR	;19 D6
		DB	6,01H,F_GLOWR	;20 D7
T_FNLNK	DB	0,P_BUF,0, 8,0,0	;0 D2: steps 0-7
		DB	7,0,0, 16,0,0	;1 D1: steps 8-15
		DB	15,0,0, 24,0,0	;2 E1: steps 16-23
		DB	23,0,0, 32,0,0	;3 G1: steps 24-31
		DB	31,0,0, 40,1,80	;4 G2: steps 32-39
		DB	39,0,0, 48,2,128	;5 G3: steps 40-47
		DB	47,0,0, 56,0,0	;6 G4: steps 48-55
		DB	55,0,0, 64,0,0	;7 G5: steps 56-63
		DB	63,0,0, 72,0,0	;8 G6: steps 64-71
		DB	71,0,0, 0,P_BUF,0	;9 G7: steps 72-79
		DB	39,0,0, 88,0,0	;10 F3: steps 80-87
		DB	87,0,0, 96,0,0	;11 A3: steps 88-95
		DB	95,0,0, 104,0,0	;12 A4: steps 96-103
		DB	103,0,0, 112,0,0	;13 A5: steps 104-111
		DB	111,0,0, 120,0,0	;14 A6: steps 112-119
		DB	119,0,0, 0,P_BUF,0	;15 A7: steps 120-127
		DB	47,0,0, 136,0,0	;16 E4: steps 128-135
		DB	135,0,0, 144,0,0	;17 D4: steps 136-143
		DB	143,0,0, 152,0,0	;18 D5: steps 144-151
		DB	151,0,0, 160,0,0	;19 D6: steps 152-159
		DB	159,0,0, 0,P_BUF,0	;20 D7: steps 160-167

; The short fan: the fan with a headshunt of three segments, up digit 1's
; lower left from its buffer and along the middle, 0-2: it holds the
; engine and two cars.  The middle row on, 3; the middle siding 4-7; the
; top 8-13; the bottom 14-18.
T_FNS		DB	19
		DW	T_FSSEG,T_FSLNK
		DB	64,111, 112,151, 32,63
		DB	0
T_FSSEG	DB	0,02H,F_UP	;0 E1
		DB	0,20H,0	;1 G1
		DB	1,20H,0	;2 G2
		DB	2,20H,0	;3 G3
		DB	3,20H,0	;4 G4
		DB	4,20H,0	;5 G5
		DB	5,20H,0	;6 G6
		DB	6,20H,0	;7 G7
		DB	2,04H,F_UP+F_GLOWL	;8 F3
		DB	2,10H,F_GLOWL	;9 A3
		DB	3,10H,F_GLOWL	;10 A4
		DB	4,10H,F_GLOWL	;11 A5
		DB	5,10H,F_GLOWL	;12 A6
		DB	6,10H,F_GLOWL	;13 A7
		DB	3,02H,F_UP+F_GLOWR	;14 E4
		DB	3,01H,F_GLOWR	;15 D4
		DB	4,01H,F_GLOWR	;16 D5
		DB	5,01H,F_GLOWR	;17 D6
		DB	6,01H,F_GLOWR	;18 D7
T_FSLNK	DB	0,P_BUF,0, 8,0,0	;0 E1: steps 0-7
		DB	7,0,0, 16,0,0	;1 G1: steps 8-15
		DB	15,0,0, 24,1,64	;2 G2: steps 16-23
		DB	23,0,0, 32,2,112	;3 G3: steps 24-31
		DB	31,0,0, 40,0,0	;4 G4: steps 32-39
		DB	39,0,0, 48,0,0	;5 G5: steps 40-47
		DB	47,0,0, 56,0,0	;6 G6: steps 48-55
		DB	55,0,0, 0,P_BUF,0	;7 G7: steps 56-63
		DB	23,0,0, 72,0,0	;8 F3: steps 64-71
		DB	71,0,0, 80,0,0	;9 A3: steps 72-79
		DB	79,0,0, 88,0,0	;10 A4: steps 80-87
		DB	87,0,0, 96,0,0	;11 A5: steps 88-95
		DB	95,0,0, 104,0,0	;12 A6: steps 96-103
		DB	103,0,0, 0,P_BUF,0	;13 A7: steps 104-111
		DB	31,0,0, 120,0,0	;14 E4: steps 112-119
		DB	119,0,0, 128,0,0	;15 D4: steps 120-127
		DB	127,0,0, 136,0,0	;16 D5: steps 128-135
		DB	135,0,0, 144,0,0	;17 D6: steps 136-143
		DB	143,0,0, 0,P_BUF,0	;18 D7: steps 144-151

;----------------------------------------------------------------------
VARS
CONS	DS	180	;four consists, CSIZE each
SUM	DS	32	;each segment's weight (MAXSEG)
CURID	DS	1	;the consist being moved
OTHID	DS	1	;the one it has met
NEWID	DS	1	;the one being made
DIRF	DS	1	;1 moving ahead, 0 back
NEWSTEP	DS	1	;the step being moved onto
SAME	DS	1	;1: the two that met run the same way
MA	DS	1	;their masses, and the two together
MB	DS	1
MT	DS	1
WB	DS	2	;the other's speed, our way round
CLOSE	DS	2	;ours less that
U	DS	2	;the speed of the two as one
Q	DS	2	;CLOSE over the two masses
LIFTON	DS	1	;1: a car was just uncoupled
LIFTA	DS	1	;the engine's consist
LIFTB	DS	1	;the car's
LIFTEND	DS	1	;the car's end that faces the engine: 0 head, 1 tail
ENGV	DS	2	;the engine's speed, above 0 ahead
TICK	DS	1	;counts tics
NOTCH	DS	1	;the throttle, -8 to 8
BRAKE	DS	1	;1 while the brake is on
PTL	DS	1	;1: the left points set for the siding
PTR	DS	1
SOLVED	DS	1	;1: this puzzle is done; 2: lost
PULL	DS	2	;from the level, in its record's order: the engine's pull,
GRAV	DS	1	;the hills',
FLAGS	DS	1	;its flags,
LANDP	DS	2	;its land,
MASST	DS	4	;and the mass of cars 1-3 and the engine
PERM	DS	5	;the car that stands for each placeholder; PERM+4 is 4
REDEAL	DS	1	;1: deal again when what is being said has been
VIEW	DS	1	;0 trAin, 1 GoAL, 2 HiLLS, 3 routE, 4 coUPLE
BEEPT	DS	1	;tics left to sound the beeper
GOALL	DS	3	;the cars for the left siding, by weight, the
GOALR	DS	3	;buffer's first; 0, no more.  And the right,
GOAL3	DS	3	;and the third
SIDE	DS	4	;for each car's weight: the siding it stands in
DIST	DS	4	;and how far from the buffer
SAYT	DS	1	;tics left to show what is being said
SAYQP	DS	2	;what is to be said next
SAYQT	DS	1	;and for how many tics; 0, nothing
SAYQ2P	DS	2	;and after that
SAYQ2T	DS	1
TFRAC	DS	1	;the time since the deal: 256ths of 9 a tic
TSECS	DS	2	;and the seconds
TLIVE	DS	1	;1: the time being said is to count on
GAMEEND
KPREV	DS	2	;the keys read down last tic
KHELD	DS	2	;the keys taken as down
REP	DS	1	;tics a throttle key has been held
FRONT	DS	1	;the page of the planes on show
SPARE	DS	1	;and of the others
SLICE	DS	1	;the slice of work last done
RND	DS	1	;the last number drawn
FDOWN	DS	1	;1 while F is down
TEXTON	DS	1	;1: the digits show words this tic
SAYP	DS	2	;what is being said
RDBUF	DS	7	;the figures, as patterns
CURSTEP	DS	1	;the step a consist is leaving
TSEG	DS	1	;working out the land: the segment being crossed
TKIND	DS	1	;its slope
TINC	DS	1	;1: the head is up the numbers here
TFIRST	DS	1	;1: at the consist's first step
TMASS	DS	1	;the vehicle's mass
TGK	DS	1	;the pull so far
TBENDS	DS	1	;the corners so far
RT_ON	DS	1	;routE: 1 while there is more to follow
RT_DIR	DS	1	;1: the head leads
RT_CUR	DS	1	;the last step followed
RT_PREV	DS	1	;and the one before
RT_LEFT	DS	1	;steps it would still be rolling for
RT_N	DS	1	;steps left to follow
RSUM	DS	32	;the route being followed, a weight a segment
RSHOW	DS	32	;the route on show
LEVEL	DS	1	;the level, 0 the first
NSEG	DS	1	;the layout's segments
SEGP	DS	2	;its segments' table
LINKP	DS	2	;its links' table
SIDES	DS	6	;its sidings: first step and buffer step, each
LOOPS	DS	1	;its loop's steps: 0 up to this, clockwise
BEST	DS	22	;each level's best time in seconds (NLEV of them); 0, none yet
TBUF	DS	7	;a time, as patterns
BBUF	DS	7	;a best time
TUP	DS	1	;working out the land: 1, the last segment was an upright

VARSEND
		DS	64
STACK

		END	START
