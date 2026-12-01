; debug.asm -- running a program under the panel: stepping, breakpoints,
; the registers.
;
; The program's registers are kept where the ROM keeps them (RSSP to
; RSHL2), so the monitor shows the same ones.
;
; A step is timed, as the ROM's own is (ZMCV15.ASM 4606-4669): the timer
; interrupts every 4096 states, so from one interrupt the registers are
; put back and the program entered after just so long that the next
; interrupt comes during its first instruction.  How long is found by
; trying it on a row of NOPs (DCAL), to the state, since it depends on
; this code's own length and on the card.  A step works on ROM as well as RAM, but not
; through DI: a DI is stepped over without being run.
;
; A run is at full speed, with a CALL written over each breakpoint and
; taken out again when the program stops, so breakpoints are for RAM.
; The ROM calls UIVEC from its timer interrupt; while a program runs that
; is KEYHOOK, which stops it when a key goes down.
;
; The ROM's interrupt code uses HL' (0038: EXX, LD HL,(INT_VEC)), so HL'
; does not survive an interrupt, here or anywhere on the card.

RSSP		EQU	0FF96H		;the program's registers, as the ROM saves them
RSAF		EQU	0FF98H
RSBC		EQU	0FF9AH
RSDE		EQU	0FF9CH
RSHL		EQU	0FF9EH
RPC		EQU	0FFA0H
RSIX		EQU	0FFA2H
RSIY		EQU	0FFA4H
RSIR		EQU	0FFA6H
RSAF2		EQU	0FFA8H
RSBC2		EQU	0FFAAH
RSDE2		EQU	0FFACH
RSHL2		EQU	0FFAEH
REGS_LEN	EQU	26

UIVEC		EQU	0FFB0H		;called from the ROM's timer interrupt
INT_VEC		EQU	0FFCEH		;where an interrupt goes
SCAN_PTR	EQU	0FFD0H		;the display's scan
SCAN_LED	EQU	0FFF5H
PORT40		EQU	40H

BP_N		EQU	8		;breakpoints; one more entry is step over's
BP_LEN		EQU	6		;set, address (2), the bytes under it (3)
BP_SIG		EQU	0A55AH		;in BPSIG while they are written into the program
SLED_N		EQU	64
USTK_N		EQU	64

W_STEP		EQU	0		;why the program stopped
W_BP		EQU	1
W_KEY		EQU	2
W_RET		EQU	3
RUNLIVE		EQU	5AH		;in SOFT_RST_FLAG while a program runs

;----------------------------------------------------------------------
; Setting up.

; At the panel's start: no breakpoints, a stack for the program, PC at
; the editor's start.
DINIT		LD	HL,(UIVEC)	;the key hook left by a run that a reset
		LD	DE,KEYHOOK	;ended: take it off
		OR	A
		SBC	HL,DE
		JR	NZ,DINIT0
		LD	HL,(OLDUI)
		LD	(UIVEC),HL
DINIT0		LD	HL,(BPSIG)	;breakpoints left in a program that never
		LD	DE,BP_SIG	;came back: take them out
		OR	A
		SBC	HL,DE
		CALL	Z,BPOUT
		LD	A,'S'
		LD	(L_STK),A
		XOR	A
		LD	(CALOK),A
		LD	(PHASE),A
		LD	(RQUIET),A
		LD	(HOOKED),A
		LD	HL,BPS
		LD	B,BP_LEN*(BP_N+1)
DINIT1		LD	(HL),A
		INC	HL
		DJNZ	DINIT1
		LD	HL,FREE
		LD	(DBEGIN),HL
		LD	(RPC),HL
		LD	DE,SPPAT	;where the ROM keeps the stack pointer an
		LD	C,4		;interrupt came on: LD (nn),SP after SET 0,(HL)
		CALL	FINDPAT
		LD	DE,0
		JR	C,DINIT2
		INC	HL
		INC	HL
		INC	HL
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
DINIT2		LD	(SPSAVEP),DE
; A fresh stack for the program, with a return to URET on it.
DSTACK		LD	HL,USTK+USTK_N-2
		LD	DE,URET
		LD	(HL),E
		INC	HL
		LD	(HL),D
		DEC	HL
		LD	(RSSP),HL
		JP	SNAP		;so the registers open on PC until a step
SPPAT		DB	0CBH,0C6H,0EDH,73H

; HL = where the C bytes at DE first are in the ROM; CY when nowhere.
FINDPAT		LD	HL,0100H
FINDPAT1	PUSH	HL
		PUSH	DE
		LD	B,C
FINDPAT2	LD	A,(DE)
		CP	(HL)
		JR	NZ,FINDPAT3
		INC	HL
		INC	DE
		DJNZ	FINDPAT2
		POP	DE
		POP	HL
		OR	A
		RET
FINDPAT3	POP	DE
		POP	HL
		INC	HL
		LD	A,H
		CP	80H
		JR	C,FINDPAT1
		SCF
		RET

;----------------------------------------------------------------------
; The timed step.

; Run one instruction of the program.  It comes back by way of SDONE.
STEP1		LD	(PSP),SP
		XOR	A
		LD	(WHY),A
		DI
		LD	HL,(INT_VEC)
		LD	(OLDVEC),HL
		LD	HL,SSTART
		LD	(INT_VEC),HL
		LD	A,(PHASE)	;DCAL: 23 states a turn, to come to the HALT
		OR	A		;at each of the four places in its 4 states
		JR	Z,STEP1B
