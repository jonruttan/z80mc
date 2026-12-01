# Programming techniques {CODING}

How to write programs for the card: where they go and how they start and
stop, then the everyday routines a Z80 program needs (arithmetic,
numbers as text, memory blocks, timing), and how to use the hardware and
the firmware from your own code.

Every routine here has been traced by hand for its registers, flags and
edge cases, and those that need no hardware have also been run in a Z80
emulator against the results they state. Each says what it changes. The
examples are written for asmx (see Building) and use only documented
instructions. Names of firmware routines are those of the v1.5 entry
table; their addresses and register rules are in Firmware › Entry
points, and are not repeated here except where an example needs them.

```panel
PROGRAMS FOR THE CARD GO IN RAM AT 8000-F9FF, START AT 8000 AND END WITH RST 0. THIS DOMAIN COVERS STARTING AND ENDING A PROGRAM, THE EVERYDAY ROUTINES A Z80 PROGRAM NEEDS, AND HOW TO USE THE HARDWARE AND THE ROM FROM YOUR OWN CODE.
EVERY ROUTINE HERE SAYS WHAT IT CHANGES AND USES ONLY DOCUMENTED INSTRUCTIONS. NAMES OF ROM ROUTINES ARE THOSE OF THE V15 ENTRY TABLE.
```

## Starting a program {START}

A program for the card is assembled to Intel HEX, loaded into RAM over
the serial line or from the SD card, and started. This topic covers
where to put it, the stack it runs on, the ways to end it, and the two
ways of loading, which leave the machine in different states.

```panel
A PROGRAM IS ASSEMBLED TO INTEL HEX, LOADED INTO RAM OVER THE SERIAL LINE OR FROM THE SD CARD, AND STARTED. THE TWO WAYS OF LOADING LEAVE THE MACHINE IN DIFFERENT STATES.
```

### Where code goes {ORG}

8000-FFFF is the CPU board's RAM and is always there; 0000-7FFF is the
EPROM or banked RAM, chosen by port C1 (ASM 212-222, 277; see The
machine › Memory map). The firmware keeps its own variables, buffers
and stacks in FA00-FFFF (ASM 7123-7382). That leaves 8000-F9FF, just
under 31K, for your program, its data and its stack.

Start programs at 8000. A cold start sets the saved PC to 8000, so a
program there runs with a bare G or the keypad's run key (ASM 173,
621-624, 7120). Code that calls the firmware, or that switches the low
32K, must itself be in 8000-FFFF, because the low half can change under
it.

```asm
        org  8000h          ; start of the RAM that never moves
```

```panel
START PROGRAMS AT 8000 WITH ORG 8000. A COLD START SETS THE SAVED PC TO 8000, SO A PROGRAM THERE RUNS WITH A BARE G OR THE RUN KEY OF THE KEYPAD.
8000-F9FF IS FREE FOR YOUR PROGRAM, ITS DATA AND ITS STACK, JUST UNDER 31K. THE ROM KEEPS ITS OWN VARIABLES, BUFFERS AND STACKS IN FA00-FFFF.
0000-7FFF IS THE EPROM OR BANKED RAM, CHOSEN BY PORT C1. CODE THAT CALLS THE ROM, OR THAT SWITCHES THE LOW 32K, MUST ITSELF BE IN 8000-FFFF, BECAUSE THE LOW HALF CAN CHANGE UNDER IT.
```

### The stack {SP}

G starts a program with the saved SP. After a cold start that is FAFC,
just under the firmware's ISR stack at FB00, with the word 0000 pushed
on it as a return address (ASM 622, 1586-1590, 7142-7146). Below it,
down to FA8C, nothing else lives, so about 110 bytes are free; under
that is the firmware's line buffer at FA00 (ASM 7123-7132), which the
HEX loader and `LINE_INPUT` use (ASM 2189-2191, 5304-5307).

For anything that nests calls deeply, or keeps tables on the stack, set
your own stack first. The top of your own space is a good place: with
SP = FA00 the first push writes F9FE-F9FF. The stack must stay in
8000-FFFF, both for the interrupt (which pushes on it at any moment) and
for any call into the firmware (see Firmware › Interrupts).

```asm
        org  8000h
begin:  ld   sp,0FA00h      ; own stack, growing down from F9FF
```

Setting SP throws away the 0000 return address that G pushed, so a
program that does this ends with `RST 0` (see Ending), not `RET`.

Every interrupt borrows a few words of your stack before the handler
moves to its own, so leave at least 16 bytes spare below the deepest
point your program reaches.

```panel
G STARTS A PROGRAM ON THE SAVED SP. AFTER A COLD START THAT IS FAFC, WITH THE WORD 0000 PUSHED ON IT AS A RETURN ADDRESS. ABOUT 110 BYTES ARE FREE BELOW IT, DOWN TO FA8C. UNDER THAT IS THE LINE BUFFER OF THE ROM AT FA00.
FOR DEEP CALLS OR TABLES ON THE STACK, SET YOUR OWN STACK FIRST WITH LD SP,FA00. THE FIRST PUSH THEN WRITES F9FE-F9FF. THE STACK MUST STAY IN 8000-FFFF, FOR THE INTERRUPT AND FOR ANY CALL INTO THE ROM.
SETTING SP THROWS AWAY THE 0000 RETURN ADDRESS THAT G PUSHED, SO A PROGRAM THAT DOES THIS ENDS WITH RST 0, NOT RET.
EVERY INTERRUPT BORROWS A FEW WORDS OF YOUR STACK, SO LEAVE AT LEAST 16 BYTES SPARE BELOW THE DEEPEST POINT YOUR PROGRAM REACHES.
```

### A first program {FIRST}

This program prints a line on the console, takes over the display,
shows a word, waits for a key and returns to the monitor. It uses five
firmware calls: `PRINT` for the console, `LED_UPDATE` with A = 0 to stop
the keypad monitor using the display and keys, `LED_CLEAR` and
`LED_PRINT` for the display, and `IC_KEY` to read the keypad (see
Firmware › Entry points). `LED_CLEAR` works from C, not A, so C is
loaded with 0Ch first (see Using the firmware › Display).

```asm
; first.asm: a line on the console, a word on the display, wait for a key
PRINT      equ 0057h
IC_KEY     equ 00B9h
LED_UPDATE equ 00BCh
LED_PRINT  equ 00CBh
LED_CLEAR  equ 00D4h

        org  8000h
first:  ld   hl,fmsg
        call PRINT          ; to the console; HL ends past the 0
        xor  a
        call LED_UPDATE     ; A = 0: the program keeps the display and keys
        ld   c,0Ch          ; LED_CLEAR acts on C, which must be 0Ch
        call LED_CLEAR
        ld   hl,fword
        call LED_PRINT
fwait:  call IC_KEY         ; Z = 1 while no key has come
        jr   z,fwait
        rst  0              ; to the monitor, which shows Rst0
        jr   first          ; G carries on here, so it runs again
fmsg:   db   "Hello from 8000",13,10,0
fword:  db   "HELLO",0
```

Assemble it (see Building), send the HEX file with the terminal's H
command, and type G 8000. The `RST 0` hands control back with every
register saved, and the saved PC is the instruction after it, so a
second G runs the program again.

```panel
THIS FIRST PROGRAM PRINTS A LINE ON THE CONSOLE, TAKES THE DISPLAY, SHOWS A WORD, WAITS FOR A KEY AND RETURNS TO THE MONITOR. IT USES THE FIVE ROM CALLS BELOW, IN THAT ORDER.
LOAD C WITH 0C BEFORE LED_CLEAR, BECAUSE LED_CLEAR ACTS ON C, NOT A. LOOP ON IC_KEY AS LONG AS Z IS 1, THEN END WITH RST 0.
SEND THE HEX FILE WITH H AND TYPE G 8000. RST 0 SAVES EVERY REGISTER, AND THE SAVED PC IS THE INSTRUCTION AFTER IT. PUT A JR BACK TO THE START THERE, AND A SECOND G RUNS THE PROGRAM AGAIN.
0057 PRINT HL=TEXT
00BC LED_UPDATE A=0
00D4 LED_CLEAR C=0C
00CB LED_PRINT HL=TEXT
00B9 IC_KEY
```

### Loading over serial {SERIAL}

At the terminal monitor, type H and then send the HEX file as plain
text; the loader writes each record where it says and reports the line
count (ASM 2166-2181; see Firmware › Terminal monitor). H only loads.
To run, type G and the start address. The comment in the menu code
says a `:` typed at the prompt starts a load by itself, but the menu
does not test for it, so always type H first (ASM 914, 955-1002;
see Strings › Upper case).

A program loaded this way and started with G runs with the EPROM at
0000-7FFF, interrupts on, and the firmware's routines ready to call
(ASM 1547-1600).

```panel
H AT THE TERMINAL MONITOR LOADS A HEX FILE. TYPE H, THEN SEND THE FILE AS PLAIN TEXT. THE LOADER WRITES EACH RECORD WHERE IT SAYS AND REPORTS THE LINE COUNT.
H ONLY LOADS. TO RUN, TYPE G AND THE START ADDRESS, SUCH AS G 8000. THE PROGRAM THEN RUNS WITH THE EPROM AT 0000-7FFF, INTERRUPTS ON AND THE ROM ROUTINES READY TO CALL.
A COLON TYPED ALONE AT THE PROMPT DOES NOT START A LOAD, WHATEVER THE COMMENT IN THE MENU CODE SAYS. ALWAYS TYPE H FIRST.
```

### Loading from SD {SD}

The SD menu (S, then L and a file name) loads a HEX file and runs it at
the address of its first data record (ASM 5120-5126, 5376-5394,
5535-5541). Before jumping it switches 0000-7FFF to RAM, the way CP/M's
loader needs (ASM 5555-5580). So a program loaded this way starts with
RAM, not the EPROM, at 0000-7FFF. The firmware's entry table is not
there, and a call to 0057 runs whatever the RAM holds. The S command has
already copied the interrupt entry at 0038 into the RAM, so interrupts
keep working (ASM 5045-5048).

A program that wants the firmware puts the EPROM back first. Store the
choice in `RRSTATE` (FFD9) before writing port C1, because the
interrupt handler sets port C1 from `RRSTATE` each time it returns
(ASM 6998-7001, 7345):

```asm
RRSTATE equ 0FFD9h          ; the interrupt handler's copy of port C1
RAMROM  equ 0C1h

        org  8000h
sdprog: xor  a
        ld   (RRSTATE),a    ; tell the interrupt handler first
        out  (RAMROM),a     ; then put the EPROM back at 0000-7FFF
        ; ... firmware calls work from here ...
        ret                 ; back to the SD file list
```

With the EPROM back and the stack as it was at the start, `RET` returns
into the SD menu, which lists the files again (ASM 5120-5126). Put the
code first in the file, since the first record decides where it starts.
The loader takes that address only once per S command: the flag that
says it has one is cleared only when S starts, so a second file picked
from the list runs at the first file's address (ASM
5074-5080, 5535-5541, 6103-6105). Press Esc to go back to the main menu
and type S again before loading the next program. The S command also
turns off the firmware's HALT check (ASM 5052-5053), so `HALT` no
longer ends a program after it.

```panel
THE SD MENU LOADS A HEX FILE AND RUNS IT: TYPE S, THEN L AND A FILE NAME. THE PROGRAM STARTS AT THE ADDRESS OF ITS FIRST DATA RECORD, SO PUT THE CODE FIRST IN THE FILE.
BEFORE JUMPING, THE LOADER SWITCHES 0000-7FFF TO RAM, SO THE ENTRY TABLE OF THE ROM IS NOT THERE AND A CALL TO 0057 RUNS WHATEVER THE RAM HOLDS. INTERRUPTS STILL RUN, BECAUSE S HAS COPIED THE INTERRUPT ENTRY AT 0038 INTO THE RAM.
TO USE THE ROM, PUT THE EPROM BACK FIRST: XOR A, THEN LD (FFD9),A, THEN OUT (C1),A. FFD9 IS RRSTATE AND MUST BE WRITTEN BEFORE THE PORT, BECAUSE THE INTERRUPT HANDLER SETS PORT C1 FROM IT EACH TIME IT RETURNS.
RET, WITH THE EPROM BACK AND THE STACK AS IT WAS AT THE START, RETURNS TO THE SD MENU, WHICH LISTS THE FILES AGAIN.
THE START ADDRESS IS TAKEN ONLY ONCE PER S COMMAND, SO A SECOND FILE PICKED FROM THE LIST RUNS AT THE ADDRESS OF THE FIRST. PRESS ESC AND TYPE S AGAIN BEFORE LOADING THE NEXT PROGRAM. S ALSO TURNS OFF THE HALT CHECK, SO HALT NO LONGER ENDS A PROGRAM.
```

### Ending a program {END}

There are four ways back to the monitor.

- `RST 0` (one byte, C7) is the cleanest. The reset code takes the
  address on the stack as the PC, sees the C7 just before it, and
  reports `Rst0` on the display and `<Break>` on the terminal (ASM
  425-432, 656-661, 738, 814). Every register is saved as it
  was, and G carries on after the RST. G does write 0000 over the word
  on top of the stack (ASM 1586-1590), which costs nothing where the
  program has pushed nothing since G started it, but loses a return
  address inside a subroutine.
- `RET` on the stack G gave returns through the 0000 it pushed, and is
  reported as a hard reset. But the reset code then pops the next word
  as "the PC" and saves an SP four bytes higher than the program started
  with (ASM 430-432, 1586-1590). Each later G starts the stack four bytes
  higher again, creeping up into the firmware's ISR stack at FB00. After
  a hard reset, a card with the SIO board also offers to boot the SD
  card, and does so unless M is pressed while the dots print (ASM
  842-875). Use it once if you must, but prefer `RST 0`.
- `HALT` stops at the next timer interrupt, which sees the 76 before its
  return address and restarts the monitor with `HALt` (ASM 3996-4003,
  642). It needs interrupts on, the front panel's timer, and run mode,
  which G turns on (MAN p.4; ASM 1548-1549, 4273-4277). The S command
  turns the check off (ASM 5052-5053).
- `JP 0042` goes straight to the terminal menu, which sets its own stack.
  Nothing is saved and there is no reset (ASM 940; LST 9683).

```panel
RST 0 IS THE CLEANEST WAY BACK TO THE MONITOR. IT IS ONE BYTE, C7. THE DISPLAY SHOWS RST0, EVERY REGISTER IS SAVED AS IT WAS, AND G CARRIES ON AFTER THE RST.
G WRITES 0000 OVER THE WORD ON TOP OF THE STACK. THAT COSTS NOTHING WHERE THE PROGRAM HAS PUSHED NOTHING SINCE G STARTED IT, BUT LOSES A RETURN ADDRESS INSIDE A SUBROUTINE.
RET ON THE STACK G GAVE RETURNS THROUGH THE 0000 IT PUSHED AND IS REPORTED AS A HARD RESET. EACH LATER G THEN STARTS THE STACK 4 BYTES HIGHER, CREEPING UP INTO THE ISR STACK AT FB00. A CARD WITH THE SIO BOARD ALSO OFFERS TO BOOT THE SD CARD. PREFER RST 0.
HALT STOPS AT THE NEXT TIMER INTERRUPT AND THE MONITOR SHOWS HALT. IT NEEDS INTERRUPTS ON, THE TIMER OF THE FRONT PANEL, AND RUN MODE, WHICH G TURNS ON. THE S COMMAND TURNS THE CHECK OFF.
JP 0042 GOES STRAIGHT TO THE TERMINAL MENU, WHICH SETS ITS OWN STACK. NOTHING IS SAVED AND THERE IS NO RESET.
```

### Debugging {DEBUG}

The quickest breakpoint is an `RST 0` assembled where you want to look.
The monitor shows `Rst0` with every register as it was, and G carries on
from the next instruction. G writes 0000 over the word on top of the
stack (ASM 1586-1590), so inside a subroutine, or with anything pushed,
give it a spare word to write on: `DEC SP`, `DEC SP`, `RST 0`, `INC SP`,
`INC SP`. A 16-bit `INC` or `DEC` changes no flag, so the program goes
on as if nothing had happened (see Firmware › Debugging hooks). Writing
C7 over the first byte of an existing instruction works too, but then
put the byte back and set the PC to that address before G, or the rest
of the instruction runs as code.

To watch a value while the program runs, put it on the display:
`LED_PUT_BYTE` (00CE) shows A as two hex digits at the cursor. On the
console, `PUT_BYTE`, `PUT_HL` and their kin print hex (see Firmware ›
Entry points).

```asm
LED_SET_POS  equ 00C2h
LED_PUT_BYTE equ 00CEh

; show HL in hex on d1-d4 without stopping
showhl: push af
        xor  a
        call LED_SET_POS    ; cursor to d1
        ld   a,h
        call LED_PUT_BYTE
        ld   a,l
        call LED_PUT_BYTE
        pop  af
        ret
```

`LED_SET_POS` and `LED_PUT_BYTE` change only A and the flags, which
`showhl` saves, so it can be dropped in anywhere.

```panel
RST 0 ASSEMBLED WHERE YOU WANT TO LOOK IS THE QUICKEST BREAKPOINT. THE MONITOR SHOWS RST0 WITH EVERY REGISTER AS IT WAS, AND G CARRIES ON FROM THE NEXT INSTRUCTION.
G WRITES 0000 OVER THE WORD ON TOP OF THE STACK, SO INSIDE A SUBROUTINE, OR WITH ANYTHING PUSHED, GIVE IT A SPARE WORD: DEC SP, DEC SP, RST 0, INC SP, INC SP. A 16 BIT INC OR DEC CHANGES NO FLAG, SO THE PROGRAM GOES ON AS IF NOTHING HAD HAPPENED.
C7 WRITTEN OVER THE FIRST BYTE OF AN INSTRUCTION BREAKS THERE TOO. PUT THE BYTE BACK AND SET THE PC TO THAT ADDRESS BEFORE G, OR THE REST OF THE INSTRUCTION RUNS AS CODE.
TO SEE A VALUE AS THE PROGRAM RUNS, PUT IT ON THE DISPLAY. LED_SET_POS AT 00C2 WITH A=0 PUTS THE CURSOR AT D1, AND LED_PUT_BYTE AT 00CE SHOWS A AS TWO HEX DIGITS. BOTH CHANGE ONLY A AND THE FLAGS. ON THE CONSOLE, PUT_BYTE AND PUT_HL PRINT HEX.
```

### Building {BUILD}

The repository builds with asmx (LAYOUT). For a program to load with H
or from the SD card:

```
asmx -e -C Z80 -l first.lst -o first.hex first.asm
```

`-e` shows errors as they happen, `-l` writes a listing with addresses
and the symbol table, and `-o` writes Intel HEX. For a CP/M program,
`-b 0x100` writes a binary from 0100 up to save as a .COM file (LAYOUT).
asmx takes labels with or without a colon, and upper- or lower-case
instructions.

