;Z80 Membership Card - CP/M SD-CARD Test
;File cpm-sd.asmx
; Compile with: asmx -l -o -b 0x100 -e -C Z80 cpm-sd.asmx

;Warning: FCB's must never cross page boundaries.
;Some RAM must map to definitions in ROM

.INCLUDE "../include/constants-edit.inc"


CR	EQU 13
LF	EQU 10
EOS	EQU 0

UNBANKED_RAM	EQU 08000H
UNBANKED_FCB	EQU 08100H

CPM_DSK_BUFF  EQU 80H ;Default CPM Buffer of 128 Bytes


	ORG 0100H
	
	JP  START

FCB_CONFIG  DB  0 ;FSTAT    .BLOCK  1 ;+0  Status of FCB, 00=File Not Open
	DB  "CPMDISKSTXT"   ;+1
FCB_CONFIG_C1 DW  00000H  ;AFClus0  ;+12 First Cluster of File as given by the Directory Entry.
	DW  0FFFFH  ;CRFClus  ;+14 Current Relative Cluster location in file, (0 to F for a system with 32 Sectors per Cluster)
	DW  0FFFFH  ;CAFClus  ;+16 Current Absolute Cluster location in file, set to AFClus0, then updated with FAT
	DW  0FFFFH  ;RFSec    ;+18 Relative Sector being addressed (0 to 500, based 26 sectors per track and 77 tracks Divide by 4)
	DW  0FFFFH  ;SSOC   ;+20 Starting Sector of Cluster, this is the first Sector for that Cluster
	DW  0FFFFH      ;+22
	DW  0FFFFH  ;ABS_SEC  ;+24 Absolute Sector of Current Relative Sector
	DW  0FFFFH      ;
	DW  0FFFFH      ;+28
	DW  0FFFFH      ;+30
	
DPBPTR    DW  DPB0

FILESIZESEARCH	DS	4	;32BIT File Size to Search for
X32	DS	4		;32BIT Converted ASCII-HEX input (File Size)

START:
	CALL	PRINTI		;System Start, Display Welcome Message
 	DB	CR,LF,"CP/M SD Test",CR,LF,EOS
 	LD	HL,FCB_CONFIG
 	LD	DE,UNBANKED_FCB	;Destination
 	LD	BC,20H		;Size of FCB
 	LDIR			;Copy to unbanked ram
 	LD	HL,UNBANKED_FCB
	LD	(FCB_PTR),HL

	CALL	ROM_SUB
	DW	VSD_OPEN
	JP	Z,GO_HALT

DUMP_FILE:
	CALL	ROM_SUB		;GET A LINE FROM THE FILE @FCB_PTR ;HL = LINE_BUFF
	DW	VLINE_INPUT
	JP	NZ,GO_HALT
	CALL	PRINT
	JR	DUMP_FILE

	LD	HL,FCB_CONFIG
	LD	(FCB_PTR),HL

	XOR	A		;Disable view of File And Size
	LD	(VIEW_FLAGS),A

	CALL	ROM_SUB		;Silent Open
	DW	VSD_OPEN

	JP	Z,GO_HALT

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
	JR  GO_HALT

SSF_NOTFOUND  CALL  PRINTI
	DB  " - DISK SIZE NOT LISTED",EOS



FETCH_NAME  PUSH  BC
	PUSH  DE
	CALL  GET_LINE  ;Returns HL=Pointer to Line Buffer
	POP DE
	LD  BC,32 ;COPY 32 CHARACTERS (ONLY chars 2-12 IS FILE NAME)
	LDIR
	POP BC
	RET

GET_LINE:
	CALL	ROM_SUB		;GET A LINE FROM THE FILE @FCB_PTR ;HL = LINE_BUFF
	DW  VLINE_INPUT
	RET Z

GO_HALT:
	CALL	PRINTI
	DB	" - HALT",EOS
	RET

COMP32    LD  BC,4
COMP32_LP LD  A,(DE)
	CPI
	RET NZ
	RET PO
	INC DE    
	JR  COMP32_LP

