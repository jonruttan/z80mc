;======================================================================
; float.asm - real.asm on its own, for the tests: a jump to each routine
; at 8000 + 3n, and the variables from C000 on.  rig.py knows the order.
;======================================================================

		ORG	8000H
		JP	FLDA
		JP	FLDB
		JP	FSTA
		JP	FADD
		JP	FSUB
		JP	FMUL
		JP	FDIV
		JP	FCMP
		JP	FINT
		JP	FLT16
		JP	FSQRT
		JP	FLN
		JP	FLOG
		JP	FEXP
		JP	FALOG
		JP	FPOW
		JP	FFACT
		JP	FFRAC
		JP	FREM
		JP	FSIN
		JP	FCOS
		JP	FTAN
		JP	FATAN
		JP	FASIN
		JP	FACOS
		JP	FOUT
		JP	FIN
		JP	FOUTN

		INCLUDE	"../real.asm"

		ORG	0C000H
FA		DS	6
FB		DS	6
FPR		DS	5
FE16		DS	2
FERR		DS	1
FT1		DS	4
FT2		DS	4
FT3		DS	4
FT4		DS	4
FT5		DS	4
FK		DS	2
FFLG		DS	1
FDEXP		DS	1
FDIG		DS	10
FDEG		DS	1
FND		DS	1
FBUF		DS	24
ARG1		DS	4
ARG2		DS	4
RES		DS	4

		END