```panel
ASMX ASSEMBLES A PROGRAM TO LOAD WITH H OR FROM THE SD CARD. GIVE IT -E, THEN -C Z80, THEN -L AND A LISTING FILE, THEN -O AND A HEX FILE, THEN THE SOURCE FILE.
-E SHOWS ERRORS AS THEY HAPPEN. -L WRITES A LISTING WITH ADDRESSES AND THE SYMBOL TABLE. -O WRITES INTEL HEX.
FOR A CP/M PROGRAM, -B 0X100 WRITES A BINARY FROM 0100 UP TO SAVE AS A COM FILE.
ASMX TAKES LABELS WITH OR WITHOUT A COLON, AND INSTRUCTIONS IN EITHER CASE.
```

## 16-bit arithmetic {ARITH}

The Z80 adds and subtracts 16 bits in HL, IX and IY, but has no 16-bit
compare, negate or shift, and its 16-bit `ADD` sets fewer flags than the
8-bit one. The sub-topics show the usual ways round this. See The Z80
CPU › 16-bit arithmetic for the instructions themselves.

```panel
THE Z80 ADDS AND SUBTRACTS 16 BITS IN HL, IX AND IY, BUT HAS NO 16 BIT COMPARE, NEGATE OR SHIFT, AND ITS 16 BIT ADD SETS FEWER FLAGS THAN THE 8 BIT ONE. THESE PAGES SHOW THE USUAL WAYS ROUND THAT.
```

### Add and subtract {ADD}

`ADD HL,rr` sets only carry (and H, N); S, Z and P/V are unchanged.
`ADC HL,rr` and `SBC HL,rr` set them all. There is no `SUB HL`, so
subtract with `SBC` after clearing the carry:

```asm
        or   a              ; carry = 0 (A is unchanged)
        sbc  hl,de          ; HL = HL - DE; C = 1 if DE was larger
```

To subtract HL from DE, leaving the result in DE, swap round it:
`ex de,hl` / `or a` / `sbc hl,de` / `ex de,hl`.

A constant is subtracted by adding its negative, `ld de,-1000` /
`add hl,de`. Then the carry means the opposite: it is 1 when HL was at
least 1000, so no borrow happened.

`INC rr` and `DEC rr` set no flags at all (see Testing for zero).

```panel
ADD HL,RR SETS ONLY CARRY, H AND N. S, Z AND P/V ARE UNCHANGED. ADC HL,RR AND SBC HL,RR SET THEM ALL.
SUB HL DOES NOT EXIST, SO SUBTRACT WITH OR A TO CLEAR THE CARRY, THEN SBC HL,DE. THAT GIVES HL=HL-DE, WITH C=1 IF DE WAS LARGER.
TO SUBTRACT HL FROM DE AND LEAVE THE RESULT IN DE, SWAP ROUND IT: EX DE,HL, OR A, SBC HL,DE, EX DE,HL.
A CONSTANT IS SUBTRACTED BY ADDING ITS NEGATIVE, AS IN LD DE,-1000 THEN ADD HL,DE. THE CARRY THEN MEANS THE OPPOSITE: IT IS 1 IF HL WAS AT LEAST 1000, SO NO BORROW HAPPENED.
INC RR AND DEC RR SET NO FLAGS AT ALL.
```

### Unsigned compare {CP}

`SBC` followed by `ADD` of the same register compares without losing
HL. The `ADD` puts HL back, and leaves the carry as `SBC` set it,
because adding DE back carries out exactly when the subtraction
borrowed. It does not touch Z.

```asm
; compare HL with DE, unsigned; HL is kept
; C = 1 if HL < DE, Z = 1 if HL = DE
        or   a
        sbc  hl,de
        add  hl,de
```

To compare with a constant without using another pair, test the high
bytes first and the low bytes only if those are equal:

```asm
; compare HL with 1234h, unsigned; only A changes
        ld   a,h
        cp   12h
        jr   nz,cpdone      ; the high bytes decide
        ld   a,l
        cp   34h
cpdone:                     ; C = 1 if HL < 1234h, Z = 1 if equal
```

```panel
OR A, SBC HL,DE, ADD HL,DE COMPARES HL WITH DE AS UNSIGNED NUMBERS AND KEEPS HL. C=1 MEANS HL IS LESS THAN DE AND Z=1 MEANS THEY ARE EQUAL.
THE ADD PUTS HL BACK AND LEAVES THE CARRY AS SBC SET IT, BECAUSE ADDING DE BACK CARRIES OUT EXACTLY IF THE SUBTRACTION BORROWED. ADD HL,DE DOES NOT TOUCH Z.
TO COMPARE HL WITH A CONSTANT USING ONLY A, TEST THE HIGH BYTES FIRST AND THE LOW BYTES ONLY IF THOSE ARE EQUAL: LD A,H, CP THE HIGH BYTE, JR NZ PAST THE REST, LD A,L, CP THE LOW BYTE. THE FLAGS MEAN THE SAME.
```

### Signed compare {SIGNED}

For signed numbers the carry is the wrong test when the signs differ:
8000h (-32768) is "larger" than 0001h unsigned. When the signs are the
same, the unsigned compare gives the right answer; when they differ, the
negative one is smaller.

```asm
; compare HL with DE as signed numbers; HL is kept, A changes
; C = 1 if HL < DE, Z = 1 if HL = DE
scmp:   ld   a,h
        xor  d              ; bit 7 = 1 if the signs differ; carry = 0
        jp   m,scdiff
        sbc  hl,de          ; same signs: an unsigned compare is right
        add  hl,de
        ret
scdiff: ld   a,h            ; signs differ: HL < DE exactly when HL < 0
        rla                 ; carry = sign of HL; Z stays 0 from the XOR
        ret
```

Another way is to add 8000h to both numbers (flip their top bits) and
compare unsigned. After `SBC HL,DE` on its own, the true signed "less
than" is S xor P/V, which needs a jump on each.

```panel
SIGNED NUMBERS NEED MORE THAN THE CARRY, WHICH IS THE WRONG TEST IF THE SIGNS DIFFER: 8000 IS -32768 BUT IS LARGER THAN 0001 UNSIGNED.
SCMP COMPARES HL WITH DE AS SIGNED NUMBERS. IT GIVES C=1 IF HL IS LESS THAN DE AND Z=1 IF THEY ARE EQUAL. HL IS KEPT AND A CHANGES.
IT STARTS WITH LD A,H THEN XOR D, WHICH SETS BIT 7 IF THE SIGNS DIFFER. IF THEY ARE THE SAME, THE UNSIGNED COMPARE IS RIGHT. IF THEY DIFFER, HL IS LESS EXACTLY IF HL IS NEGATIVE, SO LD A,H THEN RLA PUTS ITS SIGN IN THE CARRY.
ANOTHER WAY IS TO ADD 8000 TO BOTH NUMBERS, FLIPPING THEIR TOP BITS, AND COMPARE UNSIGNED. AFTER SBC HL,DE ALONE, SIGNED LESS THAN IS S XOR P/V, WHICH NEEDS A JUMP ON EACH.
```

### Testing for zero {ZERO}

`INC rr` and `DEC rr` change no flags, so a 16-bit count is tested by
ORing its two halves:

```asm
; run the loop BC times (BC at least 1)
cntlp:  ; ... the work ...
        dec  bc
        ld   a,b
        or   c              ; Z = 1 when BC reaches 0
        jr   nz,cntlp
```

`ld a,h` / `or l` tests HL the same way. Both change A. With BC = 0 on
entry the loop runs 65536 times, so check first if 0 is possible.

```panel
INC RR AND DEC RR CHANGE NO FLAGS, SO A 16 BIT COUNT IS TESTED BY ORING ITS TWO HALVES: LD A,B THEN OR C GIVES Z=1 IF BC IS 0. LD A,H THEN OR L TESTS HL THE SAME WAY. BOTH CHANGE A.
A LOOP OF BC PASSES ENDS WITH DEC BC, LD A,B, OR C, THEN JR NZ BACK TO THE TOP. IF BC IS 0 ON ENTRY IT RUNS 65536 TIMES, SO CHECK FIRST IF 0 IS POSSIBLE.
```

### Negate and absolute {NEG}

`NEG` works only on A. For HL, subtract it from zero byte by byte:

```asm
; HL = -HL (two's complement); changes A
; abshl: HL = |HL|; 8000h stays 8000h
abshl:  bit  7,h
        ret  z              ; already positive
neghl:  xor  a
        sub  l              ; A = -L, carry = 1 unless L was 0
        ld   l,a
        sbc  a,a            ; A = FF if there was a borrow, else 00
        sub  h              ; A = 0 - H - borrow
        ld   h,a
        ret
```

The other way, complementing both bytes and adding one
(`cpl` each half, then `inc hl`), takes a byte more.
-32768 has no positive partner in 16 bits, so its negative is itself.

```panel
NEG ONLY NEGATES A. FOR HL, SUBTRACT IT FROM ZERO BYTE BY BYTE, AS BELOW. A CHANGES. SBC A,A GIVES FF IF SUB L BORROWED AND 00 IF NOT.
FOR THE ABSOLUTE VALUE, PUT BIT 7,H THEN RET Z IN FRONT, SO A POSITIVE NUMBER IS LEFT ALONE. 8000 STAYS 8000, BECAUSE -32768 HAS NO POSITIVE PARTNER IN 16 BITS. THE OTHER WAY TO NEGATE, CPL ON EACH HALF AND THEN INC HL, TAKES A BYTE MORE.
XOR A
SUB L
LD L,A
SBC A,A
SUB H
LD H,A
```

### Shifts {SHIFT}

| Do | Code | Carry gets |
|---|---|---|
| HL × 2 | `add hl,hl` | old bit 15 |
| DE × 2 | `sla e` / `rl d` | old bit 15 |
| HL ÷ 2, unsigned | `srl h` / `rr l` | old bit 0 (the remainder) |
| HL ÷ 2, signed | `sra h` / `rr l` | old bit 0 |
| HL × 256 | `ld h,l` / `ld l,0` | unchanged |
| HL ÷ 256 | `ld l,h` / `ld h,0` | unchanged |

`ADD HL,HL` is the fastest left shift (11 T against 16 for two CB
shifts). A signed right shift rounds down, not towards zero: -1 shifted
stays -1. For a rotate of HL by one place with bit 15 going round to
bit 0:

```asm
        add  hl,hl          ; bit 15 into carry
        jr   nc,rotdn
        inc  l              ; bit 0 is free after the shift
rotdn:
```

```panel
ADD HL,HL DOUBLES HL AND IS THE FASTEST LEFT SHIFT, 11T AGAINST 16T FOR TWO CB SHIFTS. THE CARRY GETS THE OLD BIT 15. FOR DE USE SLA E THEN RL D.
TO HALVE HL, USE SRL H THEN RR L FOR UNSIGNED AND SRA H THEN RR L FOR SIGNED. THE CARRY GETS THE OLD BIT 0, WHICH IS THE REMAINDER. A SIGNED RIGHT SHIFT ROUNDS DOWN, NOT TOWARDS ZERO: -1 SHIFTED STAYS -1.
HL TIMES 256 IS LD H,L THEN LD L,0, AND HL OVER 256 IS LD L,H THEN LD H,0. THE CARRY IS UNCHANGED.
TO ROTATE HL LEFT ONE PLACE, SO THAT BIT 15 GOES ROUND TO BIT 0, USE ADD HL,HL, THEN JR NC PAST AN INC L. BIT 0 IS FREE AFTER THE SHIFT.
```

### Byte to word {SIGN}

Widening an unsigned byte is `ld l,a` / `ld h,0`. A signed byte needs
its sign copied into the whole high byte:

```asm
; HL = A, sign-extended; changes A
        ld   l,a
        add  a,a            ; bit 7 into carry
        sbc  a,a            ; A = FF if negative, 00 if not
        ld   h,a
```

`sbc a,a` is the usual way to turn the carry into 00 or FF.

```panel
AN UNSIGNED BYTE IN A IS MADE A WORD IN HL BY LD L,A THEN LD H,0. A SIGNED BYTE NEEDS ITS SIGN COPIED INTO THE WHOLE HIGH BYTE, AS BELOW. A CHANGES.
SBC A,A IS THE USUAL WAY TO TURN THE CARRY INTO 00 OR FF. HERE ADD A,A PUTS BIT 7 IN THE CARRY FIRST, SO A BECOMES FF IF THE BYTE WAS NEGATIVE.
LD L,A
ADD A,A
SBC A,A
LD H,A
```

### Adding A to HL {ADD A}

Indexing a table needs HL + A. The firmware's `ADD_HL_A` (0092) adds and
fixes the high byte behind a `RET NC`, and changes A (ASM 2144-2148).
Without a branch:

```asm
; HL = HL + A (A unsigned); changes A
        add  a,l
        ld   l,a            ; low byte done, carry out in C
        adc  a,h            ; A = L + H + carry
        sub  l              ; take the new L back off: A = H + carry
        ld   h,a
```

For a signed A, widen it into DE first (see Byte to word) and use
`ADD HL,DE`.

```panel
HL PLUS A, FOR INDEXING A TABLE, IS DONE BY THE FIVE INSTRUCTIONS BELOW, WHICH NEED NO BRANCH. A IS UNSIGNED AND IS CHANGED.
ADC A,H GIVES L+H+CARRY, AND SUB L TAKES THE NEW L BACK OFF TO LEAVE H PLUS THE CARRY.
ADD_HL_A AT 0092 IN THE ROM DOES THE SAME ADDITION AND ALSO CHANGES A. FOR A SIGNED A, MAKE IT A WORD IN DE FIRST AND USE ADD HL,DE.
ADD A,L
LD L,A
ADC A,H
SUB L
LD H,A
```

### Pseudo-random numbers {RND}

A 16-bit linear feedback shift register gives a sequence that visits
every value except 0 before repeating. This one uses the polynomial
x^16 + x^14 + x^13 + x^11 + 1, mask B400h:

```asm
; step the generator in HL (never 0) once; changes A
rnd16:  srl  h
        rr   l              ; shift right, old bit 0 into carry
        ret  nc
        ld   a,h
        xor  0B4h           ; the mask's low byte is 00, so H only
        ld   h,a
        ret
```

Each step makes one new bit, so consecutive values are shifted copies
of each other; call it eight times between uses for a fresh byte. For a
seed, read the tic counter (FFF0) when the user presses a key, and use
1 if it happens to be 0 (see Timing › Tic counter).

```panel
A 16 BIT SHIFT REGISTER WITH FEEDBACK GIVES A SEQUENCE THAT VISITS EVERY VALUE EXCEPT 0 BEFORE REPEATING. THE ROUTINE BELOW STEPS HL ONCE AND CHANGES A. HL MUST NEVER BE 0. THE FEEDBACK IS B400.
EACH STEP GIVES ONE NEW BIT, SO CALL IT EIGHT TIMES BETWEEN USES FOR A FRESH BYTE. FOR A SEED, READ THE TIC COUNTER AT FFF0 AS THE USER PRESSES A KEY, AND USE 1 IF IT HAPPENS TO BE 0.
SRL H
RR L
RET NC
LD A,H
XOR B4
LD H,A
RET
```

## Multiply and divide {CALC}

The Z80 has no multiply or divide instruction. Both are loops of shifts,
with an add or a subtract on each pass, one pass per bit.

```panel
THE Z80 HAS NO MULTIPLY OR DIVIDE INSTRUCTION. BOTH ARE LOOPS OF SHIFTS, WITH AN ADD OR A SUBTRACT ON EACH PASS, ONE PASS PER BIT.
```

### Multiplying {PROD}

The Z80 has no multiply instruction. A multiply is a loop of shifts and
adds, one pass per bit of the multiplier, or for a constant a short
fixed sequence of them.

```panel
A MULTIPLY IS A LOOP OF SHIFTS AND ADDS, ONE PASS PER BIT OF THE MULTIPLIER. FOR A CONSTANT IT IS A SHORT FIXED SEQUENCE OF THEM.
```

#### 8 by 8 {8BY8}

The multiplier is shifted out of the top of HL while the product grows
in from the bottom; they never overlap, because after k passes the
product needs at most 8 + k bits and the multiplier only 8 - k.

```asm
; HL = H * E, unsigned; changes B and D (B = D = 0 after)
mul8:   ld   d,0
        ld   l,d            ; HL = H:00
        ld   b,8
m8lp:   add  hl,hl          ; next multiplier bit into carry, product x 2
        jr   nc,m8nx
        add  hl,de          ; bit was 1: add the multiplicand
m8nx:   djnz m8lp
        ret
```

It takes at most about 360 T, 90 µs at 4 MHz. FF × FF = FE01.

```panel
MUL8 GIVES HL=H TIMES E, UNSIGNED, IN AT MOST ABOUT 360T, WHICH IS 90 US AT 4 MHZ. IT CHANGES B AND D, WHICH ARE BOTH 0 AFTER. THE LOOP RUNS 8 TIMES FROM ADD HL,HL, WHICH SHIFTS THE NEXT MULTIPLIER BIT INTO THE CARRY, AND JR NC SKIPS THE ADD HL,DE IF THE BIT IS 0.
LD D,0
LD L,D
LD B,8
ADD HL,HL
JR NC,NEXT
ADD HL,DE
DJNZ LOOP
```

#### 16 by 16 {16BY16}

The same idea with a 32-bit register DEHL: DE holds the multiplier and
becomes the high half of the product.

```asm
; DEHL = BC * DE, unsigned 32-bit product; changes A; BC kept
mul16:  ld   hl,0
        ld   a,16
m16lp:  add  hl,hl          ; DEHL x 2; the top multiplier bit into carry
        rl   e
        rl   d
        jr   nc,m16nx
        add  hl,bc          ; bit was 1: add the multiplicand
        jr   nc,m16nx
        inc  de             ; and its carry into the high half
m16nx:  dec  a
        jr   nz,m16lp
        ret
```

`INC DE` can never run into the multiplier bits still in DE, for the
same reason as before. If only the low 16 bits are wanted, HL is the
answer. FFFF × FFFF = FFFE0001.

```panel
MUL16 GIVES DEHL=BC TIMES DE, AN UNSIGNED 32 BIT PRODUCT. A CHANGES AND BC IS KEPT. IF ONLY THE LOW 16 BITS ARE NEEDED, HL IS THE ANSWER. FFFF TIMES FFFF GIVES FFFE0001.
DE HOLDS THE MULTIPLIER AND BECOMES THE HIGH HALF OF THE PRODUCT. START WITH LD HL,0 AND A COUNT OF 16 IN A. EACH PASS DOUBLES DEHL WITH ADD HL,HL, RL E, RL D, WHICH PUTS THE TOP MULTIPLIER BIT IN THE CARRY.
IF THAT BIT IS 1, ADD HL,BC ADDS THE MULTIPLICAND, AND IF THAT CARRIES, INC DE TAKES THE CARRY INTO THE HIGH HALF. INC DE CAN NEVER RUN INTO THE MULTIPLIER BITS STILL IN DE. THE PASS ENDS WITH DEC A AND JR NZ.
```

#### By a constant {CONST}

Write the constant as a sum of powers of two and add shifted copies:

```asm
; HL = HL * 10; changes DE
        add  hl,hl          ; x2
        ld   d,h
        ld   e,l            ; keep x2
        add  hl,hl          ; x4
        add  hl,hl          ; x8
        add  hl,de          ; x8 + x2
```