;Convert the 8 ASCII chars @(HL) to 32Bit @(DE)
;Input: HL points to ASCII
; DE points to 32Bit Variable in Memory
;Output:HL points to next ASCII input string
; DE unchanged
; A, B Destroyed
; C = set if invalid ASCII HEX Char encountered
ASC_BIN32 PUSH  DE
	LD  B,4
AB_LP   CALL  ROM_SUB
	DW  VASC2BIN
	JR C, AB_RET
	INC DE
	DJNZ  AB_LP
AB_RET    POP DE
	RET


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

PUT_HEX:
	CALL	ROM_SUB
	DW	VPUT_HEX
	RET

RX_COUNT:
	CALL	ROM_SUB
	DW	VRX_COUNT
	RET

TO_UPPER:
	CALL	ROM_SUB
	DW	VTO_UPPER
	RET

INPUT_FNAME:
	CALL	ROM_SUB
	DW	VINPUT_FNAME
	RET

PRINT_FNAME:
	CALL	ROM_SUB
	DW	VPRINT_FNAME
	RET


PRINT_DIR:
	CALL	ROM_SUB
	DW	VPRINT_DIR
	RET

PUT_BYTE:
	CALL	ROM_SUB
	DW	VPUT_BYTE
	RET

PUT_HL:
	LD	A,H
	CALL	ROM_SUB
	DW	VPUT_BYTE
	LD  A,L
	CALL	ROM_SUB
	DW	VPUT_BYTE
	RET





;----------------------------------------------------------------------------------------------------; CP/M BIOS
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;----------------------------------------------------------------------------------------------------; CP/M BIOS



;***************************************************
;*** THIS BEGINS THE AREA WHICH REQUIRES CHANGES ***
;***      FOR DIFFERENT CONSOLE I/O SYSTEMS      ***
;***************************************************

MSIZE   EQU  61 ;MEMORY SIZE IN KBYTES.

;*******************************************************
;*** THIS IS THE END OF THE AREA WHICH NORMALLY NEED ***
;***     BE CHANGED FOR MOST CONSOLE I/O SYSTEMS     ***
;*******************************************************

IOBYTE    EQU  3    ;ADDRESS OF I/O BYTE.
CCP   EQU  (MSIZE-7)*1024 ;START OF CPM (D800)
BDOS    EQU  CCP+806H   ;START OF BDOS (E006)
BIOS    EQU  CCP+1600H    ;START OF BIOS (EE00)
CPMLEN    EQU  BIOS-CCP   ;LENGTH OF CPM SYSTEM (LESS BIOS)
NSECTS    EQU  CPMLEN/128   ;NUMBER OF SECTORS IN IT.

;       Page Zero Definitions.
IOBYTE    EQU 3   ;Location of IOBYTE
CDISK   EQU 4   ;Location of current disk
BIORAM    EQU 40h   ;16 ram cells
OPTS    EQU BIORAM    ;GBC DISK1 board switch options
;     BIORAM+1  ;GBC (cell before TICK)
TICK    EQU BIORAM+2  ;GBC Sample period
DBUF    EQU 80h   ;Default sector buffer

;	ORG BIOS

; Control Blocks for disk drives

DPBASE               EQU 0EE33H

NDSK  EQU 4


;       Disk type definition blocks for each particular mode.
DPB0                 EQU 0EE73H
DPB1                 EQU 0EE82H
DPB3                 EQU 0EE91H
DPB2                 EQU 0EEA0H


;----------------------------------------------------------------------------------------------------; FLOPPY DISK BIOS
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;----------------------------------------------------------------------------------------------------; FLOPPY DISK BIOS




