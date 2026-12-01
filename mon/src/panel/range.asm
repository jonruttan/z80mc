; range.asm -- a range of memory: fill it, copy it, compare it, sum it.
;
; The range is from one address to another, both included, set from the
; menu at the address being looked at (From, to).  Copy and compare take
; the address being looked at as the other place.
;
; A fill or a copy cannot be undone, so where it may write is held in:
; RAM above the panel and below the firmware's own (FREE to FAFF), or
; the low RAM when the views are set to it (SYS, Lo).  Memory is read
; and written as the views see it (stubs.asm).

SYSRAM		EQU	0FB00H		;the firmware's stacks and variables start here

; From, to: set an end of the range to the address being looked at.
RFROM		LD	HL,(ADDR)
		LD	(RNGFROM),HL
		LD	HL,RNGSET
		SET	0,(HL)
		LD	HL,S_FR
		JP	SAYADDR
RTO		LD	HL,(ADDR)
		LD	(RNGTO),HL
		LD	HL,RNGSET
		SET	1,(HL)
		LD	HL,S_TO2
		JP	SAYADDR

; BC = the range's length, HL = its start.  CY, and it has said so, when
; there is no range: an end not set, or the end before the start.
RANGE		LD	A,(RNGSET)
		CP	3
		JR	NZ,RANGE1
		LD	HL,(RNGTO)
		LD	DE,(RNGFROM)
		OR	A
		SBC	HL,DE
		JR	C,RANGE1
		INC	HL
		LD	A,H
		OR	L
		JR	Z,RANGE1	;all 64K: no
		LD	B,H
		LD	C,L
		EX	DE,HL
		OR	A
		RET
RANGE1		LD	HL,S_NORNG
		CALL	SAYQ
		SCF
		RET

; May BC bytes at HL be written?  CY, and it has said why, when not.
; HL and BC are kept.
WRITEOK		PUSH	HL
		PUSH	BC
		DEC	BC
		ADD	HL,BC		;HL = the last byte
		POP	BC
		JR	C,WRITENO2	;round the top of memory
		EX	DE,HL		;DE = the last
		POP	HL
		LD	A,H
		CP	80H
		JR	NC,WRITEHI
		LD	A,D		;low memory: all of it low, and the RAM
		CP	80H
		JR	NC,WRITENO
		LD	A,(LOMODE)
		OR	A
		RET	NZ
		PUSH	HL
		LD	HL,S_ROM
		JR	WRITESAY
WRITEHI		PUSH	HL
		PUSH	DE
		LD	DE,FREE
		OR	A
		SBC	HL,DE
		POP	DE
		JR	NC,WRITEHI1
		LD	HL,S_HELLO	;it would write on the panel
		JR	WRITESAY
WRITEHI1	LD	HL,SYSRAM-1
		OR	A
		SBC	HL,DE
		POP	HL
		JR	C,WRITENO
		IF	ROMBUILD
		PUSH	HL		;in the firmware the panel's variables
		LD	HL,VARBASE-1	;are apart from it: not on those either
		OR	A
		SBC	HL,DE
		POP	HL
		RET	NC		;it ends below them
		PUSH	HL
		PUSH	DE
		LD	DE,VAREND
		OR	A
		SBC	HL,DE
		POP	DE
		POP	HL
		RET	NC		;or begins above them
		PUSH	HL
		LD	HL,S_HELLO
		JR	WRITESAY
		ELSE
		RET
		ENDIF
WRITENO		PUSH	HL
WRITENO2	LD	HL,S_SYSRAM
WRITESAY	CALL	SAYQ
		POP	HL
		SCF
		RET

; FiLL: every byte of the range the byte asked for, "by 00".
RFILL		CALL	RANGE
		RET	C
		CALL	WRITEOK
		RET	C
		LD	HL,(FILLB)
		LD	H,0
		LD	DE,L_BY
		LD	BC,RFILL1
		JP	ASK
RFILL1		LD	A,(EVAL)
		LD	(FILLB),A
		CALL	RANGE
		RET	C
		LD	A,(FILLB)
		CALL	WRHL
		DEC	BC
		LD	A,B
		OR	C
		JR	Z,RDONE
		LD	D,H
		LD	E,L
		INC	DE
		CALL	LDIRV
RDONE		LD	HL,S_DONE
		JP	SAYQ

; coPY: the range to the address being looked at.  The two may overlap:
; it is copied from whichever end keeps it whole.
RCOPY		CALL	RANGE
		RET	C
		PUSH	HL
		LD	HL,(ADDR)
		CALL	WRITEOK
		EX	DE,HL		;DE = to
		POP	HL		;HL = from
		RET	C
		PUSH	HL
		OR	A
		SBC	HL,DE
		POP	HL
		JR	Z,RDONE		;onto itself
		JR	C,RCOPYUP	;CY: it goes up memory
		CALL	LDIRV
		JR	RDONE
RCOPYUP		ADD	HL,BC		;upward: from the last byte back
		DEC	HL
		EX	DE,HL
		ADD	HL,BC
		DEC	HL
		EX	DE,HL
		CALL	LDDRV
		JR	RDONE

; diFF: the range against the bytes from the address being looked at.
; It goes to the first of those that differs, or says SAME.
RDIFF		CALL	RANGE
		RET	C
		LD	DE,(ADDR)
RDIFF1		CALL	RDHL
		PUSH	AF
		EX	DE,HL
		CALL	RDHL
		EX	DE,HL
		POP	IX		;IXH = the range's byte
		PUSH	BC
		LD	C,A
		PUSH	IX
		POP	AF
		CP	C
		POP	BC
		JR	NZ,RDIFF2
		INC	HL
		INC	DE
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,RDIFF1
		LD	HL,S_SAME
		JP	SAYQ
RDIFF2		EX	DE,HL
		CALL	GOADDR
		LD	HL,S_DIFF
		JP	SAYQ

; SuM: the range's bytes added up, "Su 1234".
RSUM		CALL	RANGE
		RET	C
		LD	DE,0
RSUM1		CALL	RDHL
		ADD	A,E
		LD	E,A
		JR	NC,RSUM2
		INC	D
RSUM2		INC	HL
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,RSUM1
		PUSH	DE
		LD	HL,S_SU
		LD	DE,MSGBUF
		LD	BC,3
		LDIR
		POP	HL
		CALL	HEX4
		XOR	A
		LD	(DE),A
		LD	HL,MSGBUF
		JP	SAYQ

S_FR		DB	"Fr "
S_TO2		DB	"to "
S_SU		DB	"Su "
S_NORNG		DB	"no rnGE",0
S_SYSRAM	DB	"SYS rAM",0
S_DONE		DB	"donE",0
S_SAME		DB	"SAME",0
S_DIFF		DB	"diFF",0