| × | Code (DE = copy) |
|---|---|
| 3 | `ld d,h` / `ld e,l` / `add hl,hl` / `add hl,de` |
| 5 | copy, `add hl,hl` ×2, `add hl,de` |
| 10 | as above |
| 2ⁿ | `add hl,hl` n times |
| 256 | `ld h,l` / `ld l,0` |

For A × 10 in A: `ld b,a` / `add a,a` / `add a,a` / `add a,b` /
`add a,a`. None of these check for overflow; test the carry after
each add if the result might not fit.

```panel
TO MULTIPLY BY A CONSTANT, WRITE IT AS A SUM OF POWERS OF TWO AND ADD SHIFTED COPIES. THE ROWS BELOW GIVE HL=HL TIMES 10 AND CHANGE DE, WHICH KEEPS A COPY OF HL TIMES 2.
TIMES 3 IS LD D,H, LD E,L, ADD HL,HL, ADD HL,DE. TIMES 5 HAS A SECOND ADD HL,HL BEFORE THE ADD HL,DE. A TIMES 10 IN A IS LD B,A, ADD A,A, ADD A,A, ADD A,B, ADD A,A. NONE OF THESE CHECK FOR OVERFLOW, SO TEST THE CARRY AFTER EACH ADD IF THE RESULT MAY NOT FIT.
ADD HL,HL
LD D,H
LD E,L
ADD HL,HL
ADD HL,HL
ADD HL,DE
```

### Dividing {QUOT}

Division is long division in binary: shift the dividend into a
remainder one bit at a time, and subtract the divisor whenever it fits.
None of these routines can divide by zero; test the divisor first.

The firmware has a `DIV16BY8` (ASM 6709-6728), but it gives only an
8-bit quotient, works on sector numbers, and is not in the entry table,
so its address can change between versions. Use your own.

```panel
DIVISION IS LONG DIVISION IN BINARY: SHIFT THE DIVIDEND INTO A REMAINDER ONE BIT AT A TIME, AND SUBTRACT THE DIVISOR EACH TIME IT FITS. NONE OF THESE ROUTINES CAN DIVIDE BY ZERO, SO TEST THE DIVISOR FIRST.
DIV16BY8 IN THE ROM IS NOT IN THE ENTRY TABLE, SO ITS ADDRESS CAN CHANGE FROM ONE ROM TO THE NEXT, AND IT GIVES ONLY AN 8 BIT QUOTIENT. USE YOUR OWN.
```

#### 16 by 8 {16BY8}

```asm
; HL = HL / C, A = remainder; B = 0 after; DE untouched
; C must not be 0 (C = 0 gives HL = FFFF)
div8:   xor  a              ; remainder = 0
        ld   b,16
d8lp:   add  hl,hl          ; next dividend bit out of the top ...
        rla                 ; ... into the remainder
        jr   c,d8sub        ; 9 bits: surely at least C
        cp   c
        jr   c,d8nx         ; remainder < C: this quotient bit is 0
d8sub:  sub  c
        inc  l              ; quotient bit 1, into bit 0 freed by the shift
d8nx:   djnz d8lp
        ret
```

The remainder stays below C, so doubling it can reach 9 bits only when
C is over 80h; then it is certainly at least C, and `SUB C` gives the
right 8-bit answer. The routine takes about 850 T (0.2 ms). 0007 / 2
gives HL = 0003 and A = 1.

```panel
DIV8 GIVES HL=HL OVER C AND THE REMAINDER IN A. B IS 0 AFTER AND DE IS UNTOUCHED. IT TAKES ABOUT 850T, WHICH IS 200 US. 0007 OVER 2 GIVES HL=0003 AND A=1. C MUST NOT BE 0, WHICH GIVES HL=FFFF.
START WITH XOR A AND LD B,16. ON EACH PASS, ADD HL,HL THEN RLA SHIFT THE NEXT DIVIDEND BIT INTO THE REMAINDER IN A. IF CP C FINDS A IS AT LEAST C, SUB C AND INC L PUT A 1 IN THE QUOTIENT BIT THAT THE SHIFT FREED. DJNZ ENDS THE PASS.
A CARRY OUT OF RLA MEANS THE REMAINDER HAS 9 BITS. THAT CAN HAPPEN ONLY IF C IS OVER 80, AND THEN IT IS CERTAINLY AT LEAST C, SO JR C GOES STRAIGHT TO THE SUB C.
```

#### 16 by 16 {16BY16}

```asm
; BC = BC / DE, HL = remainder; changes A; DE kept
; DE must not be 0 (DE = 0 gives BC = FFFF)
div16:  ld   hl,0
        ld   a,16
d16lp:  sla  c              ; next dividend bit out of the top ...
        rl   b
        adc  hl,hl          ; ... into the remainder
        jr   c,d16big       ; 17 bits: surely at least DE
        sbc  hl,de          ; carry is 0 here
        jr   nc,d16one
        add  hl,de          ; did not fit: put it back
        jr   d16nx
d16big: or   a
        sbc  hl,de
d16one: inc  c              ; quotient bit 1
d16nx:  dec  a
        jr   nz,d16lp
        ret
```

As before, the remainder can grow past 16 bits only when DE is over
8000h, and then it certainly holds DE. The quotient goes into the bits
of BC freed by the shift. About 1550 T (0.4 ms).

```panel
DIV16 GIVES BC=BC OVER DE AND THE REMAINDER IN HL. A CHANGES AND DE IS KEPT. IT TAKES ABOUT 1550T, WHICH IS 400 US. DE MUST NOT BE 0, WHICH GIVES BC=FFFF.
START WITH LD HL,0 AND A COUNT OF 16 IN A. ON EACH PASS, SLA C, RL B AND ADC HL,HL SHIFT THE NEXT DIVIDEND BIT INTO THE REMAINDER. THEN SBC HL,DE TRIES THE DIVISOR. IF IT FITS, INC C SETS THE QUOTIENT BIT. IF NOT, ADD HL,DE PUTS IT BACK.
A CARRY OUT OF ADC HL,HL MEANS THE REMAINDER HAS PASSED 16 BITS, WHICH CAN HAPPEN ONLY IF DE IS OVER 8000. IT THEN CERTAINLY HOLDS DE, SO CLEAR THE CARRY WITH OR A, SUBTRACT AND SET THE BIT.
```

#### By a constant {CONST}

Unsigned division by a power of two is a right shift (`srl h` /
`rr l` per bit), and the remainder is the bits shifted out, or
`and 2ⁿ-1` on the low byte.

A signed right shift rounds down (-7 / 2 gives -4). To round towards
zero, as most languages do, add 2ⁿ - 1 to a negative number first:

```asm
; HL = HL / 4, signed, rounded towards zero; changes DE
        bit  7,h
        jr   z,q4pos
        ld   de,3           ; negative: add 4 - 1 first
        add  hl,de
q4pos:  sra  h
        rr   l
        sra  h
        rr   l
```

Division by 10, for printing numbers, is done by repeated subtraction of
powers of ten (see Strings › Decimal out) or with `div8` and C = 10.

```panel
UNSIGNED DIVISION BY A POWER OF TWO IS A RIGHT SHIFT, SRL H THEN RR L FOR EACH BIT. THE REMAINDER IS THE BITS SHIFTED OUT, OR THE LOW BYTE ANDED WITH THE POWER LESS 1.
A SIGNED RIGHT SHIFT, SRA H THEN RR L, ROUNDS DOWN, SO -7 OVER 2 GIVES -4. TO ROUND TOWARDS ZERO, AS MOST LANGUAGES DO, FIRST ADD THE POWER LESS 1 TO A NEGATIVE NUMBER. FOR HL OVER 4, TEST BIT 7,H AND IF IT IS SET ADD 3, THEN SHIFT TWICE.
DIVISION BY 10, FOR PRINTING NUMBERS, IS DONE BY TAKING AWAY POWERS OF TEN OVER AND OVER, OR BY DIV8 AND C=10.
```

#### Square root {ROOT}

The sum of the first n odd numbers is n², so subtracting 1, 3, 5, ...
until the remainder would go negative counts the integer square root:

```asm
; A = integer square root of HL (0-255); changes DE and HL
isqrt:  ld   de,1           ; the first odd number
        xor  a              ; root = 0, carry = 0
isqlp:  sbc  hl,de          ; carry is always 0 here
        ret  c              ; would go negative: A is the root
        inc  a              ; INC leaves the carry alone
        inc  de
        inc  de             ; next odd number
        jr   isqlp
```

FFFF gives FF after 255 passes, about 12000 T (3 ms). For speed, or for
32-bit numbers, a bit-by-bit method that finds one bit of the root per
pass is better.

```panel
ISQRT GIVES A=THE WHOLE SQUARE ROOT OF HL AND CHANGES DE AND HL. THE SUM OF THE FIRST N ODD NUMBERS IS N SQUARED, SO IT SUBTRACTS 1, 3, 5 AND SO ON, COUNTING IN A, UNTIL THE REMAINDER GOES NEGATIVE. THE JR GOES BACK TO THE SBC. FFFF GIVES FF AFTER 255 PASSES, ABOUT 12000T OR 3 MS.
LD DE,1
XOR A
SBC HL,DE
RET C
INC A
INC DE
INC DE
JR LOOP
```

## 32-bit and BCD numbers {32 BCD}

Numbers too long for one register pair, and decimal numbers kept two
digits to a byte. Both are handled a piece at a time, low end first,
with the carry joining the pieces.

```panel
NUMBERS TOO LONG FOR ONE REGISTER PAIR, AND DECIMAL NUMBERS KEPT TWO DIGITS TO A BYTE, ARE BOTH HANDLED A PIECE AT A TIME, LOW END FIRST, WITH THE CARRY JOINING THE PIECES.
```

### 32-bit numbers {32 BIT}

Thirty-two bits hold counts beyond 65535, file sizes, and the products
of 16-bit multiplies. The Z80 handles them as two 16-bit halves joined
by the carry.

```panel
32 BITS HOLD COUNTS BEYOND 65535, FILE SIZES, AND THE PRODUCTS OF 16 BIT MULTIPLIES. THE Z80 HANDLES THEM AS TWO 16 BIT HALVES JOINED BY THE CARRY.
```

#### Where they live {STORE}

In registers the usual choice is DEHL (DE high), which suits `ADD HL`
and `ADC HL` on the low half. The firmware's 32-bit helpers use BCDE
instead, B high and E low (ASM 6745-6751, 7424-7430; see Firmware
helpers). In
memory, store them low byte first, like every 16-bit value on the Z80:

```asm
; 12345678h in memory
num32:  db   78h,56h,34h,12h
; or
        dw   5678h,1234h    ; low word first
```

The alternate registers can hold a second 32-bit value, but only with
interrupts off on this card (see Alternate registers).

```panel
IN REGISTERS A 32 BIT NUMBER USUALLY LIVES IN DEHL, WITH DE THE HIGH HALF. THAT SUITS ADD HL AND ADC HL ON THE LOW HALF. THE 32 BIT ROUTINES OF THE ROM USE BCDE INSTEAD, WITH B HIGH AND E LOW.
IN MEMORY, STORE IT LOW BYTE FIRST, LIKE EVERY 16 BIT VALUE ON THE Z80. 12345678 IS THE BYTES 78 56 34 12, OR THE WORDS 5678 THEN 1234.
THE ALTERNATE REGISTERS CAN HOLD A SECOND 32 BIT VALUE, BUT ON THIS CARD ONLY WITH INTERRUPTS OFF.
```

#### Add and subtract {ADD}

Memory to memory, any length, with the carry passed from byte to byte.
`INC rr` and `DJNZ` leave the carry alone, so the loop needs no saving.

```asm
; (HL) = (HL) + (DE), B bytes, low byte first; C = carry out; A changes
addm:   or   a              ; no carry into the first byte
addmlp: ld   a,(de)
        adc  a,(hl)
        ld   (hl),a
        inc  hl
        inc  de
        djnz addmlp
        ret

; (DE) = (DE) - (HL), B bytes; C = borrow out; A changes
subm:   or   a
submlp: ld   a,(de)
        sbc  a,(hl)         ; SBC takes (HL), not (DE), so the roles swap
        ld   (de),a
        inc  hl
        inc  de
        djnz submlp
        ret
```

In registers, adding a 16-bit value to DEHL needs the carry carried
into DE by hand:

```asm
; DEHL = DEHL + BC
        add  hl,bc
        jr   nc,d32ok
        inc  de
d32ok:
```

With two 32-bit values in registers, use `ADD HL,rr` on the low halves
and `ADC HL,rr` on the high ones, which is where the alternate registers
come in.

```panel
ADDM ADDS NUMBERS OF ANY LENGTH IN MEMORY: (HL)=(HL)+(DE) FOR B BYTES, LOW BYTE FIRST. C IS THE CARRY OUT AND A CHANGES.
THE LOOP IS OR A ONCE, THEN LD A,(DE), ADC A,(HL), LD (HL),A, INC HL, INC DE AND DJNZ. INC RR AND DJNZ LEAVE THE CARRY ALONE, SO IT PASSES FROM BYTE TO BYTE.
TO SUBTRACT, GIVING (DE)=(DE)-(HL), USE SBC A,(HL) AND LD (DE),A IN PLACE OF THE ADC AND THE STORE. THE ROLES SWAP BECAUSE SBC TAKES (HL), NOT (DE). C IS THE BORROW OUT.
IN REGISTERS, DEHL=DEHL+BC IS ADD HL,BC, THEN JR NC PAST AN INC DE. FOR TWO 32 BIT VALUES, USE ADD HL,RR ON THE LOW HALVES AND ADC HL,RR ON THE HIGH ONES, WHICH IS WHERE THE ALTERNATE REGISTERS COME IN.
```

#### Shift and count {SHIFT}

```asm
; DEHL x 2 (C = old bit 31)
        add  hl,hl
        rl   e
        rl   d

; DEHL / 2, unsigned (C = old bit 0); use SRA D for signed
        srl  d
        rr   e
        rr   h
        rr   l
```

In memory, `RL (HL)` and `RR (HL)` shift a byte through the carry;
walk up the number to shift left, down it to shift right:

```asm
; shift the B-byte number at HL left one bit; HL ends past it
shlm:   or   a
shlmlp: rl   (hl)
        inc  hl
        djnz shlmlp
        ret

; add 1 to the B-byte number at HL; Z = 1 only if it wrapped to 0
incm:   inc  (hl)
        ret  nz             ; no carry onwards: done
        inc  hl
        djnz incm
        ret
```

```panel
DEHL TIMES 2 IS ADD HL,HL, RL E, RL D. THE CARRY GETS THE OLD BIT 31.
DEHL OVER 2, UNSIGNED, IS SRL D, RR E, RR H, RR L. THE CARRY GETS THE OLD BIT 0. USE SRA D FOR A SIGNED NUMBER.
IN MEMORY, RL (HL) AND RR (HL) SHIFT A BYTE THROUGH THE CARRY. GO UP THE NUMBER TO SHIFT LEFT AND DOWN IT TO SHIFT RIGHT. TO SHIFT THE B BYTE NUMBER AT HL LEFT ONE BIT: OR A, THEN LOOP ON RL (HL), INC HL, DJNZ. HL ENDS PAST IT.
TO ADD 1 TO THE B BYTE NUMBER AT HL: INC (HL), RET NZ, INC HL, DJNZ BACK TO THE START, RET. Z IS 1 AT THE END ONLY IF THE NUMBER WRAPPED TO 0.
```

#### Compare and test {CP}

Compare from the top byte down; the first byte that differs decides.

```asm
; DEHL = 0?  Z = 1 if so; changes A
        ld   a,d
        or   e
        or   h
        or   l

; compare the 4-byte numbers at HL and DE, unsigned; A, B change
; C = 1 if (HL) < (DE), Z = 1 if equal; when they differ, HL and DE
; end at the byte that decided
cmpm:   inc  hl
        inc  hl
        inc  hl             ; to the top bytes
        inc  de
        inc  de
        inc  de
        ld   b,4
cmpmlp: ld   a,(de)
        cp   (hl)           ; flags as for (DE) - (HL)
        jr   nz,cmpmne
        dec  hl
        dec  de
        djnz cmpmlp
        ret                 ; all equal, Z = 1, C = 0
cmpmne: ccf                 ; turn (DE) < (HL) round to (HL) < (DE)
        ret
```

After `CP (HL)` the carry is 1 when (DE) < (HL), so `CCF` flips it to
mean (HL) < (DE); Z is 0 there, which is right, since the numbers
differ.

```panel
DEHL IS TESTED FOR ZERO BY LD A,D, OR E, OR H, OR L. Z=1 IF IT IS 0, AND A CHANGES.
TO COMPARE TWO NUMBERS IN MEMORY, START AT THE TOP BYTE AND GO DOWN. THE FIRST BYTE THAT DIFFERS DECIDES.
CMPM COMPARES THE 4 BYTE UNSIGNED NUMBERS AT HL AND DE. C=1 IF (HL) IS LESS THAN (DE) AND Z=1 IF THEY ARE EQUAL. A AND B CHANGE. IF THEY DIFFER, HL AND DE END AT THE BYTE THAT DECIDED.
IT ADDS 3 TO HL AND TO DE, THEN LOOPS 4 TIMES ON LD A,(DE), CP (HL), JR NZ OUT, DEC HL, DEC DE, DJNZ. AFTER CP (HL) THE CARRY IS 1 IF (DE) IS LESS THAN (HL), SO ON A DIFFERENCE CCF FLIPS IT TO MEAN (HL) LESS THAN (DE).
```

#### Firmware helpers {BCDE}

The entry table has seven routines for a 32-bit number in BCDE (ASM
6744-6835; LST 9714-9720):

| Addr | Name | Does |
|---|---|---|
| 0095 | MOV_32_HL | BCDE = the 4 bytes at HL; HL kept |
| 0098 | MOV_HL_32 | the 4 bytes at HL = BCDE; HL kept |
| 009B | ADD_32_HL | BCDE = BCDE + (HL); HL ends 4 bytes on; C = carry out; A changes |
| 009E | CMP_HL_32 | compares BCDE with (HL) from the top byte; flags as for BCDE - (HL) at the byte that differs; HL kept; A changes |
| 00A1 | INC_32 | BCDE + 1 |
| 00A4 | DEC_32 | BCDE - 1 |
| 00A7 | TSTZ_32 | Z = 1 if BCDE = 0; A changes |

`INC_32` and `DEC_32` change A, and their flags do not tell you the new
value; follow them with `TSTZ_32` when you need to know (ASM 6790-6810).
They suit a counter kept in memory:

```asm
MOV_32_HL equ 0095h
MOV_HL_32 equ 0098h
DEC_32    equ 00A4h
TSTZ_32   equ 00A7h

; count down the 32-bit number at cnt32; Z = 1 when it reaches 0
tick32: ld   hl,cnt32
        call MOV_32_HL
        call DEC_32
        call MOV_HL_32
        jp   TSTZ_32
cnt32:  db   0,0,1,0        ; 65536
```

