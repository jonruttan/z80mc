; help.asm -- HELP from the SD card, for the panel.
;
; Every NAME.HLP in the card's root directory is a domain of HELP.  A
; .HLP file is an outline (docs/handbook/README.md):
;	* a heading, nested under the nearest heading above it that is
;	  indented less
;	any other line is text under the heading above it
;	blank lines and lines starting ; are skipped
;
; One domain is open at a time.  Opening it reads the file once and
; keeps an index of its headings: where each one's line is, how far it
; is indented, and how many lines of text it has.  The text itself is
; read from the card when it is shown.
;
; The menu walks the headings; a heading's text is read in the reader
; (panel.asm), a line at a time.

; The ROM's SD card (resources/roms/v15/ZMCV15.ASM 7198-7292).
VSD_OPEN	EQU	00E3H		;open the file block at FCB_PTR; Z when not found
VDISK_READ	EQU	00ECH		;sector LOGICAL_SEC of the file at FCB_PTR
VSD_READ_SEC	EQU	00EFH		;card sector BCDE into the buffer
SD_RAM_BUFFER	EQU	0FC00H		;512 bytes
FCB_PTR		EQU	0FF08H
VIEW_FLAGS	EQU	0FF0CH		;0: an open prints nothing
LOGICAL_SEC	EQU	0FF0DH
SEC_PER_CLUS	EQU	0FF21H		;0 until the card has been read
ROOTDIR_SIZE	EQU	0FF25H		;entries in the root directory
DIR_SECTOR	EQU	0FF35H		;its first sector, 4 bytes
HW_LIST		EQU	0FF95H		;bit 1: the SIO board, with the card's slot

; A file block (ZMCV15.ASM 5208-5219).
SB_NAME		EQU	1		;11 characters, as in the directory
SB_SIZE		EQU	28		;4 bytes

DOMS_MAX	EQU	16		;domains
HEADS_MAX	EQU	255		;headings in a domain
HEAD_LEN	EQU	5		;an index entry: line offset (3), indent, text lines
LBUF_LEN	EQU	64		;as much of a line as is kept at once

ROOT		EQU	0FFH		;the heading above a file's top headings

;----------------------------------------------------------------------
; The card.

; Get the card ready.  CY when there is none.
SDREADY		LD	A,(HW_LIST)
		AND	02H
		SCF
		RET	Z		;no SIO board, no slot
		LD	A,(SDOK)
		OR	A
		RET	NZ
		LD	A,(SEC_PER_CLUS) ;read since the last cold start?
		OR	A
		JR	NZ,SDREADY1
		CALL	FINDINIT
		RET	C
		CALL	JPHL		;INIT_FAT: NZ when it failed
		SCF
		RET	NZ
		LD	A,(SEC_PER_CLUS)
		OR	A
		SCF
		RET	Z
SDREADY1	XOR	A
		LD	(VIEW_FLAGS),A	;the ROM's opens print nothing
		INC	A
		LD	(SDOK),A
		OR	A
		RET

; HL = the ROM's INIT_FAT, found by its first bytes, since builds of v1.5
; put it in different places; CY when it is nowhere.  (LD HL,FAT_CLEAR;
; LD B,FAT_CLR_LEN; CALL CLEAR_BLOCK: ZMCV15.LST 6289-6291.)
		IF	ROMBUILD
FINDINIT	LD	HL,FW_INITFAT	;in the firmware it is handed over (api.inc)
		OR	A
		RET
		ELSE
FINDINIT	LD	HL,0100H
FINDINIT1	PUSH	HL
		LD	DE,INITPAT
		LD	B,6
FINDINIT2	LD	A,(DE)
		CP	(HL)
		JR	NZ,FINDINIT3
		INC	HL
		INC	DE
		DJNZ	FINDINIT2
		POP	HL
		OR	A
		RET
FINDINIT3	POP	HL
		INC	HL
		LD	A,H
		CP	80H
		JR	C,FINDINIT1
		SCF
		RET
INITPAT		DB	21H,0AH,0FFH,06H,39H,0CDH
		ENDIF

;----------------------------------------------------------------------
; The domains: the .HLP files in the root directory, in name order.
; Z when there are none (and it has said why).

HDOMS		LD	HL,S_HLP
		JR	HDOMSX
; The same for the .HEX files (load.asm).
HEXDOMS		LD	HL,S_HEX
HDOMSX		LD	(DEXT),HL
		CALL	SAY_READ
		CALL	SDREADY
		JR	NC,HDOMS0
		LD	HL,S_NOSD
		CALL	SAYQ
		XOR	A
		RET
