; vars.asm -- part of rail.asm: the variables.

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
SAYQ	DS	12	;what is to be said next, in turn, four at most:
			;each its patterns and its tics; 0 tics, none
TFRAC	DS	1	;the time since the deal: 256ths of 9 a tic
TSECS	DS	2	;and the seconds
TLIVE	DS	1	;what being said is to count on: 1 the time, 2 the fuel
FUELA	DS	4	;the engine's work since the deal: pull times speed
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
BEST	DS	26	;each level's best time in seconds (NLEV of them); 0, none yet
TBUF	DS	7	;a time, as patterns
BBUF	DS	7	;a best time
BESTF	DS	26	;each level's least fuel (NLEV of them); 0, none yet
FBUF	DS	7	;fuel, as patterns
LBUF	DS	7	;a least fuel
TUP	DS	1	;working out the land: 1, the last segment was an upright
INVERT	DS	1	;1: the track's levels turned over, bright track, dark stock

VARSEND
		DS	64
STACK
