; dis.asm -- a Z80 disassembler, for the panel.
;
; DIS0 (DIS, in sys.asm, calls it with the low memory the views see): HL = an address.  Out:
;	DTXT	the instruction as text, up to a 0: "LD A,(IX+05)", numbers
;		in hex without a suffix, JR and DJNZ with where they go
;	DLEN	its length
;	DHAS	1 when it jumps, calls or restarts, DTARG = where to
; A DD or FD prefix on an instruction that does not use HL is shown as a
; one-byte NOP*, so the next byte decodes on its own.
;
; It needs HEX2 and HEX4 (A, HL in hex at DE; DE moves past).  DE is the
; place in DTXT throughout.

DIS0		LD	(DSTART),HL
		LD	(DPC),HL
		XOR	A
		LD	(DIX),A
		LD	(DUSED),A
		LD	(DHAS),A
		LD	(DHASD),A
		LD	DE,DTXT
		CALL	DNEXT
		CP	0DDH
		JR	Z,DIS1
		CP	0FDH
		JR	NZ,DIS3
DIS1		LD	B,'X'
		CP	0DDH
		JR	Z,DIS2
		LD	B,'Y'
DIS2		LD	A,B
		LD	(DIX),A
		LD	HL,(DPC)	;a prefix on a prefix does nothing
		LD	A,(HL)
		CP	0DDH
		JP	Z,DNOPX
		CP	0FDH
		JP	Z,DNOPX
		CP	0EDH
		JP	Z,DNOPX
		CALL	DNEXT
DIS3		LD	(DOP),A
		CP	0CBH
		JP	Z,DISCB
		CP	0EDH
		JP	Z,DISED
		RLCA			;x, the top two bits
		RLCA
		AND	03H
		LD	HL,DXS
		JP	DJUMP

DXS		DW	DX0,DX1,DX2,DX3

; The end: a 0 after the text, and the length.
DDONE		XOR	A
		LD	(DE),A
		LD	A,(DIX)
		OR	A
		JR	Z,DDONE1
		LD	A,(DUSED)
		OR	A
		JR	NZ,DDONE1
DNOPX		LD	DE,DTXT
		CALL	DPUTS
		DB	"NOP*",0
		XOR	A
		LD	(DE),A
		LD	(DHAS),A
		INC	A
		LD	(DLEN),A
		RET
DDONE1		LD	HL,(DPC)
		LD	DE,(DSTART)
		OR	A
		SBC	HL,DE
		LD	A,L
		LD	(DLEN),A
		RET

;----------------------------------------------------------------------
; x = 0

DX0		CALL	DGZ
		LD	HL,DX0S
		JP	DJUMP
DX0S		DW	D00,D01,D02,D03,D04,D05,D06,D07

D00		CALL	DGY
		OR	A
		JR	NZ,D00A
		CALL	DPUTS
		DB	"NOP",0
		JP	DDONE
D00A		DEC	A
		JR	NZ,D00B
		CALL	DPUTS
		DB	"EX AF,AF'",0
		JP	DDONE
D00B		DEC	A
		JR	NZ,D00C
		CALL	DPUTS
		DB	"DJNZ ",0
		JR	DREL
D00C		DEC	A
		JR	NZ,D00D
		CALL	DPUTS
		DB	"JR ",0
		JR	DREL
D00D		CALL	DPUTS
		DB	"JR ",0
		CALL	DGY
		SUB	4
		CALL	DCC
		CALL	DCOMMA
DREL		CALL	DNEXT		;the offset, from the next instruction
		LD	C,A
		LD	B,0
		BIT	7,C
		JR	Z,DREL1
		DEC	B
DREL1		LD	HL,(DPC)
		ADD	HL,BC
; Where it goes is HL.
DTARGET		LD	(DTARG),HL
		LD	A,1
		LD	(DHAS),A
		CALL	HEX4
		JP	DDONE

D01		CALL	DGQ
		JR	Z,D01A
		CALL	DPUTS
		DB	"ADD ",0
		CALL	DHL
		CALL	DCOMMA
		CALL	DGP
		CALL	DRP
		JP	DDONE
