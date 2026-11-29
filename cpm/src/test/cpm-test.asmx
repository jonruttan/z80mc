; Compile with: asmx -l -o -b 0x100 -e -C Z80 cpm-test.asmx

	ORG	100H

ROM_SUB		EQU 0F119H
VPRINT		EQU 00057H

UNBANKED_RAM	EQU 08000H

CR	EQU 13
LF	EQU 10
EOS	EQU 0


	JP START

MSG	DB "Print",CR,LF,EOS

START:	CALL	PRINTI    ;System Start, Display Welcome Message  
	DB  	CR,LF,"CP/M SD Test",CR,LF,EOS
	LD 	HL,MSG
	CALL	PRINT

EXIT:
	RET

; IN:  HL = src, DE = dst
; OUT: HL = src + len, DE = dst
COPY_Z:
	LD	A,(HL)
	LD	(DE),A
	INC	HL
	INC	DE
	OR	A
	JR	NZ,COPY_Z
	RET

PRINTI:	EX	(SP),HL   ;HL = Top of Stack
	LD	DE,UNBANKED_RAM
	PUSH	DE
	CALL	COPY_Z
	POP	DE
	EX	(SP),HL   ;Move updated return address back to stack
	EX	DE,HL
	CALL	ROM_SUB
	DW	VPRINT
	RET
	
PRINT	LD	DE,UNBANKED_RAM
	PUSH	DE
	CALL	COPY_Z
	POP	HL
	CALL	ROM_SUB
	DW	VPRINT
	RET

	END