STEP1A		LD	C,0
		DEC	A
		JR	NZ,STEP1A
STEP1B		EI
		HALT			;the next interrupt goes to SSTART

; The interrupt the step is timed from.  Show the next digit, as the
; ROM's interrupt would, which lets the timer's interrupt go.
SSTART		LD	A,(SCAN_LED)
		OUT	(PORT40),A
		IN	A,(PORT40)
		INC	A
		AND	7
		OR	LED_DISPLAY & 0FFH
		LD	(SCAN_PTR),A
		LD	HL,(SCAN_PTR)
		LD	A,(HL)
		LD	(SCAN_LED),A
		LD	HL,SDONE
		LD	(INT_VEC),HL
		LD	A,(STEPK)	;wait: 16 states a turn,
SSTART1		DEC	A
		JR	NZ,SSTART1
MIDJ		JP	MIDEND		;4 for each of these NOPs gone through,
		NOP
		NOP
		NOP
MIDEND
PADJ		JP	PAD0		;and 0 to 3 more, by which of these
PAD0		NOP			;12
		NOP
		NOP
		JR	RESTGO
PAD1		LD	A,0		;13
		INC	HL
		JR	RESTGO
PAD2		LD	A,0		;14
		LD	A,0
		JR	RESTGO
PAD3		NOP			;15
		NOP
		LD	A,0
		JR	RESTGO
PADTAB		DW	PAD0,PAD1,PAD2,PAD3
; Put the program's registers back and go on with it.
RESTGO		EX	AF,AF'
		LD	SP,RSAF2
		POP	AF
		EX	AF,AF'
		EXX
		LD	BC,(RSBC2)
		LD	DE,(RSDE2)
		LD	HL,(RSHL2)
		EXX
		LD	BC,(RSIR)
		LD	A,C
		LD	R,A
		LD	A,B
		LD	I,A
		LD	HL,(RPC)
		LD	(SGO+1),HL
		LD	SP,RSAF
		POP	AF
		LD	SP,(RSSP)
		LD	BC,(RSBC)
		LD	DE,(RSDE)
		LD	HL,(RSHL)
		LD	IX,(RSIX)
		LD	IY,(RSIY)
		EI
SGO		JP	0

; The interrupt after the step: 0038 has swapped the registers and used
; HL'.  Swap back, and keep them.
SDONE		EX	AF,AF'
		EXX
; Keep the program's registers; its PC is on its stack.  Then back to
; whoever in the panel set it going.  Interrupts are off.
SAVEALL		LD	(RSHL),HL
		POP	HL
		LD	(RPC),HL
		LD	(RSSP),SP
		LD	SP,RSDE+2
		PUSH	DE
		PUSH	BC
		PUSH	AF
		EX	AF,AF'
		EXX
		LD	SP,RSHL2	;not HL': see the top
		PUSH	DE
		PUSH	BC
		PUSH	AF
		EX	AF,AF'
		EXX
		LD	A,I
		LD	B,A
		LD	A,R
		LD	C,A
		PUSH	BC
		PUSH	IY
		PUSH	IX
		LD	SP,(PSP)
		LD	A,(HOOKED)	;the key hook comes off before interrupts
		OR	A		;go back on: from here on it is the panel
		JR	Z,SAVEALL1	;that would be stopped, not the program
		XOR	A
		LD	(HOOKED),A
		LD	(SOFT_RST_FLAG),A
		LD	HL,(OLDUI)
		LD	(UIVEC),HL
SAVEALL1	LD	HL,(OLDVEC)
		LD	(INT_VEC),HL
		EI
		RET

; One instruction, with what a step cannot be left to do itself.
STEPI		CALL	SNAP
		LD	HL,(RPC)
		LD	A,(HL)
		CP	0F3H		;DI: the step would never come back
		JR	NZ,STEPI1
		INC	HL
		LD	(RPC),HL
		RET
STEPI1		LD	HL,(RSHL)
		LD	(OLDHL),HL
		PUSH	AF
		CALL	STEP1
		POP	AF
		CP	0D9H		;EXX: HL' is now the old HL
		RET	NZ
		LD	HL,(OLDHL)
		LD	(RSHL2),HL
		RET

; Keep the registers as they are, to see what a step changes.
SNAP		LD	HL,RSSP
		LD	DE,REGOLD
		LD	BC,REGS_LEN
		LDIR
		RET

; Find how long SSTART must wait: the next interrupt has to come during
; the program's first instruction, which may be only 4 states long, and
; the HALT the step starts from can be left at any of 4 states.  So the
; wait is set to the state: from too long, when the interrupt is already
; waiting and no instruction runs, it is shortened until one NOP runs
; from all four places.  CY when no such wait is found.
DCAL		LD	A,(CALOK)
		OR	A
		RET	NZ
		LD	HL,SLED
		LD	B,SLED_N
DCAL1		LD	(HL),0
		INC	HL
		DJNZ	DCAL1
		LD	(HL),18H	;JR $
		INC	HL
		LD	(HL),0FEH
		LD	HL,(RPC)
		PUSH	HL
		XOR	A
		LD	(STEPP),A
		LD	A,236
		LD	(STEPK),A
