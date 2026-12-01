; api.inc -- what the parts of the firmware's image know of each other.
;
; The firmware (roms/src/v15jrp), the panel and the calculator
; are assembled apart and their images joined (docs/layout.md), so none
; of them can use another's names.  They meet at fixed addresses: each
; block begins with a table of jumps, and the panel's variables that
; others use lie at fixed places.  This file is those addresses, and
; nothing else: only EQUs, so any of them may INCLUDE it.  Every name
; begins PNL_ or CALC_.
;
; The panel checks these against itself when it is assembled (main.asm,
; its end), so a table or a variable that has moved stops the build.

;----------------------------------------------------------------------
; Where things are.

PNL_ORG		EQU	2A00H		;the panel's block: where BASIC was
PNL_VARS	EQU	0E900H		;its variables, to F4FF
CALC_ORG	EQU	6300H		;the calculator's block: the panel's ends below it,
					;which main.asm checks
CALC_VARS	EQU	0F500H		;its variables, to F9FF
					;FA00-FAFE is the monitor's stack

;----------------------------------------------------------------------
; The panel's table.  CALL these.

; For the firmware.
PNL_RESET	EQU	PNL_ORG+0	;after a reset: the panel is off
PNL_TURN	EQU	PNL_ORG+3	;one turn of the panel, if it is on.  CY when the
					;panel has the console
PNL_ASK		EQU	PNL_ORG+6	;turn it on (from the monitor's C key)

; The firmware's table for the panel, which ends where the panel's
; block begins: what the panel as a program for RAM has to search a ROM
; for (panel.asm), the firmware here hands over.
FW_SPSAVE	EQU	PNL_ORG-10	;a word: where the interrupt keeps the stack pointer
FW_FONT		EQU	PNL_ORG-8	;a word: its font for ASCII 20-7F
FW_INITFAT	EQU	PNL_ORG-6	;JP: start the SD card's file system; NZ when it failed
FW_SDBOOT	EQU	PNL_ORG-3	;JP: boot the SD card, as S does at the terminal

; For another block.  Unless it says otherwise a routine keeps no
; register.  Call them from the panel's turn only (from CALC_KEY or
; CALC_DRAW), not from an interrupt.
PNL_HEX2	EQU	PNL_ORG+9	;A as two hex digits at DE; DE moves past; HL, BC kept
PNL_HEX4	EQU	PNL_ORG+12	;HL as four hex digits at DE; DE moves past; HL, BC kept
PNL_HEXDIG	EQU	PNL_ORG+15	;A's low four bits as one digit at DE; DE moves past; HL, BC kept
PNL_DEC2	EQU	PNL_ORG+18	;A (0-99) as two decimal digits at DE; DE moves past; HL kept
PNL_JUMPTAB	EQU	PNL_ORG+21	;jump to entry A of the table of words at HL (JP to it,
					;or CALL it to come back from the entry)
PNL_SAY		EQU	PNL_ORG+24	;say the string at HL, up to a 0, for DE milliseconds
PNL_SAYQ	EQU	PNL_ORG+27	;say it for 800 ms
PNL_ERR		EQU	PNL_ORG+30	;say "Err"
PNL_ENTRY	EQU	PNL_ORG+33	;ask for a value: HL = what it starts as, DE = its
					;two-letter label, BC = what to call when it is
					;taken, with the value in PNL_EVAL.  It becomes the
					;view; F+B cancels and nothing is called
PNL_BLANK	EQU	PNL_ORG+36	;PNL_TXT = seven spaces
PNL_RDHL	EQU	PNL_ORG+39	;A = the byte at HL, as the views see memory (SYS, Lo);
					;HL, BC, DE kept
PNL_WRHL	EQU	PNL_ORG+42	;the byte at HL = A, likewise; HL, BC, DE kept
PNL_DIS		EQU	PNL_ORG+45	;disassemble at HL, into PNL_DTXT, PNL_DLEN, PNL_DHAS
					;and PNL_DTARG
PNL_NEXT	EQU	PNL_ORG+48	;the next view, as C does: it says which
PNL_MENU	EQU	PNL_ORG+51	;open the panel's menu
PNL_GOTO	EQU	PNL_ORG+54	;PNL_ADDR = HL, as going to an address does; the
					;view stays as it is