```panel
THE ENTRY TABLE HAS SEVEN ROUTINES FOR A 32 BIT NUMBER IN BCDE AND THE 4 BYTES AT HL. ADD_32_HL LEAVES HL 4 BYTES ON, AND C IS THE CARRY OUT. THE OTHERS THAT TAKE HL KEEP IT. CMP_HL_32 COMPARES FROM THE TOP BYTE AND GIVES FLAGS AS FOR BCDE-(HL) AT THE BYTE THAT DIFFERS.
ALL BUT THE TWO MOV ROUTINES CHANGE A. THE FLAGS FROM INC_32 AND DEC_32 DO NOT TELL YOU THE NEW VALUE, SO FOLLOW THEM WITH TSTZ_32 IF YOU NEED TO KNOW. FOR A COUNTER KEPT IN MEMORY: MOV_32_HL, DEC_32, MOV_HL_32, THEN JP TSTZ_32.
0095 MOV_32_HL BCDE=(HL)
0098 MOV_HL_32 (HL)=BCDE
009B ADD_32_HL BCDE+(HL)
009E CMP_HL_32 BCDE-(HL)
00A1 INC_32 BCDE+1
00A4 DEC_32 BCDE-1
00A7 TSTZ_32 Z=1 IF 0
```

#### Alternate registers {ALT}

`EXX` swaps BC, DE and HL with BC', DE' and HL', which gives room for a
second 32-bit number, as in `lib/src/math/add-32-32-32.asm`, which adds
H'L'HL and D'E'DE. On this card the firmware's interrupt handler
switches to the alternate set as it starts and works in AF' and HL'
without saving them (ASM 389-393, 3836-3942, 4015-4029, 6988-7005;
see Firmware › Interrupts). So with interrupts on, AF' and HL' can
change at any moment. The v1.5 code never writes BC' or DE', but its
comments claim the whole set for the handler (ASM 3784), so do not
count on them either.

Hold interrupts off for the whole time the alternate set holds your
data, from the first load to the last use, not only around the `EXX`:

```asm
; H'L'HL = H'L'HL + D'E'DE, with the values loaded under the same DI
        di
        ; ... load HL, DE, and with EXX, H'L' and D'E' ...
        add  hl,de          ; low halves
        exx
        adc  hl,de          ; high halves, with the carry
        exx
        ; ... store the result ...
        ei
```

While interrupts are off the display stops scanning, the keypad is not
read, the tic counter stops, and bytes arriving on the bit-banged serial
port are lost (see Timing › Interrupt cost).

```panel
EXX SWAPS BC, DE AND HL WITH BC', DE' AND HL', WHICH GIVES ROOM FOR A SECOND 32 BIT NUMBER.
ON THIS CARD THE INTERRUPT HANDLER USES AF' AND HL' AND DOES NOT SAVE THEM, SO IF INTERRUPTS ARE ON THEY CAN CHANGE AT ANY MOMENT. THE V15 CODE NEVER WRITES BC' OR DE', BUT ITS COMMENTS CLAIM THE WHOLE SET, SO DO NOT COUNT ON THEM EITHER.
DI MUST COVER THE WHOLE TIME THE ALTERNATE SET HOLDS YOUR DATA, FROM THE FIRST LOAD TO THE LAST USE, NOT ONLY ROUND THE EXX. THEN EI.
TO ADD H'L'HL AND D'E'DE: ADD HL,DE FOR THE LOW HALVES, EXX, ADC HL,DE FOR THE HIGH HALVES, EXX.
INTERRUPTS OFF MEANS THE DISPLAY STOPS SCANNING, THE KEYPAD IS NOT READ, THE TIC COUNTER STOPS, AND BYTES ARRIVING ON THE BIT-BANGED SERIAL PORT ARE LOST.
```

### BCD {BCD}

Binary-coded decimal keeps two decimal digits in a byte, one per
nibble: 42 decimal is stored as 42h. It costs more space and time than
binary, but it prints without any division, which suits counters,
clocks and scores on the display.

```panel
BCD, BINARY-CODED DECIMAL, KEEPS TWO DECIMAL DIGITS IN A BYTE, ONE PER NIBBLE: 42 DECIMAL IS STORED AS 42 HEX. IT COSTS MORE SPACE AND TIME THAN BINARY, BUT IT PRINTS WITH NO DIVISION, WHICH SUITS COUNTERS, CLOCKS AND SCORES ON THE DISPLAY.
```

#### DAA {DAA}

After `ADD`, `ADC`, `SUB` or `SBC` on two BCD bytes, `DAA` turns the
binary result into the BCD one, using the H, N and C flags the
arithmetic left. After it, C = 1 means a carry (or borrow) out of the
two digits.

`INC` and `DEC` do not set the carry, so `DAA` after them can act on a
stale one. Use `ADD A,1` and `SUB 1` instead.

```asm
        ld   a,19h
        add  a,24h          ; A = 3Dh, binary
        daa                 ; A = 43h: 19 + 24 = 43
```

```panel
DAA AFTER ADD, ADC, SUB OR SBC ON TWO BCD BYTES TURNS THE BINARY RESULT INTO THE BCD ONE, USING THE H, N AND C FLAGS THE ARITHMETIC LEFT. AFTER IT, C=1 MEANS A CARRY OR BORROW OUT OF THE TWO DIGITS.
INC AND DEC DO NOT SET THE CARRY, SO DAA AFTER THEM CAN ACT ON A STALE ONE. USE ADD A,1 AND SUB 1 INSTEAD.
AS AN EXAMPLE, LD A,19 THEN ADD A,24 GIVES 3D IN BINARY, AND DAA TURNS IT INTO 43, BECAUSE 19+24=43.
```

#### Counting {COUNT}

A BCD counter of any length, low byte first, steps by one with the
carry coming in as the 1:

```asm
; add 1 to the B-byte BCD number at HL, low byte first
; C = 1 if it wrapped to all zeros; changes A
bcdinc: scf                 ; the 1 to add comes in as a carry
bcdilp: ld   a,(hl)
        adc  a,0
        daa
        ld   (hl),a
        ret  nc             ; no carry onwards: done
        inc  hl
        djnz bcdilp
        ret
```

A two-byte counter at 0099 becomes 0100; at 9999 it becomes 0000 with
C = 1.

```panel
BCDINC ADDS 1 TO THE B BYTE BCD NUMBER AT HL, LOW BYTE FIRST, AND CHANGES A. C=1 IF IT WRAPPED TO ALL ZEROS: A TWO BYTE COUNTER AT 0099 BECOMES 0100, AND AT 9999 IT BECOMES 0000. SCF BRINGS THE 1 IN AS A CARRY, RET NC STOPS ONCE NO CARRY GOES ON, AND THE DJNZ GOES BACK TO LD A,(HL).
SCF
LD A,(HL)
ADC A,0
DAA
LD (HL),A
RET NC
INC HL
DJNZ LOOP
```

#### Add and subtract {ADD}

The 32-bit memory loops (see 32-bit numbers › Add and subtract) work for BCD
with a `DAA` after each `ADC` or `SBC`:

```asm
; (HL) = (HL) + (DE), B BCD bytes, low first; C = carry out; A changes
bcdadd: or   a
bcdalp: ld   a,(de)
        adc  a,(hl)
        daa
        ld   (hl),a
        inc  hl
        inc  de
        djnz bcdalp
        ret

; (DE) = (DE) - (HL), B BCD bytes; C = 1 if it went below zero
bcdsub: or   a
bcdslp: ld   a,(de)
        sbc  a,(hl)
        daa
        ld   (de),a
        inc  hl
        inc  de
        djnz bcdslp
        ret
```

A subtraction that goes below zero leaves the ten's complement: 0005 -
0007 gives 9998 with C = 1.

```panel
THE 32 BIT MEMORY LOOPS ADD AND SUBTRACT BCD TOO, GIVEN A DAA AFTER EACH ADC OR SBC. BCDADD GIVES (HL)=(HL)+(DE) FOR B BCD BYTES, LOW FIRST. C IS THE CARRY OUT AND A CHANGES.
BCDSUB GIVES (DE)=(DE)-(HL) FOR B BCD BYTES. C=1 IF IT WENT BELOW ZERO, AND IT THEN LEAVES THE TEN'S COMPLEMENT: 0005-0007 GIVES 9998.
THE ADD LOOP IS OR A ONCE, THEN LD A,(DE), ADC A,(HL), DAA, LD (HL),A, INC HL, INC DE AND DJNZ. THE SUBTRACT LOOP HAS SBC A,(HL) AND LD (DE),A INSTEAD.
```

#### Binary to BCD {TO BCD}

Shift the binary number out one bit at a time, from the top, and double
the BCD number each time, adding the bit. Doubling in BCD is `ADC A,A`
then `DAA`.

```asm
; HL (0-65535) to BCD in C, D, E: C = ten-thousands digit,
; D = thousands and hundreds, E = tens and units
; changes A, B, HL (HL = 0 after)
bin2bcd: xor  a
        ld   c,a
        ld   d,a
        ld   e,a
        ld   b,16
b2blp:  add  hl,hl          ; next bit into carry
        ld   a,e
        adc  a,a            ; E = E * 2 + bit, in decimal
        daa
        ld   e,a
        ld   a,d
        adc  a,a
        daa
        ld   d,a
        ld   a,c
        adc  a,a            ; C never passes 6, but keep it decimal
        daa
        ld   c,a
        djnz b2blp
        ret
```

FFFF gives C = 06, D = 55, E = 35: 65535. It takes about 1200 T
(0.3 ms).

```panel
BIN2BCD TURNS HL, 0 TO 65535, INTO BCD IN C, D AND E. C IS THE TEN-THOUSANDS DIGIT, D THE THOUSANDS AND HUNDREDS, AND E THE TENS AND UNITS. IT CHANGES A AND B, AND HL IS 0 AFTER. IT TAKES ABOUT 1200T, WHICH IS 300 US.
THE BINARY NUMBER IS SHIFTED OUT ONE BIT AT A TIME, FROM THE TOP, AND THE BCD NUMBER IS DOUBLED EACH TIME, ADDING THE BIT. DOUBLING IN BCD IS ADC A,A THEN DAA.
CLEAR C, D AND E AND SET B TO 16. EACH PASS IS ADD HL,HL, THEN FOR E, D AND C IN TURN: LOAD IT INTO A, ADC A,A, DAA, AND STORE IT BACK. FFFF GIVES C=06, D=55 AND E=35.
```

#### BCD to binary {TO BIN}

Go the other way by multiplying by ten and adding each digit, from the
top:

```asm
; four BCD digits in DE (D = thousands and hundreds) to binary in HL
; changes A, BC; DE kept
bcd2bin: ld   hl,0
        ld   a,d
        call bcdbyte        ; the two digits in D
        ld   a,e            ; then fall into bcdbyte for E
bcdbyte: push af
        rrca
        rrca
        rrca
        rrca                ; the byte's high digit first
        call bcddig
        pop  af             ; then its low digit
bcddig: and  0Fh            ; HL = HL * 10 + digit
        add  hl,hl
        ld   b,h
        ld   c,l            ; BC = HL * 2
        add  hl,hl
        add  hl,hl          ; HL * 8
        add  hl,bc          ; HL * 10
        ld   c,a
        ld   b,0
        add  hl,bc
        ret
```

The routine falls from one part into the next, so each `RET` of
`bcddig` finishes a digit, a byte or the whole job, depending on how it
was reached (see Program shape › Tail calls). 9999h gives 270Fh.

```panel
BCD2BIN TURNS FOUR BCD DIGITS IN DE INTO BINARY IN HL. D HOLDS THE THOUSANDS AND HUNDREDS. IT CHANGES A AND BC, AND DE IS KEPT. 9999 GIVES 270F.
IT STARTS FROM HL=0 AND, FOR EACH DIGIT FROM THE TOP, MULTIPLIES HL BY TEN AND ADDS THE DIGIT. FOUR RRCA BRING THE HIGH DIGIT OF A BYTE DOWN, AND AND 0F LEAVES ONE DIGIT.
THE ROUTINE FALLS FROM ONE PART INTO THE NEXT, SO EACH RET OF THE DIGIT CODE FINISHES A DIGIT, A BYTE OR THE WHOLE JOB, DEPENDING ON HOW IT WAS REACHED.
```

#### Showing BCD {PRINT}

Each BCD nibble is 0-9, so the hex print routines print BCD as decimal
with no conversion. `PUT_BYTE` (0071) prints a byte as two digits on the
console, `PUT_HEX` (006E) one digit, and `LED_PUT_BYTE` (00CE) shows two
on the display (see Firmware › Entry points).

```asm
PUT_HEX  equ 006Eh
PUT_BYTE equ 0071h

; print the five digits from bin2bcd (C, D, E)
putbcd5: ld   a,c
        call PUT_HEX        ; the ten-thousands digit
        ld   a,d
        call PUT_BYTE
        ld   a,e
        jp   PUT_BYTE
```

To drop leading zeros, test each digit before printing it, as Strings ›
Decimal out does.

```panel
EACH BCD NIBBLE IS 0-9, SO THE HEX PRINT ROUTINES OF THE ROM PRINT BCD AS DECIMAL, AND NO CONVERSION IS NEEDED. EACH TAKES THE VALUE IN A.
TO PRINT THE FIVE DIGITS FROM BIN2BCD, CALL PUT_HEX FOR C, THEN PUT_BYTE FOR D AND FOR E. TO DROP LEADING ZEROS, TEST EACH DIGIT BEFORE PRINTING IT.
0071 PUT_BYTE 2 DIGITS
006E PUT_HEX 1 DIGIT
00CE LED_PUT_BYTE DISPLAY
```

## Strings {STRING}

Text is a run of ASCII codes in memory. The firmware's routines end it
with a 0; CP/M's console function 9 ends it with `$`. The sub-topics
cover the usual string jobs and numbers to and from text.

```panel
TEXT IS A RUN OF ASCII CODES IN MEMORY. THE ROM ROUTINES END IT WITH A 0. CONSOLE FUNCTION 9 OF CP/M ENDS IT WITH $.
```

### Ends {ENDS}

| End | Used by | Note |
|---|---|---|
| 00 | the firmware's `PRINT`, `LED_PRINT` (ASM 209, 1990-1998, 4966-4979) | cannot hold a 0 byte |
| `$` | CP/M BDOS function 9 (`cpm/src/hello/cpm-hello.asmx`) | cannot print a `$` |
| bit 7 set on the last | many ROMs | only 7-bit text |
| count first | | any byte; easy to skip over |

Choose one per program and keep to it. The rest of this topic uses 0.

```panel
A STRING NEEDS AN END, AND THERE ARE FOUR USUAL ONES. CHOOSE ONE PER PROGRAM AND KEEP TO IT. THESE PAGES USE 0.
A 00 BYTE ENDS TEXT FOR PRINT AND LED_PRINT IN THE ROM. SUCH TEXT CANNOT HOLD A 0 BYTE.
A $ ENDS TEXT FOR BDOS FUNCTION 9 OF CP/M, WHICH THEREFORE CANNOT PRINT A $.
BIT 7 SET ON THE LAST CHARACTER IS USED BY MANY ROMS AND ALLOWS ONLY 7 BIT TEXT. A COUNT IN FRONT ALLOWS ANY BYTE AND IS EASY TO SKIP OVER.
```

### Inline text {INLINE}

A string placed right after the `CALL` saves a label and an `LD`. The
called routine takes its return address as the string's address, prints
up to the 0, and returns just past it. The firmware does this for itself
with `PRINTI`, which is not in the entry table (ASM 2001-2006); it is
four instructions to write your own:

```asm
PRINT equ 0057h

; print the zero-ended string after the CALL; return past it; HL kept
printi: ex   (sp),hl        ; HL = the string; old HL on the stack
        call PRINT          ; leaves HL just past the 0
        ex   (sp),hl        ; that is the return address; old HL back
        ret

; use:
        call printi
        db   "Ready",13,10,0
```

`PRINT` keeps AF, so `printi` changes no registers at all.

```panel
A STRING PLACED RIGHT AFTER THE CALL SAVES A LABEL AND AN LD. THE ROUTINE BELOW TAKES ITS RETURN ADDRESS AS THE ADDRESS OF THE STRING, PRINTS UP TO THE 0, AND RETURNS JUST PAST IT. USE IT AS A CALL FOLLOWED BY A DB OF THE TEXT AND A 0.
PRINT AT 0057 LEAVES HL JUST PAST THE 0, WHICH IS THE RETURN ADDRESS, AND THE SECOND EX (SP),HL BRINGS THE OLD HL BACK. PRINT KEEPS AF, SO NO REGISTER CHANGES AT ALL.
PRINTI IN THE ROM DOES THE SAME BUT IS NOT IN THE ENTRY TABLE, SO USE YOUR OWN.
EX (SP),HL
CALL 0057
EX (SP),HL
RET
```

### Length {LENGTH}

`CPIR` searches for A, counting BC down. Starting from BC = 0 lets it
search the whole of memory; the count left is minus the length minus
one, so complementing it gives the length.

```asm
; BC = length of the zero-ended string at HL; HL ends past the 0
strlen: xor  a              ; look for 0
        ld   b,a
        ld   c,a            ; BC = 0: up to 64K
        cpir
        ld   a,b            ; BC = -(length + 1); complement it
        cpl
        ld   b,a
        ld   a,c
        cpl
        ld   c,a
        ret
```

An empty string gives BC = 0. `CPIR` costs 21 T per character.

```panel
STRLEN GIVES BC=THE LENGTH OF THE STRING AT HL THAT ENDS IN 0. HL ENDS PAST THE 0 AND A CHANGES. AN EMPTY STRING GIVES BC=0. CPIR COSTS 21T PER CHARACTER.
CPIR SEARCHES FOR A, COUNTING BC DOWN. STARTING FROM BC=0 LETS IT SEARCH ALL OF MEMORY. THE COUNT LEFT IS MINUS THE LENGTH MINUS ONE, SO COMPLEMENTING IT GIVES THE LENGTH.
THE CODE IS XOR A, LD B,A, LD C,A, CPIR, THEN LD A,B, CPL, LD B,A AND THE SAME THREE FOR C.
```

### Copy {COPY}

```asm
; copy the zero-ended string at HL to DE, the 0 too
; HL and DE end past the 0; BC changes
strcpy: ld   a,(hl)
        ldi                 ; (DE) = (HL), both on one, BC - 1
        or   a              ; LDI leaves Z alone, so test A after
        jr   nz,strcpy
        ret
```

To append, find the end of the first string first (see Length) and
copy to `HL - 1`, over its 0. Make sure the destination has room: the
copy stops only at the 0.

```panel
STRCPY COPIES THE STRING AT HL TO DE, THE 0 TOO. HL AND DE END PAST THE 0, AND A AND BC CHANGE. LDI LEAVES Z ALONE, SO THE BYTE IS TESTED IN A AFTER IT.
TO APPEND, FIND THE END OF THE FIRST STRING FIRST AND COPY OVER ITS 0. THE DESTINATION MUST HAVE ROOM, BECAUSE THE COPY STOPS ONLY AT THE 0.
LD A,(HL)
LDI
OR A
JR NZ,TOP
RET
```

### Compare {CP}

```asm
; compare the zero-ended strings at DE and HL; A changes
; Z = 1 if equal; else C = 1 if the one at DE sorts first
strcmp: ld   a,(de)
        cp   (hl)
        ret  nz             ; they differ here
        or   a
        ret  z              ; both ended together: equal
        inc  hl
        inc  de
        jr   strcmp
```

