; stubs.asm -- the code that must run from RAM.
;
; START copies STUBSRC to STUBRAM (vars.asm).  It is here, apart, for two
; reasons: a routine that switches the low 32K between the ROM and the
; RAM under it cannot itself be in the ROM, and the last jump into a
; program, when every register is the program's, has to be a jump whose
; address is written in.  Everything here is position independent: it
; is assembled where it lies and runs where it is copied.  A stub calls
; another by where that one runs (MAPIN, MAPOUT), not where it lies.

STUBSRC

; Low memory as the views see it (SYS, Lo and PAGE), and back.  Between
; the two, interrupts are off.  The debug view sees what a program runs
; in, which is what is there already.
;
; In the EPROM (FWBANK 0) low memory is the ROM, and the views' RAM is
; switched in over it; its page is already selected (sys.asm, SYSAPPLY).
; In a firmware run from a RAM bank (FWBANK 1-15) low memory is that
; bank, selected all the time, so the views' RAM is another bank of the
; same RAM and the views' ROM is the EPROM in the socket: as the
; firmware's own GET_MEM has it (ZMCV15.ASM, GET_MEM_OFF).
MAPIN_S		LD	A,(VIEW)
		CP	V_DBG
		RET	Z
		IF	FWBANK = 0
		LD	A,(LOMODE)
		OR	A
		RET	Z
		DI
		LD	A,1
		OUT	(RAMROM),A
		RET
		ELSE
		DI
		LD	A,(LOMODE)
		OR	A
		JR	Z,MAPIN_1
		LD	A,(LOPAGE)
		OUT	(ACE_OUT),A
		RET
MAPIN_1		XOR	A
		OUT	(RAMROM),A
		RET
		ENDIF

; AF is kept.
MAPOUT_S	PUSH	AF
		IF	FWBANK = 0
		LD	A,(LOMODE)
		OR	A
		JR	Z,MAPOUT_1
		XOR	A
		OUT	(RAMROM),A
		EI
MAPOUT_1
		ELSE
		LD	A,FWBANK
		OUT	(ACE_OUT),A
		LD	A,1
		OUT	(RAMROM),A
		EI
		ENDIF
		POP	AF
		RET

; A = the byte at HL, as the views see it.
RDHL_S		CALL	MAPIN
		LD	A,(HL)
		JP	MAPOUT

; The byte at HL = A, likewise.
WRHL_S		PUSH	AF
		CALL	MAPIN
		POP	AF
		LD	(HL),A
		JP	MAPOUT

; LDIR and LDDR, likewise.  Interrupts are off for as long as it takes.
LDIRV_S		CALL	MAPIN
		LDIR
		JP	MAPOUT
LDDRV_S		CALL	MAPIN
		LDDR
		JP	MAPOUT

; On with the program (debug.asm, RESTGO writes where).  The EI is here,
; next to the jump: an interrupt is taken after the instruction that
; follows an EI, and that must be the jump into the program, so that an
; interrupt already waiting finds the program's own PC.
SGO_S		EI
		JP	0

; Start a program loaded from the card, at HL, as the firmware's SD
; menu does: with the RAM at 0000 (ZMCV15.ASM, HR_EXEC_GO_SUB).  Run
; from a bank, the firmware stays where it is.
HGO_S
		IF	FWBANK = 0
		LD	A,1
		LD	(RRSTATE),A
		OUT	(RAMROM),A
		ENDIF
		JP	(HL)

STUBLEN		EQU	$ - STUBSRC

; Where each runs is set after the variables, in panel.asm.
