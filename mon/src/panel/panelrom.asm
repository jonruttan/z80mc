; panelrom.asm -- the panel as a block for the firmware's EPROM.
;
;	asmx -e -w -C Z80 -o panelrom.hex panelrom.asm
;
; It lies where BASIC was in v1.5 (roms/src/v15jrp, the fork with it), and
; begins with two jumps: PANELORG is PINIT, PANELORG+3 is PPOLL.  Its
; variables are in RAM at VARBASE (main.asm).  docs/layout.md
; says how the two images are joined.

ROMBUILD	EQU	1
FWBANK		EQU	0

		INCLUDE	"../../../roms/src/v15jrp/api.inc"
		ORG	PNL_ORG
		INCLUDE	"main.asm"

		END