D01A		CALL	DPUTS
		DB	"LD ",0
		CALL	DGP
		CALL	DRP
		CALL	DCOMMA
		CALL	DNN
		CALL	HEX4
		JP	DDONE

D02		CALL	DPUTS
		DB	"LD ",0
		CALL	DGP
		CP	2
		JR	NC,D02B
		CALL	DGQ		;(BC) or (DE)
		JR	Z,D02A
		CALL	DPUTS
		DB	"A,",0
		CALL	D02BD
		JP	DDONE
D02A		CALL	D02BD
		CALL	DPUTS
		DB	",A",0
		JP	DDONE
D02B		CALL	DGQ		;(nn)
		JR	Z,D02C
		CALL	D02R
		CALL	DCOMMA
		CALL	DMNN
		JP	DDONE
D02C		CALL	DMNN
		CALL	DCOMMA
		CALL	D02R
		JP	DDONE
D02BD		CALL	DGP
		LD	HL,T_BD
		JP	DNTH
D02R		CALL	DGP
		CP	2
		JP	Z,DHL
		LD	A,'A'
		JP	DPUTC

D03		CALL	DGQ
		JR	NZ,D03A
		CALL	DPUTS
		DB	"INC ",0
		JR	D03B
D03A		CALL	DPUTS
		DB	"DEC ",0
D03B		CALL	DGP
		CALL	DRP
		JP	DDONE

D04		CALL	DPUTS
		DB	"INC ",0
		JR	D05A
D05		CALL	DPUTS
		DB	"DEC ",0
D05A		CALL	DGY
		CALL	DR
		JP	DDONE

D06		CALL	DPUTS
		DB	"LD ",0
		CALL	DGY
		CALL	DR
		CALL	DCOMMA
		CALL	DNEXT
		CALL	HEX2
		JP	DDONE

D07		CALL	DGY
		LD	HL,T_X7
		CALL	DNTH
		JP	DDONE

;----------------------------------------------------------------------
; x = 1: LD r,r and HALT.  Beside (IX+d), H and L are themselves.

DX1		LD	A,(DOP)
		CP	76H
		JR	NZ,DX1A
		CALL	DPUTS
		DB	"HALT",0
		JP	DDONE
DX1A		CALL	DPUTS
		DB	"LD ",0
		CALL	DGY
		CP	6
		JR	Z,DX1N
		CALL	DGZ
		CP	6
		JR	Z,DX1N
		CALL	DGY
		CALL	DR
		CALL	DCOMMA
		CALL	DGZ
		CALL	DR
		JP	DDONE
DX1N		CALL	DGY
		CALL	DRN
		CALL	DCOMMA
		CALL	DGZ
		CALL	DRN
		JP	DDONE

;----------------------------------------------------------------------
; x = 2: arithmetic on A.

DX2		CALL	DGY
		LD	HL,T_ALU
		CALL	DNTH
		CALL	DGZ
		CALL	DR
		JP	DDONE

;----------------------------------------------------------------------
; x = 3

DX3		CALL	DGZ
		LD	HL,DX3S
		JP	DJUMP
DX3S		DW	D30,D31,D32,D33,D34,D35,D36,D37

D30		CALL	DPUTS
		DB	"RET ",0
		CALL	DGY
		CALL	DCC
		JP	DDONE

D31		CALL	DGQ
		JR	NZ,D31A
		CALL	DPUTS
		DB	"POP ",0
		CALL	DGP
		CALL	DRP2
		JP	DDONE
D31A		CALL	DGP
		OR	A
		JR	NZ,D31B
		CALL	DPUTS
		DB	"RET",0
		JP	DDONE
D31B		DEC	A
		JR	NZ,D31C
		CALL	DPUTS
		DB	"EXX",0
		JP	DDONE
D31C		DEC	A
		JR	NZ,D31D
		CALL	DPUTS
		DB	"JP (",0
		CALL	DHL
		LD	A,')'
		CALL	DPUTC
		JP	DDONE
D31D		CALL	DPUTS
		DB	"LD SP,",0
		CALL	DHL
		JP	DDONE

D32		CALL	DPUTS
		DB	"JP ",0
D32A		CALL	DGY
		CALL	DCC
		CALL	DCOMMA
		CALL	DNN
		JP	DTARGET

