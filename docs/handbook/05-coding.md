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
ORG 8000
8000-F9FF FREE
RST 0 ENDS
```

## Starting a program {START}

A program for the card is assembled to Intel HEX, loaded into RAM over
the serial line or from the SD card, and started. This topic covers
where to put it, the stack it runs on, the ways to end it, and the two
ways of loading, which leave the machine in different states.

```panel
H LOADS
G RUNS
RST 0 ENDS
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
ORG 8000
8000-F9FF FREE
FA00 FIRMWARE
LOW 32K ROM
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
SP=FAFC
110 B FREE
LD SP,FA00
OWN SP: NO RET
SP 8000 UP
ISR: 16 B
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
0057 PRINT HL
00BC A=0 TAKE
00D4 C=0C
00CB TEXT HL
00B9 KEY
RST 0
G AGAIN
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
H LOADS
SEND HEX
G 8000
ROM IN
INT ON
NOT : ALONE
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
S THEN L
RUNS RECORD 1
LOW 32K=RAM
XOR A
LD (FFD9),A
OUT (C1),A
RET: FILE LIST
ESC, S: NEXT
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
RST 0 BEST
G GOES ON
RET ONCE
RET: SP UP 4
HALT: INT ON
S: NO HALT
JP 0042 MENU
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
RST 0 BREAKS
G: (SP)=0000
DEC SP
DEC SP
RST 0
INC SP
INC SP
00CE SHOWS A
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
ASMX
-E ERRORS
-C Z80
-L LIST
-O HEX
-B 0X100
```

## 16-bit arithmetic {ARITH}

The Z80 adds and subtracts 16 bits in HL, IX and IY, but has no 16-bit
compare, negate or shift, and its 16-bit `ADD` sets fewer flags than the
8-bit one. The sub-topics show the usual ways round this. See The Z80
CPU › 16-bit arithmetic for the instructions themselves.

```panel
ADD HL,RR
SBC HL,RR
NO SUB HL
NO CP HL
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
ADD HL: C ONLY
ADC SBC: ALL
OR A
SBC HL,DE
C=BORROW
ADD -N C FLIPS
INC RR NO FLAG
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
OR A
SBC HL,DE
ADD HL,DE
C=LESS
Z=SAME
HL KEPT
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
C=LESS
Z=SAME
HL KEPT
USES A
SAME SIGNS: CP
ELSE NEG LESS
OR FLIP BIT 15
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
LD A,B
OR C
Z IF 0
USES A
DEC BC: NO Z
START 0: 65536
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
XOR A
SUB L
LD L,A
SBC A,A
SUB H
LD H,A
USES A
8000 STAYS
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
2* ADD HL,HL
/2 SRL H
/2 RR L
SIGNED SRA H
C=BIT OUT
-1/2=-1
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
LD L,A
ADD A,A
SBC A,A
LD H,A
USES A
UNSIGNED: H=0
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
ADD A,L
LD L,A
ADC A,H
SUB L
LD H,A
USES A
OR CALL 0092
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
SRL H
RR L
RET NC
LD A,H
XOR B4
LD H,A
NEVER 0
8 CALLS A BYTE
```

## Multiply and divide {CALC}

The Z80 has no multiply or divide instruction. Both are loops of shifts,
with an add or a subtract on each pass, one pass per bit.

```panel
1 PASS PER BIT
```

### Multiplying {PROD}

The Z80 has no multiply instruction. A multiply is a loop of shifts and
adds, one pass per bit of the multiplier, or for a constant a short
fixed sequence of them.

```panel
CONSTANT: ADDS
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
HL=H*E
NO SIGN
B=0 D=0
360T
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
DEHL=BC*DE
NO SIGN
USES A
BC KEPT
HL=LOW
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
HL=HL*10
ADD HL,HL
LD D,H
LD E,L
ADD HL,HL
ADD HL,HL
ADD HL,DE
USES DE
```

### Dividing {QUOT}

Division is long division in binary: shift the dividend into a
remainder one bit at a time, and subtract the divisor whenever it fits.
None of these routines can divide by zero; test the divisor first.

The firmware has a `DIV16BY8` (ASM 6709-6728), but it gives only an
8-bit quotient, works on sector numbers, and is not in the entry table,
so its address can change between versions. Use your own.

```panel
NOT /0
NO ROM ENTRY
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
HL=HL/C
A=REMAINDER
USES B
DE KEPT
C=0: FFFF
850T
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
BC=BC/DE
HL=REMAINDER
USES A
DE KEPT
DE=0: FFFF
1550T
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
/2 SRL H
/2 RR L
C=BIT OUT
SIGNED SRA H
-7/2=-4
NEG /4: ADD 3
/10 USE 16BY8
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
HL=WORD
A=ROOT
USES DE HL
SUB 1,3,5 ETC
FFFF=FF
12000T
```

## 32-bit and BCD numbers {32 BCD}

Numbers too long for one register pair, and decimal numbers kept two
digits to a byte. Both are handled a piece at a time, low end first,
with the carry joining the pieces.

```panel
CARRY JOINS
```

### 32-bit numbers {32 BIT}

Thirty-two bits hold counts beyond 65535, file sizes, and the products
of 16-bit multiplies. The Z80 handles them as two 16-bit halves joined
by the carry.

```panel
DEHL OR BCDE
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
DEHL DE HIGH
ROM USES BCDE
BCDE B HIGH
RAM: LOW 1ST
ALT: DI ONLY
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
(HL)=(HL)+(DE)
B=BYTES
LOW 1ST
C=CARRY
USES A
SUB: (DE)-(HL)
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
2* ADD HL,HL
2* RL E
2* RL D
/2 SRL D
/2 RR E
/2 RR H
/2 RR L
RAM: RL (HL)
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
C=(HL) LESS
Z=SAME
4 BYTES
USES A
USES B
TOP 1ST
ZERO: OR ALL 4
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
0095 BCDE=(HL)
0098 (HL)=BCDE
009B BCDE+(HL)
009E CP (HL)
00A1 BCDE+1
00A4 BCDE-1
00A7 Z IF 0
00A1 00A4 NO Z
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
ISR USES AF'
ISR USES HL'
BC' DE' UNSAFE
DI BEFORE LOAD
EI AFTER USE
DI STOPS PANEL
```

### BCD {BCD}

Binary-coded decimal keeps two decimal digits in a byte, one per
nibble: 42 decimal is stored as 42h. It costs more space and time than
binary, but it prints without any division, which suits counters,
clocks and scores on the display.

```panel
BYTE=2 DIGITS
42 DEC=42 HEX
PRINTS AS HEX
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
AFTER ADD ADC
AFTER SUB SBC
C=CARRY
NOT INC DEC
USE ADD A,1
USE SUB 1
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
HL=PTR
B=BYTES
LOW 1ST
C=WRAP
USES A
SCF: +1
ADC A,0
DAA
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
(HL)=(HL)+(DE)
B=BYTES
LOW 1ST
DAA EACH BYTE
SUB: (DE)-(HL)
C=BELOW 0
5-7=9998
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
HL=WORD
CDE=BCD
C=TOP DIGIT
USES A
USES B
USES HL
FFFF=065535
1200T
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
DE=BCD
HL=WORD
USES A
USES BC
DE KEPT
TOP DIGIT 1ST
9999=270F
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
USE HEX PRINT
A=BCD
0071 2 DIGITS
006E 1 DIGIT
00CE PANEL
```

## Strings {STRING}

Text is a run of ASCII codes in memory. The firmware's routines end it
with a 0; CP/M's console function 9 ends it with `$`. The sub-topics
cover the usual string jobs and numbers to and from text.

```panel
0 ENDS
CP/M: $
0057 PRINTS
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
00 ROM PRINT
$ BDOS 9
BIT 7 ON LAST
COUNT 1ST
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
EX (SP),HL
CALL 0057
EX (SP),HL
RET
DB AFTER CALL
0 ENDS
ALL REGS KEPT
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
HL=TEXT
BC=SIZE
HL PAST 0
USES A
XOR A
BC=0
CPIR
CPL B AND C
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
HL=FROM
DE=TO
LD A,(HL)
LDI
OR A
JR NZ
0 COPIED TOO
USES A BC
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
DE=TEXT
HL=TEXT
Z=SAME
C=DE FIRST
USES A
SHORTER 1ST
NO CASE: 00B3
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
CALL 00B3
A=CHAR
ONLY LETTERS
AND 5F: FASTER
AND 5F: 3A=1A
```

### Numbers as text {DIGITS}

Numbers to and from text, in hex and in decimal: out to the console,
and in from a buffer.

```panel
OUT: CONSOLE
IN: TEXT AT DE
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
AND 0F
ADD A,90
DAA
ADC A,40
DAA
A=ASCII
0045 PRINTS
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
HL=WORD
0-65535
NO LEADING 0
USES A BC E HL
0045 PRINTS
SIGNED: NEGATE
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
DE=TEXT
HL=WORD
DE=1ST NON-HEX
USES A
LAST 4 COUNT
00AD C=NOT HEX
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
DE=TEXT
HL=WORD
C=OVER 65535
USES A
USES BC
SUB '0'
CP 10
NC=NOT DIGIT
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
HL=LINE
B=ROOM
C=COUNT
0 ENDS
ENTER ENDS
8, 7F RUB OUT
USES A D HL
0051 NO ECHO
```

## Blocks of memory {LDIR}

`LDIR`, `LDDR`, `CPIR` and their single-step forms move, fill and search
memory with HL, DE and BC as source, destination and count (see The Z80
CPU › Block transfer and search). The sub-topics show the usual uses
and their traps, chief of which is that a count of 0 means 65536.

```panel
HL=FROM
DE=TO
BC=CNT
BC=0: 65536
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
LD A,B
OR C
JR Z,SKIP
LDIR
HL PAST
DE PAST
ENDS BC=0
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
HL=FROM
DE=TO
BC=CNT
USES A
OVERLAP OK
DE ABOVE: LDDR
DE BELOW: LDIR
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
HL=PTR
BC=CNT
A=BYTE
USES A BC DE
DE=HL+1, LDIR
008C ZEROS B
008C B=0: 256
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
A=BYTE
HL=PTR
BC=CNT
CPIR
Z=FOUND
THEN DEC HL
TEST Z NOT BC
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
LD A,(DE)
INC DE
CPI
RET NZ
JP PE,TOP
Z=SAME
BC NOT 0
C SAME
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
LDIR 21
LDI 16
LOOP 39
T PER BYTE
ISR TAKES 1/10
```

## Input and output {IO}

The card's I/O is the front panel's port 40, the SIO board's latch at
C0-C7 and its serial chip at C8-CF (see The machine › I/O ports). The
firmware drives most of it from its interrupt, so a program shares the
hardware with it. This topic is about doing that safely.

```panel
40 PANEL
C0-C7 LATCH
C8-CF ACE
ISR USES THEM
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
IN R,(C) S Z P
IN A,(N): NONE
OUT: NO FLAGS
40-5F ARE 40
```

### Port 40 {PORT40}

Port 40 is the display's segments, the bit-banged serial output and the
keypad's inputs at once (ASM 249-271).

```panel
SEGMENTS OUT
KEYS IN
BIT 7 SERIAL
ISR ON: NO OUT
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
BYTE=SEGMENTS
STEPS COLUMN
CLEARS INT
BIT 7 KEEP 1
OWN SCAN: 1/MS
```

#### Reading {IN}

Reading port 40 does not disturb the scan; the interrupt reads it
itself to resync (ASM 3981-3984). Bits 0-2 give the column being driven, bit
3 goes low for a key 0-7 in that column, bit 4 for 8-E, bit 5 high for F,
bit 6 is the timer and bit 7 the serial input (ASM 260-271). The
keypad monitor's scan already does this, so `IC_KEY` is the easier way
(see Using the firmware › Keypad).

```panel
BIT 0-2 COLUMN
BIT 3 KEYS 0-7
BIT 4 KEYS 8-E
3, 4: 0=DOWN
BIT 5=1 F DOWN
BIT 6 TIMER
BIT 7 SERIAL
READ IS SAFE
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
FFE0 D1
FFE6 D7
FFE7 LIGHTS
BIT 7 KEEP 1
6-0=CGABFED
80 BLANK
A0 DASH
00BC A=0 FIRST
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
A BIT 0=VALUE
C0 SD CLOCK
C1 0=ROM 1=RAM
C2 C3 FREE
C4 SD SELECT
C5 SD DATA
C6 LED
C7 ACE RESET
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
C8 DATA
CD STATUS
CD BIT 0 IN
CD BIT 5 OUT
FF95 BIT 1 SIO
ROM POLLS IT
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
PORT C1
0 EPROM
1 RAM
FFD9 FIRST
ISR: C1=(FFD9)
RUN 8000 UP
SP 8000 UP
WRITES: RAM
```

## Timing {DELAY}

The card runs at 4 MHz, 250 ns per T-state (ASM 67). Software delays
count T-states; longer waits use the firmware's 1.024 ms tic. Either
way, the timer interrupt takes its share of the time.

```panel
4 MHZ
1T IS 250 NS
TIC ABOUT 1 MS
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
NOP 4
LD R,N 7
INC RR 6
JP 10
RET 10
PUSH 11
DJNZ 13
CALL 17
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
LD B,N
DJNZ TO SELF
13N+2T
B=0: 256
DEC B, JR 16T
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
DEC BC
LD A,B
OR C
JR NZ
26T EACH
153: 1 MS
BC=0: 65536
USES A BC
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
EVERY 4096T
515T EACH
13 PERCENT
DELAYS +1/10
DI: NO DISPLAY
DI: NO KEYS
DI: NO TICS
DI: NO BIT RX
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
0060 C*110 MS
0060 C=0: 256
0060 BC A KEPT
0063 A TICS
0063 A=0: NONE
0063 A-1 TO A
0063 NEEDS INT
0063 HL KEPT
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
AT FFF0
+1 ABOUT 1 MS
WRAPS 67 S
LD HL,(FFF0)
END-START=TICS
NEEDS PANEL
NEEDS INT ON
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
END=TICS+LIMIT
TEST TICS-END
JP M: NOT YET
33 S MOST
0054 A=LIMIT
0054 C=NONE
0054 A*200 MS
0054 NOT A/2 S
```

## Using the firmware {CALLS}

The v1.5 EPROM's entry table lets a program use the console, the
display, the keypad, the SD card and some arithmetic without carrying
its own code for them. Firmware › Entry points lists every routine with
its registers; this topic is about using them well.

```panel
USE THE TABLE
ROM IN
SP 8000 UP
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
JR 7451-7517). Call through the table only: the routines behind it move between builds.

