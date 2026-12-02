;======================================================================
; calccore.asm -- the calculator's core alone: what would go in a ROM,
; built here as a RAM program at 8000 to try it and to measure it.
; There are no reals and no help text; noreal.asm and nohelp.asm say
; so when they are asked for.
;
;	x -l asm -- -C Z80 -o calccore.hex calccore.asm
;======================================================================

CALCROM		EQU	0
REALS		EQU	0
TERM		EQU	0

		INCLUDE	"core.asm"
		INCLUDE	"noreal.asm"
		INCLUDE	"nohelp.asm"
		INCLUDE	"../../../roms/src/v15jrp/panel/dis.asm"
		INCLUDE	"vars.asm"

		END	START
