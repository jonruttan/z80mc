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
;	A	invert: the track bright, the stock dark; again, back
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
; track is a layout, data (T_OVAL, in data.asm): each segment's place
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
; The engine shows at full in all of them.  A turns any of them over:
; each lit segment's level 1-15 shown as 15-1, dark kept dark.
;
; The levels.  A level is a record of data (LEVELS, in data.asm): its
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
;	round	the loop: a passing loop and two spurs.  The cars in the
;		left spur, the engine in the right; the cars to go to
;		the right spur, so the engine must run round them
;	LooP	the loop, a goal drawn over its two spurs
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
NLEV	EQU	13
F_GLASS	EQU	1	;a level's flags: a knock loses
F_DRAW	EQU	2	;the goal is drawn, not the record's
F_TURN	EQU	4	;the goal is to turn the train, not the sidings
P_T	EQU	27H	;t: a time
P_B	EQU	67H	;b: a best time
P_F	EQU	36H	;F: fuel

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

; The program is in pieces, for x-asm, which holds a whole file's
; reading in memory at once.  In order:
		INCLUDE	scan.asm
		INCLUDE	keys.asm
		INCLUDE	move.asm
		INCLUDE	meet.asm
		INCLUDE	draw.asm
		INCLUDE	data.asm
		INCLUDE	vars.asm

		END	START
