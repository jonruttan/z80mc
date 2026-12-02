;======================================================================
; calcrom.asm -- the calculator as a block for the firmware's EPROM: the
; core at CALC_ORG, a view of the panel.  roms/src/v15jrp/api.inc is
; where the two meet.
;
;	x -l asm -- -C Z80 -o calcrom.hex calcrom.asm
;
; The panel finds it by the 'Z' 'C' at its start, calls CALC_INIT each
; time the panel is opened (the stack is kept: CINIT), then gives it
; every key while it is the view and has it draw.  C goes
; there after the debug view, and F+C leaves it.  The panel writes the
; display to a terminal and reads the terminal's keys, so the block has
; no serial line of its own.
;
; There is room for the core only.  The reals are left out (noreal.asm),
; and help is the panel's HELP, the page CALC of PANEL.HLP on the SD
; card; the disassembler is the panel's.  The variables are in RAM at
; CALC_VARS.
;======================================================================

CALCROM		EQU	1
REALS		EQU	0
TERM		EQU	0
CALC_V		EQU	1		;CALC_VERSION

		INCLUDE	"../../../roms/src/v15jrp/api.inc"

; The panel's disassembler (api.inc), under the names core.asm uses.
DIS		EQU	PNL_DIS
DHAS		EQU	PNL_DHAS
DTARG		EQU	PNL_DTARG
DTXT		EQU	PNL_DTXT

		INCLUDE	"core.asm"
		INCLUDE	"noreal.asm"
		INCLUDE	"nohelp.asm"
CALC_END
		IF	CALC_END > 8000H
		ERROR	the calculator does not fit below 8000
		ENDIF

		ORG	CALC_VARS
		INCLUDE	"vars.asm"
		IF	CALC_VEND > 0FA00H
		ERROR	the calculator's variables reach the monitor's stack
		ENDIF

		END
