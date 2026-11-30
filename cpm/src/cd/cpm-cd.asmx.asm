;Z80 Membership Card - CP/M SD-CARD Test
;File cpm-cd.asmx
; Compile with: asmx -l -o -b 0x100 -e -C Z80 cpm-cd.asmx

;Warning: FCB's must never cross page boundaries.
;Some RAM must map to definitions in ROM

;.INCLUDE "constants-edit.inc"
FCB_PTR              EQU 0FF08H
ROM_SUB              EQU 0F119H
VPRINT               EQU 00057H
VSD_OPEN             EQU 000E3H
VLINE_INPUT          EQU 000F2H


CR  EQU 13
LF  EQU 10
EOS EQU 0

UNBANKED_RAM  EQU 08000H
UNBANKED_FCB  EQU 08100H


	ORG 0100H
	
	JP  START

FCB_CONFIG  DB  0 ;FSTAT    .BLOCK  1 ;+0  Status of FCB, 00=File Not Open
	DB  "CPMDISKSTXT"   ;+1
	DW  00000H  ;AFClus0  ;+12 First Cluster of File as given by the Directory Entry.
	DW  0FFFFH  ;CRFClus  ;+14 Current Relative Cluster location in file, (0 to F for a system with 32 Sectors per Cluster)
	DW  0FFFFH  ;CAFClus  ;+16 Current Absolute Cluster location in file, set to AFClus0, then updated with FAT
	DW  0FFFFH  ;RFSec    ;+18 Relative Sector being addressed (0 to 500, based 26 sectors per track and 77 tracks Divide by 4)
	DW  0FFFFH  ;SSOC   ;+20 Starting Sector of Cluster, this is the first Sector for that Cluster
	DW  0FFFFH      ;+22
	DW  0FFFFH  ;ABS_SEC  ;+24 Absolute Sector of Current Relative Sector
	DW  0FFFFH      ;
	DW  0FFFFH      ;+28
	DW  0FFFFH      ;+30

START:
	CALL  PRINTI    ;System Start, Display Welcome Message
	DB  CR,LF,"CP/M CD VDisk",CR,LF,EOS
	LD  HL,FCB_CONFIG
	LD  DE,UNBANKED_FCB
	LD  BC, 20H
	LDIR
	LD  HL,(FCB_PTR)  ;Store the current FCB.
	PUSH  HL
	LD  HL,UNBANKED_FCB
	LD  (FCB_PTR),HL

	CALL  ROM_SUB
	DW  VSD_OPEN
	JP  Z,GO_HALT

DUMP_FILE:
	CALL  ROM_SUB   ;GET A LINE FROM THE FILE @FCB_PTR ;HL = LINE_BUFF
	DW  VLINE_INPUT
	JP  NZ,GO_HALT
	CALL  PRINT
	JR  DUMP_FILE

GO_HALT:
	POP HL    ;Restore the saved FCB.
	LD  (FCB_PTR),HL
	CALL  PRINTI
	DB  " - HALT",EOS
	RET


; IN:  HL = src, DE = dst
; OUT: HL = src + len, DE = dst
COPY_Z:
	PUSH  DE
COPY_Z_L:
	LD  A,(HL)
	LD  (DE),A
	INC HL
	INC DE
	OR  A
	JR  NZ,COPY_Z_L
	POP DE
	RET

;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
;PRINT IMMEDIATE
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
PRINTI:
	EX  (SP),HL   ;HL = Top of Stack
	LD  DE,UNBANKED_RAM
	CALL  COPY_Z
	EX  (SP),HL   ;Move updated return address back to stack
	EX  DE,HL
	CALL  ROM_SUB
	DW  VPRINT
	RET
	
PRINT:
	LD  DE,UNBANKED_RAM
	CALL  COPY_Z
	EX  DE,HL
	CALL  ROM_SUB
	DW  VPRINT
	RET