DCAL2		LD	A,(STEPK)	;16 states at a time, until one runs at all
		DEC	A
		LD	(STEPK),A
		CP	150
		JR	C,DCALBAD
		XOR	A
		CALL	DTRY
		OR	A
		JR	Z,DCAL2
		LD	A,16		;then a state at a time, from just under
		LD	(STEPP),A	;the last wait that was too long
		LD	B,40
DCAL3		PUSH	BC
		LD	A,(STEPP)
		DEC	A
		JP	P,DCAL4
		LD	A,(STEPK)
		DEC	A
		LD	(STEPK),A
		LD	A,15
DCAL4		LD	(STEPP),A
		LD	C,0		;C = the places it runs just one from
DCAL5		PUSH	BC
		LD	A,C
		CALL	DTRY
		POP	BC
		CP	1
		JR	NZ,DCAL6
		INC	C
		LD	A,C
		CP	4
		JR	C,DCAL5
		POP	BC		;all four
		XOR	A
		LD	(PHASE),A
		INC	A
		LD	(CALOK),A
		POP	HL
		LD	(RPC),HL
		OR	A
		RET
DCAL6		POP	BC
		CP	2
		JR	NC,DCALBAD	;gone past
		DJNZ	DCAL3
DCALBAD		XOR	A
		LD	(PHASE),A
		POP	HL
		LD	(RPC),HL
		SCF
		RET

; Step the row of NOPs with the wait as set, leaving the HALT from place
; A.  A = how many ran.
DTRY		LD	(PHASE),A
		LD	A,(STEPP)	;its low two bits: which of PAD0 to PAD3
		AND	3
		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,PADTAB
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	(PADJ+1),HL
		LD	A,(STEPP)	;the rest: how many of MID's NOPs
		RRCA
		RRCA
		AND	3
		LD	E,A
		LD	HL,MIDEND
		OR	A
		SBC	HL,DE
		LD	(MIDJ+1),HL
		LD	HL,SLED
		LD	(RPC),HL
		CALL	STEP1
		LD	HL,(RPC)
		LD	DE,SLED
		OR	A
		SBC	HL,DE
		LD	A,L
		RET

; Ready to run?  The program's stack must be in RAM, since every
; interrupt uses it, and the step must be timed.  CY, and it has said
; why, when not.
DREADY		LD	HL,(RSSP)
		LD	DE,8004H
		OR	A
		SBC	HL,DE
		JR	NC,DREADY1
		LD	HL,S_SPERR
		CALL	SAYQ
		SCF
		RET
DREADY1		CALL	DCAL
		RET	NC
		LD	HL,S_NOSTEP
		CALL	SAYQ
		SCF
		RET

;----------------------------------------------------------------------
; Running at full speed.

; Run the program until it stops; WHY says how.
RUN		LD	DE,(RPC)	;on a breakpoint: step off it first
		CALL	BPANY
		CALL	Z,STEPI
		LD	A,(RQUIET)	;a call run from a trace: no waiting for
		OR	A		;keys, which would lose the one that stops it
		JR	NZ,RUN0
		CALL	KEYSUP
		LD	HL,S_RUN
		LD	DE,100
		CALL	SAY
		CALL	DRAW
RUN0		LD	HL,LED_ANBAR
		SET	AN_RUN,(HL)
		CALL	BPIN
		CALL	RUNGO
		CALL	BPOUT
		XOR	A
		LD	(BPS+BP_N*BP_LEN),A ;step over's is used up
		LD	A,(WHY)
		CP	W_RET
		JR	NZ,RUN1
		CALL	DSTACK		;it returned: a fresh stack, and where it began
		LD	HL,(DBEGIN)
		LD	(RPC),HL
RUN1		LD	A,(RQUIET)
		OR	A
		RET	NZ
		JP	KEYSUP

RUNGO		LD	(PSP),SP
		DI
		LD	HL,(INT_VEC)
		LD	(OLDVEC),HL
		LD	HL,(UIVEC)
		LD	(OLDUI),HL
		LD	HL,(SPSAVEP)
		LD	A,H
		OR	L
		JR	Z,RUNGO1	;the ROM's place not found: no stopping by key
		LD	HL,KEYHOOK
		LD	(UIVEC),HL
		LD	A,1
		LD	(HOOKED),A
		LD	A,RUNLIVE	;a reset puts its own reason here, so the
		LD	(SOFT_RST_FLAG),A ;hook can tell a run from what is left of one
RUNGO1		JP	RESTGO

; A breakpoint's CALL comes here: its return address is 3 past it.
BPHIT		DI
		EX	(SP),HL
		DEC	HL
		DEC	HL
		DEC	HL
		EX	(SP),HL
		PUSH	AF
		LD	A,W_BP
		JR	STOPPED

; The program returned to the address its stack began with.
URET		DI
		LD	(TMPHL),HL
		LD	HL,URET
		PUSH	HL
		LD	HL,(TMPHL)
		PUSH	AF
		LD	A,W_RET
		JR	STOPPED

; KEYHOOK sends the program here, in place of where it was.
KSTUB		DI
		LD	(TMPHL),HL
		LD	HL,(BRKPC)
		PUSH	HL
		LD	HL,(TMPHL)
		PUSH	AF
		LD	A,W_KEY