D33		CALL	DGY
		LD	HL,D33S
		JP	DJUMP
D33S		DW	D330,DEDNOP,D332,D333,D334,D335,D336,D337

D330		CALL	DPUTS
		DB	"JP ",0
		CALL	DNN
		JP	DTARGET
D332		CALL	DPUTS
		DB	"OUT (",0
		CALL	DNEXT
		CALL	HEX2
		CALL	DPUTS
		DB	"),A",0
		JP	DDONE
D333		CALL	DPUTS
		DB	"IN A,(",0
		CALL	DNEXT
		CALL	HEX2
		LD	A,')'
		CALL	DPUTC
		JP	DDONE
D334		CALL	DPUTS
		DB	"EX (SP),",0
		CALL	DHL
		JP	DDONE
D335		CALL	DPUTS
		DB	"EX DE,HL",0
		JP	DDONE
D336		CALL	DPUTS
		DB	"DI",0
		JP	DDONE
D337		CALL	DPUTS
		DB	"EI",0
		JP	DDONE

D34		CALL	DPUTS
		DB	"CALL ",0
		JP	D32A

D35		CALL	DGQ
		JR	NZ,D35A
		CALL	DPUTS
		DB	"PUSH ",0
		CALL	DGP
		CALL	DRP2
		JP	DDONE
D35A		CALL	DPUTS		;the others are prefixes
		DB	"CALL ",0
		CALL	DNN
		JP	DTARGET

D36		CALL	DGY
		LD	HL,T_ALU
		CALL	DNTH
		CALL	DNEXT
		CALL	HEX2
		JP	DDONE

D37		CALL	DPUTS
		DB	"RST ",0
		LD	A,(DOP)
		AND	38H
		LD	L,A
		LD	H,0
		LD	(DTARG),HL
		CALL	HEX2
		LD	A,1
		LD	(DHAS),A
		JP	DDONE

;----------------------------------------------------------------------
; CB: rotates and bits.  DD CB d op and FD CB d op have the offset
; before the opcode, and all but BIT copy the result into r too.

DISCB		LD	A,(DIX)
		OR	A
		CALL	NZ,DGETD
		CALL	DNEXT
		LD	(DOP),A
		RLCA
		RLCA
		AND	03H
		JR	NZ,DCB1
		CALL	DGY
		LD	HL,T_ROT
		CALL	DNTH
		LD	A,' '
		CALL	DPUTC
		JR	DCB2
DCB1		LD	HL,T_BRS
		CALL	DNTH
		CALL	DGY
		ADD	A,'0'
		CALL	DPUTC
		CALL	DCOMMA
DCB2		LD	A,(DIX)
		OR	A
		JR	NZ,DCB3
		CALL	DGZ
		CALL	DRN
		JP	DDONE
DCB3		CALL	DMEM
		CALL	DGZ
		CP	6
		JP	Z,DDONE
		LD	A,(DOP)
		AND	0C0H
		CP	40H
		JP	Z,DDONE
		CALL	DCOMMA
		CALL	DGZ
		LD	HL,T_R
		CALL	DNTH
		JP	DDONE

;----------------------------------------------------------------------
; ED

DISED		CALL	DNEXT
		LD	(DOP),A
		RLCA
		RLCA
		AND	03H
		CP	1
		JR	Z,DED1
		CP	2
		JR	NZ,DEDNOP
		CALL	DGZ		;the block instructions: x = 2, z < 4, y > 3
		CP	4
		JR	NC,DEDNOP
		LD	C,A
		CALL	DGY
		SUB	4
		JR	C,DEDNOP
		ADD	A,A
		ADD	A,A
		ADD	A,C
		LD	HL,T_BLI
		CALL	DNTH
		JP	DDONE
DEDNOP		CALL	DPUTS
		DB	"NOP*",0
		JP	DDONE

DED1		CALL	DGZ
		LD	HL,DEDS
		JP	DJUMP
DEDS		DW	DE0,DE1,DE2,DE3,DE4,DE5,DE6,DE7

DE0		CALL	DPUTS
		DB	"IN ",0
		CALL	DGY
		CP	6
		JR	Z,DE0A
		CALL	DRN
		CALL	DCOMMA
