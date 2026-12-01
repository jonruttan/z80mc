; stubs.asm -- the code that must run from RAM.
;
; START copies STUBSRC to STUBRAM (vars.asm).  It is here, apart, for two
; reasons: a routine that switches the low 32K between the ROM and the
; RAM under it cannot itself be in the ROM, and the last jump into a
; program, when every register is the program's, has to be a jump whose
; address is written in.  Everything here is position independent: it
; is assembled where it lies and runs where it is copied.

STUBSRC

; A = the byte at HL, as the views see it: from the RAM under the ROM
; when the views are set to it (SYS, Lo).  The debug view sees what a
; program runs in, the ROM.
RDHL_S		LD	A,(LOMODE)
		OR	A
		JR	Z,RDHL_1
		LD	A,(VIEW)
		CP	V_DBG
		JR	Z,RDHL_1
		DI
		LD	A,1
		OUT	(RAMROM),A
		LD	A,(HL)
		PUSH	AF
		XOR	A
		OUT	(RAMROM),A
		POP	AF
		EI
		RET
RDHL_1		LD	A,(HL)
		RET

; The byte at HL = A, likewise.
WRHL_S		PUSH	AF
		LD	A,(LOMODE)
		OR	A
		JR	Z,WRHL_1
		LD	A,(VIEW)
		CP	V_DBG
		JR	Z,WRHL_1
		DI
		LD	A,1
		OUT	(RAMROM),A
		POP	AF
		LD	(HL),A
		PUSH	AF
		XOR	A
		OUT	(RAMROM),A
		POP	AF
		EI
		RET
WRHL_1		POP	AF
		LD	(HL),A
		RET

; LDIR and LDDR, likewise.  Interrupts are off for as long as it takes.
LDIRV_S		LD	A,(LOMODE)
		OR	A
		JR	Z,LDIRV_1
		DI
		LD	A,1
		OUT	(RAMROM),A
		LDIR
		XOR	A
		OUT	(RAMROM),A
		EI
		RET
LDIRV_1		LDIR
		RET
LDDRV_S		LD	A,(LOMODE)
		OR	A
		JR	Z,LDDRV_1
		DI
		LD	A,1
		OUT	(RAMROM),A
		LDDR
		XOR	A
		OUT	(RAMROM),A
		EI
		RET
LDDRV_1		LDDR
		RET

; On with the program (debug.asm, RESTGO writes where).  The EI is here,
; next to the jump: an interrupt is taken after the instruction that
; follows an EI, and that must be the jump into the program, so that an
; interrupt already waiting finds the program's own PC.
SGO_S		EI
		JP	0

STUBLEN		EQU	$ - STUBSRC

; Where each runs is set after the variables, in panel.asm.