HDOMS0		XOR	A
		LD	(NDOMS),A
		LD	HL,DIR_SECTOR	;BCDE = the directory's first sector
		LD	DE,DSEC
		LD	BC,4
		LDIR
		LD	HL,(ROOTDIR_SIZE)
		LD	(DLEFT),HL
HDOMS1		LD	HL,DSEC
		LD	E,(HL)
		INC	HL
		LD	D,(HL)
		INC	HL
		LD	C,(HL)
		INC	HL
		LD	B,(HL)
		CALL	VSD_READ_SEC
		LD	HL,SD_RAM_BUFFER
HDOMS2		LD	A,(HL)
		OR	A
		JR	Z,HDOMS6	;the directory's end
		CP	0E5H
		JR	Z,HDOMS4	;deleted
		PUSH	HL
		LD	DE,11
		ADD	HL,DE
		LD	A,(HL)		;a label, a directory, a long name's part
		POP	HL
		AND	18H
		JR	NZ,HDOMS4
		PUSH	HL
		LD	DE,8
		ADD	HL,DE
		LD	DE,(DEXT)
		LD	B,3
HDOMS3		LD	A,(DE)
		CP	(HL)
		INC	HL
		INC	DE
		JR	NZ,HDOMS3A
		DJNZ	HDOMS3
HDOMS3A		POP	HL
		JR	NZ,HDOMS4
		LD	A,(NDOMS)
		CP	DOMS_MAX
		JR	NC,HDOMS4
		PUSH	HL
		CALL	DOMAT		;DE = its place
		EX	DE,HL
		POP	DE
		PUSH	DE
		EX	DE,HL
		LD	BC,11
		LDIR
		POP	HL
		LD	A,(NDOMS)
		INC	A
		LD	(NDOMS),A
HDOMS4		LD	DE,(DLEFT)
		DEC	DE
		LD	(DLEFT),DE
		LD	A,D
		OR	E
		JR	Z,HDOMS6
		LD	DE,32
		ADD	HL,DE
		LD	A,H
		CP	(SD_RAM_BUFFER+512)/256
		JR	NZ,HDOMS2
		LD	HL,DSEC		;the next sector
		INC	(HL)
		JR	NZ,HDOMS1
		INC	HL
		INC	(HL)
		JR	NZ,HDOMS1
		INC	HL
		INC	(HL)
		JR	HDOMS1

HDOMS6		CALL	DOMSORT
		LD	A,(NDOMS)
		OR	A
		RET	NZ
		LD	HL,(DEXT)
		LD	DE,S_HLP
		OR	A
		SBC	HL,DE
		LD	HL,S_NOHLP
		JR	Z,HDOMS7
		LD	HL,S_NOHEX
HDOMS7		CALL	SAYQ
		XOR	A
		RET

; DE = the place of domain A in DOMS.
DOMAT		LD	L,A
		LD	H,0
		LD	D,H
		LD	E,L
		ADD	HL,HL		;*11
		ADD	HL,HL
		ADD	HL,DE
		ADD	HL,HL
		ADD	HL,DE
		LD	DE,DOMS
		ADD	HL,DE
		EX	DE,HL
		RET

; Sort the domains by name: a bubble sort, as there are few.
DOMSORT		LD	A,(NDOMS)
		CP	2
		RET	C
		DEC	A
		LD	C,A		;passes
DOMSORT1	LD	HL,DOMS
		LD	B,C
DOMSORT2	PUSH	BC
		PUSH	HL
		LD	DE,11
		ADD	HL,DE
		EX	DE,HL		;DE = the next
		POP	HL
		PUSH	HL
		PUSH	DE
		LD	B,11
DOMSORT3	LD	A,(DE)
		CP	(HL)
		JR	NZ,DOMSORT4
		INC	HL
		INC	DE
		DJNZ	DOMSORT3
DOMSORT4	POP	DE
		POP	HL
		JR	NC,DOMSORT6	;in order
		LD	B,11		;swap
DOMSORT5	LD	A,(DE)
		LD	C,(HL)
		LD	(HL),A
		LD	A,C
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DOMSORT5
		LD	BC,-11
		ADD	HL,BC
DOMSORT6	LD	DE,11
		ADD	HL,DE
		POP	BC
		DJNZ	DOMSORT2
		DEC	C
		JR	NZ,DOMSORT1
		RET

