; panel.asm -- the panel as a program for RAM at 8000.
;
;	x -l asm -- -C Z80 -o panel.hex panel.asm
;
; Load panel.hex with the monitor's H and start it with G8000, or name it
; at the firmware's SD menu.  main.asm is the panel; panelrom.asm builds
; the same thing as a block for the firmware's EPROM.

ROMBUILD	EQU	0
FWBANK		EQU	0

		INCLUDE	"../../../roms/src/v15jrp/api.inc"
		ORG	8000H
		INCLUDE	"main.asm"

		END	START
