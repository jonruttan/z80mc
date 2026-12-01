;v15jr with the panel in place of BASIC, to run from bank 15 of the SIO board's RAM.
;This is the firmware's half: its first 2A00h bytes, then roms/src/v15jrp/panel/panelrom-bank15.bin (docs/layout.md).

FWBANK		EQU	15
		INCLUDE	ZMCV15.ASM
		END	0