A string that is the start of a longer one sorts first, because its 0
is less than any character. To ignore case, convert both characters
with `TO_UPPER` before the compare.

```panel
STRCMP COMPARES THE STRINGS AT DE AND HL AND CHANGES A. Z=1 IF THEY ARE EQUAL. IF NOT, C=1 MEANS THE ONE AT DE SORTS FIRST. A STRING THAT IS THE START OF A LONGER ONE SORTS FIRST, BECAUSE ITS 0 IS LESS THAN ANY CHARACTER. TO IGNORE CASE, CONVERT BOTH CHARACTERS BY TO_UPPER BEFORE THE COMPARE.
LD A,(DE)
CP (HL)
RET NZ
OR A
RET Z
INC HL
INC DE
JR TOP
```

### Upper case {UPPER}

The firmware's `TO_UPPER` (00B3) changes a-z to A-Z and leaves other
codes alone; it changes only A and the flags (ASM 6873-6878).

```asm
TO_UPPER equ 00B3h

; upper-case the zero-ended string at HL in place; HL ends at the 0
strupr: ld   a,(hl)
        or   a
        ret  z
        call TO_UPPER
        ld   (hl),a
        inc  hl
        jr   strupr
```

`AND 5Fh` on its own is quicker but also changes digits and
punctuation: `:` (3Ah) becomes 1Ah. The main menu does it to each key
before testing for the command letters, so a `:` would arrive as 1Ah
(ASM 955-1002).

```panel
TO_UPPER AT 00B3 TURNS A LOWER CASE LETTER IN A INTO ITS CAPITAL AND LEAVES OTHER CODES ALONE. IT CHANGES ONLY A AND THE FLAGS.
TO CONVERT A STRING AT HL IN PLACE, LOOP ON LD A,(HL), OR A, RET Z, CALL 00B3, LD (HL),A, INC HL. HL ENDS AT THE 0.
AND 5F ALONE IS QUICKER BUT ALSO CHANGES DIGITS AND PUNCTUATION: A COLON, 3A, BECOMES 1A. THE MAIN MENU DOES THAT TO EACH KEY BEFORE TESTING FOR THE COMMAND LETTERS, SO A COLON TYPED THERE ARRIVES AS 1A.
```

### Numbers as text {DIGITS}

Numbers to and from text, in hex and in decimal: out to the console,
and in from a buffer.

```panel
NUMBERS GO TO AND FROM TEXT IN HEX AND IN DECIMAL: OUT TO THE CONSOLE, AND IN FROM A BUFFER.
```

#### Hex out {OUT 16}

The firmware prints hex with `PUT_BYTE` (A) and `PUT_HL` (HL) (see
Firmware › Entry points). Without it, a nibble becomes its digit with
two `DAA`s:

```asm
PUT_CHAR equ 0045h

; print A as two hex digits; changes A
hexa:   push af
        rrca
        rrca
        rrca
        rrca
        call hexnib         ; the high digit
        pop  af
hexnib: and  0Fh
        add  a,90h          ; 0-9 give 90-99, A-F give 00-05 with C = 1
        daa
        adc  a,40h          ; 0-9 give D0-D9, A-F give 41-46
        daa                 ; 0-9 give 30-39; A-F stay 41-46
        jp   PUT_CHAR
```

The plainer form is `add a,'0'` / `cp '9'+1` / `jr c,ok` /
`add a,7`, which is what the firmware's `HEX2ASC` does (ASM 2081-2086).

```panel
PUT_BYTE AND PUT_HL IN THE ROM PRINT A AND HL IN HEX. FOR YOUR OWN CODE, THE ROWS BELOW TURN THE LOW NIBBLE OF A INTO ITS ASCII DIGIT BY TWO DAA, AND PUT_CHAR AT 0045 PRINTS IT.
FOR A WHOLE BYTE, PUSH AF, USE FOUR RRCA AND CALL THE NIBBLE CODE FOR THE HIGH DIGIT, THEN POP AF AND FALL INTO IT FOR THE LOW ONE. THE PLAINER FORM OF THE NIBBLE CODE IS ADD A,'0', CP '9'+1, THEN JR C PAST AN ADD A,7, WHICH IS HOW HEX2ASC IN THE ROM DOES IT.
AND 0F
ADD A,90
DAA
ADC A,40
DAA
JP 0045
```

#### Decimal out {OUT 10}

Count how many times each power of ten can be taken away. Adding the
negative of the power means the carry stays 1 while the number lasts.

```asm
PUT_CHAR equ 0045h

; print HL (0-65535) in decimal without leading zeros
; changes A, BC, E, HL
putdec: ld   e,0            ; E = 1 once a digit has been printed
        ld   bc,-10000
        call pdig
        ld   bc,-1000
        call pdig
        ld   bc,-100
        call pdig
        ld   bc,-10
        call pdig
        ld   a,l            ; the units digit, always printed
        add  a,'0'
        jp   PUT_CHAR
pdig:   ld   a,'0'-1
pdlp:   inc  a
        add  hl,bc          ; take the power away
        jr   c,pdlp         ; still not below 0: count again
        sbc  hl,bc          ; carry is 0, so this puts one back
        cp   '0'
        jr   nz,pdout       ; not a 0: print it
        inc  e
        dec  e              ; a 0: print it only after another digit
        ret  z
pdout:  ld   e,1
        jp   PUT_CHAR
```

`PUT_CHAR` keeps every register (ASM 3259-3272). For a signed number,
print `-` and negate when bit 15 is set, then call `putdec`.

```panel
PUTDEC PRINTS HL, 0 TO 65535, IN DECIMAL WITH NO LEADING ZEROS. IT CHANGES A, BC, E AND HL, AND PRINTS THROUGH PUT_CHAR AT 0045, WHICH KEEPS EVERY REGISTER.
FOR EACH POWER OF TEN FROM 10000 DOWN TO 10, IT COUNTS HOW MANY TIMES THE POWER CAN BE TAKEN AWAY. BC HOLDS THE NEGATIVE OF THE POWER, SO ADD HL,BC LEAVES THE CARRY AT 1 AS LONG AS THE NUMBER LASTS. SBC HL,BC THEN PUTS ONE BACK.
E IS 0 UNTIL A DIGIT HAS BEEN PRINTED, AND A 0 DIGIT IS PRINTED ONLY AFTER THAT. THE UNITS DIGIT IS ALWAYS PRINTED.
FOR A SIGNED NUMBER, PRINT - AND NEGATE IF BIT 15 IS SET, THEN CALL PUTDEC.
```

#### Hex in {IN 16}

`ASC2HEX` (00AD) turns one character into its value, with C = 1 if it is
not a hex digit (ASM 1964-1984). Shift the total left four bits for each
digit:

```asm
ASC2HEX equ 00ADh

; read hex digits at DE into HL; stops at the first other character,
; with DE pointing at it; A changes; past 4 digits the last 4 count
gethex: ld   hl,0
ghlp:   ld   a,(de)
        call ASC2HEX        ; C = 1: not a hex digit
        ret  c
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl          ; HL x 16, the low digit now 0
        or   l
        ld   l,a
        inc  de
        jr   ghlp
```

For typing at the console, the firmware's `GET_BYTE` and `GET_WORD` read
hex digits themselves, through `GET_CHAR`, so they echo when echo is on
(ASM 1963, 3247-3254; see Firmware › Entry points).

```panel
GETHEX READS HEX DIGITS AT DE INTO HL. IT STOPS AT THE FIRST OTHER CHARACTER, AND DE POINTS AT IT. A CHANGES. PAST 4 DIGITS, THE LAST 4 COUNT.
ASC2HEX AT 00AD TURNS ONE CHARACTER IN A INTO ITS VALUE, AND GIVES C=1 IF IT IS NOT A HEX DIGIT.
THE LOOP IS LD A,(DE), CALL 00AD, RET C, ADD HL,HL FOUR TIMES, OR L, LD L,A, INC DE. START FROM HL=0.
FOR TYPING AT THE CONSOLE, GET_BYTE AND GET_WORD IN THE ROM READ HEX DIGITS THEMSELVES THROUGH GET_CHAR, SO THEY ECHO IF ECHO IS ON.
```

#### Decimal in {IN 10}

```asm
; read decimal digits at DE into HL; stops at the first non-digit,
; with DE pointing at it and C = 0; C = 1 if it passed 65535
; changes A, BC
getdec: ld   hl,0
gdlp:   ld   a,(de)
        sub  '0'
        cp   10
        ret  nc             ; not 0-9 (codes below '0' wrap high too)
        ld   b,h
        ld   c,l
        add  hl,hl          ; x2
        ret  c
        add  hl,hl          ; x4
        ret  c
        add  hl,bc          ; x5
        ret  c
        add  hl,hl          ; x10
        ret  c
        ld   c,a
        ld   b,0
        add  hl,bc          ; + the digit
        ret  c
        inc  de
        jr   gdlp
```

`SUB '0'` then `CP 10` tests "is it a digit" in one compare, because
codes below `0` wrap round to large values.

```panel
GETDEC READS DECIMAL DIGITS AT DE INTO HL. IT STOPS AT THE FIRST CHARACTER THAT IS NOT A DIGIT, LEAVING DE POINTING AT IT AND C=0. C=1 MEANS THE NUMBER PASSED 65535. A AND BC CHANGE.
SUB '0' THEN CP 10 TESTS FOR A DIGIT IN ONE COMPARE, BECAUSE CODES BELOW '0' WRAP ROUND TO LARGE VALUES. NC MEANS IT IS NOT A DIGIT.
FOR EACH DIGIT, HL IS MULTIPLIED BY 10 THROUGH A COPY IN BC: ADD HL,HL TWICE, ADD HL,BC, ADD HL,HL. THEN THE DIGIT IS ADDED. A RET C AFTER EACH ADD CATCHES THE OVERFLOW.
```

### Reading a line {LINE}

The firmware's `LINE_INPUT` reads lines from an SD file, not the
console (ASM 5270-5278). For a typed line, read keys with `IN_CHAR` (0051),
which never echoes, and echo them yourself, so that backspace can rub
out a character:

```asm
IN_CHAR      equ 0051h
PUT_CHAR     equ 0045h
PUT_NEW_LINE equ 0080h

; read a line into the buffer at HL, which has room for B characters
; and the 0 after them; C = the count; ends at Enter; A, D, HL change
getln:  ld   c,0
glget:  call IN_CHAR        ; C flag = 1: nothing has come yet
        jr   c,glget
        cp   13
        jr   z,gldone
        cp   8
        jr   z,glback
        cp   7Fh
        jr   z,glback       ; Delete rubs out too
        cp   ' '
        jr   c,glget        ; other control codes are ignored
        ld   d,a
        ld   a,c
        cp   b
        jr   nc,glget       ; full: ignore the key
        ld   a,d
        ld   (hl),a
        inc  hl
        inc  c
        call PUT_CHAR       ; echo it
        jr   glget
glback: ld   a,c
        or   a
        jr   z,glget        ; nothing to rub out
        dec  hl
        dec  c
        ld   a,8
        call PUT_CHAR       ; back, space, back
        ld   a,' '
        call PUT_CHAR
        ld   a,8
        call PUT_CHAR
        jr   glget
gldone: ld   (hl),0
        jp   PUT_NEW_LINE
```

`IN_CHAR` keeps BC, DE and HL whichever port it reads (ASM 3307-3311,
3378-3380, 3464-3475, 3520-3542), and
`PUT_CHAR` keeps everything, so the count in C and the room in B are
safe across both.

```panel
GETLN READS A TYPED LINE INTO THE BUFFER AT HL, WHICH HAS ROOM FOR B CHARACTERS AND THE 0 AFTER THEM. IT ENDS AT ENTER, WHICH STORES THE 0 AND PRINTS A NEW LINE. C IS THE COUNT. A, D AND HL CHANGE.
IT READS BY IN_CHAR AT 0051, WHICH NEVER ECHOES AND RETURNS C=1 UNTIL SOMETHING HAS COME, AND ECHOES BY PUT_CHAR AT 0045. BOTH KEEP BC, DE AND HL, SO THE COUNT IN C AND THE ROOM IN B ARE SAFE.
BACKSPACE, 08, AND DELETE, 7F, RUB OUT A CHARACTER BY PRINTING BACKSPACE, SPACE, BACKSPACE. OTHER CONTROL CODES ARE IGNORED, AND SO ARE KEYS ONCE THE BUFFER IS FULL.
LINE_INPUT IN THE ROM IS NO USE FOR THIS, BECAUSE IT READS LINES FROM AN SD FILE, NOT THE CONSOLE.
```

## Blocks of memory {LDIR}

`LDIR`, `LDDR`, `CPIR` and their single-step forms move, fill and search
memory with HL, DE and BC as source, destination and count (see The Z80
CPU › Block transfer and search). The sub-topics show the usual uses
and their traps, chief of which is that a count of 0 means 65536.

```panel
LDIR, LDDR, CPIR AND THEIR SINGLE-STEP FORMS COPY, FILL AND SEARCH MEMORY, USING HL, DE AND BC AS SOURCE, DESTINATION AND COUNT. THE CHIEF TRAP IS THAT A COUNT OF 0 MEANS 65536.
```

### Copy {COPY}

```asm
; copy BC bytes from HL to DE
        ld   a,b
        or   c
        jr   z,cpyskp       ; BC = 0 would copy 64K
        ldir
cpyskp:
```

After `LDIR`, HL and DE point past the blocks and BC is 0. P/V is 0, and
the other flags are as they were except H and N.

```panel
LDIR COPIES BC BYTES FROM HL TO DE. BC=0 COPIES 64K, SO TEST FOR IT FIRST, AS BELOW. A CHANGES.
AFTER LDIR, HL AND DE POINT PAST THE BLOCKS AND BC IS 0. P/V IS 0, AND THE OTHER FLAGS ARE AS THEY WERE EXCEPT H AND N.
LD A,B
OR C
JR Z,SKIP
LDIR
```

### Overlap {LDDR}

`LDIR` copies upwards byte by byte, so if the destination starts inside
the source, it copies bytes it has already overwritten. Copy from the
top end down with `LDDR` in that case:

```asm
; copy BC bytes from HL to DE, correct even when they overlap; A changes
move:   ld   a,b
        or   c
        ret  z              ; nothing to copy
        push hl
        or   a
        sbc  hl,de          ; is the source below the destination?
        pop  hl
        jr   c,mvdown       ; yes: copy from the top down
        ldir
        ret
mvdown: dec  bc             ; point HL and DE at the last bytes
        add  hl,bc
        ex   de,hl
        add  hl,bc
        ex   de,hl
        inc  bc
        lddr
        ret
```

When the destination is below the source, `LDIR` is always safe, even
if they overlap.

```panel
LDIR COPIES UP FROM THE BOTTOM, BYTE BY BYTE, SO IF THE DESTINATION STARTS INSIDE THE SOURCE IT COPIES BYTES IT HAS ALREADY WRITTEN OVER. COPY FROM THE TOP END DOWN BY LDDR IN THAT CASE.
A COPY THAT IS CORRECT EVEN FOR BLOCKS THAT OVERLAP COMPARES HL WITH DE BY OR A AND SBC HL,DE, SAVING HL ROUND IT. IF THE SOURCE IS BELOW THE DESTINATION IT USES LDDR, OTHERWISE LDIR. A CHANGES.
FOR LDDR, HL AND DE MUST POINT AT THE LAST BYTES: DEC BC, ADD HL,BC, EX DE,HL, ADD HL,BC, EX DE,HL, INC BC, LDDR.
LDIR IS ALWAYS SAFE IF THE DESTINATION IS BELOW THE SOURCE, EVEN IF THEY OVERLAP.
```

### Fill {FILL}

Store the first byte, then let `LDIR` copy each byte into the one after
it:

```asm
; fill BC bytes from HL with A; changes A, BC, DE
fill:   ld   e,a            ; keep the value
        ld   a,b
        or   c
        ret  z              ; nothing to fill
        ld   (hl),e
        dec  bc
        ld   a,b
        or   c
        ret  z              ; one byte: done
        ld   d,h
        ld   e,l
        inc  de             ; DE = HL + 1
        ldir
        ret
```

For up to 256 zero bytes, the firmware's `CLEAR_BLOCK` (008C) takes HL
and a count in B, with B = 0 meaning 256 (ASM 1637-1640).

```panel
FILL STORES A IN BC BYTES FROM HL. IT CHANGES A, BC AND DE. IT STORES THE FIRST BYTE, THEN SETS DE=HL+1 AND LETS LDIR COPY EACH BYTE INTO THE ONE AFTER IT.
THE COUNT IS TESTED TWICE BY LD A,B THEN OR C. BC=0 FILLS NOTHING, AND FOR ONE BYTE THE LDIR IS SKIPPED, BECAUSE BC IS COUNTED DOWN BY ONE BEFORE IT.
CLEAR_BLOCK AT 008C IN THE ROM ZEROS UP TO 256 BYTES. IT TAKES HL AND A COUNT IN B, AND B=0 MEANS 256.
```

### Search {FIND}

```asm
; look for A in the BC bytes from HL
; Z = 1 and HL at the byte if found; Z = 0 if not
find:   cpir
        ret  nz             ; not found
        dec  hl             ; CPIR stops one past the match
        ret
```

`CPIR` sets Z when it finds the byte, even if that byte is the last one
and BC has run out, so test Z, not BC. P/V = 0 means BC reached 0.

```panel
CPIR LOOKS FOR A IN THE BC BYTES FROM HL. Z=1 MEANS FOUND, AND HL IS THEN ONE PAST THE BYTE, SO FOLLOW IT BY DEC HL. Z=0 MEANS NOT FOUND.
TEST Z, NOT BC. CPIR SETS Z IF IT FINDS THE BYTE EVEN IF THAT BYTE IS THE LAST ONE AND BC HAS RUN OUT. P/V=0 MEANS BC REACHED 0.
CPIR
RET NZ
DEC HL
RET
```

### Compare {CP}

`CPI` compares A with (HL), steps HL and counts BC down, and sets P/V
while BC is not yet 0:

```asm
; compare BC bytes (at least 1) at HL with those at DE; A changes
; Z = 1 if all the same; else HL and DE are just past the first difference
bcmp:   ld   a,(de)
        inc  de
        cpi
        ret  nz             ; they differ
        jp   pe,bcmp        ; P/V = 1: more to do
        ret                 ; all the same, Z = 1
```

`CPI` leaves the carry alone, so it tells you whether the blocks differ
but not which is larger; for that, step back one and compare again:
`dec hl` / `dec de` / `ld a,(de)` / `cp (hl)`.

```panel
BCMP COMPARES BC BYTES, AT LEAST 1, AT HL AND AT DE, AND CHANGES A. Z=1 IF ALL ARE THE SAME. IF NOT, HL AND DE ARE JUST PAST THE FIRST DIFFERENCE. CPI COMPARES A TO (HL), STEPS HL, COUNTS BC DOWN, AND SETS P/V UNTIL BC IS 0, SO JP PE GOES ROUND AGAIN.
CPI LEAVES THE CARRY ALONE, SO IT DOES NOT SAY WHICH BLOCK IS LARGER. FOR THAT, STEP BACK ONE AND COMPARE AGAIN: DEC HL, DEC DE, LD A,(DE), CP (HL).
LD A,(DE)
INC DE
CPI
RET NZ
JP PE,TOP
RET
```