;SDFCB:
FSTAT   EQU 0 ;BLOCK  1 ;+0  Status of FCB, 00=File Not Open
FNAME   EQU 1 ;BLOCK  11  ;+1  File name
AFClus0   EQU 12  ;BLOCK  2 ;+12 First Cluster of File as given by the Directory Entry.
CRFClus   EQU 14  ;BLOCK  2 ;+14 Current Relative Cluster location in file, (0 to F for a system with 32 Sectors per Cluster)
CAFClus   EQU 16  ;BLOCK  2 ;+16 Current Absolute Cluster location in file, set to AFClus0, then updated with FAT
RFSec   EQU 18  ;BLOCK  2 ;+18 Relative Sector being addressed (0 to 500, based 26 sectors per track and 77 tracks Divide by 4)
SSOC    EQU 20  ;BLOCK  4 ;+20 Starting Sector of Cluster, this is the first Sector for that Cluster
ABS_SEC   EQU 24  ;BLOCK  4 ;+24 Absolute Sector of Current Relative Sector


;----------------------------------------------------------------------------------------------------; RAM SPACE
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;----------------------------------------------------------------------------------------------------; RAM SPACE


;SDFCB:
FSTAT   EQU 0 ;DS  1  ;+0  Status of FCB, 00=File Not Open, 01=File Opened, 80=EOF (Line_Input)
FNAME   EQU 1 ;DS 11  ;+1  File name
AFClus0   EQU 12  ;DS  2  ;+12 First Cluster of File as given by the Directory Entry.
CRFClus   EQU 14  ;DS  2  ;+14 Current Relative Cluster location in file, (0 to F for a system with 32 Sectors per Cluster)
CAFClus   EQU 16  ;DS  2  ;+16 Current Absolute Cluster location in file, set to AFClus0, then updated with FAT
RFSec   EQU 18  ;DS  2  ;+18 Relative Sector being addressed (0 to 500, based 26 sectors per track and 77 tracks Divide by 4)
SSOC    EQU 20  ;DS  4  ;+20 Starting Sector of Cluster, this is the first Sector for that Cluster
ABS_SEC   EQU 24  ;DS  4  ;+24 Absolute Sector of Current Relative Sector
FSIZE   EQU 28  ;DS  4  ;+28 File Size of file (not used, just kept for completness)

;*** BEGIN COLD_BOOT_INIT (RAM that is to be initialized upon COLD BOOT) ***
RAMSIGNATURE  equ 0xFF78  ;RAM signature
		;Following bytes are cleared on COLD BOOT
RC_TYPE   equ 0xFF80  ;(1) Type of Reset (WARNING, Next 7 RC counters must end with lsb bits = 001,010,011,100,101,110,111)
RC_SOFT   equ 0xFF81  ;(1) Count of Resets by SOFT F-E SWITCH
RC_STEP   equ 0xFF82  ;(1) Count of Resets by SINGLE STEP
RC_CC   equ 0xFF83  ;(1) Count of Resets by CTRL-C
RC_HALT   equ 0xFF84  ;(1) Count of Resets by HALT INSTRUCTION
RC_F0   equ 0xFF85  ;(1) Count of Resets by pressing F & 0 keys
RC_RST0   equ 0xFF86  ;(1) Count of Resets by RST 0 INSTRUCTION
RC_HARD   equ 0xFF87  ;(1) Count of Resets by UNKNOWN RESET LINE

ABUSS   equ 0xFF88  ;(2) 
RegPtr    equ 0xFF8A  ;(1) Ptr to Registers
IoPtr   equ 0xFF8B  ;(1)  I/O Ptr
RX_ERR_LDRT equ 0xFF8C  ;(1) Counts False Start Bits (Noise Flag)
RX_ERR_STOP equ 0xFF8D  ;(1) Counts Missing Stop Bits (Framing Error)
RX_ERR_OVR  equ 0xFF8E  ;(1) Counts Overrun Errors

CS_CLR_LEN  equ 0xFF8F-RC_TYPE

ACE_BAUD  equ 0xFF8F  ;(1) Baudrate of ACE, 12=9600