STOPPED		LD	(WHY),A
		POP	AF
		JP	SAVEALL

; From the ROM's timer interrupt, while the program runs: a key down
; stops it, by changing where the interrupt returns to.  HL and AF are
; free (ZMCV15.ASM 4267, 4015).
;
; A reset leaves UIVEC as it finds it, so after a run that a reset ended
; this is still called, from the monitor, with nothing of the run left.
; RUNGO puts RUNLIVE in the reset's own SOFT_RST_FLAG, which every reset
; writes over; without it there this lets go and does nothing.
KEYHOOK		LD	A,(SOFT_RST_FLAG)
		CP	RUNLIVE
		JR	Z,KEYHOOK1
		LD	HL,(OLDUI)	;the run ended in a reset, which does not
		LD	(UIVEC),HL	;put UIVEC back (ZMCV15.ASM 612, 673): let go
		RET
KEYHOOK1	LD	A,(KEYSCAN)
		OR	A
		RET	Z
		PUSH	DE
		LD	HL,(SPSAVEP)
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		EX	DE,HL		;HL = the program's stack: its PC is on top
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		LD	(BRKPC),DE
		LD	DE,KSTUB
		LD	(HL),D
		DEC	HL
		LD	(HL),E
		LD	HL,(OLDUI)	;once is enough
		LD	(UIVEC),HL
		POP	DE
		RET

; Wait until no key is down, and forget any that were pressed.
KEYSUP		LD	A,(KEYSCAN)
		OR	A
		JR	NZ,KEYSUP
		LD	B,40		;and, 40 ms on, the ROM has seen them go up
KEYSUP1		LD	A,(TICS)
		LD	HL,TICS
KEYSUP2		CP	(HL)
		JR	Z,KEYSUP2
		PUSH	BC
		CALL	VIC_KEY
		POP	BC
		DJNZ	KEYSUP1
		XOR	A
		LD	(FUSED),A
		LD	(KEYDOWN),A
		RET

;----------------------------------------------------------------------
; Breakpoints.

; HL = entry A.
BPAT		LD	L,A
		ADD	A,A
		ADD	A,L
		ADD	A,A		;*6
		LD	L,A
		LD	H,0
		LD	DE,BPS
		ADD	HL,DE
		RET

; Is DE a breakpoint?  Z, and HL its entry, when it is.  BPANY looks at
; step over's too.
BPFIND		LD	B,BP_N
		JR	BPFIND0
BPANY		LD	B,BP_N+1
BPFIND0		LD	HL,BPS
BPFIND1		LD	A,(HL)
		OR	A
		JR	Z,BPFIND2
		PUSH	HL
		INC	HL
		LD	A,(HL)
		CP	E
		JR	NZ,BPFIND1A
		INC	HL
		LD	A,(HL)
		CP	D
BPFIND1A	POP	HL
		RET	Z
BPFIND2		PUSH	DE
		LD	DE,BP_LEN
		ADD	HL,DE
		POP	DE
		DJNZ	BPFIND1
		OR	1
		RET

; Set or clear the breakpoint at DE.
BPTOG		CALL	BPFIND
		JR	NZ,BPTOG1
		LD	(HL),0
		LD	HL,S_BPOFF
		JP	SAYQ
BPTOG1		LD	A,D
		CP	80H
		JR	NC,BPTOG2
		LD	HL,S_ROM	;a breakpoint is written into the program
		JP	SAYQ
BPTOG2		LD	HL,BPS
		LD	B,BP_N
BPTOG3		LD	A,(HL)
		OR	A
		JR	Z,BPTOG4
		PUSH	DE
		LD	DE,BP_LEN
		ADD	HL,DE
		POP	DE
		DJNZ	BPTOG3
		LD	HL,S_FULL
		JP	SAYQ
BPTOG4		LD	(HL),1
		INC	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		LD	HL,S_BPON
		JP	SAYQ

; Write a CALL BPHIT over each breakpoint, keeping what was there.
BPIN		LD	HL,BP_SIG
		LD	(BPSIG),HL
		XOR	A
BPIN1		PUSH	AF
		CALL	BPAT
		LD	A,(HL)
		OR	A
		JR	Z,BPIN2
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		INC	HL		;HL = where the bytes are kept, DE = the place
		EX	DE,HL
		PUSH	HL
		LD	BC,3
		LDIR
		POP	HL
		LD	(HL),0CDH
		INC	HL
		LD	(HL),BPHIT & 0FFH
		INC	HL
		LD	(HL),BPHIT / 256
BPIN2		POP	AF
		INC	A
		CP	BP_N+1
		JR	C,BPIN1
		RET

; Put the bytes back, last first, so that breakpoints that overlap come
; out right.
BPOUT		LD	A,BP_N
BPOUT1		PUSH	AF
		CALL	BPAT
		LD	A,(HL)
		OR	A
		JR	Z,BPOUT2
		INC	HL
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		INC	HL
		LD	BC,3
		LDIR
BPOUT2		POP	AF
		SUB	1
		JR	NC,BPOUT1
		LD	HL,0
		LD	(BPSIG),HL
		RET

;----------------------------------------------------------------------
; The debug view: the instruction at PC.  2 steps over a call, 6 steps
; into it, 4 runs to this routine's return, D runs, A traces, 8 shows the
; registers, 9 sets or clears a breakpoint here, 1 sets PC, 5 is the
; menu, B goes back to the code view, C to the byte view.  With F, 4 and
; 6 slide the line.

