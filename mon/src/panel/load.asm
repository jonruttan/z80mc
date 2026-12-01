; load.asm -- loading a program from the SD card.
;
; SYS, LoAd lists every .HEX file in the card's root directory, as HELP
; lists the .HLP files.  D or 5 on one loads it: the panel reads the
; file itself, record by record, and writes each byte as the views see
; memory (SYS, Lo), where a fill may write (range.asm, WRITEOK).  Then
; it asks: run starts the program as the firmware's SD menu does, with
; the RAM at 0000 and the panel left behind; Look goes to where it
; starts, in the code view.

; D or 5 on a file.
MHEXDO		LD	A,(LI)
		CALL	HEXLOAD
		RET	C
		LD	DE,M_LOADED
		LD	A,LV_LIST
		CALL	MPUSH
		LD	HL,S_LOADED
		JP	SAYQ

M_LOADED	DB	2
		DB	K_DO
		DW	HEXRUN
		DB	"run   "
		DB	K_DO
		DW	HEXLOOK
		DB	"Look  "

HEXLOOK		LD	HL,(HXSTART)
		CALL	GOADDR
		JP	CODEV

; As the firmware runs a file (ZMCV15.ASM, GH_EXEC_GO): the keys and the
; display back to the ROM, the panel off, and on from RAM.
HEXRUN		LD	A,1
		CALL	VLED_UPDATE
		XOR	A
		LD	(PSTATE),A
		LD	HL,(HXSTART)
		JP	HGO

; Load file A of the list.  CY, and it has said why, when it could not.
; HXSTART = the address of its first record.
HEXLOAD		CALL	DOMAT
		EX	DE,HL
		LD	DE,HFCB+SB_NAME
		LD	BC,11
		LDIR
		XOR	A
		LD	(NHEADS),A	;HELP's file is the open one no more
		LD	(HXSET),A
		LD	HL,HFCB
		LD	(HL),A
		LD	(FCB_PTR),HL
		CALL	VSD_OPEN
		JR	NZ,HEXLOAD1
		LD	HL,S_NOFILE
		CALL	SAYQ
		SCF
		RET
HEXLOAD1	LD	HL,HFCB+SB_SIZE
		LD	DE,FSIZE
		LD	BC,3
		LDIR
		LD	HL,0FFFFH
		LD	(FSEC),HL
		INC	HL
		LD	(FPOS),HL
		XOR	A
		LD	(FPOS+2),A
		LD	HL,S_LOAD
		LD	DE,100
		CALL	SAY
		CALL	DRAW
		XOR	A
		LD	(MSGON),A
		LD	(HXSP),SP
HEXREC		CALL	HXCH		;on to the next record's colon
		JR	C,HEXEND
		CP	':'
		JR	NZ,HEXREC
		XOR	A
		LD	(HXSUM),A
		CALL	HXBYTE
		LD	B,A		;its bytes
		CALL	HXBYTE
		LD	H,A
		CALL	HXBYTE
		LD	L,A
		CALL	HXBYTE		;its type: 0 data, 1 the end
		OR	A
		JR	Z,HEXDATA
		DEC	A
		JR	NZ,HEXREC
HEXEND		LD	A,(HXSET)	;something was loaded?
		OR	A
		RET	NZ
HEXBAD		LD	HL,S_HEXERR
		CALL	SAYQ
HEXFAIL		LD	SP,(HXSP)
		SCF
		RET
HEXDATA		LD	A,B
		OR	A
		JR	Z,HEXREC
		PUSH	BC
		LD	C,B
		LD	B,0
		CALL	WRITEOK
		POP	BC
		JR	C,HEXFAIL
		LD	A,(HXSET)
		OR	A
		JR	NZ,HEXDATA1
		INC	A
		LD	(HXSET),A
		LD	(HXSTART),HL
HEXDATA1	CALL	HXBYTE
		CALL	WRHL
		INC	HL
		DJNZ	HEXDATA1
		CALL	HXBYTE		;the sum of it all is 0
		LD	A,(HXSUM)
		OR	A
		JR	Z,HEXREC
		JR	HEXBAD

; A = the next byte of the record, two digits; HL and B are kept.
HXBYTE		CALL	HXDIG
		RLCA
		RLCA
		RLCA
		RLCA
		LD	E,A
		CALL	HXDIG
		OR	E
		LD	E,A
		LD	A,(HXSUM)
		ADD	A,E
		LD	(HXSUM),A
		LD	A,E
		RET
HXDIG		CALL	HXCH
		JR	C,HEXBAD
		SUB	'0'
		JR	C,HEXBAD
		CP	10
		RET	C
		AND	0DFH
		SUB	7
		CP	10
		JR	C,HEXBAD
		CP	16
		RET	C
		JR	HEXBAD
; A = the file's next character, CY at its end; every register kept.
HXCH		PUSH	BC
		PUSH	DE
		PUSH	HL
		CALL	FBYTE
		POP	HL
		POP	DE
		POP	BC
		RET

S_HEX		DB	"HEX"
S_NOHEX		DB	"no HEX",0
S_LOAD		DB	"LoAd",0
S_LOADED	DB	"LoAdEd",0
S_HEXERR	DB	"HEX Err",0