### Speed {SPEED}

| Method | T per byte | At 4 MHz |
|---|---|---|
| `LDIR` | 21 (16 for the last) | 5.25 µs, about 190K a second |
| `LDI` repeated in line | 16 | 4 µs |
| `ld a,(hl)` / `ld (de),a` / `inc hl` / `inc de` / `djnz` | 39 | 9.75 µs |

Unrolling `LDI` eight or sixteen times inside a loop saves about a
fifth of the time of `LDIR`, at the cost of space. The interrupt can
come between any two bytes of an `LDIR`; it finishes the copy after it.
Every routine here loses about a tenth of its speed to the
timer interrupt (see Timing › Interrupt cost).

```panel
LDIR TAKES 21T A BYTE, AND 16T FOR THE LAST. THAT IS 5250 NS A BYTE AT 4 MHZ, ABOUT 190K A SECOND.
LDI REPEATED IN LINE TAKES 16T A BYTE, WHICH IS 4 US. EIGHT OR SIXTEEN LDI IN A ROW INSIDE A LOOP SAVE ABOUT A FIFTH OF THE TIME OF LDIR, AT THE COST OF SPACE.
A LOOP OF LD A,(HL), LD (DE),A, INC HL, INC DE, DJNZ TAKES 39T A BYTE, WHICH IS 9750 NS.
THE INTERRUPT CAN COME BETWEEN ANY TWO BYTES OF AN LDIR, WHICH FINISHES THE COPY AFTER IT. EVERY ROUTINE HERE LOSES ABOUT A TENTH OF ITS SPEED TO THE TIMER INTERRUPT.
```

## Input and output {IO}

The card's I/O is the front panel's port 40, the SIO board's latch at
C0-C7 and its serial chip at C8-CF (see The machine › I/O ports). The
firmware drives most of it from its interrupt, so a program shares the
hardware with it. This topic is about doing that safely.

```panel
THE INPUT AND OUTPUT OF THE CARD IS PORT 40 ON THE FRONT PANEL, THE LATCH OF THE SIO BOARD AT C0-C7 AND ITS SERIAL CHIP AT C8-CF. THE ROM DRIVES MOST OF IT FROM ITS INTERRUPT, SO A PROGRAM SHARES THE HARDWARE. THESE PAGES ARE ABOUT DOING THAT SAFELY.
```

### Port instructions {PORTS}

| Form | Address lines | Flags |
|---|---|---|
| `IN A,(n)` | A0-A7 = n, A8-A15 = A | none |
| `IN r,(C)` | A0-A7 = C, A8-A15 = B | S, Z, P/V from the byte |
| `OUT (n),A` | A0-A7 = n, A8-A15 = A | none |
| `OUT (C),r` | A0-A7 = C, A8-A15 = B | none |

The card decodes only A5-A7 for port 40, so every port from 40 to 5F
reaches it (ASM 246-247). Use 40.

`IN r,(C)` sets the flags from the byte read, which saves a test:

```asm
        ld   c,0CDh         ; the ACE's line status
        in   a,(c)          ; Z, S, P/V set from the byte
```

```panel
IN A,(N) AND OUT (N),A PUT N ON ADDRESS LINES A0-A7 AND A ON A8-A15. IN R,(C) AND OUT (C),R PUT C ON A0-A7 AND B ON A8-A15.
IN R,(C) SETS S, Z AND P/V FROM THE BYTE READ, WHICH SAVES A TEST. THE OTHER THREE FORMS CHANGE NO FLAGS.
ON THIS CARD ONLY A5-A7 ARE DECODED FOR PORT 40, SO EVERY PORT FROM 40 TO 5F REACHES IT. USE 40.
```

### Port 40 {PORT40}

Port 40 is the display's segments, the bit-banged serial output and the
keypad's inputs at once (ASM 249-271).

```panel
PORT 40 IS THE SEGMENTS OF THE DISPLAY, THE BIT-BANGED SERIAL OUTPUT AND THE INPUTS OF THE KEYPAD ALL AT ONCE.
```

#### Writing {OUT}

Writing it steps the column
counter on and clears the timer's interrupt request (ASM 250), and the
byte lights the column the counter has stepped to. The source does not
say that last part in words; it is how the firmware's scan works, since
it always prepares the byte for the column after the one it reads
(ASM 3982-3989, 7332-7333). Bit 7 of every byte written is the serial
line; a 0 there sends a start bit, and garbles anything the firmware is
sending (ASM 258).

So while the firmware's interrupt runs, leave port 40 alone and write
the display buffer instead (see Display buffer); the firmware resyncs
its scan at every tic (ASM 3981-3988).

A program that turns interrupts off and runs the display itself writes
one column at a time, each with bit 7 set, about once a millisecond.

```panel
WRITING PORT 40 STEPS THE COLUMN COUNTER ON AND CLEARS THE INTERRUPT REQUEST OF THE TIMER. THE BYTE LIGHTS THE COLUMN THE COUNTER HAS STEPPED TO.
BIT 7 OF EVERY BYTE WRITTEN IS THE SERIAL LINE. A 0 THERE SENDS A START BIT AND GARBLES ANYTHING THE ROM IS SENDING, SO KEEP BIT 7 AT 1.
IF THE INTERRUPT OF THE ROM IS RUNNING, LEAVE PORT 40 ALONE AND WRITE THE DISPLAY BUFFER INSTEAD. THE ROM RESYNCS ITS SCAN AT EVERY TIC.
A PROGRAM THAT TURNS INTERRUPTS OFF AND RUNS THE DISPLAY ITSELF WRITES ONE COLUMN AT A TIME, EACH WITH BIT 7 SET, ABOUT ONCE A MILLISECOND.
```

#### Reading {IN}

Reading port 40 does not disturb the scan; the interrupt reads it
itself to resync (ASM 3981-3984). Bits 0-2 give the column being driven, bit
3 goes low for a key 0-7 in that column, bit 4 for 8-E, bit 5 high for F,
bit 6 is the timer and bit 7 the serial input (ASM 260-271). The
keypad monitor's scan already does this, so `IC_KEY` is the easier way
(see Using the firmware › Keypad).

```panel
READING PORT 40 DOES NOT DISTURB THE SCAN. THE INTERRUPT READS IT ITSELF TO RESYNC. THE SCAN OF THE KEYPAD MONITOR ALREADY READS THE KEYS THIS WAY, SO IC_KEY IS THE EASIER WAY.
BITS 0-2 COLUMN DRIVEN
BIT 3 LOW FOR KEY 0-7
BIT 4 LOW FOR KEY 8-E
BIT 5 HIGH FOR KEY F
BIT 6 TIMER
BIT 7 SERIAL INPUT
```

### Display buffer {LEDBUF}

The firmware's interrupt copies FFE0-FFE7 to the display, one byte per
column per tic: FFE0-FFE6 are d1-d7, left to right, and FFE7 is the
annunciator lights (ASM 7355-7364). Each byte is a segment pattern, with
bit 7 set because it also carries the serial line:

| Bit | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|---|
| Segment | TXD, keep 1 | C | G | A | B | F | E | D |

(ASM 251-258.) For example 0 is DFh, `-` is A0h and a blank is 80h. The
whole font is in Tables › Seven-segment font. Take the display from the
keypad monitor first with `LED_UPDATE` and A = 0, or it will write over
yours (see Using the firmware › Display).

```asm
LED_UPDATE equ 00BCh

; show seven dashes
dashes: xor  a
        call LED_UPDATE     ; the program keeps the display
        ld   hl,0FFE0h
        ld   b,7
dshlp:  ld   (hl),0A0h      ; segment G, bit 7 set
        inc  hl
        djnz dshlp
        ret
```

```panel
FFE0-FFE7 IS THE DISPLAY BUFFER. THE INTERRUPT COPIES IT TO THE DISPLAY, ONE BYTE PER COLUMN PER TIC. FFE0-FFE6 ARE D1-D7, LEFT TO RIGHT, AND FFE7 IS THE ANNUNCIATOR LIGHTS.
EACH BYTE IS A SEGMENT PATTERN. BIT 7 MUST BE 1 BECAUSE IT ALSO CARRIES THE SERIAL LINE. BITS 6 DOWN TO 0 ARE SEGMENTS C, G, A, B, F, E AND D.
FIRST TAKE THE DISPLAY FROM THE KEYPAD MONITOR BY CALLING LED_UPDATE AT 00BC WITH A=0, OR IT WRITES OVER YOURS.
DF DIGIT 0
A0 DASH
80 BLANK
```

### Latch {LATCH}

The SIO board has an eight-bit latch where each bit has its own port:
`OUT (C0+n),A` sets bit n to bit 0 of A (ASM 273-283, 324-334).

| Port | Bit |
|---|---|
| C0 | SD clock |
| C1 | 0-7FFF reads: 0 EPROM, 1 RAM |
| C2, C3 | not used by the firmware |
| C4 | SD card select |
| C5 | SD data out |
| C6 | green LED; the SD routines also write it (ASM 6415, 6600) |
| C7 | 1 resets the ACE |

Leave C0, C4 and C5 to the firmware's SD routines, and C7 alone unless
you mean to reset the serial chip. C1 has its own rules (see EPROM or
RAM).

```asm
        ld   a,1
        out  (0C6h),a       ; green LED line to 1
        xor  a
        out  (0C6h),a       ; and back to 0
```

```panel
THE SIO BOARD HAS AN 8 BIT LATCH IN WHICH EACH BIT HAS ITS OWN PORT. OUT (C0+N),A SETS BIT N TO BIT 0 OF A. LEAVE C0, C4 AND C5 TO THE SD ROUTINES OF THE ROM, WHICH ALSO WRITE C6, AND LEAVE C7 ALONE UNLESS YOU MEAN TO RESET THE SERIAL CHIP. C1 HAS ITS OWN RULES.
C0 SD CLOCK
C1 0 EPROM, 1 RAM
C2 C3 NOT USED BY ROM
C4 SD CARD SELECT
C5 SD DATA OUT
C6 GREEN LED
C7 1 RESETS THE ACE
```

### The ACE {ACE}

The SIO board's 8250-type serial chip is at C8-CF; the line status at CD
has bit 0 set when a byte has come and bit 5 set when it can take one
to send (ASM 319-321, 336-343). The firmware polls it rather than using
its interrupt (ASM 3458-3490), so a program can poll it too:

```asm
ACE_DATA   equ 0C8h
ACE_STATUS equ 0CDh

; send A on the ACE; A is kept, the flags change
acetx:  push af
actxw:  in   a,(ACE_STATUS)
        and  20h            ; room to send?
        jr   z,actxw
        pop  af
        out  (ACE_DATA),a
        ret

; C = 1 if nothing has come; else C = 0 and A = the byte
acerx:  in   a,(ACE_STATUS)
        rra                 ; bit 0, data ready, into carry
        ccf                 ; carry = 1 when there is nothing
        ret  c
        in   a,(ACE_DATA)   ; IN A,(n) leaves the carry at 0
        ret
```

Only do this when the board is fitted: bit 1 of `HW_LIST` (FF95) says so
(ASM 531-539, 7292). The firmware's console routines do the same polling
and also follow the port chosen by `SET_IO`, so they are usually the
better choice.

```panel
THE ACE, THE 8250 TYPE SERIAL CHIP OF THE SIO BOARD, IS AT C8-CF. THE ROM POLLS IT AND DOES NOT USE ITS INTERRUPT, SO A PROGRAM CAN POLL IT TOO.
TO SEND A, LOOP ON IN A,(CD) THEN AND 20 UNTIL THE RESULT IS NOT 0, THEN OUT (C8),A. SAVE A ROUND THE LOOP BY PUSH AF AND POP AF.
TO RECEIVE, IN A,(CD) THEN RRA PUTS THE DATA READY BIT IN THE CARRY. IF IT IS SET, IN A,(C8) READS THE BYTE.
ONLY DO THIS IF THE BOARD IS FITTED, WHICH BIT 1 OF HW_LIST AT FF95 SAYS. THE CONSOLE ROUTINES OF THE ROM DO THE SAME POLLING AND FOLLOW THE PORT CHOSEN BY SET_IO, SO THEY ARE USUALLY THE BETTER CHOICE.
C8 DATA
CD LINE STATUS
CD BIT 0 A BYTE HAS COME
CD BIT 5 ROOM TO SEND
```

### EPROM or RAM {SELECT}

Port C1 decides what reads from 0000-7FFF see: 0 the EPROM, 1 the RAM
bank. Writes to 0000-7FFF go to the RAM either way (ASM 231-241; see The
machine › Memory map). Two rules follow:

- Code that switches must run in 8000-FFFF, with its stack there too.
- Store the new value in `RRSTATE` (FFD9) before writing the port. The
  interrupt handler selects the EPROM on entry and, on its way out,
  writes `RRSTATE` back to port C1 (ASM 6988-7001, 7345). If you only
  write the port, the next interrupt undoes it.

```asm
RRSTATE equ 0FFD9h
RAMROM  equ 0C1h

; select the EPROM at 0000-7FFF; A = 0 after
romin:  xor  a
        ld   (RRSTATE),a
        out  (RAMROM),a
        ret

; select the RAM bank at 0000-7FFF; A = 1 after
ramin:  ld   a,1
        ld   (RRSTATE),a
        out  (RAMROM),a
        ret
```

With RAM selected, the firmware's entry table is not at 0040-00FF, so
calls into it need the EPROM put back around them, which is what CP/M's
`ROM_SUB` does (see Using the firmware › From CP/M). Because writes
always reach the RAM, `ldir` from 0000 to 0000 copies the EPROM's bytes
into the RAM beneath it; the S command copies the interrupt entry at
0038 that way (ASM 5045-5048).

```panel
PORT C1 DECIDES WHAT READS FROM 0000-7FFF SEE: 0 IS THE EPROM AND 1 IS THE RAM BANK. WRITES TO 0000-7FFF GO TO THE RAM EITHER WAY.
RRSTATE AT FFD9 MUST BE GIVEN THE NEW VALUE BEFORE THE PORT IS WRITTEN: LD (FFD9),A THEN OUT (C1),A. THE INTERRUPT HANDLER WRITES RRSTATE BACK TO PORT C1 ON ITS WAY OUT, SO IF YOU ONLY WRITE THE PORT THE NEXT INTERRUPT UNDOES IT.
CODE THAT SWITCHES MUST RUN IN 8000-FFFF, AND ITS STACK MUST BE THERE TOO.
RAM SELECTED MEANS THE ENTRY TABLE OF THE ROM IS NOT AT 0040-00FF, SO CALLS INTO IT NEED THE EPROM PUT BACK ROUND THEM, AS ROM_SUB OF CP/M DOES.
BECAUSE WRITES ALWAYS REACH THE RAM, LDIR FROM 0000 TO 0000 COPIES THE BYTES OF THE EPROM INTO THE RAM BENEATH IT.
```

## Timing {DELAY}

The card runs at 4 MHz, 250 ns per T-state (ASM 67). Software delays
count T-states; longer waits use the firmware's 1.024 ms tic. Either
way, the timer interrupt takes its share of the time.

```panel
THE CARD RUNS AT 4 MHZ, SO ONE T-STATE IS 250 NS. SOFTWARE DELAYS COUNT T-STATES, AND LONGER DELAYS USE THE TIC OF THE ROM, WHICH IS 1024 US. EITHER WAY, THE TIMER INTERRUPT TAKES ITS SHARE OF THE TIME.
```

### T-states {TSTATE}

| Instruction | T |
|---|---|
| `NOP`, `LD r,r`, `INC r`, `OR r` | 4 |
| `LD r,n`, `LD r,(HL)` | 7 |
| `INC rr`, `DEC rr` | 6 |
| `LD rr,nn`, `JP nn`, `RET`, `POP` | 10 |
| `ADD HL,rr`, `PUSH`, `IN A,(n)`, `OUT (n),A` | 11 |
| `JR e` taken / not | 12 / 7 |
| `DJNZ` taken / not | 13 / 8 |
| `ADC HL,rr`, `SBC HL,rr` | 15 |
| `LDI`, `CPI` | 16 |
| `CALL nn` | 17 |
| `EX (SP),HL` | 19 |
| `LDIR` per byte / last | 21 / 16 |

`CALL` plus `RET` is 27 T, so a routine call costs about 7 µs before it
does anything. The full list is in Tables (the opcode pages).

```panel
CALL PLUS RET IS 27T, SO CALLING A ROUTINE COSTS ABOUT 7 US BEFORE IT DOES ANYTHING. THE TIMES OF THE MOST COMMON INSTRUCTIONS ARE BELOW, AND THE FULL LIST IS IN THE OPCODE PAGES OF TABLES.
JR TAKES 12T IF TAKEN AND 7T IF NOT, AND DJNZ 13T AND 8T. ADC HL,RR AND SBC HL,RR TAKE 15T, LDI AND CPI 16T, EX (SP),HL 19T, AND LDIR 21T A BYTE AND 16T FOR THE LAST.
NOP, LD R,R, INC R, OR R 4T
INC RR, DEC RR 6T
LD R,N, LD R,(HL) 7T
LD RR,NN, JP NN, RET, POP 10T
ADD HL,RR, PUSH, IN, OUT 11T
CALL NN 17T
```

### DJNZ loops {DJNZ}

```asm
; wait 13 * B + 2 T (B = 0 counts 256)
        ld   b,100          ; 7
dwait:  djnz dwait          ; 13 per pass, 8 for the last
```

With B = 100 that is 1302 T, 325.5 µs. B = 0 gives 256 passes, 3330 T
(0.83 ms), the longest a single `DJNZ` can wait.

Inside a loop doing real work, `DJNZ` costs 13 T against 16 for
`DEC B` / `JR NZ`, and is a byte shorter.

```panel
LD B,N THEN A DJNZ TO ITSELF WAITS 13 TIMES B PLUS 2 T-STATES. B=100 GIVES 1302T, ABOUT 325 US. B=0 COUNTS 256 PASSES AND GIVES 3330T, ABOUT 830 US, THE LONGEST A SINGLE DJNZ CAN TAKE.
INSIDE A LOOP DOING REAL JOBS, DJNZ COSTS 13T AGAINST 16T FOR DEC B THEN JR NZ, AND IS A BYTE SHORTER.
```

### Longer loops {LONG}

A 16-bit count:

```asm
; wait about 26 * BC T; changes A, BC (BC = 0 waits 65536 passes)
wbc:    dec  bc             ; 6
        ld   a,b            ; 4
        or   c              ; 4
        jr   nz,wbc         ; 12, 7 for the last
        ret
```

Each pass is 26 T, 6.5 µs. `ld bc,153` / `call wbc` waits 4010 T in
all, a millisecond, before the interrupt's share. A count of 0 waits
about 0.43 s.

For longer still, nest a loop inside another. The firmware's `DELAY_C`
nests a `DJNZ` inside a `DJNZ` that shares B, so the inner loop runs
256, 255, ... 1 times, about 33000 passes in all (ASM 2117-2128).