; Open it.  The first time, the step is timed, which takes a moment.
DBGV		LD	A,V_DBG
		LD	(VIEW),A
		CALL	DSYNC
		LD	A,(CALOK)
		OR	A
		RET	NZ
		LD	HL,S_ALIGN
		LD	DE,100
		CALL	SAY
		CALL	DRAW
		CALL	DREADY
		RET	C
		XOR	A
		LD	(MSGON),A
		JP	KEYSUP
; Look at PC.
DSYNC		LD	HL,(RPC)
		JP	GOADDR

DBGKEY		CALL	SHIFTED
		JR	C,DBGKEY1
		LD	A,B
		CP	4
		JP	Z,CLEFT
		CP	6
		JP	Z,CRIGHT
DBGKEY1		LD	A,B
		LD	HL,DBGCMDS
		JP	JUMPTAB

DBGCMDS		DW	ERR,DSETPC,DOVER,ERR,DOUT,OPENMENU,DINTO,OPENHELP
		DW	DREGS,DBP,DTRACE,CODEV,BYTEV,DRUN,ERR,ERR

DRAWDBG		LD	HL,ANN
		SET	AN_RUN,(HL)
		JP	DRAWCODE

; From the menu: debug from the address being looked at.
MDEBUG		LD	HL,(ADDR)
		LD	(RPC),HL
		LD	(DBEGIN),HL
		JR	DBGV

DSETPC		LD	HL,(RPC)
		LD	DE,L_PC
		LD	BC,DSETPC1
		JP	ASK
DSETPC1		LD	HL,(EVAL)
		LD	(RPC),HL
		LD	(DBEGIN),HL
		JP	DSYNC

DBP		LD	DE,(RPC)
		JP	BPTOG
; 9 in the code view: a breakpoint at the address being looked at.
BPCODE		LD	DE,(ADDR)
		JP	BPTOG

DINTO		CALL	DREADY
		RET	C
		CALL	STEPI
		JP	DSYNC

DRUN		CALL	DREADY
		RET	C
DRUN1		CALL	RUN
; Say why it stopped.
DWHY		CALL	DSYNC
		LD	A,(WHY)
		CP	W_BP
		JR	NZ,DWHY1
		LD	HL,S_BP
		JP	SAYADDR
DWHY1		LD	HL,S_STOP
		CP	W_KEY
		JP	Z,SAYQ
		LD	HL,S_RET
		CP	W_RET
		JP	Z,SAYQ
		RET

; Over: a call, restart or repeating instruction is run to its end.  In
; RAM that is a breakpoint after it and a run; in ROM, a trace to there.
DOVER		CALL	DREADY
		RET	C
		LD	HL,(RPC)
		CALL	DIS
		LD	HL,(RPC)
		LD	A,(HL)
		CP	0CDH
		JR	Z,DOVER1
		LD	C,A
		AND	0C7H
		CP	0C4H		;CALL cc
		JR	Z,DOVER1
		CP	0C7H		;RST
		JR	Z,DOVER1
		LD	A,C
		CP	0EDH
		JR	NZ,DINTO
		INC	HL
		LD	A,(HL)
		AND	0F4H		;LDIR CPIR INIR OTIR LDDR CPDR INDR OTDR
		CP	0B0H
		JR	NZ,DINTO
DOVER1		LD	HL,(RPC)
		LD	A,(DLEN)
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	(TNEXT),HL
		LD	A,H
		CP	80H
		JR	C,DOVER2
		CALL	RUNTO
		JP	NZ,DWHY		;stopped somewhere else: say why
		JP	DSYNC
DOVER2		XOR	A
		LD	(TFAST),A
		LD	HL,TCNEXT
		JP	TRACE

; Run to HL, with step over's breakpoint there.  Z when it got there.
RUNTO		LD	(TNEXT),HL
		PUSH	HL
		LD	A,BP_N
		CALL	BPAT
		POP	DE
		LD	(HL),1
		INC	HL
		LD	(HL),E
		INC	HL
		LD	(HL),D
		CALL	RUN
		LD	DE,(RPC)
		LD	HL,(TNEXT)
		OR	A
		SBC	HL,DE
		RET

; From the menu: run to the address being looked at.
MHERE		LD	HL,(ADDR)
		LD	A,H
		CP	80H
		JR	NC,MHERE1
		LD	HL,S_ROM
		JP	SAYQ
MHERE1		PUSH	HL
		CALL	DBGV
		CALL	DREADY
		POP	HL
		JP	C,DSYNC
		CALL	RUNTO
		JP	NZ,DWHY
		JP	DSYNC

; Z when A is a call or a restart.
ISCALL		CP	0CDH
		RET	Z
		PUSH	BC
		LD	C,A
		AND	0C7H
		CP	0C4H
		JR	Z,ISCALL1
		CP	0C7H
ISCALL1		LD	A,C
		POP	BC
		RET

; Out: trace until this routine returns.
DOUT		CALL	DREADY
		RET	C
		XOR	A
		LD	(TDEPTH),A
		INC	A
		LD	(TFAST),A	;calls in RAM are run, not traced
		LD	HL,TCOUT
		JR	TRACE

