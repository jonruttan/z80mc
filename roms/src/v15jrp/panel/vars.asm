; vars.asm -- every variable of the panel, in one block.
; The code before it writes nothing into itself, so it can be in ROM:
; the block follows the code in the RAM build and is ORGed to RAM in a
; ROM build (panel.asm, ROMBUILD).

;----------------------------------------------------------------------
; panel.asm

; Shared with the other blocks of the firmware's image: these keep
; their places (api.inc, which main.asm checks them against).
PSTATE		DS	1		;in the firmware: P_OFF, P_ASKED or P_ON
VIEW		DS	1		;V_BYTE, V_MENU, V_ENTRY, V_CODE or V_READ
ADDR		DS	2		;the address being looked at
ANN		DS	1		;the lamps, as DRAW works them out
TXT		DS	7		;the seven characters to show
EVAL		DS	2		;entry: the value
MSGBUF		DS	8
		INCLUDE	"disvars.asm"
SHARED_END

PBUSY		DS	1		;in a turn
TERMON		DS	1		;the display is written to the terminal
NOTIMER		DS	1		;no front panel board: no clock, no keypad
ESCST		DS	1		;terminal: 1 after Esc, 2 after Esc [
ESCN		DS	1		;turns left to wait after an Esc
SLASH		DS	1		;a / was typed: the next key is with F
LASTOUT		DS	8		;the lamps and the line last written
NIB		DS	1		;the high digit typed, or FF
FUSED		DS	1		;this hold of F has shifted a key, or repeated
FWAS		DS	1		;F was down when last looked at

MSGON		DS	1		;something is being said
MSGP		DS	2		;what
MSGT		DS	2		;until when

ELABEL		DS	2		;entry: its label
EDONE		DS	2		;what takes it
EDIG		DS	1		;a digit has been typed
EBACK		DS	1		;the view to go back to

DEPTH		DS	1		;menu: the list open, 0 the top
LEVELS		DS	LEVEL_LEN*DEPTH_MAX ;each: its kind, the list, the item it is on
LK		DS	1		;this level's kind,
LP		DS	2		;list
LI		DS	1		;and item
MCOUNT		DS	1		;the item the menu is on: the list's length,
MKIDS		DS	1		;it has items of its own,
MOFF		DS	1		;how far its name is slid,
MNAME		DS	LBUF_LEN	;and its name
MBACK		DS	1		;the view to go back to
MKEEP		DS	1		;the menu was left open: 1 in a list, 2 in the reader
HVIEW		DS	1		;the view help was asked for in
HNAMEP		DS	2		;the name of the page asked for
LOOKV		DS	1		;B goes back to the list a look came from

RWHO		DS	1		;reader: the heading,
RCOUNT		DS	1		;its lines of text,
RLINE		DS	1		;the one shown
ROFF		DS	1		;and how far it is slid along what MNAME has,
RSKIP		DS	2		;which is the line from this character on,
RLEN		DS	2		;of a line this long
RSHOWN		DS	1		;it has been written to the terminal

HOFF		DS	1		;code view: how far the line is slid
LINE		DS	32		;the code line
BACKS		DS	1+2*STACK_N	;the instructions come down from
FOLLOWS		DS	1+2*STACK_N	;the places jumped from
MARKA		DS	2		;the mark
MARKON		DS	1		;it is set

UNDON		DS	1		;changes held
UNDOI		DS	1		;the slot the next goes in
UNDOS		DS	3*UNDO_MAX

		DS	64		;the panel's stack
STACK

;----------------------------------------------------------------------
; dis.asm: among the shared ones, above

;----------------------------------------------------------------------
; help.asm

SDOK		DS	1		;the card has been read
NDOMS		DS	1		;domains found
DOMS		DS	11*DOMS_MAX	;their file names, as in the directory
DSEC		DS	4		;the directory sector being read
DLEFT		DS	2		;entries left

FSIZE		DS	3		;the open file's size
FSEC		DS	2		;its sector in the ROM's buffer, or FFFF
SOFF		DS	2		;indexing: the sector's offset in the file
SLEFT		DS	2		;and the bytes after it
FPOS		DS	3		;where it is being read
LSTART		DS	3		;where the last line began
LIND		DS	1		;its indent
LANY		DS	1
LPTR		DS	2
LSKIP		DS	2		;characters of the line still to leave out
LLEN		DS	2		;its length so far
LFIRST		DS	1		;its first character
DEXT		DS	2		;the extension the list of files is of
HIXN		DS	1		;a .HIX: its headings,
HIXS		DS	2		;and its sector being read
HXSP		DS	2		;load.asm: the stack to leave by,
HXSTART		DS	2		;where the program starts,
HXSET		DS	1		;whether that is known yet,
HXSUM		DS	1		;and the record's sum
LBUF		DS	LBUF_LEN	;the last line

NHEADS		DS	1		;headings in the open domain
HCOUNT		DS	1
MCHILD		DS	1		;the heading the menu item is, if it is one

; The file block may not cross a page (x-z80mc rom/rom.inc).
		DS	(100H - ($ & 0FFH)) & 1FH
HFCB		DS	32

HEADS		DS	HEAD_LEN*HEADS_MAX

;----------------------------------------------------------------------
; debug.asm

CALOK		DS	1		;the step has been timed
STEPK		DS	1		;its wait: turns of 16 states,
STEPP		DS	1		;and 0 to 15 more:
MIDV		DS	2		;where in the NOPs SSTART jumps,
PADV		DS	2		;and which of PAD0 to PAD3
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

;----------------------------------------------------------------------
; find.asm

FLEN		DS	1		;bytes to find; 0: the next string
FPAT		DS	FPAT_N
SBACK		DS	1		;the view to go back to
FTEXT		DS	1		;the bytes to find were asked for as a string
BLOCK		DS	2		;the line view: where its text starts

;----------------------------------------------------------------------
; sys.asm

LOMODE		DS	1		;the views see: 0 the ROM, 1 the RAM
LOPAGE		DS	1		;and which page of it
BEEPON		DS	1		;1: the key beep sounds

;----------------------------------------------------------------------
; range.asm

RNGSET		DS	1		;bit 0: From is set; bit 1: to
RNGFROM		DS	2
RNGTO		DS	2
FILLB		DS	1		;the byte last filled with

;----------------------------------------------------------------------
; choose.asm

CWAY		DS	1		;CW_TOP, CW_FORMS or CW_OCT
CRET		DS	1		;the view to go back to
CGRP		DS	1		;the group,
CMN		DS	1		;and the mnemonic in it
CIDX		DS	1		;0 HL, 1 IX, 2 IY
CPAGE		DS	1		;0 main, 1 CB, 2 ED
COP		DS	1		;the opcode
COFF		DS	1		;how far the line is slid
CMORE		DS	1		;and there is more of it
CBUF		DS	6		;the instruction's bytes
CLEN		DS	1		;how many
COLD		DS	1		;how many the instruction it replaces has
CPOS		DS	1		;where in CBUF the value being asked for goes
CPLAN		DS	1		;what is being asked for
CNV		DS	1		;a jump's value: 1 byte or 2
FCOUNT		DS	1		;the forms listed,
FI		DS	1		;the one showing,
FLIST		DS	2*FL_MAX	;and each one's table and opcode
FKEYS		DS	FL_MAX		;and its first operand's rank,
FKEY2		DS	FL_MAX		;and straight after those, its second's
CCOND		DS	1		;the mnemonic has conditions
CMOVED		DS	1		;sorting: something changed places
CLINE		DS	40

; The stubs, copied here at the start (stubs.asm).
STUBRAM		DS	STUBLEN
