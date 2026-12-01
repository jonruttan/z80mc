; panelrom.asm -- the panel as a block for the firmware's EPROM.
;
;	asmx -e -w -C Z80 -o panelrom.hex panelrom.asm
;
; It lies where BASIC was in v1.5 (roms/src/v15jr, FWPANEL), and
; begins with two jumps: PANELORG is PINIT, PANELORG+3 is PPOLL.  Its
; variables are in RAM at VARBASE (main.asm).  roms/src/v15jr's README
; says how the two images are joined.

ROMBUILD	EQU	1
FWBANK		EQU	0
PANELORG	EQU	2A00H

		ORG	PANELORG
		INCLUDE	"main.asm"

		END
