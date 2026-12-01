;======================================================================
; float.asm - real.asm on its own, for the tests: a jump to each routine
; at 8000 + 3n, and the variables from C000 on.  rig.py knows the order.
;======================================================================

		ORG	8000H
		JP	FUNPA
		JP	FUNPB
		JP	FPACK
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
		JP	FUNPS
		JP	FPACKS

		INCLUDE	"../real.asm"

		ORG	0C000H
FA		DS	11
FB		DS	11
FPR		DS	9
FE16		DS	2
FERR		DS	1
FSTK		DS	1
FCNT		DS	1
FSCF		DS	1
FT1		DS	11
FT2		DS	11
FT3		DS	11
FT4		DS	11
FT5		DS	11
FK		DS	2
FFLG		DS	1
FDEXP		DS	2
FDP		DS	2
FDIG		DS	17
FDW		DS	17
FDEG		DS	1
FND		DS	1
FSGN		DS	1
FFE		DS	1
FBUF		DS	32
ARG1		DS	8
ARG2		DS	8
RES		DS	8

		END
