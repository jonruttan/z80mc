;Z80 Membership Card - CP/M SD-CARD Test
;File cpm-sd-read.asmx
; Compile with: asmx -l -o -b 0x100 -e -C Z80 cpm-sd-read.asmx

;Warning: FCB's must never cross page boundaries.
;Some RAM must map to definitions in ROM

;.INCLUDE "constants-edit.inc"
FCB_PTR              EQU 0FF08H
ROM_SUB              EQU 0F119H
VPRINT               EQU 00057H
VSD_OPEN             EQU 000E3H
VLINE_INPUT          EQU 000F2H


CR	EQU 13
LF	EQU 10
EOS	EQU 0

UNBANKED_RAM	EQU 08000H
UNBANKED_FCB	EQU 08100H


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
	CALL	PRINTI		;System Start, Display Welcome Message
 	DB	CR,LF,"CP/M CD Change VDisk",CR,LF,EOS
 	LD	HL,FCB_CONFIG
 	LD	DE,UNBANKED_FCB
 	LD	BC, 20H
 	LDIR
 	LD	HL,(FCB_PTR)	;Store the current FCB.
 	PUSH	HL
 	LD	HL,UNBANKED_FCB
	LD	(FCB_PTR),HL

	CALL	ROM_SUB
	DW	VSD_OPEN
	JP	Z,GO_HALT

    XOR A   ;Loop through the 4 SD_FCB's and try to open/init the FCB's
BMD_LP    PUSH  AF
    LD  D,A   ;D=A=File (0 to 3) (D for printing)
    CALL  SET_FCB_PTR
    LD  (DPBPTR),HL ;Save the DPB location
    LD  A,D
    INC A
    CALL  PUT_HEX
    CALL  PRINTI
    DB  " - Disk ",EOS
    LD  A,D
    ADD A,'A'
    CALL  PUT_CHAR
    CALL  PRINTI
    DB  " = ",EOS

    LD  A,0xC0    ;Enable view of File And Size
    LD  (VIEW_FLAGS),A
    CALL  ROM_SUB   ;Display Filename and Size
    DW  VSD_OPEN

    
    LD  HL,FILESIZE   ;Save the File Size for search
    LD  DE,FILESIZESEARCH
    LD  BC,4      ;4 bytes
    LDIR        ;COPY 4 BYTES

          ;Read Config file to find paramaters for a file of this size
    LD  HL,FCB_CONFIG
    LD  (FCB_PTR),HL
    
    XOR A   ;Disable view of File And Size
    LD  (VIEW_FLAGS),A
    
    CALL  ROM_SUB   ;Silent Open
    DW  VSD_OPEN

    JP Z, GO_HALT

SSF_LP    CALL  ROM_SUB   ;GET A LINE FROM THE FILE @FCB_PTR
    DW  VLINE_INPUT
    JR NZ,  SSF_NOTFOUND  ;Jump if EOF reached
    
    LD  DE,X32
    CALL  ASC_BIN32 ;Convert the 8 ASCII chars @(HL) to 32Bit @(DE)
    JR C, SSF_LP    ;Jump if invalid HEX Chars encountered

    PUSH  HL    ;Save Pointer to Line Input
    LD  HL,FILESIZESEARCH
    CALL  COMP32
    POP HL    ;Restore Line Pointer
    JR NZ,  SSF_LP

          ;HURRAY, WE HAVE FOUND THE RIGHT DISK SIZE    
          ;COPY DPB, PRINT MSG
    INC HL    ;Advance past Space
    LD  DE,(DPBPTR)
    LD  B,15
GTL_COPY_LP CALL  ROM_SUB   ;(DE) = VAL("&H" + LEFT$((HL),2)); HL=HL+2
    DW  VASC2BIN
    JR NC,  GTL_HEX_OK
    CALL  PRINTI
    DB  " BAD HEX",EOS
    JP  GO_HALT   
GTL_HEX_OK  INC DE
    DJNZ  GTL_COPY_LP
    CALL  ROM_SUB 
    DW  VPRINT    ;Print rest of line.
    JR  BMD_NEXT

SSF_NOTFOUND  CALL  PRINTI
    DB  " - DISK SIZE NOT LISTED",EOS

BMD_NEXT  POP AF
    INC A
    CP  4
    JP NZ,  BMD_LP

    LD  HL,CPM_DSK_BUFF   ;Default CPM DMAADD
    LD  (DMAADD),HL
    LD  HL,SDISKA   ;Default FCB_PTR for Disk-A
    LD  (FCB_PTR),HL

MENU_ENTER  CALL  PRINTI    ;BOOT Menu
    DB CR,LF,"\>",EOS

    LD  HL,RC_TYPE  ;IF NOT AUTO BOOT
    BIT 7,(HL)
    JR  Z,  MENU_GETCHAR  ;Skip the dots
    
    LD  B,10
    CALL  DOT_GETCHAR ;C=1 if dots timed out or <TAB>, or C=0 and A=char
    JP  C,  CBOOTV
    RES 7,(HL)    ;Cancel AUTO BOOT
    JR    MENU_DO

MENU_GETCHAR  CALL  GET_CHAR

MENU_DO   CALL  TO_UPPER
    CP  'C'   ;
    JP Z,   CBOOTV    ; C = BOOT CP/M
    CP  'L'   ;
    JP Z,   DO_PRINT_DIR  ; L = List Files
    CP  '1'
    JP C, BOOT_MENU
    CP  '5'
    JP NC,  BOOT_MENU
    DEC A
    CALL  SET_FCB_PTR
    CALL  INPUT_FNAME
    LD  HL, (FCB_PTR)
    INC HL    ;FNAME
    EX  DE, HL  
    LD  HL,FILENAME
    LD  BC,11
    LDIR
    JP  BOOT_MENU

GO_HALT:
	POP	HL		;Restore the saved FCB.
	LD	(FCB_PTR),HL
	CALL	PRINTI
	DB	" - HALT",EOS
	RET

DUMP_FILE:
	CALL	ROM_SUB		;GET A LINE FROM THE FILE @FCB_PTR ;HL = LINE_BUFF
	DW	VLINE_INPUT
	JP	NZ,GO_HALT
	CALL	PRINT
	JR	DUMP_FILE

; IN:  HL = src, DE = dst
; OUT: HL = src + len, DE = dst
COPY_Z:
	PUSH	DE
COPY_Z_L:
	LD	A,(HL)
	LD	(DE),A
	INC	HL
	INC	DE
	OR	A
	JR	NZ,COPY_Z_L
	POP	DE
	RET

;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
;PRINT IMMEDIATE
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
PRINTI:
	EX	(SP),HL   ;HL = Top of Stack
	LD	DE,UNBANKED_RAM
	CALL	COPY_Z
	EX	(SP),HL   ;Move updated return address back to stack
	EX	DE,HL
	CALL	ROM_SUB
	DW	VPRINT
	RET
	
PRINT:
	LD	DE,UNBANKED_RAM
	CALL	COPY_Z
	EX	DE,HL
	CALL	ROM_SUB
	DW	VPRINT
	RET