; MNAME = domain A's name: the file's, without the .HLP.
DOMNAME		CALL	DOMAT
		EX	DE,HL
		LD	DE,MNAME
		LD	B,8
DOMNAME1	LD	A,(HL)
		CP	' '
		JR	Z,DOMNAME2
		LD	(DE),A
		INC	HL
		INC	DE
		DJNZ	DOMNAME1
DOMNAME2	XOR	A
		LD	(DE),A
		RET

;----------------------------------------------------------------------
; Open domain A: read its file and index its headings.  Z when it could
; not (and it has said why).

HOPEN		CALL	DOMAT		;the one open already?
		LD	A,(NHEADS)
		OR	A
		JR	Z,HOPEN0
		LD	HL,HFCB+SB_NAME
		LD	B,11
HOPENSAME	LD	A,(DE)
		CP	(HL)
		JR	NZ,HOPEN0
		INC	HL
		INC	DE
		DJNZ	HOPENSAME
		OR	1		;NZ: open
		RET
HOPEN0		LD	A,(LI)		;DOMAT again, for this one
		PUSH	AF
		CALL	SAY_READ
		POP	AF
		CALL	DOMAT
		EX	DE,HL
		LD	DE,HFCB+SB_NAME
		LD	BC,11
		LDIR
		LD	HL,HFCB
		LD	(HL),0		;not open
		LD	(FCB_PTR),HL
		CALL	VSD_OPEN
		JR	NZ,HOPEN1
		LD	HL,S_NOFILE
		CALL	SAYQ
		XOR	A
		RET
HOPEN1		LD	HL,HFCB+SB_SIZE
		LD	DE,FSIZE
		LD	BC,3
		LDIR
		CALL	HIXREAD		;its index, ready made?
		JR	Z,HOPEN1S
		LD	HL,0FFFFH
		LD	(FSEC),HL
		JP	HOPEN9
HOPEN1S		LD	HL,0FFFFH
		LD	(FSEC),HL
		LD	HL,(FSIZE)	;the index reaches 64K at the most
		LD	A,(FSIZE+2)
		OR	A
		JR	Z,HOPEN1A
		LD	HL,0FFFFH
HOPEN1A		LD	(SLEFT),HL
		LD	HL,0
		LD	(SOFF),HL
		LD	(LSTART),HL
		XOR	A
		LD	(LSTART+2),A
		LD	(NHEADS),A
		LD	D,A		;D = 0 at a line's start, 2 past it
		LD	E,A		;E = the line's indent so far

; A sector at a time, straight from the ROM's buffer.
HOPEN2		LD	HL,(SLEFT)
		LD	A,H
		OR	L
		JP	Z,HOPEN9
		LD	BC,512		;BC = its bytes: 512, or what is left
		OR	A
		SBC	HL,BC
		JR	NC,HOPEN3
		ADD	HL,BC
		LD	B,H
		LD	C,L
		LD	HL,0
HOPEN3		LD	(SLEFT),HL
		LD	A,(SOFF+1)	;its sector: SOFF / 512
		SRL	A
		LD	L,A
		LD	H,0
		LD	(LOGICAL_SEC),HL
		LD	(FSEC),HL
		LD	HL,HFCB
		LD	(FCB_PTR),HL
		PUSH	BC
		PUSH	DE
		CALL	VDISK_READ
		POP	DE
		POP	BC
		LD	HL,SD_RAM_BUFFER

HOPEN4		LD	A,(HL)
		CP	10
		JR	Z,HOPENLF
		BIT	1,D
		JR	NZ,HOPEN5	;the rest of a line
		CP	' '
		JR	Z,HOPENSP
		CP	9
		JR	Z,HOPENSP
		CP	13
		JR	Z,HOPEN5
		LD	D,2		;its first character says what it is
		CP	'*'
		JR	Z,HOPENHD
		CP	';'
		JR	Z,HOPEN5
		CALL	HTEXTUP		;text
HOPEN5		INC	HL
		DEC	BC
		LD	A,B
		OR	C
		JR	NZ,HOPEN4
		PUSH	HL		;the next sector
		LD	HL,(SOFF)
		INC	H
		INC	H
		LD	(SOFF),HL
		POP	HL
		JR	HOPEN2

HOPENSP		INC	E
		JR	HOPEN5

HOPENLF		LD	D,0		;the next line starts after this
		LD	E,D
		PUSH	HL
		PUSH	DE
		LD	DE,0401H	;1 - SD_RAM_BUFFER
		ADD	HL,DE
		LD	DE,(SOFF)
		ADD	HL,DE
		LD	(LSTART),HL
		POP	DE
		POP	HL
		JR	HOPEN5

