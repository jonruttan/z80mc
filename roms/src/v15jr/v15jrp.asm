;v15jr for the EPROM, with the panel in place of BASIC.
;This is the firmware's half: join it to mon/src/panel/panelrom.hex (README.md).

FWBANK		EQU	0
FWPANEL		EQU	1
		INCLUDE	ZMCV15.ASM
		END	0
