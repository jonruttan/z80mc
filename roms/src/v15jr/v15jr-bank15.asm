;v15jr to run from bank 15 of the SIO board's RAM, in place of the EPROM.
;Build it as a 32K image of 0000-7FFF, which sdtools' fw loads and starts.

FWBANK		EQU	15
FWPANEL		EQU	0
		INCLUDE	ZMCV15.ASM
		END	0