; Trace until a key or a breakpoint.
DTRACE		CALL	DREADY
		RET	C
		XOR	A
		LD	(TFAST),A
		LD	HL,TCNEVER
		JR	TRACE

; From the menu: trace until the byte being looked at changes.
MSPY		LD	HL,(ADDR)
		LD	(WADDR),HL
		LD	A,(HL)
		LD	(WOLD),A
		LD	A,V_DBG
		LD	(VIEW),A
		CALL	DREADY
		JP	C,DSYNC
		XOR	A
		LD	(TFAST),A
		LD	HL,TCSPY
		JR	TRACE
MTRACE		LD	A,V_DBG
		LD	(VIEW),A
		JR	DTRACE

;----------------------------------------------------------------------
; Tracing: step after step, showing each, until the test at HL gives Z,
; a breakpoint is reached, or a key goes down.

TRACE		LD	(TCOND),HL
		CALL	KEYSUP
TRACE1		LD	HL,(RPC)	;what is about to run, for the tests
		LD	A,(HL)
		LD	(TOP),A
		INC	HL
		LD	A,(HL)
		LD	(TOP2),A
		LD	HL,(RSSP)
		LD	(TSP),HL
		LD	A,(TFAST)
		OR	A
		JR	Z,TRACE1A
		LD	A,(TOP)
		CALL	ISCALL
		JR	NZ,TRACE1A
		LD	HL,(RPC)	;a call: run it to where it comes back to,
		CALL	DIS		;if a breakpoint can go there
		LD	HL,(RPC)
		LD	A,(DLEN)
		LD	E,A
		LD	D,0
		ADD	HL,DE
		LD	A,H
		CP	80H
		JR	C,TRACE1A
		LD	A,1
		LD	(RQUIET),A
		CALL	RUNTO
		PUSH	AF
		XOR	A
		LD	(RQUIET),A
		POP	AF
		JR	Z,TRACE1B
		CALL	KEYSUP		;stopped on the way: by a key, most likely
		JP	DWHY
TRACE1A		CALL	STEPI
TRACE1B		CALL	DSYNC
		CALL	DRAW
		LD	HL,(TCOND)
		CALL	JPHL
		JP	Z,DSYNC
		LD	DE,(RPC)
		CALL	BPFIND
		JR	NZ,TRACE2
		LD	A,W_BP
		LD	(WHY),A
		JP	DWHY
TRACE2		CALL	VIC_KEY
		JR	Z,TRACE1
		CALL	KEYSUP
		LD	A,W_KEY
		LD	(WHY),A
		JP	DWHY

TCNEVER		OR	1
		RET

TCNEXT		LD	HL,(RPC)
		LD	DE,(TNEXT)
		OR	A
		SBC	HL,DE
		RET

TCSPY		LD	HL,(WADDR)
		LD	A,(WOLD)
		CP	(HL)
		JR	NZ,TCSPY1
		OR	1
		RET
TCSPY1		LD	HL,S_CHG
		CALL	SAYQ
		XOR	A
		RET

; A return taken at this depth ends it; a call taken goes one deeper.
TCOUT		LD	HL,(RSSP)
		LD	DE,(TSP)
		OR	A
		SBC	HL,DE		;HL = how far the stack moved
		LD	A,(TOP)
		CP	0C9H
		JR	Z,TCOUTR
		CP	0CDH
		JR	Z,TCOUTC
		LD	C,A
		AND	0C7H
		CP	0C0H		;RET cc
		JR	Z,TCOUTR
		CP	0C4H		;CALL cc
		JR	Z,TCOUTC
		CP	0C7H		;RST
		JR	Z,TCOUTC
		LD	A,C
		CP	0EDH
		JR	NZ,TCOUTN
		LD	A,(TOP2)
		AND	0C7H
		CP	45H		;RETN, RETI
		JR	NZ,TCOUTN
TCOUTR		LD	A,L		;taken if the stack went up 2
		CP	2
		JR	NZ,TCOUTN
		LD	A,(TDEPTH)
		OR	A
		RET	Z
		DEC	A
		LD	(TDEPTH),A
TCOUTN		OR	1
		RET
TCOUTC		LD	A,L		;taken if it went down 2
		CP	0FEH
		JR	NZ,TCOUTN
		LD	HL,TDEPTH
		INC	(HL)
		JR	TCOUTN

;----------------------------------------------------------------------
; A list of lines: 8 and 2 move, D or 5 does the line, B, 4 or F goes
; back.  LDRAWP draws line A into TXT; LDOP does it.

LISTV		LD	(LCOUNT),A
		LD	A,(VIEW)
		LD	(LBACK),A
		LD	A,V_LIST
		LD	(VIEW),A
		RET

LISTKEY		LD	A,B
		LD	HL,LISTCMDS
		JP	JUMPTAB
LISTCMDS	DW	ERR,ERR,LDOWN,ERR,LLEAVE,LDO,LIN,OPENHELP
		DW	LUP,ERR,ERR,LLEAVE,ERR,LDO,ERR,LLEAVE

LDOWN		LD	A,(LINE_I)
		INC	A
		LD	HL,LCOUNT
		CP	(HL)
		RET	NC
		LD	(LINE_I),A
		RET
LUP		LD	A,(LINE_I)
		OR	A
		RET	Z
		DEC	A
		LD	(LINE_I),A
		RET
