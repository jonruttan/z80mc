;======================================================================
; noreal.asm -- in place of realmod.asm: the core's calls into the reals
; say there are none, and the lists hold only what the core can do.
;======================================================================

; A real was asked for.
NOREAL
DOOPR
RITEM
RDIGIT
DPOINT		XOR	A
		LD	(PLAYING),A
		LD	HL,S_NOTR
		LD	DE,700
		JP	SAY

; These are met only when a real is on the stack, and none can be.
RRUB
DLR1
LOOKR		RET
QCONV		SCF
		RET

M_SCI		DB	1
		ITM	K_FN,NOREAL,H_SCI,"on Sd "

M_CONV		DB	2
		ITM	K_OP,O_TOBCD,H_TOBCD,"to bCd"
		ITM	K_OP,O_FROMBCD,H_FROMBCD,"bCd to"

M_CONST		DB	6
		ITM	K_OP,O_KBAUD,H_KBAUD,"bAud  "
		ITM	K_OP,O_KLED,H_KLED,"LEd   "
		ITM	K_OP,O_KANBAR,H_KANBAR,"AnbAr "
		ITM	K_OP,O_KTICS,H_KTICS,"tiCS  "
		ITM	K_OP,O_KTPA,H_KTPA,"tPA   "
		ITM	K_OP,O_KBDOS,H_KBDOS,"bdoS  "

M_SET		DB	1
		ITM	K_SUB,M_SIZE,H_SIZE,"SizE  "
M_ANG		DB	0