DE0A		CALL	DPUTS
		DB	"(C)",0
		JP	DDONE

DE1		CALL	DPUTS
		DB	"OUT (C),",0
		CALL	DGY
		CP	6
		JR	Z,DE1A
		CALL	DRN
		JP	DDONE
DE1A		LD	A,'0'
		CALL	DPUTC
		JP	DDONE

DE2		CALL	DGQ
		JR	NZ,DE2A
		CALL	DPUTS
		DB	"SBC HL,",0
		JR	DE2B
DE2A		CALL	DPUTS
		DB	"ADC HL,",0
DE2B		CALL	DGP
		CALL	DRP
		JP	DDONE

DE3		CALL	DPUTS
		DB	"LD ",0
		CALL	DGQ
		JR	Z,DE3A
		CALL	DGP
		CALL	DRP
		CALL	DCOMMA
		CALL	DMNN
		JP	DDONE
DE3A		CALL	DMNN
		CALL	DCOMMA
		CALL	DGP
		CALL	DRP
		JP	DDONE

DE4		CALL	DPUTS
		DB	"NEG",0
		JP	DDONE

DE5		CALL	DGY
		CP	1
		JR	NZ,DE5A
		CALL	DPUTS
		DB	"RETI",0
		JP	DDONE
DE5A		CALL	DPUTS
		DB	"RETN",0
		JP	DDONE

DE6		CALL	DPUTS
		DB	"IM ",0
		CALL	DGY
		LD	HL,T_IM
		CALL	DNTH
		JP	DDONE

DE7		CALL	DGY
		LD	HL,T_ED7
		CALL	DNTH
		JP	DDONE

;----------------------------------------------------------------------
; Operands.

; r: A = 0-7, B C D E H L (HL) A.  DR lets H and L be IXH and IXL; DRN
; keeps them H and L.
DR		CP	6
		JR	Z,DMEM
		CP	4
		JR	C,DRN
		CP	6
		JR	NC,DRN
		LD	C,A
		LD	A,(DIX)
		OR	A
		LD	A,C
		JR	Z,DRN
		CALL	DIXNAME
		LD	A,C
		CP	4
		LD	A,'H'
		JP	Z,DPUTC
		LD	A,'L'
		JP	DPUTC
DRN		CP	6
		JR	Z,DMEM
		LD	HL,T_R
		JR	DNTH

; (HL), or (IX+d).
DMEM		LD	A,(DIX)
		OR	A
		JR	NZ,DMEM1
		CALL	DPUTS
		DB	"(HL)",0
		RET
DMEM1		LD	A,'('
		CALL	DPUTC
		CALL	DIXNAME
		CALL	DGETD
		LD	C,'+'
		BIT	7,A
		JR	Z,DMEM2
		NEG
		LD	C,'-'
DMEM2		LD	B,A
		LD	A,C
		CALL	DPUTC
		LD	A,B
		CALL	HEX2
		LD	A,')'
		JR	DPUTC

; The offset of (IX+d): read once, where it first comes.
DGETD		LD	A,(DHASD)
		OR	A
		LD	A,(DDISP)
		RET	NZ
		CALL	DNEXT
		LD	(DDISP),A
		LD	A,1
		LD	(DHASD),A
		LD	A,(DDISP)
		RET

; HL, or IX or IY.
DHL		LD	A,(DIX)
		OR	A
		JR	NZ,DIXNAME
		CALL	DPUTS
		DB	"HL",0
		RET

; IX or IY; the prefix has been used.  C is kept.
DIXNAME		LD	A,'I'
		CALL	DPUTC
		LD	A,(DIX)
		CALL	DPUTC
		LD	A,1
		LD	(DUSED),A
		RET

; rp: A = 0-3, BC DE HL SP.  DRP2 has AF for SP.
DRP		CP	2
		JR	Z,DHL
		LD	HL,T_RP
		JR	DNTH
DRP2		CP	3
		JR	NZ,DRP
		CALL	DPUTS
		DB	"AF",0
		RET

; cc: A = 0-7.
DCC		LD	HL,T_CC
; String A of the list at HL.
DNTH		OR	A
		JR	Z,DNTH2
		LD	B,A