LLEAVE		LD	A,(LBACK)
		LD	(VIEW),A
		CP	V_DBG
		RET	NZ
		JP	DSYNC
LDO		LD	HL,(LDOP)
		LD	A,(LINE_I)
		JP	(HL)
; 6: go and look at what the line names; B comes back.
LIN		LD	HL,(LINP)
		LD	A,(LINE_I)
		JP	(HL)

; Look at HL in view A, to come back to the list with B.
LOOKAT		PUSH	AF
		PUSH	HL
		LD	DE,(ADDR)
		LD	HL,FOLLOWS
		CALL	SPUSH
		POP	HL
		CALL	GOADDR
		POP	AF
		LD	(VIEW),A
		LD	A,1
		LD	(LOOKV),A
		RET

DRAWLIST	LD	HL,ANN
		SET	AN_MENU,(HL)
		SET	AN_RUN,(HL)
		LD	HL,(LDRAWP)
		LD	A,(LINE_I)
		JP	(HL)

;----------------------------------------------------------------------
; The registers: "HL 1234", then the flags, then the top of the stack.
; It opens on the first that the last step changed.

REG_N		EQU	13
REG_FLAGS	EQU	REG_N
REG_STK		EQU	REG_N+1
REG_LINES	EQU	REG_N+1+4
REG_LEN		EQU	7		;name (3), entry label (2), where (2)

DREGS		LD	HL,REGIN
		LD	(LINP),HL
		LD	HL,REGDRAW
		LD	(LDRAWP),HL
		LD	HL,REGDO
		LD	(LDOP),HL
		LD	C,1		;after PC, which always changes
DREGS1		LD	A,C
		CALL	REGAT
		LD	DE,5
		ADD	HL,DE
		LD	E,(HL)
		INC	HL
		LD	D,(HL)		;DE = where it is kept
		LD	HL,REGOLD-RSSP
		ADD	HL,DE		;HL = where it was
		LD	A,(DE)
		CP	(HL)
		JR	NZ,DREGS2
		INC	HL
		INC	DE
		LD	A,(DE)
		CP	(HL)
		JR	NZ,DREGS2
		INC	C
		LD	A,C
		CP	REG_N-1		;not IR: R always changes
		JR	C,DREGS1
		LD	C,0
DREGS2		LD	A,C
		LD	(LINE_I),A
		LD	A,REG_LINES
		JP	LISTV

; HL = register A's entry.
REGAT		LD	L,A
		ADD	A,A
		ADD	A,A
		ADD	A,A
		SUB	L		;*7
		LD	L,A
		LD	H,0
		LD	DE,REGTAB
		ADD	HL,DE
		RET

REGDRAW		CP	REG_FLAGS
		JR	Z,REGDRAWF
		JR	NC,REGDRAWS
		CALL	REGAT
		LD	DE,TXT
		LD	BC,3
		LDIR
		INC	HL
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JP	HEX4

; "FSZ-P-C": a flag's letter when it is set.
REGDRAWF	LD	HL,TXT
		LD	(HL),'F'
		INC	HL
		LD	A,(RSAF)
		LD	C,A
		LD	DE,FLAGTAB
		LD	B,6
REGDRAWF1	LD	A,(DE)		;its bit
		INC	DE
		AND	C
		LD	A,'-'
		JR	Z,REGDRAWF2
		LD	A,(DE)
REGDRAWF2	LD	(HL),A
		INC	HL
		INC	DE
		DJNZ	REGDRAWF1
		RET
FLAGTAB		DB	80H,'S',40H,'Z',10H,'H',04H,'P',02H,'n',01H,'C'

; "S0 1234": the words on the stack, the top first.
REGDRAWS	SUB	REG_STK
		PUSH	AF
		LD	HL,TXT
		LD	(HL),'S'
		INC	HL
		ADD	A,'0'
		LD	(HL),A
		POP	AF
		CALL	STKAT
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	DE,TXT+3
		JP	HEX4

; HL = where word A of the stack is.
STKAT		ADD	A,A
		LD	E,A
		LD	D,0
		LD	HL,(RSSP)
		ADD	HL,DE
		RET

; 6: the bytes where a register, or a word on the stack, points.
REGIN		CP	REG_FLAGS
		JP	Z,ERR
		JR	NC,REGIN1
		CALL	REGAT
		LD	DE,5
		ADD	HL,DE
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JR	REGIN2
REGIN1		SUB	REG_STK
		CALL	STKAT
REGIN2		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		XOR	A		;the byte view
		JP	LOOKAT

; Change a register, or a word on the stack.
REGDO		CP	REG_FLAGS
		JP	Z,ERR
		JR	NC,REGDOS
		CALL	REGAT
		INC	HL
		INC	HL
		INC	HL
		PUSH	HL		;its label
		INC	HL
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
REGDO1		LD	(EPLACE),HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		POP	DE
		LD	BC,REGOK
		JP	ASK
REGDOS		SUB	REG_STK
		PUSH	AF
		ADD	A,'0'
		LD	(L_STK+1),A
		POP	AF
		CALL	STKAT
		LD	DE,L_STK
		PUSH	DE
		JR	REGDO1
REGOK		LD	HL,(EPLACE)
		LD	DE,(EVAL)
		LD	(HL),E
		INC	HL
		LD	(HL),D
		RET