```panel
ROM IN
SP 8000 UP
DATA 8000 UP
TICS: INT ON
USES AF
USES HL
TABLE IS FIXED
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
0045 PUT A
0057 PRINT HL
004B GET WAITS
0051 POLL
0051 C=NONE
0080 NEW LINE
005D 0=NO ECHO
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
00BC A=0 TAKE
00BC A=1 GIVE
00D4 C=0C
00CB TEXT HL
00C8 CHAR C
7 CHARS MOST
00DA BROKEN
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
00BC A=0 FIRST
00B9 GETS KEY
Z=NONE
80-8F KEYS 0-F
91-9E F HELD
F-E=9E
USES AF
FFEF LAST KEY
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
AT FFB0
8 CALLS, 29 MS
RUN 8000 UP
AF HL FREE
KEEP BC DE
KEEP IX IY
NO ALT SET
RESTORE AT END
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
CALL F119
DW ENTRY
REGS PASS
DATA 8000 UP
SP 8000 UP
NOT IN HOOKS
FA00 UP DIRECT
```

## Program shape {STRUCT}

Ways of arranging code that the Z80 makes cheap: tables of addresses,
calls through registers, arguments after the call, and flags as return
values. The firmware uses each of them, and the citations point at an
example.

```panel
C=BAD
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
A=INDEX
USES A
USES DE
USES HL
TEST RANGE 1ST
2 B AN ENTRY
JP (HL): PC=HL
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
CALL A JP (HL)
NO CALL (HL)
JP (IX) SAME
ROM: VCALL_HL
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
AND 0F
LD E,A
LD D,0
LD HL,TABLE
ADD HL,DE
LD A,(HL)
USES DE HL
256 ALIGN: L=A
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
EX (SP),HL
HL=DATA
INC HL
EX (SP),HL
RET
HL KEPT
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
PAIRS ONLY
POP IN REVERSE
PUSH AF: FLAGS
ALL EXITS POP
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
C=1 SCF
C=0 OR A
CCF FLIPS C
Z=1 XOR A
Z=1 CP A
Z=0 OR 1
C=BAD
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
CALL RET=JP
SAVES 17T
SAVES 1 B
OR FALL IN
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
PATCH OPERAND
OPERAND AT +1
IN RAM
NOT WITH HOOKS
```