HOPENHD		CALL	HHEADUP
		JR	HOPEN5

HOPEN9		LD	A,(NHEADS)
		OR	A
		RET	NZ
		LD	HL,S_EMPTY
		CALL	SAYQ
		XOR	A
		RET

; NAME.HIX, beside NAME.HLP, is the index ready made (md2hlp.awk writes
; it), so a long file need not be read through to open it:
;	'H' 'X', 1		what it is, and its version
;	3 bytes			NAME.HLP's size, which must be the file's
;	1 byte			how many headings
;	5 bytes a heading	as HEADS holds them
; NZ when the index has been read from it; Z to index the file as
; before: no .HIX, or not this file's.  Either way NAME.HLP is the open
; file after it.
HIXREAD		LD	HL,(L_HIX)
		CALL	HIXEXT
		JR	Z,HIXNO
		LD	HL,0
		LD	(HIXS),HL
		CALL	HIXSEC
		LD	HL,SD_RAM_BUFFER
		LD	A,(HL)
		CP	'H'
		JR	NZ,HIXNO
		INC	HL
		LD	A,(HL)
		CP	'X'
		JR	NZ,HIXNO
		INC	HL
		LD	A,(HL)
		DEC	A
		JR	NZ,HIXNO
		INC	HL
		LD	DE,FSIZE
		LD	B,3
HIXREAD1	LD	A,(DE)
		CP	(HL)
		JR	NZ,HIXNO
		INC	HL
		INC	DE
		DJNZ	HIXREAD1
		LD	A,(HL)		;the headings
		OR	A
		JR	Z,HIXNO
		LD	(HIXN),A
		INC	HL
		PUSH	HL
		LD	L,A		;BC = their bytes: 5 each
		LD	H,0
		LD	D,H
		LD	E,L
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,DE
		LD	B,H
		LD	C,L
		LD	DE,7		;and the .HIX is just that long
		ADD	HL,DE
		EX	DE,HL
		LD	HL,(HFCB+SB_SIZE)
		OR	A
		SBC	HL,DE
		POP	HL
		JR	NZ,HIXNO
		LD	DE,HEADS
HIXREAD2	LD	A,(HL)
		LD	(DE),A
		INC	HL
		INC	DE
		DEC	BC
		LD	A,B
		OR	C
		JR	Z,HIXREAD3
		LD	A,H
		CP	(SD_RAM_BUFFER+512)/256
		JR	NZ,HIXREAD2
		PUSH	BC		;its next sector
		PUSH	DE
		LD	HL,(HIXS)
		INC	HL
		LD	(HIXS),HL
		CALL	HIXSEC
		POP	DE
		POP	BC
		LD	HL,SD_RAM_BUFFER
		JR	HIXREAD2
HIXREAD3	LD	HL,(L_HLP2)
		CALL	HIXEXT
		RET	Z		;the .HLP has gone: index nothing
		LD	A,(HIXN)
		LD	(NHEADS),A
		OR	A
		RET
HIXNO		LD	HL,(L_HLP2)
		CALL	HIXEXT
		XOR	A
		RET
; Open the file with its name's last two letters L and H (it begins H
; either way).  Z when it is not there.
HIXEXT		LD	(HFCB+SB_NAME+9),HL
		LD	HL,HFCB
		LD	(HL),0
		LD	(FCB_PTR),HL
		JP	VSD_OPEN
; Sector HL of the open file into the ROM's buffer.
HIXSEC		LD	(LOGICAL_SEC),HL
		LD	HL,HFCB
		LD	(FCB_PTR),HL
		JP	VDISK_READ
L_HIX		DB	"IX"
L_HLP2		DB	"LP"

; A heading at LSTART, indented E: into the index.  All registers kept.
HHEADUP		PUSH	HL
		PUSH	DE
		PUSH	BC
		LD	A,(NHEADS)
		CP	HEADS_MAX
		JR	NC,HUP9		;no room: the rest are left out
		LD	B,E
		CALL	HEAD
		LD	DE,LSTART
		EX	DE,HL
		LD	A,B
		LD	BC,3
		LDIR
		LD	(DE),A		;its indent
		INC	DE
		XOR	A
		LD	(DE),A		;no text yet
		LD	HL,NHEADS
		INC	(HL)
		JR	HUP9

