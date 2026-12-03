; data.asm -- part of rail.asm: the tables: lands, levels, layouts.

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
M_INVERT	DB	06H,62H,43H,37H,22H,27H,0	;InuErt
M_PLAIN		DB	3EH,07H,7EH,06H,62H,0,0		;PLAIn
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
L_LOOP		DB	0,0,0,0,0, 0,0,0,0,0,0,0, 0,0,0,0,0, 0,0,0,0,0	;the loop: level
		DB	8,8,8,8,8, 8,8,8,8,8,8,8, 8,8,8,8,8, 8,8,8,8,8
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
		DW	LEV12,LEV13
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
LEV12		DW	M_ROUND,T_LOOP,256		;the cars from the left spur to the right
		DB	7,0
		DW	L_LOOP
		DB	1,1,1,2, 0,0,0, 3,2,1, 0,0,0
		DB	4, 175,0FFH,1,4, 135,0,1,1, 127,0,1,2, 119,0,1,3
LEV13		DW	M_LOOP,T_LOOP,256		;a goal drawn over the two spurs
		DB	7,F_DRAW
		DW	L_LOOP
		DB	1,1,1,2, 0,0,0, 0,0,0, 0,0,0
		DB	4, 175,0FFH,1,4, 135,0,1,1, 127,0,1,2, 119,0,1,3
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
M_ROUND		DB	22H,63H,43H,62H,6BH,0,0		;round
M_LOOP		DB	07H,63H,63H,3EH,0,0,0		;LooP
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

; The loop: a passing loop on the middle row, with two spurs.  The loop's
; bottom track is the middle of digits 2-6, 0-4, left to right; its top
; track goes up digit 2's upper left, along the top of digits 2-6 and
; down digit 6's upper right, 5-11.  Off its left end the left spur
; runs along the middle of digit 1, down its lower left and along the
; bottom of digits 1-3 to a buffer, 12-16; off its right end the right
; spur along the middle of digit 7, down its lower right and along the
; bottom of digits 7-5, 17-21.  The left points face out of the left
; spur, the right out of the right: set, they take a train onto the top
; track.  Coming the other way a train passes them as it finds them.
T_LOOP		DB	22
		DW	T_LPSEG,T_LPLNK
		DB	96,135, 136,175, 0,0
		DB	0
T_LPSEG	DB	1,20H,0	;0 G2
		DB	2,20H,0	;1 G3
		DB	3,20H,0	;2 G4
		DB	4,20H,0	;3 G5
		DB	5,20H,0	;4 G6
		DB	1,04H,F_UP	;5 F2
		DB	1,10H,0	;6 A2
		DB	2,10H,0	;7 A3
		DB	3,10H,0	;8 A4
		DB	4,10H,0	;9 A5
		DB	5,10H,0	;10 A6
		DB	5,08H,F_UP	;11 B6
		DB	0,20H,0	;12 G1
		DB	0,02H,F_UP	;13 E1
		DB	0,01H,0	;14 D1
		DB	1,01H,0	;15 D2
		DB	2,01H,0	;16 D3
		DB	6,20H,0	;17 G7
		DB	6,40H,F_UP	;18 C7
		DB	6,01H,0	;19 D7
		DB	5,01H,0	;20 D6
		DB	4,01H,0	;21 D5
T_LPLNK	DB	96,0,0, 8,0,0	;0 G2: steps 0-7
		DB	7,0,0, 16,0,0	;1 G3: steps 8-15
		DB	15,0,0, 24,0,0	;2 G4: steps 16-23
		DB	23,0,0, 32,0,0	;3 G5: steps 24-31
		DB	31,0,0, 136,0,0	;4 G6: steps 32-39
		DB	96,0,0, 48,0,0	;5 F2: steps 40-47
		DB	47,0,0, 56,0,0	;6 A2: steps 48-55
		DB	55,0,0, 64,0,0	;7 A3: steps 56-63
		DB	63,0,0, 72,0,0	;8 A4: steps 64-71
		DB	71,0,0, 80,0,0	;9 A5: steps 72-79
		DB	79,0,0, 88,0,0	;10 A6: steps 80-87
		DB	87,0,0, 136,0,0	;11 B6: steps 88-95
		DB	0,1,40, 104,0,0	;12 G1: steps 96-103
		DB	103,0,0, 112,0,0	;13 E1: steps 104-111
		DB	111,0,0, 120,0,0	;14 D1: steps 112-119
		DB	119,0,0, 128,0,0	;15 D2: steps 120-127
		DB	127,0,0, 0,P_BUF,0	;16 D3: steps 128-135
		DB	39,2,95, 144,0,0	;17 G7: steps 136-143
		DB	143,0,0, 152,0,0	;18 C7: steps 144-151
		DB	151,0,0, 160,0,0	;19 D7: steps 152-159
		DB	159,0,0, 168,0,0	;20 D6: steps 160-167
		DB	167,0,0, 0,P_BUF,0	;21 D5: steps 168-175