```panel
A 16 BIT COUNT IN BC GIVES A LONGER DELAY: THE LOOP BELOW TAKES 26T, OR 6500 NS, A PASS. IT CHANGES A AND BC. BC=0 RUNS 65536 PASSES, ABOUT 430 MS.
LD BC,153 THEN A CALL TO THE LOOP TAKES 4010T IN ALL, A MILLISECOND, BEFORE THE SHARE OF THE INTERRUPT.
FOR LONGER STILL, NEST ONE LOOP INSIDE ANOTHER. DELAY_C IN THE ROM NESTS A DJNZ INSIDE A DJNZ THAT SHARES B, SO THE INNER LOOP RUNS 256, 255 AND SO ON DOWN TO 1 TIMES, ABOUT 33000 PASSES IN ALL.
DEC BC
LD A,B
OR C
JR NZ,TOP
RET
```

### Interrupt cost {ISR}

The front panel's timer interrupts every 4096 T, 1.024 ms (ASM
4646-4648). The handler scans the display and keypad, counts the tic
and runs any user hook. Its own comments put the average at about 515 T
per interrupt while a register is being shown, 13% of the CPU
(ASM 3810-3816); with the display left to your program it is less.
Expect a counted delay to run about a tenth longer than its T-states
say.

For exact timing, turn interrupts off with `DI`. While they are off:

- the display stops scanning, leaving one column lit;
- the keypad is not read, and F-E cannot break in;
- `TicCounter` stops, and `DELAY_A` would wait for ever;
- bytes arriving on the bit-banged serial port are lost, since its
  receiver runs from the interrupt (ASM 382-393).

Keep `DI` stretches short, and `EI` again as soon as you can.

```panel
THE TIMER OF THE FRONT PANEL INTERRUPTS EVERY 4096T, WHICH IS 1024 US. THE HANDLER SCANS THE DISPLAY AND KEYPAD, COUNTS THE TIC AND RUNS ANY USER HOOK.
THE HANDLER TAKES ABOUT 515T ON AVERAGE IF A REGISTER IS BEING SHOWN, WHICH IS 13 PERCENT OF THE CPU, AND LESS IF THE DISPLAY IS LEFT TO YOUR PROGRAM. EXPECT A COUNTED DELAY TO RUN ABOUT A TENTH LONGER THAN ITS T-STATES SAY.
DI GIVES EXACT TIMING, BUT UNTIL EI THE DISPLAY STOPS SCANNING AND LEAVES ONE COLUMN LIT, THE KEYPAD IS NOT READ, AND F-E CANNOT BREAK IN.
TICCOUNTER ALSO STOPS WHILE INTERRUPTS ARE OFF, SO DELAY_A NEVER RETURNS, AND BYTES ARRIVING ON THE BIT-BANGED SERIAL PORT ARE LOST. KEEP DI STRETCHES SHORT, AND EI AGAIN AS SOON AS YOU CAN.
```

### Firmware delays {SYS}

| Addr | Name | Waits | Needs |
|---|---|---|---|
| 0060 | DELAY_C | C × about 0.11 s by counting; C = 0 is 256 | nothing; BC and A kept (ASM 2117-2128) |
| 0063 | DELAY_A | A tics of 1.024 ms (A = 1-255; 0 returns at once) | the timer interrupt running; HL kept (ASM 2129-2140) |

`DELAY_A` waits until the low byte of the tic counter has moved on by A,
so the first tic can come at any moment and the wait is between A - 1
and A tics. Without the front panel, or with interrupts off, it never
returns. `DELAY_C` is a counted loop, so it works anywhere but runs a
little long while the interrupt is busy.

```asm
DELAY_C equ 0060h
DELAY_A equ 0063h

        ld   c,5
        call DELAY_C        ; about half a second
        ld   a,100
        call DELAY_A        ; 99-100 tics, about 0.1 s
```

```panel
DELAY_C AT 0060 TAKES C TIMES ABOUT 110 MS BY COUNTING, AND C=0 IS 256. IT NEEDS NOTHING AND KEEPS BC AND A. IT RUNS A LITTLE LONG IF THE INTERRUPT IS BUSY.
DELAY_A AT 0063 TAKES A TICS OF 1024 US, FOR A FROM 1 TO 255. A=0 RETURNS AT ONCE. HL IS KEPT. THE FIRST TIC CAN COME AT ANY MOMENT, SO THE DELAY IS BETWEEN A-1 AND A TICS.
DELAY_A NEEDS THE TIMER INTERRUPT RUNNING. IF THE FRONT PANEL IS NOT FITTED, OR INTERRUPTS ARE OFF, IT NEVER RETURNS.
AS AN EXAMPLE, C=5 AND DELAY_C TAKES ABOUT HALF A SECOND, AND A=100 AND DELAY_A TAKES 99 TO 100 TICS, ABOUT 100 MS.
```

### Tic counter {TIC}

`TicCounter` at FFF0-FFF1 is a 16-bit count the timer interrupt adds
one to each 1.024 ms (ASM 3971-3974, 7375). It wraps every 67 seconds.
`LD HL,(nn)` reads both bytes in one instruction, and an interrupt
cannot come in the middle of one, so the value is never torn.

Measure an interval by subtracting two readings. The subtraction is
right across a wrap, as long as the interval is under 67 s:

```asm
TICS equ 0FFF0h

        ld   hl,(TICS)
        ld   (t0),hl        ; the start
        ; ... the work being timed ...
        ld   hl,(TICS)
        ld   de,(t0)
        or   a
        sbc  hl,de          ; HL = tics since the start
t0:     dw   0
```

It counts only with the front panel fitted and interrupts on (MAN p.4).

```panel
TICCOUNTER AT FFF0-FFF1 IS A 16 BIT COUNT TO WHICH THE TIMER INTERRUPT ADDS ONE EVERY 1024 US. IT WRAPS EVERY 67 SECONDS. IT COUNTS ONLY IF THE FRONT PANEL IS FITTED AND INTERRUPTS ARE ON.
LD HL,(FFF0) READS BOTH BYTES IN ONE INSTRUCTION, AND AN INTERRUPT CANNOT COME IN THE MIDDLE OF ONE, SO THE VALUE IS NEVER TORN.
TO TIME AN INTERVAL, SUBTRACT TWO READINGS: SAVE THE FIRST, THEN LATER LD HL,(FFF0), LOAD DE FROM THE SAVED ONE, OR A, SBC HL,DE. THE SUBTRACTION IS RIGHT ACROSS A WRAP, AS LONG AS THE INTERVAL IS UNDER 67 S.
```

### Time-outs {T OUT}

To wait for something with a limit, work out the tic count to give up
at and compare the signed difference, which keeps working across a
wrap for limits up to 33 s:

```asm
TICS   equ 0FFF0h
IC_KEY equ 00B9h

; wait up to 2 s for a key; Z = 0 and A = the key, or Z = 1 if none
; (the program must have the keypad, see Using the firmware › Keypad)
keywt:  ld   hl,(TICS)
        ld   de,1953        ; 2 s in tics of 1.024 ms
        add  hl,de
        ex   de,hl          ; DE = the tic count to give up at
kwlp:   call IC_KEY         ; keeps DE and HL
        ret  nz             ; a key
        ld   hl,(TICS)
        or   a
        sbc  hl,de          ; now - deadline: negative until it passes
        jp   m,kwlp
        xor  a              ; Z = 1: no key
        ret
```

For a serial character, the firmware's `TIMED_GETCHAR` (0054) takes the
limit in A and returns C = 1 if it ran out; it keeps BC and DE (ASM
3346-3367). Its comment calls A half-seconds, but the code polls 15 ×
256 times per count, and a poll takes 164 T on the ACE, 204 T on the
bit-banged port and about 290 T on both (ASM 3306, 3355-3363). So one
count is about 0.16 s, 0.2 s or 0.28 s, a little more with the
interrupt's share, not half a second. The firmware itself passes 117
for a time-out its comment calls 20 seconds (ASM 2194).

```panel
TO GIVE UP AFTER A LIMIT, ADD THE LIMIT TO THE TIC COUNT TO GET THE COUNT TO GIVE UP AT. IN THE LOOP, SUBTRACT THAT FROM THE TIC COUNT BY OR A AND SBC HL,DE, AND GO ROUND BY JP M AS LONG AS THE RESULT IS NEGATIVE.
THE SIGNED DIFFERENCE KEEPS THE TEST RIGHT ACROSS A WRAP, FOR LIMITS UP TO 33 S. A LIMIT OF 2 S IS 1953 TICS OF 1024 US. IC_KEY KEEPS DE AND HL, SO IT CAN BE POLLED INSIDE SUCH A LOOP.
TIMED_GETCHAR AT 0054 GETS A SERIAL CHARACTER, TAKING THE LIMIT IN A, AND RETURNS C=1 IF IT RAN OUT. IT KEEPS BC AND DE.
ONE COUNT IN A IS NOT HALF A SECOND, WHATEVER THE COMMENT SAYS. IT IS ABOUT 160 MS ON THE ACE, 200 MS ON THE BIT-BANGED PORT AND 280 MS ON BOTH, A LITTLE MORE ONCE THE INTERRUPT HAS ITS SHARE.
```

## Using the firmware {CALLS}

The v1.5 EPROM's entry table lets a program use the console, the
display, the keypad, the SD card and some arithmetic without carrying
its own code for them. Firmware › Entry points lists every routine with
its registers; this topic is about using them well.

```panel
THE ENTRY TABLE OF THE V15 EPROM LETS A PROGRAM USE THE CONSOLE, THE DISPLAY, THE KEYPAD, THE SD CARD AND SOME ARITHMETIC AND CARRY NO CODE OF ITS OWN FOR THEM. THE ENTRY POINTS PAGES LIST EVERY ROUTINE AND ITS REGISTERS. THESE PAGES ARE ABOUT USING THEM.
```

### Calling {CALL}

Give each routine a name with `equ`, then `call` it. Four things must
hold:

- the EPROM is selected at 0000-7FFF, which it is after G but not after
  an SD load (see Starting a program › Loading from SD);
- the stack and any buffer you pass are in 8000-FFFF;
- interrupts are on for anything that waits on the tic counter or the
  bit-banged serial port;
- you assume AF and HL change unless the entry table says not.

```asm
PUT_CHAR equ 0045h
PRINT    equ 0057h
PUT_HL   equ 007Ah

        ld   hl,1234h
        call PUT_HL         ; prints 1234; A changes
        ld   a,13
        call PUT_CHAR       ; PUT_CHAR keeps every register
```

The addresses are fixed for v1.5 and v1.5.1 (LST 9683-9749;
JR 7467-7534). Call through the table only: the routines behind it move between builds.

```panel
GIVE EACH ROM ROUTINE A NAME BY EQU, THEN CALL IT. CALL THROUGH THE ENTRY TABLE ONLY. ITS ADDRESSES ARE FIXED FOR V15 AND V151, BUT THE ROUTINES BEHIND IT CHANGE PLACE FROM BUILD TO BUILD.
THE EPROM MUST BE SELECTED AT 0000-7FFF. IT IS AFTER G, BUT NOT AFTER AN SD LOAD. THE STACK AND ANY BUFFER YOU PASS MUST BE IN 8000-FFFF.
INTERRUPTS MUST BE ON FOR ANYTHING THAT DEPENDS ON THE TIC COUNTER OR THE BIT-BANGED SERIAL PORT.
ASSUME AF AND HL CHANGE UNLESS THE ENTRY TABLE SAYS NOT. PUT_HL AT 007A CHANGES A, FOR EXAMPLE, BUT PUT_CHAR AT 0045 KEEPS EVERY REGISTER.
```

### Console {SERIAL}

The console is whichever serial port `SET_IO` chose at start-up or the
terminal's 1, 2 or 3 key chose since: the bit-banged one, the ACE, or
both (ASM 615-618, 1062-1074; see The machine › Serial). `SET_IO`'s
table has a fourth choice, the display and keypad, but asking for it
with C = 4 always fails, because the code clears C before it tests for
4 (ASM 3180-3195). The main calls are `PUT_CHAR` (0045), `PRINT`
(0057), `GET_CHAR` (004B, waits), `IN_CHAR` (0051, does not wait) and
`PUT_NEW_LINE` (0080).

```asm
PRINT    equ 0057h
GET_CHAR equ 004Bh
TO_UPPER equ 00B3h

; ask a yes/no question; Z = 1 if the answer was Y
askyn:  ld   hl,askq
        call PRINT
        call GET_CHAR       ; waits; echoes if echo is on
        call TO_UPPER
        cp   'Y'
        ret
askq:   db   "Go on (Y/N)? ",0
```

When echo is on, `GET_CHAR` echoes what it reads except codes below
space; its test is the sign of A - 20h, so codes A0-FF are not echoed
either, while Delete (7F) is (ASM 3247-3254). `SET_ECHO` (005D) with
A = 0 turns echo off. To poll without waiting, call `IN_CHAR`: C = 1
means nothing has come.

```panel
THE CONSOLE IS THE SERIAL PORT THAT SET_IO CHOSE AT START, OR THAT THE 1, 2 OR 3 KEY OF THE TERMINAL HAS CHOSEN SINCE: THE BIT-BANGED ONE, THE ACE, OR BOTH. ASKING SET_IO FOR THE DISPLAY AND KEYPAD BY C=4 ALWAYS FAILS.
GET_CHAR DOES NOT RETURN UNTIL A CHARACTER COMES. IF ECHO IS ON IT ECHOES EACH ONE, EXCEPT CODES BELOW SPACE AND CODES A0-FF. DELETE, 7F, IS ECHOED. SET_ECHO AT 005D, GIVEN A=0, TURNS ECHO OFF.
IN_CHAR POLLS AND RETURNS AT ONCE. C=1 MEANS NOTHING HAS COME.
0045 PUT_CHAR
0057 PRINT
004B GET_CHAR
0051 IN_CHAR
0080 PUT_NEW_LINE
```

### Display {LED}

`LED_UPDATE` (00BC) with A = 0 takes the display and keypad from the
keypad monitor; the display then shows only what your program writes.
It changes HL (ASM 6924-6929). With A = n instead, the monitor takes
them back after about n keypad scans of 29 ms each (ASM 4223-4236);
A = 1 hands them back within one scan.

Then use the cursor routines: `LED_CLEAR`, `LED_HOME`, `LED_SET_POS`,
`LED_PUT_CHAR` (character in C), `LED_PRINT` (string at HL) and
`LED_PUT_BYTE`. The cursor covers all eight bytes FFE0-FFE7, so an
eighth character lands on the annunciator lights; keep text to seven
characters, or home the cursor (ASM 3408-3437). `LED_PUT_CHAR` changes
A, B and HL, and clears bit 7 of C.

`LED_CLEAR` (00D4) loads 0Ch into A and calls the code behind
`LED_PUT_CHAR`, but that code takes its character from C, so
`LED_CLEAR` does whatever C asks for. Load C with 0Ch first; it then
blanks all eight bytes, the annunciators too, and homes the cursor
(ASM 3399-3405, 3409-3410, 3422-3430).

`LED_LEFT` (00DA) is broken in v1.5 and v1.5.1: it swaps d6 and d7,
blanks the annunciator byte FFE7 and writes over the keypad's state at
FFE8-FFEA (ASM 6955-6968). Do it yourself with `LDIR`:

```asm
LED_SET_POS  equ 00C2h
LED_PUT_CHAR equ 00C8h
DELAY_C      equ 0060h

; move d2-d7 one place left and blank d7; changes A, BC, DE, HL
ledlft: ld   hl,0FFE1h
        ld   de,0FFE0h
        ld   bc,6
        ldir
        ld   a,80h
        ld   (de),a         ; DE is FFE6, d7, after the LDIR
        ret

; scroll the zero-ended text at HL across the display, right to left
ticker: ld   a,(hl)
        or   a
        ret  z
        push hl
        call ledlft
        ld   a,6
        call LED_SET_POS    ; cursor to d7
        pop  hl
        ld   c,(hl)
        push hl
        call LED_PUT_CHAR   ; changes A, B, HL
        ld   c,3
        call DELAY_C        ; about a third of a second
        pop  hl
        inc  hl
        jr   ticker
```

```panel
LED_UPDATE AT 00BC, GIVEN A=0, TAKES THE DISPLAY AND KEYPAD FROM THE KEYPAD MONITOR. THE DISPLAY THEN SHOWS ONLY WHAT YOUR PROGRAM WRITES. IT CHANGES HL. GIVEN A=N, THE MONITOR TAKES THEM BACK AFTER ABOUT N KEYPAD SCANS OF 29 MS EACH, SO A=1 HANDS THEM BACK INSIDE ONE SCAN.
THE CURSOR ROUTINES ARE LED_CLEAR, LED_HOME, LED_SET_POS AT 00C2, LED_PUT_CHAR AT 00C8 FOR THE CHARACTER IN C, LED_PRINT FOR A STRING AT HL, AND LED_PUT_BYTE. LED_PUT_CHAR CHANGES A, B AND HL AND CLEARS BIT 7 OF C.
THE CURSOR COVERS ALL EIGHT BYTES FFE0-FFE7, SO AN EIGHTH CHARACTER LANDS ON THE ANNUNCIATOR LIGHTS. KEEP TEXT TO SEVEN CHARACTERS, OR HOME THE CURSOR.
LED_CLEAR AT 00D4 DOES WHATEVER C ASKS FOR, SO LOAD C WITH 0C FIRST. IT THEN BLANKS ALL EIGHT BYTES, THE ANNUNCIATORS TOO, AND HOMES THE CURSOR.
LED_LEFT AT 00DA IS BROKEN IN V15 AND V151. TO SHIFT THE DISPLAY LEFT YOURSELF, LDIR 6 BYTES FROM FFE1 TO FFE0, THEN STORE 80 AT FFE6 TO BLANK D7.
```

### Keypad {PAD}

After `LED_UPDATE` with A = 0, the keypad scan stores each new key in
`KEY_PRESSED` (FFEF) instead of acting on it (ASM 4311-4314), and
`IC_KEY` (00B9) takes it from there and clears it. Z = 1 means no key;
otherwise A is 80-8F for keys 0-F. F is also a shift: a key pressed
while F is held gives 91-9E, so shift-7 is 97; F with 0 is wired to
reset the card (ASM 88, 3439-3451, 4087-4120). While your program has
the keys, F-E comes to it as 9E like any other key, and no longer
breaks into the monitor (ASM 4203-4204, 4313-4314, 4363).

```asm
LED_UPDATE   equ 00BCh
IC_KEY       equ 00B9h
LED_HOME     equ 00C5h
LED_PUT_BYTE equ 00CEh

; show the code of each key as it is pressed, for ever
keyshow: xor  a
        call LED_UPDATE
kslp:   call IC_KEY
        jr   z,kslp         ; nothing yet
        push af
        call LED_HOME
        pop  af
        call LED_PUT_BYTE   ; two hex digits on d1-d2
        jr   kslp
```

`IC_KEY` keeps every register but AF. Only one key is held: one pressed
before the last was read replaces it.