; A line of text: one more under the last heading.  All registers kept.
HTEXTUP		PUSH	HL
		PUSH	DE
		PUSH	BC
		LD	A,(NHEADS)
		OR	A
		JR	Z,HUP9		;text before any heading is left out
		DEC	A
		CALL	HEAD
		LD	DE,4
		ADD	HL,DE
		INC	(HL)
		JR	NZ,HUP9
		DEC	(HL)		;255 at the most
HUP9		POP	BC
		POP	DE
		POP	HL
		RET

; HL = heading A's index entry.
HEAD		LD	L,A
		LD	H,0
		LD	D,H
		LD	E,L
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,DE
		LD	DE,HEADS
		ADD	HL,DE
		RET

;----------------------------------------------------------------------
; Walking it.  A heading is its number in the index, or ROOT.

; A = how many headings are under heading A.  With C = n (not FF):
; A = the nth of them instead.  The ones under it are those after it
; indented more, up to the next indented no more than it; of those, the
; ones it holds are indented no more than the first.
HKIDS		LD	B,0		;B = the first to look at
		LD	E,0		;E = the indent they must pass
		CP	ROOT
		JR	Z,HKIDS1
		LD	B,A
		INC	B
		CALL	HEAD
		INC	HL
		INC	HL
		INC	HL
		LD	E,(HL)
		INC	E
HKIDS1		LD	D,0FFH		;D = the first one's indent, once known
		LD	A,0		;the count
		LD	(HCOUNT),A
HKIDS2		LD	A,(NHEADS)
		CP	B
		JR	Z,HKIDS4	;the end
		PUSH	DE
		LD	A,B
		CALL	HEAD
		INC	HL
		INC	HL
		INC	HL
		LD	A,(HL)		;its indent
		POP	DE
		CP	E
		JR	C,HKIDS4	;no deeper: the end
		LD	L,A
		LD	A,D
		CP	0FFH
		JR	NZ,HKIDS2A
		LD	D,L		;the first sets the level
HKIDS2A		LD	A,D
		CP	L
		JR	C,HKIDS3	;deeper than that: not one of its own
		LD	A,(HCOUNT)
		CP	C
		LD	A,B
		RET	Z		;the nth
		LD	A,(HCOUNT)
		INC	A
		LD	(HCOUNT),A
HKIDS3		INC	B
		JR	HKIDS2
HKIDS4		LD	A,(HCOUNT)
		RET

; A = how many lines of text heading A has.
HTEXT		CP	ROOT
		JR	NZ,HTEXT1
		XOR	A
		RET
HTEXT1		CALL	HEAD
		LD	DE,4
		ADD	HL,DE
		LD	A,(HL)
		RET

; Heading C of those under heading A into MNAME, with MCHILD the heading
; it is and MKIDS 1 when it has headings under it.
HITEM		CALL	HKIDS
		LD	(MCHILD),A
		LD	C,0FFH
		CALL	HKIDS
		OR	A
		JR	Z,HITEM4
		LD	A,1
HITEM4		LD	(MKIDS),A
		LD	A,(MCHILD)
		CALL	HSEEK
		CALL	FLINE
		LD	HL,LBUF+1	;past the *
HITEM5		LD	A,(HL)
		CP	' '
		JR	NZ,HNAME
		INC	HL
		JR	HITEM5

; Line B of heading A's text into MNAME: read on from the heading.
HLINE		PUSH	BC
		CALL	HSEEK
		CALL	FLINE		;the heading itself
		POP	BC
		INC	B
HLINE1		PUSH	BC
		CALL	HNEXT
		POP	BC
		DJNZ	HLINE1
		RET

; The next line of text into MNAME: read on from the last.
; A line of text may be longer than LBUF: the reader has it from its
; character RSKIP on, and reads it again when the slide leaves that.
; RLEN = the whole line's length.
HNEXT		LD	HL,(RSKIP)
		LD	(LSKIP),HL
		CALL	FLINES
		JR	C,HNEXT1
		LD	A,(LFIRST)
		OR	A
		JR	Z,HNEXT
		CP	';'
		JR	Z,HNEXT
HNEXT1		LD	HL,(LLEN)
		LD	(RLEN),HL
		LD	HL,LBUF
		; and on into HNAME

; MNAME = the line at HL, with characters the font lacks as ?.
HNAME		LD	DE,MNAME
HNAME1		LD	A,(HL)
		LD	(DE),A
		OR	A
		RET	Z
		CP	' '
		JR	C,HNAME2
		CP	7FH
		JR	C,HNAME3
HNAME2		LD	A,'?'
		LD	(DE),A
HNAME3		INC	HL
		INC	DE
		JR	HNAME1

