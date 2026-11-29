	ORG	100h
BDOS	EQU	0005h		; BDOS entry point
START:	LD	C,9		; BDOS function: output string
	LD	DE,MSG$		; address of msg
	CALL	BDOS
	RET
MSG$:	DB	'Hello, world!$'
	END

