; disvars.asm -- the disassembler's variables (dis.asm).
; Apart from vars.asm so that another program that INCLUDEs dis.asm
; can INCLUDE these in its own variables.

DSTART		DS	2		;the instruction's address
DPC		DS	2		;the next byte to read
DOP		DS	1		;the opcode
DIX		DS	1		;'X' or 'Y' after DD or FD, else 0
DUSED		DS	1		;the prefix changed something
DDISP		DS	1		;the offset of (IX+d)
DHASD		DS	1		;it has been read
DLEN		DS	1
DHAS		DS	1
DTARG		DS	2
DTXT		DS	24