PNL_HELP	EQU	PNL_ORG+57	;open HELP at the page of PANEL.HLP named at HL: up
					;to six characters, ended by a 0 or a space, as the
					;heading is written.  It becomes the view, and
					;backing out of it comes back to the view it was
					;called from.  Without the page it shows PANEL's
					;list of pages; without PANEL.HLP, the list of
					;files; without a card, what HELP says then
PNL_SHOW	EQU	PNL_ORG+60	;PNL_ADDR = HL, and the byte view
PNL_ASKT	EQU	PNL_ORG+63	;for the firmware: turn it on from the terminal, so
					;the display is written there from the start
PNL_TABLE_END	EQU	PNL_ORG+66

;----------------------------------------------------------------------
; The panel's variables that others use.

PNL_STATE	EQU	PNL_VARS+0	;0 off, 5A on, A5 or A6 asked for (PNL_ST_*)
PNL_VIEW	EQU	PNL_VARS+1	;the view it is in
PNL_ADDR	EQU	PNL_VARS+2	;the address being looked at (2)
PNL_ANN		EQU	PNL_VARS+4	;the lamps, for a draw routine to set bits in
PNL_TXT		EQU	PNL_VARS+5	;the seven characters to show
PNL_EVAL	EQU	PNL_VARS+12	;an entry's value (2)
PNL_MSGBUF	EQU	PNL_VARS+14	;eight bytes to build a message in, for PNL_SAY
PNL_DLEN	EQU	PNL_VARS+31	;the disassembler: the instruction's length,
PNL_DHAS	EQU	PNL_VARS+32	;1 when it jumps, calls or restarts,
PNL_DTARG	EQU	PNL_VARS+33	;where to (2),
PNL_DTXT	EQU	PNL_VARS+35	;and its text, up to a 0 (24)

PNL_ST_ON	EQU	5AH
PNL_ST_ASKED	EQU	0A4H		;with the low two bits masked off

; A character in PNL_TXT is ASCII, or with bit 7 set it is its segments:
; bits 0-6 are D E F B A G C.  The lamps in PNL_ANN are bits:
PNL_AN_SHIFT	EQU	6		;F is held (the panel sets this one)
PNL_AN_ENTRY	EQU	5		;a value is being entered
PNL_AN_ALTER	EQU	4		;half a byte typed; more of the line to the right
PNL_AN_CODE	EQU	3
PNL_AN_MENU	EQU	2
PNL_AN_RUN	EQU	1

;----------------------------------------------------------------------
; The calculator's block, as the panel uses it.
;
; It begins 'Z', 'C' and a version byte, then its jumps.  The panel
; looks for the two letters: without them there is no calculator in the
; image, and C goes round the panel's own views only.

CALC_MAGIC	EQU	CALC_ORG+0	;'Z', 'C'
CALC_VERSION	EQU	CALC_ORG+2
CALC_INIT	EQU	CALC_ORG+3	;once, when the panel starts
CALC_KEY	EQU	CALC_ORG+6	;a key, when the calculator is the view: B = 0-F,
					;C = as the ROM gave it (9x with F held; the lone F
					;only when it is one: the panel has filtered it)
CALC_DRAW	EQU	CALC_ORG+9	;fill PNL_TXT (blank already) and set bits in
					;PNL_ANN (clear already), as the view

; The calculator leaves its view by calling PNL_NEXT, on F+C.
;
; Every key goes to CALC_KEY while the calculator is the view: the panel
; keeps none for itself (F+0 and F+E are the card's and the firmware's
; resets and never arrive).  The three routines need keep no register,
; IX and IY included.  They must not use the alternate set (EXX, or
; EX AF,AF') with interrupts on: the card's 1 ms interrupt begins by
; changing to it, and would write over the other.  They run on the
; stack of whoever is waiting for a character, the monitor's as a rule
; (FAFE down to FA00, 255 bytes for everyone): 64 bytes is safe.  The
; display, the key scan and the clock are worked by the interrupt, so a
; key that takes a while holds up nothing but characters coming in on
; a serial line.
; PNL_MSGBUF is free to build a message in: the panel writes it only
; for messages of its own (undo, an address), never in PNL_SAY,
; PNL_SAYQ or PNL_ERR, which keep the pointer they are given until the
; message has gone.
