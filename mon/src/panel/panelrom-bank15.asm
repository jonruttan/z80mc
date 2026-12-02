; panelrom-bank15.asm -- the panel as a block for a firmware that runs
; from RAM bank 15 (roms/src/v15jrp/firmware/v15jrp-bank15.asm).
;
;	asmx -e -w -C Z80 -b 2A00H-7FFFH -o panelrom-bank15.bin panelrom-bank15.asm
;
; It is panelrom.asm with FWBANK set: the firmware's bank stays selected
; at 0000-7FFF, so the views reach other memory as its GET_MEM does
; (stubs.asm).

ROMBUILD	EQU	1
FWBANK		EQU	15

		INCLUDE	"../../../roms/src/v15jrp/api.inc"
		ORG	PNL_ORG
		INCLUDE	"main.asm"

		END