```panel
IC_KEY AT 00B9 READS THE KEYPAD ONCE YOUR PROGRAM HAS TAKEN IT BY LED_UPDATE AND A=0. Z=1 MEANS NO KEY. OTHERWISE A IS 80-8F FOR KEYS 0-F. IT KEEPS EVERY REGISTER BUT AF.
F IS ALSO A SHIFT: A KEY PRESSED AS F IS HELD GIVES 91-9E, SO SHIFT-7 IS 97. F AND 0 TOGETHER ARE WIRED TO RESET THE CARD. AS LONG AS YOUR PROGRAM HAS THE KEYS, F-E COMES TO IT AS 9E AND NO LONGER BREAKS INTO THE MONITOR.
THE SCAN STORES EACH NEW KEY IN KEY_PRESSED AT FFEF, AND IC_KEY TAKES IT FROM THERE AND CLEARS IT. ONLY ONE KEY IS HELD: ONE PRESSED BEFORE THE LAST HAS BEEN READ REPLACES IT.
```

### Background hook {USER}

`UiVec` at FFB0-FFB1 holds the address of a routine that the timer
interrupt calls while it scans the keypad. Counted from the code, the
scan reads one column a tic, calling the hook after each, until it has
seen all eight columns, then rests for 20 tics (ASM 4009-4011,
4073-4079, 4125-4126, 4265-4268). That gives eight calls on consecutive
tics, or a few more when other writes to port 40 have moved the column
on, in about every 28 tics, 29 ms; the comment at ASM 4041 says eight
every 32 ms. It runs only with the front panel fitted, since that board
makes the timer interrupt (ASM 75; MAN p.4). The routine is called with
interrupts on, on the handler's own small stack, with the EPROM
selected and your program's registers in place but AF and HL already
saved (ASM 3944-3969; see Firmware › Interrupts › User hook). So it:

- must be in 8000-FFFF, and must end with `RET`;
- may change AF and HL, and must keep BC, DE, IX and IY;
- must not touch the alternate registers;
- must use only a few words of stack, and be short.

A cold start points `UiVec` at a bare `RET`; nothing else resets it
(ASM 612-613). A hook left behind by a program that has ended keeps
being called after a warm reset, even when its code has been
overwritten. So save the old value, and put it back before you end:

```asm
UIVEC equ 0FFB0h

; install the hook (LD (nn),HL writes both bytes in one instruction)
hkon:   ld   hl,(UIVEC)
        ld   (hkold),hl
        ld   hl,hook
        ld   (UIVEC),hl
        ret

; remove it again
hkoff:  ld   hl,(hkold)
        ld   (UIVEC),hl
        ret

; the hook: count its calls in hkcnt
hook:   ld   hl,hkcnt
        inc  (hl)
        ret

hkold:  dw   0
hkcnt:  db   0
```

The main program reads `hkcnt` whenever it likes; a single byte is
always read whole. If the hook and the program share anything longer,
read it with interrupts off.

```panel
UIVEC AT FFB0-FFB1 HOLDS THE ADDRESS OF A ROUTINE THAT THE TIMER INTERRUPT CALLS AS IT SCANS THE KEYPAD: EIGHT CALLS ON CONSECUTIVE TICS, OR A FEW MORE, IN ABOUT EVERY 28 TICS, WHICH IS 29 MS. IT RUNS ONLY IF THE FRONT PANEL IS FITTED.
THE HOOK IS CALLED WITH INTERRUPTS ON, ON THE SMALL STACK OF THE HANDLER, AND THE EPROM IS SELECTED. IT MUST BE IN 8000-FFFF, END IN RET, BE SHORT AND USE ONLY A FEW WORDS OF STACK.
IT MAY CHANGE AF AND HL. IT MUST KEEP BC, DE, IX AND IY, AND MUST NOT TOUCH THE ALTERNATE REGISTERS.
A COLD START POINTS UIVEC AT A BARE RET, AND NOTHING ELSE RESETS IT. A HOOK LEFT BEHIND IS STILL CALLED AFTER A WARM RESET, EVEN IF ITS CODE HAS BEEN WRITTEN OVER. SO SAVE THE OLD VALUE BY LD HL,(FFB0) AND PUT IT BACK BEFORE YOU END.
INSTALL THE HOOK BY LD (FFB0),HL, WHICH WRITES BOTH BYTES IN ONE INSTRUCTION. THE MAIN PROGRAM CAN READ A SINGLE BYTE THE HOOK WRITES AT ANY TIME. ANYTHING LONGER THEY SHARE MUST BE READ WITH INTERRUPTS OFF.
```

### From CP/M {CP22}

Under CP/M the low 32K is RAM, so the EPROM's routines are out of
sight. The SD card's CP/M BIOS has `ROM_SUB` at F119 for this: call it
with the routine's entry address in the two bytes after the `CALL`
(GO 955-975; CONST 114). It selects the EPROM, calls the routine with
your registers as they were, then selects the RAM again (GO 967-982).
The address after the call is patched into an instruction each time
(GO 962-975), so it is not safe to call from an interrupt hook.

While the EPROM is selected, the routine cannot see 0000-7FFF, where a
CP/M program lives. Copy strings and buffers above 8000 first, and keep
the stack above 8000 (GO 959; `cpm/src/test/cpm-test.asmx` 8, 38-55).
CP/M 2.2's CCP starts a program on a short stack inside the CCP, which
this system loads at D800 (GO 349, 507), so that stack is already above
8000. A program that sets its own stack must keep it above 8000 too.

```asm
ROM_SUB      equ 0F119h
LED_UPDATE   equ 00BCh
LED_PRINT    equ 00CBh
HIBUF        equ 8000h      ; above the line; this small program never reaches it

        org  100h
cpled:  ld   hl,cptext
        ld   de,HIBUF
cpcopy: ld   a,(hl)         ; copy the text up where the EPROM can see it
        ld   (de),a
        inc  hl
        inc  de
        or   a
        jr   nz,cpcopy
        xor  a
        call ROM_SUB
        dw   LED_UPDATE     ; A = 0: take the display
        ld   hl,HIBUF
        call ROM_SUB
        dw   LED_PRINT
        ret                 ; back to CP/M
cptext: db   "CP-22",0
```

Firmware variables in FA00-FFFF can be read directly, with no
`ROM_SUB`, because they sit in the RAM that never moves: `ld hl,(0FFF0h)`
reads the tic counter from a CP/M program.

```panel
ROM_SUB AT F119 IN THE CP/M BIOS CALLS A ROM ROUTINE FROM CP/M, WHERE THE LOW 32K IS RAM AND THE EPROM IS OUT OF SIGHT. FOLLOW THE CALL F119 BY A DW HOLDING THE ENTRY ADDRESS OF THE ROUTINE.
IT SELECTS THE EPROM, CALLS THE ROUTINE, PASSING YOUR REGISTERS AS THEY ARE, THEN SELECTS THE RAM AGAIN. IT PATCHES THE ADDRESS INTO AN INSTRUCTION EACH TIME, SO IT IS NOT SAFE TO CALL FROM AN INTERRUPT HOOK.
THE ROUTINE CANNOT SEE 0000-7FFF, WHERE A CP/M PROGRAM LIVES, SO COPY STRINGS AND BUFFERS ABOVE 8000 FIRST, AND KEEP THE STACK ABOVE 8000. THE STACK THE CCP GIVES A PROGRAM IS ALREADY THERE.
ROM VARIABLES IN FA00-FFFF CAN BE READ DIRECTLY, NEEDING NO ROM_SUB, BECAUSE THEY ARE IN THE RAM THAT NEVER CHANGES PLACE. LD HL,(FFF0) READS THE TIC COUNTER FROM A CP/M PROGRAM.
```

## Program shape {STRUCT}

Ways of arranging code that the Z80 makes cheap: tables of addresses,
calls through registers, arguments after the call, and flags as return
values. The firmware uses each of them, and the citations point at an
example.

```panel
THESE PAGES SHOW ARRANGEMENTS OF CODE THAT THE Z80 MAKES CHEAP. THE ROM USES EACH OF THEM.
```

### Jump tables {JP HL}

To act on one of several values, index a table of addresses and jump
through HL. The keypad monitor dispatches its commands this way
(ASM 4322-4327).

```asm
; run command A (0-3); others are ignored; changes A, DE, HL
dispat: cp   4
        ret  nc             ; out of range
        add  a,a            ; two bytes per entry
        ld   e,a
        ld   d,0
        ld   hl,cmdtab
        add  hl,de
        ld   a,(hl)
        inc  hl
        ld   h,(hl)
        ld   l,a            ; HL = the routine
        jp   (hl)           ; its RET returns to dispat's caller
cmdtab: dw   cmd0, cmd1, cmd2, cmd3
cmd0:   ret                 ; ... the four commands ...
cmd1:   ret
cmd2:   ret
cmd3:   ret
```

`JP (HL)` jumps to the address in HL; it does not read memory at HL,
whatever the brackets suggest. Always check the range: a value past the
table jumps to whatever bytes follow it.

```panel
TO ACT ON ONE OF SEVERAL VALUES, INDEX A TABLE OF ADDRESSES AND JUMP THROUGH HL. THE TABLE IS DW ENTRIES, TWO BYTES EACH. THE RET OF THE ROUTINE JUMPED TO RETURNS TO THE CALLER OF THE DISPATCH CODE. A, DE AND HL CHANGE.
ALWAYS CHECK THE RANGE FIRST, AS BY CP 4 THEN RET NC FOR FOUR ENTRIES. A VALUE PAST THE TABLE JUMPS TO WHATEVER BYTES FOLLOW IT.
THE CODE IS ADD A,A, LD E,A, LD D,0, LD HL TO THE TABLE, ADD HL,DE, LD A,(HL), INC HL, LD H,(HL), LD L,A, JP (HL).
JP (HL) JUMPS TO THE ADDRESS IN HL. IT DOES NOT READ MEMORY AT HL, WHATEVER THE BRACKETS SUGGEST.
```

### Indirect calls {CALLHL}

There is no `CALL (HL)`, but a call to a `JP (HL)` does the same: the
`CALL` pushes the return address and the jump goes on to the routine.
The firmware keeps one such instruction, `VCALL_HL`, and calls through
it to reach its console and hook routines (ASM 1724, 3266, 4267-4268).

```asm
; call the routine whose address is in HL
        call callhl
        ; ... the routine returns here ...

callhl: jp   (hl)
```

For IX or IY, use `JP (IX)` or `JP (IY)` the same way.

```panel
CALL (HL) DOES NOT EXIST, BUT A CALL TO A JP (HL) DOES THE SAME: THE CALL PUSHES THE RETURN ADDRESS AND THE JUMP GOES ON TO THE ROUTINE WHOSE ADDRESS IS IN HL.
FOR IX OR IY, USE JP (IX) OR JP (IY) THE SAME WAY. THE ROM KEEPS ONE SUCH INSTRUCTION, VCALL_HL, TO REACH ITS CONSOLE AND HOOK ROUTINES.
```

### Lookup tables {TABLE}

A table often beats a calculation. This one turns 0-15 into the segment
pattern for its hex digit, the same patterns the firmware uses, with
its 9 drawn without the bottom bar (ASM 7064-7065):

```asm
; A = segment pattern for the hex digit in the low four bits of A
; changes DE, HL
segof:  and  0Fh
        ld   e,a
        ld   d,0
        ld   hl,segtab
        add  hl,de
        ld   a,(hl)
        ret
segtab: db   0DFh,0C8h,0BBh,0F9h,0ECh,0F5h,0F7h,0D8h  ; 0-7
        db   0FFh,0FCh,0FEh,0E7h,097h,0EBh,0B7h,0B6h  ; 8-F
```

If the table is aligned to a 256-byte boundary and holds at most 256
entries, the index can go straight into L: `ld h,HIGH segtab` /
`ld l,a` / `ld a,(hl)`.

```panel
A TABLE OFTEN BEATS A CALCULATION. THE ROWS BELOW TURN THE LOW FOUR BITS OF A INTO A BYTE FROM A 16 ENTRY TABLE, SUCH AS THE SEGMENT PATTERN FOR A HEX DIGIT. DE AND HL CHANGE.
IF THE TABLE STARTS ON A 256 BYTE BOUNDARY AND HOLDS AT MOST 256 ENTRIES, THE INDEX CAN GO STRAIGHT INTO L: LOAD H FROM THE HIGH BYTE OF THE TABLE ADDRESS, THEN LD L,A, LD A,(HL).
AND 0F
LD E,A
LD D,0
LD HL,TABLE
ADD HL,DE
LD A,(HL)
```

### Inline arguments {ARGS}

Data placed after a `CALL` is reached through the return address, as
with inline strings. `EX (SP),HL` takes the return address into HL
while keeping HL's old value on the stack. The firmware's
`WRITE_BLOCK` takes an address, a count and the bytes this way
(ASM 1655-1670), and CP/M's `ROM_SUB` takes the routine to call
(GO 960-975).

```asm
; store a byte at an address, both given after the CALL:
;       call poke
;       dw   0FFE0h         ; where
;       db   0DFh           ; what
; changes A; everything else kept
poke:   ex   (sp),hl        ; HL = the data; old HL on the stack
        push de
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   a,(hl)
        inc  hl             ; HL = the instruction after the data
        ld   (de),a
        pop  de
        ex   (sp),hl        ; that is where to return; old HL back
        ret
```

```panel
DATA PLACED AFTER A CALL IS REACHED THROUGH THE RETURN ADDRESS. EX (SP),HL TAKES THE RETURN ADDRESS INTO HL AND LEAVES THE OLD HL ON THE STACK.
READ EACH BYTE FROM (HL) AND INC HL, SO THAT HL ENDS AT THE INSTRUCTION AFTER THE DATA. A SECOND EX (SP),HL THEN PUTS THAT ON THE STACK AS THE RETURN ADDRESS AND BRINGS THE OLD HL BACK, AND RET RETURNS THERE.
WRITE_BLOCK IN THE ROM TAKES AN ADDRESS, A COUNT AND THE BYTES THIS WAY, AND ROM_SUB OF CP/M TAKES THE ROUTINE TO CALL.
```

### Saving registers {PUSH}

`PUSH` and `POP` move pairs, so save what you change and pop in the
reverse order. `PUSH AF` saves the flags too. The firmware's
`PUT_CHAR` keeps every register this way (ASM 3259-3272).

```asm
keepal: push af
        push bc
        push de
        push hl
        ; ... the work ...
        pop  hl
        pop  de
        pop  bc
        pop  af
        ret
```

Every way out must pop what was pushed; a `RET Z` in the middle of the
work above would return into whatever was pushed last. To return a
result in a register that was saved, store it over the saved copy, or
leave that register out of the saving.

```panel
PUSH AND POP TRANSFER PAIRS, SO SAVE THE PAIRS YOU CHANGE AND POP IN THE REVERSE ORDER. PUSH AF SAVES THE FLAGS TOO. PUT_CHAR IN THE ROM KEEPS EVERY REGISTER THIS WAY.
EVERY WAY OUT MUST POP ALL THAT IT PUSHED. A RET Z IN THE MIDDLE OF THE CODE RETURNS INTO WHATEVER WAS PUSHED LAST.
TO RETURN A RESULT IN A REGISTER THAT WAS SAVED, STORE IT OVER THE SAVED COPY, OR LEAVE THAT REGISTER OUT OF THE SAVING.
```

### Flags as results {FLAGS}

A routine can return yes or no in a flag, which costs nothing to test.
The firmware returns C = 1 for "nothing" or "not valid" (`IN_CHAR`,
`ASC2HEX`, `TIMED_GETCHAR`) and Z for "no key" (`IC_KEY`)
(ASM 3302-3311, 1964-1984, 3346-3367, 3439-3451).

| To return | Code |
|---|---|
| C = 1 | `scf` / `ret` |
| C = 0 | `or a` / `ret` (A kept, Z from A) |
| C flipped | `ccf` |
| Z = 1 | `xor a` / `ret` (A = 0) or `cp a` (A kept) |
| Z = 0 | `or 1` / `ret` (A changes) |

Say in the routine's comment which flag means what, and keep to the
firmware's habit of C = 1 for trouble.

```panel
A ROUTINE CAN RETURN YES OR NO IN A FLAG, WHICH COSTS NOTHING TO TEST. THE ROM RETURNS C=1 FOR NOTHING OR NOT VALID, AS IN_CHAR, ASC2HEX AND TIMED_GETCHAR DO, AND Z FOR NO KEY, AS IC_KEY DOES. KEEP TO ITS HABIT OF C=1 FOR TROUBLE, AND SAY IN THE COMMENT OF THE ROUTINE WHICH FLAG MEANS WHICH.
C=1 SCF
C=0 OR A, A KEPT
C FLIPPED CCF
Z=1 XOR A, A=0
Z=1 CP A, A KEPT
Z=0 OR 1, A CHANGES
```

### Tail calls {TAIL}

A `CALL` straight before a `RET` can be a `JP`: the called routine's
`RET` then returns to your caller. It saves 17 T, a byte and a word of
stack. Several examples here end with `jp PUT_CHAR` for this reason.

Going one step further, put the last routine right after the code that
would call it and let it fall through, as `bcd2bin` and `hexa` do. One
copy of the code then serves both as a subroutine and as the end of the
routine above it.

```asm
; print A then a space, by ending with a jump
PUT_CHAR equ 0045h

putasp: call PUT_CHAR
        ld   a,' '
        jp   PUT_CHAR       ; not CALL / RET
```

```panel
A CALL STRAIGHT BEFORE A RET CAN BE A JP. THE RET OF THE CALLED ROUTINE THEN RETURNS TO YOUR CALLER. IT SAVES 17T, A BYTE AND A WORD OF STACK. SEVERAL EXAMPLES HERE END IN JP PUT_CHAR FOR THIS REASON.
GOING ONE STEP FURTHER, PUT THE LAST ROUTINE RIGHT AFTER THE CODE THAT CALLS IT AND LET THAT CODE FALL INTO IT. ONE COPY OF THE CODE THEN SERVES BOTH AS A SUBROUTINE AND AS THE END OF THE ROUTINE ABOVE IT.
```

### Self-changing code {SELF}

A program in RAM can store into its own instructions: a computed
address into a `CALL`, or a count into an `LD`'s operand. CP/M's
`ROM_SUB` writes the routine's address into a `CALL` each time
(GO 960-975).

```asm
; count the calls in the operand of an LD; HL = the new count
counter: ld   hl,0          ; the 0 here is the count
        inc  hl
        ld   (counter+1),hl ; store it back into the instruction
        ret
```

It cannot work from the EPROM, cannot be shared between the main
program and an interrupt hook, and makes code harder to read, so keep
it for where the speed or size matters.

```panel
A PROGRAM IN RAM CAN STORE INTO ITS OWN INSTRUCTIONS: A CALCULATED ADDRESS INTO A CALL, OR A COUNT INTO THE OPERAND OF AN LD. ROM_SUB OF CP/M WRITES THE ADDRESS OF THE ROUTINE INTO A CALL EACH TIME.
A CALL COUNTER, FOR EXAMPLE, IS LD HL,0 AT A LABEL, THEN INC HL, THEN LD (LABEL+1),HL TO STORE THE COUNT BACK INTO THE OPERAND OF THE LD.
SELF-CHANGING CODE CANNOT RUN FROM THE EPROM, CANNOT BE SHARED BY THE MAIN PROGRAM AND AN INTERRUPT HOOK, AND IS HARDER TO READ. KEEP IT FOR PLACES WHERE THE SPEED OR SIZE MATTERS.
```