PUTCHAR_EXE equ 0xFF90  ;(2) PutChar Execution (Set for PC_LED, PC_BIT, PC_ACE or PC_BOTH)
INCHAR_EXE  equ 0xFF92  ;(2) InChar Execution (Set for IN_KEY, IN_BIT, IN_ACE or IN_BOTH)
;*** END COLD_BOOT_INIT (RAM that is to be initialized upon COLD BOOT) ***

HW_SETIO  equ 0xFF94
HW_LIST   equ 0xFF95  ;Hardware List, 00 NO FP, 01=FP Only, 02 SIO only, 03 FP & SIO

		;Saved Registers
RSSP    equ 0xFF96  ;Value of SP upon REGISTER SAVE
RSAF    equ 0xFF98  ;Value of AF upon REGISTER SAVE
RSBC    equ 0xFF9A  ;Value of BC upon REGISTER SAVE
RSDE    equ 0xFF9C  ;Value of DE upon REGISTER SAVE
RSHL    equ 0xFF9E  ;Value of HL upon REGISTER SAVE
RPC   equ 0xFFA0  ;Value of PC upon REGISTER SAVE
RSIX    equ 0xFFA2  ;Value of IX upon REGISTER SAVE
RSIY    equ 0xFFA4  ;Value of IY upon REGISTER SAVE
RSIR    equ 0xFFA6  ;Value of IR upon REGISTER SAVE
RSAF2   equ 0xFFA8  ;Value of AF' upon REGISTER SAVE
RSBC2   equ 0xFFAA  ;Value of BC' upon REGISTER SAVE
RSDE2   equ 0xFFAC  ;Value of DE' upon REGISTER SAVE
RSHL2   equ 0xFFAE  ;Value of HL' upon REGISTER SAVE

UiVec   equ 0xFFB0  ;(2) User Interrupt Vector


;*** BEGIN WARM_BOOT_INIT (RAM that is to be initialized on every boot) ***
		;WARNING, Following 34 bytes must be consecutive in this order for Block Write
BEEP_TO   equ 0xFFB2  ;(1) Count down the beep (beep duration)
ANBAR_DEF equ 0xFFB3  ;(1) Base setting for the Annunciator LED's (after current function times out)
GET_REG   equ 0xFFB4  ;(2) Get Reg Routine (in monitor mode, registers fetched from RAM)
PUT_REG   equ 0xFFB6  ;(2) Put Reg Routine
CTRL_C_CHK  equ 0xFFB8  ;(2) Vector for CTRL-C Checking
LDISPMODE equ 0xFFBA  ;(2) Last Display Mode (Holds DISPMODE while in HEX Entry)
DISPMODE  equ 0xFFBC  ;(2) Display Routine
KEY_EVENT equ 0xFFBE  ;(2) Routine to call upon Key Press (changes based on user actions, see KEY_EVENT_DISPATCH)
IK_TIMER  equ 0xFFC0  ;(1) IMON TIMEOUT
KEYBFMODE equ 0xFFC1  ;(1) KEY INPUT MODE. 8F=HEX INPUT, 90=Shiftable
DISPLABEL equ 0xFFC2  ;(1) Display Label Refresh
IK_HEXST  equ 0xFFC3  ;(1) IMON HEX Input State
HEX_CURSOR  equ 0xFFC4  ;(2) HEX Input Cursor location
HEX_READY equ 0xFFC6  ;(2) HEX Input Ready
LED_CURSOR  equ 0xFFC8  ;(2) Cursor location for LED Put_Char
RXBHEAD   equ 0xFFCA  ;(2) RS-232 RX BUFFER HEAD
RXBTAIL   equ 0xFFCC  ;(2) RS-232 RX BUFFER TAIL
INT_VEC   equ 0xFFCE  ;(2) Vector to Interrupt ISR
SCAN_PTR  equ 0xFFD0  ;(2) SCAN_PTR points to next LED_DISPLAY byte to output (will always be 1 more
		;    than the current hardware column because hardware automatically advances)
HALT_TEST equ 0xFFD2  ;(2) HALT_TEST
;*** END WARM_BOOT_INIT (RAM BLOCK that is to be initialized on every boot) ***


