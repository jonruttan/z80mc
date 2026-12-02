;======================================================================
; vars.asm - every variable of the calculator, in one block.  As a RAM
; program it follows the code, with the stack; for the ROM, calcrom.asm
; puts it at CALC_VARS, and the panel's disassembler has its own.
;======================================================================

;----------------------------------------------------------------------
; What is kept between runs: the stack and what follows it, in this
; order (SNAP copies them as one), then the lines, the page and the
; angles' unit.

; MAGIC holds MAGIC_V once the stack has been set up, so G8000 again
; keeps it.  MAGIC_V has the variables' end in it, so that a build laid
; out differently starts afresh.
MAGIC		DS	2
BITSTUB		DS	3		;BIT, SET or RES n, written by MKBIT; RET
CST		DS	DEPTH*E_LEN	;the stack, X first
CDEPTH		DS	1		;how many numbers are on it
CL		DS	E_LEN		;L: X before the last operation
CF		DS	1		;the flags
CSIZE		DS	1		;16 or 8
CLINE		DS	1		;the line shown
CPAGE		DS	1		;the binary line's nibble
RLINE		DS	1		;the line a real is shown on
CANG		DS	1		;angles: 0 degrees, 1 radians

; What starts afresh each run.
VARS
VIEW		DS	1
TXT		DS	7		;the seven characters to show,
ANN		DS	1		;then the lamps: the serial line compares the eight
LASTOUT		DS	8		;what was last written to the serial line
		IF	TERM
TMODE		DS	1		;term.asm's: 0 the terminal takes lines, 1 keys
TLEN		DS	1		;the line being typed, and how much of it
TBUF		DS	80
TTOK		DS	2		;the number or word being done, and the next
TNEXT		DS	2
TNAME		DS	16		;a word, as names are compared
TPART		DS	2		;the name after a point, in it
TBITS		DS	1
THELPF		DS	1		;help was the last word
TFAIL		DS	1
TQUIET		DS	1		;the line wrote something: X is not written
		ENDIF
WFULL		DS	2		;the whole text of this draw's line, if it slides
CTYP		DS	1		;typing: the line + 1, or 0
CLIFT		DS	1		;the next number pushes
COBUF		DS	6		;octal digits as typed
DIGSAVE		DS	1
CLAST		DS	2		;the item F+A does
CURITEM		DS	2
OPERR		DS	1
NOLIFT		DS	1
TMPL		DS	E_LEN
TMPR		DS	E_LEN
XOVER		DS	1
CLOOK		DS	1
TDEPTH		DS	1
LEVELS		DS	3*TDEPTH_MAX
HLPP		DS	2
HLPI		DS	1
HLPX		DS	1
HBACK		DS	1
MSGON		DS	1
MSGP		DS	2
MSGT		DS	2
MSGBUF		DS	8
NUMBUF		DS	10
UDF		DS	1
DIVQ		DS	4
DIVR		DS	2
PDIGIT		DS	1
UNDON		DS	1
UNDOI		DS	1
RECON		DS	1
RECN		DS	1
PLAYING		DS	1
ESCST		DS	1
ESCT		DS	2
SLASH		DS	1
CLRARM		DS	1
TREEOK		DS	1		;the tree has been opened: it opens where it was left
CTLINE		DS	1		;the line a word was last typed on
ELAST		DS	1		;this key was E, the sign
EPREV		DS	1		;the last key was
IBUF		DS	4		;X's bytes, for the disassembler
ODIG		DS	1		;octal digits typed
QWANT		DS	1		;this key is on the q line
QTYP		DS	1		;the real being typed is to be 8.8 fixed point
DSGNF		DS	1		;a signed division's signs
DNEG		DS	1		;the signed number being typed is negative
DEXP		DS	1		;its power of ten: 1 E typed, 2 the digit too
DMANT		DS	2		;the number before the E
CSLIDE		DS	1		;how far a long number is slid
WS		DS	1
WR		DS	1
RTXT		DS	26		;a real as text, or an instruction
RFN		DS	2		;the routine a real operation runs
		IF	REALS
RBUF		DS	24		;a real as typed
RSGN		DS	1		;bit 0: it is negative; bit 1: its exponent is
RFULL		DS	26		;X written out in full, for the terminal
RKEY		DS	E_LEN		;the place whose digits FDEC last found
FA		DS	11		;real.asm's own
FB		DS	11
FPR		DS	9
FE16		DS	2
FERR		DS	1
FSTK		DS	1
FCNT		DS	1
FSCF		DS	1
FT1		DS	11
FT2		DS	11
FT3		DS	11
FT4		DS	11
FT5		DS	11
FK		DS	2
FFLG		DS	1
FDEXP		DS	2
FDP		DS	2
FDIG		DS	17
FDW		DS	17
FDEG		DS	1
FND		DS	1		;digits wanted
FSGN		DS	1
FFE		DS	1
RFE		DS	1		;80h: X is shown as d.dddEnn, being too long
		ENDIF
		IF	CALCROM=0
		INCLUDE	"../../../roms/src/v15jrp/panel/disvars.asm"	;the disassembler's own
		ENDIF
FUSED		DS	1		;this hold of F has shifted a key, or repeated
FWAS		DS	1		;F was down when last looked at
CLRPREV		DS	1
VARS_END
RECBUF		DS	REC_MAX
UNDOS		DS	UNDO_N*SNAPLEN
CALC_VEND			;the end of the variables

		IF	CALCROM=0
		DS	128
STACK
		ENDIF