REGTAB		DB	"PC PC"
		DW	RPC
		DB	"SP SP"
		DW	RSSP
		DB	"AF AF"
		DW	RSAF
		DB	"bC bC"
		DW	RSBC
		DB	"dE dE"
		DW	RSDE
		DB	"HL HL"
		DW	RSHL
		DB	"iX iX"
		DW	RSIX
		DB	"iY iY"
		DW	RSIY
		DB	"AF'A'"
		DW	RSAF2
		DB	"bC'b'"
		DW	RSBC2
		DB	"dE'd'"
		DW	RSDE2
		DB	"HL'H'"
		DW	RSHL2
		DB	"ir ir"
		DW	RSIR

;----------------------------------------------------------------------
; The breakpoints, from the menu: "b1 8010".  D or 5 clears one.

BPLIST		LD	HL,BPIN6
		LD	(LINP),HL
		LD	HL,BPDRAW
		LD	(LDRAWP),HL
		LD	HL,BPDO
		LD	(LDOP),HL
		XOR	A
		LD	(LINE_I),A
		CALL	BPCOUNT
		OR	A
		JP	NZ,LISTV
		LD	HL,S_NOBP
		JP	SAYQ

; A = how many are set.
BPCOUNT		LD	HL,BPS
		LD	DE,BP_LEN
		LD	BC,BP_N*256
BPCOUNT1	LD	A,(HL)
		OR	A
		JR	Z,BPCOUNT2
		INC	C
BPCOUNT2	ADD	HL,DE
		DJNZ	BPCOUNT1
		LD	A,C
		RET

; HL = the entry of the Ath one set, C = its number from 0.
BPNTH		LD	B,A
		INC	B
		LD	C,0FFH
		LD	HL,BPS-BP_LEN
		LD	DE,BP_LEN
BPNTH1		ADD	HL,DE
		INC	C
		LD	A,(HL)
		OR	A
		JR	Z,BPNTH1
		DJNZ	BPNTH1
		RET

BPDRAW		CALL	BPNTH
		LD	DE,TXT
		LD	A,'b'
		LD	(DE),A
		INC	DE
		LD	A,C
		ADD	A,'1'
		LD	(DE),A
		INC	DE
		INC	DE
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JP	HEX4

; 6: the code at a breakpoint.
BPIN6		CALL	BPNTH
		INC	HL
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		LD	A,V_CODE
		JP	LOOKAT

BPDO		CALL	BPNTH
		LD	(HL),0
		CALL	BPCOUNT
		LD	(LCOUNT),A
		OR	A
		JP	Z,LLEAVE
		LD	HL,LINE_I
		CP	(HL)
		JR	NZ,BPDO1
		DEC	(HL)		;the last went: up one
BPDO1		LD	HL,S_BPOFF
		JP	SAYQ

S_SPERR		DB	"SP Err",0
S_NOSTEP	DB	"no StEP",0
S_RUN		DB	"run",0
S_ALIGN		DB	"ALiGn",0
S_STOP		DB	"StoP",0
S_BP		DB	"bP "
S_BPON		DB	"bP on",0
S_BPOFF		DB	"bP oFF",0
S_NOBP		DB	"no bP",0
S_ROM		DB	"in roM",0
S_FULL		DB	"FuLL",0
S_CHG		DB	"chAnGEd",0
L_PC		DB	"PC"

;----------------------------------------------------------------------
; Variables.

CALOK		DS	1		;the step has been timed
STEPK		DS	1		;its wait: turns of 16 states,
STEPP		DS	1		;and 0 to 15 more
PHASE		DS	1		;DCAL: turns before the HALT
PSP		DS	2		;the panel's stack while the program runs
OLDVEC		DS	2		;the ROM's interrupt vector
OLDUI		DS	2		;and its UIVEC,
HOOKED		DS	1		;while KEYHOOK is in its place
SPSAVEP		DS	2		;where the ROM keeps the interrupted SP, or 0
OLDHL		DS	2
TMPHL		DS	2
BRKPC		DS	2		;where a key stopped the program
WHY		DS	1		;W_STEP, W_BP, W_KEY or W_RET
DBEGIN		DS	2		;where PC was last set

BPS		DS	BP_LEN*(BP_N+1)
BPSIG		DS	2		;BP_SIG while they are in the program
REGOLD		DS	REGS_LEN	;the registers before the last step

TCOND		DS	2		;trace: the test that ends it
TOP		DS	1		;the instruction about to run,
TOP2		DS	1
TSP		DS	2		;and SP before it
TDEPTH		DS	1		;calls gone into
TFAST		DS	1		;calls are run, not traced
RQUIET		DS	1		;RUN is for a trace: it shows nothing and waits for no keys
TNEXT		DS	2		;where step over is going
WADDR		DS	2		;the byte watched
WOLD		DS	1		;and what it was

LCOUNT		DS	1		;a list: its lines,
LINE_I		DS	1		;the one it is on,
LDRAWP		DS	2		;what draws one
LDOP		DS	2		;and does one,
LINP		DS	2		;what 6 does with one,
LBACK		DS	1		;and the view to go back to
EPLACE		DS	2		;where the value being entered goes
L_STK		DS	2		;"S0"

SLED		DS	SLED_N+2	;NOPs to time the step on
USTK		DS	USTK_N		;the program's stack, until it sets its own