CLEARED_SPACE equ 0xFFD4  ;Bytes here and later are cleared upon init (some initialized seperately)
CLEARED_LEN equ 0xFFFF - CLEARED_SPACE + 1

SDISPMODE equ 0xFFD4  ;(2)
POS_BIT   equ 0xFFD6  ;(1) BIT Bang RS232 Character position
POS_ACE   equ 0xFFD7  ;(1) ACE RS232 Character position
ISR_FLAGS equ 0xFFD8  ;(1) Indicates how many levels the ISR has nested
RRSTATE   equ 0xFFD9  ;(1) RAM/ROM SELECT STATE (FOR RETURN FROM ISR) 
XTIMER_TIC  equ 0xFFDA  ;(1) Counts Down tics until Extended Timer ISR_EXXTIMER
READ_RAMROM equ 0xFFDB  ;(1) Selected RAMROM for Monitor READ Operations

NMI_VEC   equ 0xFFDC  ;(2) NMI VEC.  Not used

CTRL_C_TIMER  equ 0xFFDE  ;Count down the CTRL-C condition
SOFT_RST_FLAG equ 0xFFDF  ;Flag a Soft Reset (F-E Keys, Single Step)

		;Display/Serial Comms
LED_DISPLAY equ 0xFFE0  ;8 Bytes of LED Output bytes to Scan to hardware
;8 Bytes      ;Warning, LED_DISPLAY must be nibble aligned at E0 (XXE0)
LED_ANBAR equ 0xFFE7  ;LED Annunciator Bar (Part of LED_DISPLAY Buffer)
		;.0 = x7 = BEEPER
		;.1 = x6 = Run Mode
		;.2 = x5 = Monitor Mode (Default Mode upon Power up)
		;.3 = x4 = Send Data to Output Port
		;.4 = x3 = Alter Memory/Register
		;.5 = x2 = Enter Memory Location
		;.6 = x1 = Enter Register

KBCOLSAMPLED  equ 0xFFE8  ;Columns Sampled
KBPORTSAMPLE  equ 0xFFE9  ;Input Port sampled only once on each scan, saved here
KBHEXSAMPLE equ 0xFFEA  ;KEY SAMPLER Input HEX format
KEYBSCANPV  equ 0xFFEB  ;KEY Input HEX format
KEYBSCANTIMER equ 0xFFEC  ;KEY Input TIMER
KEY_PRES_EV equ 0xFFED  ;KEY INPUT LAST & Currently Processing
KEY_PRES_RTN  equ 0xFFEE  ;KEY LAST, for Return To Normal between strokes
KEY_PRESSED equ 0xFFEF  ;(1) KEY PRESSED

TicCounter  equ 0xFFF0  ;Tic Counter
;TicCounter equ 0xFFF1  ;
ECHO_STATE  equ 0xFFF2  ;Echo characters
XMSEQ   equ 0xFFF3  ;XMODEM SEQUENCE NUMBER
XMTYPE    equ 0xFFF4  ;XMODEM BLOCK TYPE (CRC/CS)
SCAN_LED  equ 0xFFF5  ;Holds the next LED output
LED_DISPLAY_SB  equ 0xFFF6  ;10 Bytes FFF6=Start BIT, 7,8,9,A,B,C,D,E=Data bits, F=Stop BIT
;10 bytes equ 0xFFFF  ;Warning, LED_DISPLAY_TBL must be at this address (XXF6)




;                       *********   *******    *********
;                       *********  *********   *********
;                       **         **     **   **
;                       **         **     **   **
;---------------------  *******    **     **   *******    ---------------------
;---------------------  *******    **     **   *******    ---------------------
;                       **         **     **   **
;                       **         **     **   **
;                       *********  *********   **
;                       *********   *******    **


	END 000
	



;----------------------------------------------------------------------------------------------------; INSTRUCTION LIST REFERENCE
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>;
;<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<;
;----------------------------------------------------------------------------------------------------;