; Read from heading A's line.
HSEEK		CALL	HEAD
		LD	DE,FPOS
		LD	BC,3
		LDIR
		RET

;----------------------------------------------------------------------
; Reading the open file.

; A line from FPOS into LBUF, up to a 0, without its indent and line
; end; LIND = its indent, LSTART = where it began.  CY at the file's end.
; LFIRST = its first character, or 0, and LLEN its length.  LBUF takes
; what fits; FLINES first leaves out LSKIP characters.
FLINE		LD	HL,0
		LD	(LSKIP),HL
FLINES		LD	HL,0
		LD	(LLEN),HL
		XOR	A
		LD	(LFIRST),A
		LD	HL,(FPOS)
		LD	(LSTART),HL
		LD	A,(FPOS+2)
		LD	(LSTART+2),A
		LD	HL,LBUF
		LD	(LPTR),HL
		XOR	A
		LD	(LIND),A
		LD	(LANY),A	;0: nothing read; 1: some; 2: past the indent
FLINE1		CALL	FBYTE
		JR	C,FLINE5
		LD	C,A
		LD	A,(LANY)
		OR	A
		JR	NZ,FLINE1A
		INC	A
		LD	(LANY),A
FLINE1A		LD	A,C
		CP	10
		JR	Z,FLINE6
		CP	13
		JR	Z,FLINE1
		CP	9
		JR	Z,FLINE2
		CP	' '
		JR	NZ,FLINE3
FLINE2		LD	A,(LANY)
		CP	2
		JR	Z,FLINE3
		LD	HL,LIND
		INC	(HL)
		JR	FLINE1
FLINE3		LD	HL,(LLEN)
		LD	A,H
		OR	L
		JR	NZ,FLINE3A
		LD	A,C
		LD	(LFIRST),A
FLINE3A		INC	HL
		LD	(LLEN),HL
		LD	A,2
		LD	(LANY),A
		LD	HL,(LSKIP)
		LD	A,H
		OR	L
		JR	Z,FLINE3B
		DEC	HL
		LD	(LSKIP),HL
		JR	FLINE1
FLINE3B		LD	HL,(LPTR)
		LD	DE,LBUF+LBUF_LEN-1
		OR	A
		SBC	HL,DE
		JR	NC,FLINE1	;full: the rest is not kept
		ADD	HL,DE
		LD	(HL),C
		INC	HL
		LD	(LPTR),HL
		JR	FLINE1
FLINE5		LD	A,(LANY)	;the end: a last line without its line end?
		OR	A
		SCF
		JR	Z,FLINE7
FLINE6		OR	A
FLINE7		LD	HL,(LPTR)
		LD	(HL),0
		RET

; A = the byte at FPOS, and FPOS moves on.  CY at the file's end.
FBYTE		LD	HL,(FPOS)
		LD	DE,(FSIZE)
		OR	A
		SBC	HL,DE
		LD	A,(FPOS+2)
		LD	HL,FSIZE+2
		SBC	A,(HL)
		CCF
		RET	C
		LD	A,(FPOS+1)	;its sector: FPOS / 512
		LD	L,A
		LD	A,(FPOS+2)
		LD	H,A
		SRL	H
		RR	L
		LD	DE,(FSEC)
		OR	A
		SBC	HL,DE
		ADD	HL,DE
		JR	Z,FBYTE1
		LD	(FSEC),HL
		LD	(LOGICAL_SEC),HL
		LD	HL,HFCB
		LD	(FCB_PTR),HL
		CALL	VDISK_READ
FBYTE1		LD	A,(FPOS+1)
		AND	01H
		ADD	A,SD_RAM_BUFFER/256
		LD	H,A
		LD	A,(FPOS)
		LD	L,A
		LD	C,(HL)
		LD	HL,(FPOS)
		INC	HL
		LD	(FPOS),HL
		LD	A,H
		OR	L
		JR	NZ,FBYTE2
		LD	HL,FPOS+2
		INC	(HL)
FBYTE2		LD	A,C
		OR	A
		RET

; Show "rEAd" while the card is read; DRAW does not run meanwhile.
SAY_READ	LD	HL,S_READ
		LD	DE,100
		CALL	SAY
		JP	DRAW

S_HLP		DB	"HLP"
S_READ		DB	"rEAd",0
S_NOSD		DB	"no Sd",0
S_NOHLP		DB	"no HLP",0
S_NOFILE	DB	"no FiLE",0
S_EMPTY		DB	"EnptY",0
