;======================================================================
; calc.asm -- the programmer's calculator, on its own and whole: run
; from the v1.5 monitor at 8000.  The guide is docs/calc-guide.md;
; DESIGN.md here has the reasons.
;
;	x -l asm -- -C Z80 -o calc.hex calc.asm
;
; Load calc.hex with the monitor's H and start it with G8000, or put it
; on an SD card as CALC.HEX and name it at the firmware's SD menu.  Not
; as Z80MC_GO.HEX: that is the card's own start-up file, CP/M's loader.
;
;	core.asm	the calculator: keys, lines, integer operations
;	realmod.asm	reals and the scientific functions (real.asm)
;	help.asm	help text and the manual
;	term.asm	the terminal, a line at a time
;	vars.asm	the variables, in one block
;
; calccore.asm is the core alone, with noreal.asm and nohelp.asm.
;======================================================================

CALCROM		EQU	0
REALS		EQU	1
TERM		EQU	1

		INCLUDE	"core.asm"
		INCLUDE	"realmod.asm"
		INCLUDE	"help.asm"
		INCLUDE	"term.asm"
		INCLUDE	"../../../roms/src/v15jrp/panel/dis.asm"
		INCLUDE	"vars.asm"

		END	START