DNTH1		LD	A,(HL)
		INC	HL
		OR	A
		JR	NZ,DNTH1
		DJNZ	DNTH1
DNTH2		LD	A,(HL)
		INC	HL
		OR	A
		RET	Z
		LD	(DE),A
		INC	DE
		JR	DNTH2

; (nn)
DMNN		LD	A,'('
		CALL	DPUTC
		CALL	DNN
		CALL	HEX4
		LD	A,')'
		JR	DPUTC

DCOMMA		LD	A,','
DPUTC		LD	(DE),A
		INC	DE
		RET

; The string after the call.  HL is kept.
DPUTS		EX	(SP),HL
DPUTS1		LD	A,(HL)
		INC	HL
		OR	A
		JR	Z,DPUTS2
		LD	(DE),A
		INC	DE
		JR	DPUTS1
DPUTS2		EX	(SP),HL
		RET

; The next byte, into A; HL is lost.
DNEXT		LD	HL,(DPC)
		LD	A,(HL)
		INC	HL
		LD	(DPC),HL
		RET

; The next two bytes, low first, into HL.
DNN		CALL	DNEXT
		LD	C,A
		CALL	DNEXT
		LD	H,A
		LD	L,C
		RET

; The opcode's fields: x y z, with y = p q.
DGY		LD	A,(DOP)
		RRCA
		RRCA
		RRCA
		AND	07H
		RET
DGZ		LD	A,(DOP)
		AND	07H
		RET
DGP		CALL	DGY
		RRCA
		AND	03H
		RET
DGQ		LD	A,(DOP)		;Z when q = 0
		AND	08H
		RET

; Jump to entry A of the table at HL; DE is kept.
DJUMP		ADD	A,A
		ADD	A,L
		LD	L,A
		ADC	A,H
		SUB	L
		LD	H,A
		LD	A,(HL)
		INC	HL
		LD	H,(HL)
		LD	L,A
		JP	(HL)

;----------------------------------------------------------------------
; Names.

T_R		DB	"B",0,"C",0,"D",0,"E",0,"H",0,"L",0,"(HL)",0,"A",0
T_RP		DB	"BC",0,"DE",0,"HL",0,"SP",0
T_CC		DB	"NZ",0,"Z",0,"NC",0,"C",0,"PO",0,"PE",0,"P",0,"M",0
T_BD		DB	"(BC)",0,"(DE)",0
T_ALU		DB	"ADD A,",0,"ADC A,",0,"SUB ",0,"SBC A,",0
		DB	"AND ",0,"XOR ",0,"OR ",0,"CP ",0
T_ROT		DB	"RLC",0,"RRC",0,"RL",0,"RR",0,"SLA",0,"SRA",0,"SLL",0,"SRL",0
T_BRS		DB	0,"BIT ",0,"RES ",0,"SET ",0
T_X7		DB	"RLCA",0,"RRCA",0,"RLA",0,"RRA",0,"DAA",0,"CPL",0,"SCF",0,"CCF",0
T_IM		DB	"0",0,"0",0,"1",0,"2",0,"0",0,"0",0,"1",0,"2",0
T_ED7		DB	"LD I,A",0,"LD R,A",0,"LD A,I",0,"LD A,R",0,"RRD",0,"RLD",0,"NOP*",0,"NOP*",0
T_BLI		DB	"LDI",0,"CPI",0,"INI",0,"OUTI",0
		DB	"LDD",0,"CPD",0,"IND",0,"OUTD",0
		DB	"LDIR",0,"CPIR",0,"INIR",0,"OTIR",0
		DB	"LDDR",0,"CPDR",0,"INDR",0,"OTDR",0

;----------------------------------------------------------------------
; Variables.

DSTART		DS	2		;the instruction's address
DPC		DS	2		;the next byte to read
DOP		DS	1		;the opcode
DIX		DS	1		;'X' or 'Y' after DD or FD, else 0
DUSED		DS	1		;the prefix changed something
DDISP		DS	1		;the offset of (IX+d)
DHASD		DS	1		;it has been read
DLEN		DS	1
DHAS		DS	1
DTARG		DS	2
DTXT		DS	24
