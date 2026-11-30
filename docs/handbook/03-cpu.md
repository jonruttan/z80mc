# The Z80 CPU {CPU}

The card's processor is a Z80 running from a 4 MHz clock (ASM 67), so one
T-state (clock period) is 250 ns. This domain covers the processor
itself: its registers and flags, how its opcodes are built, every
documented instruction by group with its encoding, length, timing and
flag effects, and how interrupts work, both in general and as the v1.5
firmware uses them.

Conventions used throughout:

- Opcode bytes are hex. `n` is an 8-bit immediate, `nn` a 16-bit one
  (stored low byte first), `d` a signed 8-bit displacement (-128..+127)
  and `e` a relative jump offset.
- `r` is one of B C D E H L A; `(HL)` the byte HL points at; `(IX+d)` the
  byte at IX plus d. IY works wherever IX does, with FD in place of DD.
- Timings are T-states. Two figures, such as 12/7, are "condition met /
  not met" or "repeating / last time".
- Flags are listed as S Z H P/V N C. "Kept" means unchanged; "set by
  result" means the flag is computed from the result in the usual way.

```panel
Z80 CPU
4 MHZ CLOCK
1T IS 250 NS
```

## Registers {REGS}

The Z80 has eight 8-bit working registers, a second copy of them, two
16-bit index registers, the stack pointer and program counter, and two
special registers, I and R.

```asm
    A  F      A' F'       IX
    B  C      B' C'       IY
    D  E      D' E'       SP
    H  L      H' L'       PC
                          I  R
```

The firmware saves every one of these when it is entered at 0000, and
the monitor can show and change them (ASM 189-199, 422-459).

### 8-bit registers {8 BIT}

**A**, the accumulator, is the working register of the 8-bit arithmetic
and logic instructions: ADD, SUB, AND and the rest always take one
operand from A and leave the result there. A is also the only register
for `IN A,(n)`, `OUT (n),A`, the loads through BC, DE and a direct
address (`LD A,(BC)`, `LD (nn),A`), the fast rotates (RLCA, RLA, RRCA,
RRA), DAA, CPL, NEG, RLD and RRD.

**F** holds the flags (see Flags). It is not loaded directly; it is
written by the instructions that affect flags, by `POP AF` and by
`EX AF,AF'`.

**B C D E H L** are general registers. Several instructions give some of
them a fixed job:

- B counts for DJNZ and for the block I/O instructions (INIR, OTIR...).
- C holds the port number for `IN r,(C)`, `OUT (C),r` and block I/O.
- BC counts for the block moves and searches (LDIR, CPIR...).
- HL is the main memory pointer: `(HL)` is an operand of almost every
  8-bit instruction, and HL is the accumulator of 16-bit arithmetic.
- DE is the destination pointer of LDI/LDIR/LDD/LDDR.

```panel
A: ACC
F: FLAGS
B: DJNZ CNT
C: IO PORT
BC: LDIR CNT
HL: MAIN PTR
DE: LDIR DEST
```

### Register pairs {PAIRS}

The 8-bit registers pair up as BC, DE and HL for 16-bit work, and A with
F as AF for PUSH and POP. The first letter is the high byte: in BC, B is
bits 15-8 and C bits 7-0.

In memory a 16-bit value is stored low byte first (little-endian).
`LD (nn),HL` puts L at nn and H at nn+1, and the two address bytes of an
instruction such as `JP nn` follow the opcode low byte first, so
`JP 1234` is `C3 34 12`. The stack keeps the same order: after
`PUSH BC` the byte at SP is C and the byte at SP+1 is B.

```panel
BC DE HL AF
AF: PUSH POP
BC: B IS HIGH
BC: C IS LOW
LOW BYTE 1ST
JP 1234=C33412
```

### Alternate set {ALT}

A second set of A, F, B, C, D, E, H and L exists, written AF', BC', DE'
and HL'. No instruction reads or writes them directly; instead two
4-T-state instructions swap them with the main set:

- `EX AF,AF'` (08) swaps A and F with A' and F'.
- `EXX` (D9) swaps BC, DE and HL with BC', DE' and HL'.

Each is its own inverse, and neither changes any flag (other than by
bringing in the other F). IX, IY, SP and PC have no alternates.

**On this card:** the interrupt entry at 0038 begins with `EX AF,AF'`
and `EXX` and then loads HL' from the interrupt vector (ASM 389-393), and
the firmware's interrupt code runs on the alternate set, using its A, F
and H, L only (ASM 3836-3958). A program that leaves interrupts enabled
must not keep anything in AF' or HL': the next timer tick, about every
millisecond, changes them. BC' and DE' are left alone. See Firmware ›
Interrupts.

```panel
ALT: AF' BC'
ALT: DE' HL'
EX AF,AF' 08
EX AF,AF' 4T
EXX D9 4T
EXX NO FLAGS
ISR USES AF'
ISR USES HL'
```

### IX and IY {IX IY}

IX and IY are 16-bit index registers. Their main use is the indexed
operand `(IX+d)`: the byte at IX plus a signed displacement d from -128
to +127, given in the instruction. That suits records and tables, where
IX points at the start and d picks the field.

An index register is reached by putting a prefix byte, DD for IX or FD
for IY, in front of an HL instruction: `LD HL,nn` (21) becomes
`LD IX,nn` (DD 21), and `LD A,(HL)` (7E) becomes `LD A,(IX+d)`
(DD 7E d). The prefix costs one byte and 4 T-states, and an `(IX+d)`
operand costs more again because the displacement must be read and
added: `LD A,(HL)` is 7 T, `LD A,(IX+d)` is 19.

Not every HL instruction has an index form. EX DE,HL, EXX, ADC HL and
SBC HL, and all ED-prefixed instructions (block moves, block I/O, RLD
and RRD) work on HL only.

```panel
IX IY 16 BIT
(IX+D) OPERAND
D: -128 TO 127
DD IS FOR IX
FD IS FOR IY
DD FD +1B +4T
```

### SP {SP}

SP, the stack pointer, holds the address of the last byte pushed. The
stack grows downward: a push first decrements SP and then stores, a pop
reads and then increments. PUSH and POP move register pairs; CALL, RST
and interrupts push the return address; RET, RETI and RETN pop it.

SP can be loaded with `LD SP,nn`, `LD SP,(nn)`, `LD SP,HL` (or IX, IY),
stepped with `INC SP` and `DEC SP`, added to HL with `ADD HL,SP`, and
stored with `LD (nn),SP`. `EX (SP),HL` swaps HL with the word on top of
the stack without moving SP.

```panel
SP=LAST PUSHED
SP GOES DOWN
PUSH: SP-2
POP: SP+2
```

### PC {PC}

PC, the program counter, holds the address of the next byte to be
fetched. Jumps, calls, returns, restarts and interrupts change it; no
instruction reads it directly. A program can find where it is running
by calling the next instruction and popping the return address:

```asm
        CALL    HERE        ; pushes the address of HERE
HERE:   POP     HL          ; HL = address of HERE
```

At reset PC is 0000. On this card 0000 is the firmware's entry, which
disables interrupts and jumps to its start-up code at 0100 (ASM 359-362,
420-425).

```panel
PC=NEXT BYTE
RESET: PC=0000
CALL,POP HL=PC
0000=ROM ENTRY
```

### I and R {I R}

**I** is the interrupt page register. In interrupt mode 2 it supplies
the high byte of the vector table address. It is written with
`LD I,A` (ED 47) and read with `LD A,I` (ED 57).

**R** is the memory refresh register. Its low seven bits go up by one on
every opcode fetch (each M1 cycle), so a prefixed instruction adds two.
Bit 7 changes only when R is loaded with `LD R,A` (ED 4F). During each
fetch the CPU puts R on the low address lines (and I on the high ones) to
refresh dynamic RAM. Programs read it with `LD A,R` (ED 5F), usually as a
cheap varying number.

`LD A,I` and `LD A,R` take 9 T-states and set the flags: S and Z from
the value, H and N cleared, P/V a copy of IFF2 (whether interrupts were
enabled), C kept. This is the one way to read the interrupt-enable state.

The firmware reads I and R when it is entered and shows them as the
register pair IR (ASM 452-456, 1688).

```panel
I: IM 2 PAGE
R: +1 EACH M1
LD A,I ED 57
LD A,R ED 5F
LD A,I 9T
LD A,R 9T
LD A,I: P=IFF2
```

### At reset {RESET}

A reset sets PC to 0000, clears I and R, disables interrupts (IFF1 and
IFF2 both 0) and selects interrupt mode 0. The other registers are not
set to anything in particular and should be treated as unknown.

On this card the reset code starts by saving whatever the registers held,
so that a program stopped by a reset can be examined (ASM 147-149,
422-459), and then selects interrupt mode 1 itself (ASM 425).

```panel
RESET: PC=0000
RESET: I=0 R=0
RESET: DI
RESET: IM 0
REST NOT SET
ROM SETS IM 1
```

## Flags {FLAGS}

The F register holds six documented flags. Each instruction group's
topic says which it changes; this topic says what each one means.

| Bit | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|---|
| Flag | S | Z | (5) | H | (3) | P/V | N | C |

Four of them can be tested by conditional jumps, calls and returns: S,
Z, P/V and C. H and N exist for DAA and are not tested directly.

```panel
F: SZ-H-PNC
JP CC: S Z P C
H N: FOR DAA
```

### Layout {LAYOUT}

- Bit 7, **S**: sign.
- Bit 6, **Z**: zero.
- Bit 5: not documented (see Bits 5 and 3).
- Bit 4, **H**: half carry.
- Bit 3: not documented.
- Bit 2, **P/V**: parity or overflow.
- Bit 1, **N**: add/subtract.
- Bit 0, **C**: carry.

To see F as a byte, push it: `PUSH AF` then `POP HL` leaves the flags
in L.

```panel
BIT 7 S
BIT 6 Z
BIT 5 NO FLAG
BIT 4 H
BIT 3 NO FLAG
BIT 2 P/V
BIT 1 N
BIT 0 C
```

### Sign {S}

S is a copy of the top bit of the result: bit 7 for 8-bit results, bit
15 for ADC HL and SBC HL. Read as a two's-complement number, S=1 means
negative. The conditions are **P** (plus, S=0) and **M** (minus, S=1).

S is set by result in the 8-bit arithmetic and logic group, 8-bit INC
and DEC, the CB rotates and shifts, ADC/SBC HL, DAA, NEG, RLD/RRD,
`IN r,(C)` and `LD A,I`/`LD A,R`. ADD HL, 16-bit INC/DEC and the
accumulator rotates (RLCA...) keep it.

```panel
S=RESULT BIT 7
S=1 NEGATIVE
JP P IF S=0
JP M IF S=1
```

### Zero {Z}

Z is 1 when the result is zero. The conditions are **Z** and **NZ**.

Some instructions use it in their own way: BIT sets Z to the inverse of
the bit tested (Z=1 means the bit was 0); CPI/CPIR/CPD/CPDR set Z when A
matched the byte; INI, OUTI and the other block I/O instructions set Z
when B reaches zero.

16-bit INC and DEC do **not** change Z, so a loop counting BC down must
test it another way:

```asm
LOOP:   ...
        DEC     BC
        LD      A,B
        OR      C           ; Z=1 when BC=0
        JR      NZ,LOOP
```

```panel
Z SET IF 0
JP Z, JP NZ
BIT: Z=1 IF 0
CPI: Z IF SAME
INI: Z IF B=0
DEC BC: Z SAME
INC BC: Z SAME
```

### Half carry {H}

H is the carry out of bit 3 into bit 4 of an 8-bit addition, or the
borrow into bit 4 of a subtraction. For ADD HL, ADC HL and SBC HL it is
the carry or borrow between bits 11 and 12. DAA uses it, with N, to
correct a BCD result; nothing else reads it. AND sets it to 1; OR, XOR
and the shifts clear it. There is no condition for it.

```panel
H=CARRY BIT 3
ADD HL: BIT 11
H IS FOR DAA
AND H=1
OR XOR: H=0
NO JP ON H
```

### Parity/overflow {P}

P/V has several meanings, depending on the instruction:

- **Parity**, after AND, OR, XOR, the CB rotates and shifts, DAA,
  RLD/RRD and `IN r,(C)`: P/V=1 when the result has an even number of 1
  bits.
- **Overflow**, after ADD, ADC, SUB, SBC, CP, NEG, 8-bit INC/DEC and
  ADC/SBC HL: P/V=1 when the result, read as signed, is out of range,
  for example 7F+01 giving 80.
- **Count**, after LDI/LDD/CPI/CPD and their repeating forms: P/V=1 while
  BC is not yet zero.
- **Interrupt state**, after `LD A,I` and `LD A,R`: a copy of IFF2.

The conditions are **PE** (P/V=1, parity even or overflow) and **PO**
(P/V=0).

```panel
AND P=PARITY
P=1 IF EVEN
ADD P=OVERFLOW
7F+01: P=1
LDI P=BC NOT 0
LD A,I: P=IFF2
JP PE IF P=1
JP PO IF P=0
```

### Subtract {N}

N records whether the last arithmetic was a subtraction (1) or an
addition (0), so that DAA knows which correction to make. SUB, SBC, CP,
NEG, DEC, CPL, SBC HL and the block compares set it; additions, INC,
the logical operations and the rotates clear it. There is no condition
for it.

```panel
N=1 AFTER SUB
N=0 AFTER ADD
N IS FOR DAA
NO JP ON N
```

### Carry {C}

C is the carry out of bit 7 of an 8-bit addition (bit 15 of a 16-bit
one), or the borrow of a subtraction: after `CP n` or `SUB n`, C=1 means
A was less than n, taken as unsigned. Rotates and shifts put the bit
they push out into C. AND, OR and XOR clear it; SCF sets it; CCF inverts
it. INC and DEC, 8- and 16-bit, keep it, which lets a multi-byte loop
count with INC/DEC while carrying with ADC. The conditions are **C** and
**NC**.

```panel
C=CARRY BIT 7
SUB: C=BORROW
CP C IF A LESS
AND OR XOR C=0
SCF C=1
INC: C SAME
DEC: C SAME
JP C, JP NC
```

### Bits 5 and 3 {B5 B3}

Bits 5 and 3 of F are not documented. On most instructions they take
copies of bits 5 and 3 of the result (with some odd exceptions), and
programs should not depend on them. `POP AF` can set them to anything.

```panel
F BITS 5 AND 3
5 AND 3: UNDOC
DO NOT USE 5 3
```

### Condition codes {CC}

Conditional instructions name one of eight conditions, numbered 0-7 in
the opcode (the y field, see Encoding):

| cc | Name | True when | JP cc,nn | CALL cc,nn | RET cc | JR cc,e |
|---|---|---|---|---|---|---|
| 0 | NZ | Z=0 | C2 | C4 | C0 | 20 |
| 1 | Z | Z=1 | CA | CC | C8 | 28 |
| 2 | NC | C=0 | D2 | D4 | D0 | 30 |
| 3 | C | C=1 | DA | DC | D8 | 38 |
| 4 | PO | P/V=0 | E2 | E4 | E0 | |
| 5 | PE | P/V=1 | EA | EC | E8 | |
| 6 | P | S=0 | F2 | F4 | F0 | |
| 7 | M | S=1 | FA | FC | F8 | |

JR has only the first four. After a compare, `C` means "below"
(unsigned), `NC` "same or above", `Z` "equal".

```panel
CC=0 NZ
CC=1 Z
CC=2 NC
CC=3 C
CC=4 PO
CC=5 PE
CC=6 P
CC=7 M
```

## Encoding {DECODE}

Z80 opcodes are easiest to read in octal. Split the opcode byte into
three fields:

```
   bit   7 6 | 5 4 3 | 2 1 0
         x   |   y   |   z
               p   q
```

x is 0-3, y and z are 0-7, and y splits again into p (its top two bits,
0-3) and q (its low bit). Written in octal, the byte's three digits are
x, y and z: 78 hex is 170 octal, x=1 y=7 z=0, which is `LD A,B`. The
tables below say what each field selects; the four quarters of the
opcode space, x=0 to 3, follow.

The method is the one in Cristian Dinu's widely used "Decoding Z80
Opcodes" note; the tables here are written out afresh.

```panel
READ IN OCTAL
OPCODE=X Y Z
78 HEX=170 OCT
170 IS LD A,B
```

### Fields {FIELDS}

From a hex opcode:

- x = opcode / 64 (bits 7-6)
- y = (opcode / 8) AND 7 (bits 5-3)
- z = opcode AND 7 (bits 2-0)
- p = y / 2 (bits 5-4)
- q = y AND 1 (bit 3)

In most groups z picks the source register and y the destination, an
operation or a condition. For example 21 hex is 00 100 001: x=0, z=1,
q=0, p=2, which is `LD rp[2],nn`, that is `LD HL,nn`.

```panel
X=BITS 7-6
Y=BITS 5-3
Z=BITS 2-0
P=BITS 5-4
Q=BIT 3
```

### Code tables {CODES}

Four tables say what a field selects: the 8-bit register code, used in y
and z; the 16-bit register-pair code, in p; the arithmetic and logic
operation, in y; and the rotate or shift, in y of a CB-prefixed opcode.

```panel
R CODE IN Y, Z
RP CODE IN P
ALU OP IN Y
ROT IN CB Y
```

#### r table {R}

The 8-bit register code, used in y and z:

| r | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| | B | C | D | E | H | L | (HL) | A |

Code 6 is the memory operand (HL), which is slower than a register. With
a DD or FD prefix it becomes (IX+d) or (IY+d).

```panel
R=0 B
R=1 C
R=2 D
R=3 E
R=4 H
R=5 L
R=6 (HL)
R=7 A
```

#### rp tables {RP}

The 16-bit register-pair code, in p:

| p | 0 | 1 | 2 | 3 |
|---|---|---|---|---|
| rp | BC | DE | HL | SP |
| rp2 | BC | DE | HL | AF |

rp is used by the 16-bit loads, INC, DEC, ADD HL, ADC HL and SBC HL;
rp2 by PUSH and POP, where AF takes SP's place.

```panel
P=0 BC
P=1 DE
P=2 HL
P=3 SP
PUSH POP: 3=AF
```

#### alu table {ALU}

The arithmetic and logic operation, in y:

| y | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| | ADD A, | ADC A, | SUB | SBC A, | AND | XOR | OR | CP |

It appears twice in the opcode map: with a register operand as
`2 y z` octal (80-BF) and with an immediate as `3 y 6` (C6, CE, D6, DE,
E6, EE, F6, FE).

```panel
Y=0 ADD
Y=1 ADC
Y=2 SUB
Y=3 SBC
Y=4 AND
Y=5 XOR
Y=6 OR
Y=7 CP
```

#### rot table {ROT}

The rotate or shift, in y of a CB-prefixed opcode:

| y | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| | RLC | RRC | RL | RR | SLA | SRA | (SLL) | SRL |

Code 6 is undocumented (it shifts left and puts a 1 in bit 0). The
unprefixed opcodes 07, 0F, 17 and 1F are the short accumulator forms of
the first four: RLCA, RRCA, RLA and RRA.

```panel
Y=0 RLC
Y=1 RRC
Y=2 RL
Y=3 RR
Y=4 SLA
Y=5 SRA
Y=6 SLL UNDOC
Y=7 SRL
```

### 00-3F {00-3F}

x=0: loads, 16-bit arithmetic, INC/DEC, relative jumps and the
accumulator operations. By z:

| z | Instruction |
|---|---|
| 0 | by y: 0 NOP, 1 `EX AF,AF'`, 2 `DJNZ e`, 3 `JR e`, 4-7 `JR cc[y-4],e` |
| 1 | q=0 `LD rp[p],nn`; q=1 `ADD HL,rp[p]` |
| 2 | q=0 by p: 0 `LD (BC),A`, 1 `LD (DE),A`, 2 `LD (nn),HL`, 3 `LD (nn),A` |
| 2 | q=1 by p: 0 `LD A,(BC)`, 1 `LD A,(DE)`, 2 `LD HL,(nn)`, 3 `LD A,(nn)` |
| 3 | q=0 `INC rp[p]`; q=1 `DEC rp[p]` |
| 4 | `INC r[y]` |
| 5 | `DEC r[y]` |
| 6 | `LD r[y],n` |
| 7 | by y: 0 RLCA, 1 RRCA, 2 RLA, 3 RRA, 4 DAA, 5 CPL, 6 SCF, 7 CCF |

```panel
00-3F: X=0
READ Z 1ST
THEN Y OR P, Q
```

#### z=0 {Z0}

z=0, by y: 0 NOP, 1 `EX AF,AF'`, 2 `DJNZ e`, 3 `JR e`, 4-7
`JR cc[y-4],e`, the conditions NZ, Z, NC and C.

```panel
Y=0 NOP
Y=1 EX AF,AF'
Y=2 DJNZ
Y=3 JR
Y=4 JR NZ
Y=5 JR Z
Y=6 JR NC
Y=7 JR C
```

#### z=1 to 6 {Z1-6}

z=1 to 6 are the loads, the 16-bit arithmetic and INC/DEC. In z=1, 2
and 3, q picks between two instructions and p the register pair.

```panel
Z=1 LD RP,NN
Z=1 ADD HL,RP
Z=2 LD (ADDR)
Z=3 INC RP
Z=3 DEC RP
Z=4 INC R
Z=5 DEC R
Z=6 LD R,N
```

#### z=7 {Z7}

z=7 is the accumulator operations, by y: 0 RLCA, 1 RRCA, 2 RLA, 3 RRA,
4 DAA, 5 CPL, 6 SCF, 7 CCF.

```panel
Y=0 RLCA
Y=1 RRCA
Y=2 RLA
Y=3 RRA
Y=4 DAA
Y=5 CPL
Y=6 SCF
Y=7 CCF
```

### 40-7F {40-7F}

x=1 is `LD r[y],r[z]`: every register-to-register load, plus the loads
between a register and (HL). The one exception is 76, which would be
`LD (HL),(HL)` and is HALT instead.

```panel
40-7F: X=1
X=1: LD Y,Z
Y IS DEST
Z IS SOURCE
76 IS HALT
```

### 80-BF {80-BF}

x=2 is `alu[y] r[z]`: the eight arithmetic and logic operations with A
and a register or (HL). 80-87 is ADD, 88-8F ADC, 90-97 SUB, 98-9F SBC,
A0-A7 AND, A8-AF XOR, B0-B7 OR, B8-BF CP; the low three bits pick the
operand from the r table.

```panel
80 ADD
88 ADC
90 SUB
98 SBC
A0 AND
A8 XOR
B0 OR
B8 CP
```

### C0-FF {C0-FF}

x=3: returns, jumps, calls, the stack, and the prefixes. By z:

| z | Meaning |
|---|---|
| 0 | `RET cc[y]` |
| 1 | q=0: `POP rp2[p]`. q=1: p=0 RET, 1 EXX, 2 `JP (HL)`, 3 `LD SP,HL` |
| 2 | `JP cc[y],nn` |
| 3 | y=0 `JP nn`, 1 CB prefix, 2 `OUT (n),A`, 3 `IN A,(n)`, 4 `EX (SP),HL`, 5 `EX DE,HL`, 6 DI, 7 EI |
| 4 | `CALL cc[y],nn` |
| 5 | q=0: `PUSH rp2[p]`. q=1: p=0 `CALL nn`, 1 DD prefix, 2 ED prefix, 3 FD prefix |
| 6 | `alu[y] n` |
| 7 | `RST y*8` |

```panel
C0-FF: X=3
READ Z 1ST
THEN Y OR P, Q
```

#### By z {BY Z}

x=3 by z: returns, jumps, calls, the stack, and the prefixes. z=1, 3
and 5 each hold several instructions.

```panel
Z=0 RET CC
Z=1 POP (Q=0)
Z=2 JP CC,NN
Z=3 JP (Y=0)
Z=4 CALL CC,NN
Z=5 PUSH (Q=0)
Z=6 ALU N
Z=7 RST
```

#### z=1 {Z1}

z=1: with q=0, `POP rp2[p]`. With q=1, by p: 0 RET, 1 EXX, 2 `JP (HL)`,
3 `LD SP,HL`.

```panel
Q0 POP
Q1 P0 RET
Q1 P1 EXX
Q1 P2 JP (HL)
Q1 P3 LD SP,HL
```

#### z=3 {Z3}

z=3, by y: 0 `JP nn`, 1 CB prefix, 2 `OUT (n),A`, 3 `IN A,(n)`,
4 `EX (SP),HL`, 5 `EX DE,HL`, 6 DI, 7 EI.

```panel
Y=0 JP NN
Y=1 CB PREFIX
Y=2 OUT (N),A
Y=3 IN A,(N)
Y=4 EX (SP),HL
Y=5 EX DE,HL
Y=6 DI
Y=7 EI
```

#### z=5 {Z5}

z=5: with q=0, `PUSH rp2[p]`. With q=1, by p: 0 `CALL nn`, 1 DD prefix,
2 ED prefix, 3 FD prefix.

```panel
Q0 PUSH
Q1 P0 CALL NN
Q1 P1 DD (IX)
Q1 P2 ED
Q1 P3 FD (IY)
```

### CB prefix {CB}

After CB, the next byte is decoded with the same x/y/z fields:

| x | Instruction |
|---|---|
| 0 | `rot[y] r[z]` (rotates and shifts) |
| 1 | `BIT y,r[z]` |
| 2 | `RES y,r[z]` |
| 3 | `SET y,r[z]` |

So `BIT 7,A` is CB 7F (01 111 111), and `SET 0,(HL)` is CB C6.

```panel
CB X=0 ROTATE
CB X=1 BIT
CB X=2 RES
CB X=3 SET
CB: Y=BIT 0-7
CB: Z IS REG
CB 7F=BIT 7,A
```

### ED prefix {ED}

The ED page holds the instructions added to the 8080's set. Only x=1 and
part of x=2 are used:

| x=1, z | Instruction |
|---|---|
| 0 | `IN r[y],(C)` (y=6 is undocumented: flags only) |
| 1 | `OUT (C),r[y]` (y=6 is undocumented) |
| 2 | q=0 `SBC HL,rp[p]`, q=1 `ADC HL,rp[p]` |
| 3 | q=0 `LD (nn),rp[p]`, q=1 `LD rp[p],(nn)` |
| 4 | NEG (documented at ED 44) |
| 5 | RETN (ED 45), RETI (ED 4D) |
| 6 | IM 0 (ED 46), IM 1 (ED 56), IM 2 (ED 5E) |
| 7 | y=0 `LD I,A`, 1 `LD R,A`, 2 `LD A,I`, 3 `LD A,R`, 4 RRD, 5 RLD |

For x=2, z=0-3 with y=4-7 are the block instructions:

| y \ z | 0 | 1 | 2 | 3 |
|---|---|---|---|---|
| 4 | LDI | CPI | INI | OUTI |
| 5 | LDD | CPD | IND | OUTD |
| 6 | LDIR | CPIR | INIR | OTIR |
| 7 | LDDR | CPDR | INDR | OTDR |

The other ED opcodes either repeat these (the extra NEG, RETN and IM
copies) or do nothing, and are not documented.

ED 63 and ED 6B are long forms of `LD (nn),HL` and `LD HL,(nn)`: four
bytes and 20 T, against three bytes and 16 T for 22 and 2A. Assemblers
use the short ones.

```panel
ED: NOT 8080
ED X=1: MOST
ED X=2: LDIR
```

#### x=1, z=0 to 3 {Z0-3}

x=1, by z: 0 `IN r[y],(C)`, 1 `OUT (C),r[y]`, 2 `SBC HL,rp[p]` with q=0
and `ADC HL,rp[p]` with q=1, 3 `LD (nn),rp[p]` with q=0 and
`LD rp[p],(nn)` with q=1. For IN and OUT, y=6 is undocumented.

```panel
Z=0 IN R,(C)
Z=1 OUT (C),R
Z=2 Q0 SBC HL
Z=2 Q1 ADC HL
Z=3 LD (NN),RP
Z=3 LD RP,(NN)
Y=6 IN: UNDOC
```

#### x=1, z=4 to 7 {Z4-7}

x=1, by z: 4 NEG, 5 RETN and RETI, 6 IM 0, IM 1 and IM 2, and 7, by y:
0 `LD I,A`, 1 `LD R,A`, 2 `LD A,I`, 3 `LD A,R`, 4 RRD, 5 RLD.

```panel
Z=4 NEG
Z=5 RETN, RETI
Z=6 IM 0, 1, 2
Z=7 LD I,A ETC
```

#### x=1, z=7 {Z7}

x=1, z=7, by y: 0 `LD I,A`, 1 `LD R,A`, 2 `LD A,I`, 3 `LD A,R`, 4 RRD,
5 RLD.

```panel
Y=0 LD I,A
Y=1 LD R,A
Y=2 LD A,I
Y=3 LD A,R
Y=4 RRD
Y=5 RLD
```

#### x=2, ED A0-BB {A0-BB}

For x=2, z=0-3 with y=4-7 are the block instructions: z picks LD, CP,
IN or OUT, and y the direction and whether it repeats.

```panel
Z=0 LDI ETC
Z=1 CPI ETC
Z=2 INI ETC
Z=3 OUTI ETC
Y=4 INC ONCE
Y=5 DEC ONCE
Y=6 INC REPEAT
Y=7 DEC REPEAT
```

#### Long forms {LONG}

ED 63 and ED 6B are long forms of `LD (nn),HL` and `LD HL,(nn)`: four
bytes and 20 T, against three bytes and 16 T for 22 and 2A.

```panel
22 LD (NN),HL
2A LD HL,(NN)
22, 2A 3B 16T
ED 63=LONG 22
ED 6B=LONG 2A
ED 63 4B 20T
ED 6B 4B 20T
```

### DD and FD prefixes {DD FD}

DD (for IX) and FD (for IY) change the instruction that follows:

- HL becomes IX: `LD HL,nn` 21 becomes `LD IX,nn` DD 21, `ADD HL,BC`
  09 becomes `ADD IX,BC` DD 09 (and `ADD HL,HL` becomes `ADD IX,IX`).
- (HL) becomes (IX+d), with the displacement byte after the opcode:
  `LD (HL),n` 36 n becomes `LD (IX+d),n` DD 36 d n. In an instruction
  that uses (IX+d), H and L elsewhere stay H and L, so DD 66 d is
  `LD H,(IX+d)`.
- `JP (HL)`, `LD SP,HL`, `EX (SP),HL`, PUSH/POP HL and INC/DEC HL take
  IX in place of HL.

The prefix has no effect on EX DE,HL, EXX, or any ED instruction. Each
prefix adds 4 T-states, and (IX+d) forms add more for the
displacement. Applied to an instruction that uses H or L without (HL),
the prefix gives the undocumented IXh/IXl forms, which some assemblers
accept and the firmware's own instruction table lists (ASM 7487, 7694);
they are not covered here. That table also has slips (it gives
`LD HL,(nn)` as five bytes at ASM 7689), so check it before trusting it.

```panel
DD: HL IS IX
FD: HL IS IY
(HL) IS (IX+D)
DD FD: +4T
NO DD EX DE,HL
NO DD ON EXX
NO DD ON ED
```

### DD CB, FD CB {DDCB}

Rotates, shifts and bit operations on (IX+d) put the displacement before
the operation byte: `DD CB d op`, where op is the CB opcode that would
act on (HL) (z=6). `RLC (IX+5)` is DD CB 05 06; `SET 3,(IY-1)` is
FD CB FF DE. These are four bytes long; BIT takes 20 T, the others 23 T.

```panel
DD CB D OP
D IS 3RD BYTE
OP IS 4TH BYTE
OP=(HL) FORM
DD CB: 4 BYTES
DD CB BIT 20T
DD CB REST 23T
```

## Load and exchange {LOAD}

The loads, the stack operations, the exchanges and the block instructions
copy or swap bytes between registers and memory. Only the block
instructions, `LD A,I`, `LD A,R` and `POP AF` change a flag, and
`EX AF,AF'` swaps in the other F.

```panel
LD: NO FLAGS
EX: NO FLAGS
LDIR: BC=COUNT
LOW BYTE 1ST
```

### 8-bit load {LD 8}

`LD dest,source` copies a byte. None of the 8-bit loads changes a flag,
except `LD A,I` and `LD A,R`.

| Instruction | Bytes | Opcode | T |
|---|---|---|---|
| `LD r,r'` | 1 | 40+8r+r' | 4 |
| `LD r,n` | 2 | 06+8r n | 7 |
| `LD r,(HL)` | 1 | 46+8r | 7 |
| `LD r,(IX+d)` | 3 | DD 46+8r d | 19 |
| `LD (HL),r` | 1 | 70+r | 7 |
| `LD (IX+d),r` | 3 | DD 70+r d | 19 |
| `LD (HL),n` | 2 | 36 n | 10 |
| `LD (IX+d),n` | 4 | DD 36 d n | 19 |
| `LD A,(BC)` | 1 | 0A | 7 |
| `LD A,(DE)` | 1 | 1A | 7 |
| `LD A,(nn)` | 3 | 3A nn | 13 |
| `LD (BC),A` | 1 | 02 | 7 |
| `LD (DE),A` | 1 | 12 | 7 |
| `LD (nn),A` | 3 | 32 nn | 13 |
| `LD A,I` | 2 | ED 57 | 9 |
| `LD A,R` | 2 | ED 5F | 9 |
| `LD I,A` | 2 | ED 47 | 9 |
| `LD R,A` | 2 | ED 4F | 9 |

Here r and r' are register codes from the r table (B=0 ... L=5, A=7).

```panel
LD: NO FLAGS
LD A,I: FLAGS
LD A,R: FLAGS
```

#### LD r,r' {R,R}

<!-- ops: 1.. -->

Copies one register to another: opcode 40 + 8 x dest + source, one
byte, 4 T. `LD A,B` is 78, `LD B,A` is 47, `LD H,L` is 65. Loading a
register into itself (40, 49 ...) is legal and does nothing.

```panel
LD R,R' 1B 4T
40+8*DST+SRC
LD A,B IS 78
LD B,A IS 47
LD H,L IS 65
```

#### LD r,n {R,N}

<!-- ops: 0.6 -->

Loads a constant: opcode 06 + 8 x r, then the byte; two bytes, 7 T.

| r | B | C | D | E | H | L | A |
|---|---|---|---|---|---|---|---|
| op | 06 | 0E | 16 | 1E | 26 | 2E | 3E |

`XOR A` (AF) clears A in one byte and 4 T, but it also changes the
flags; `LD A,0` (3E 00) does not.

```panel
LD R,N 2B 7T
LD B,N 06
LD C,N 0E
LD D,N 16
LD E,N 1E
LD H,N 26
LD L,N 2E
LD A,N 3E
```

#### Loads from memory {READ}

<!-- ops: 1.6 -->

A register is loaded from (HL) with opcode 46 + 8 x r (one byte, 7 T),
or from (IX+d) with DD 46+8r d (three bytes, 19 T; FD for IY).

| r | B | C | D | E | H | L | A |
|---|---|---|---|---|---|---|---|
| (HL) | 46 | 4E | 56 | 5E | 66 | 6E | 7E |

`LD H,(HL)` and `LD L,(HL)` are allowed; the pointer is used before it
is overwritten. In `LD H,(IX+d)` (DD 66 d) H is H, not part of IX.

```panel
R,(HL) 1B 7T
(HL): 46+8*R
LD A,(HL) 7E
(IX+D): 3B 19T
IX: DD OP D
IY: FD OP D
```

#### Stores to memory {STORE}

<!-- ops: 16. 066 -->

A register is stored at (HL) with opcode 70 + r (one byte, 7 T), or at
(IX+d) with DD 70+r d (three bytes, 19 T). A constant is stored with
`LD (HL),n`, 36 n (two bytes, 10 T), or `LD (IX+d),n`, DD 36 d n (four
bytes, 19 T): the displacement comes before the constant.

| r | B | C | D | E | H | L | A |
|---|---|---|---|---|---|---|---|
| (HL),r | 70 | 71 | 72 | 73 | 74 | 75 | 77 |

76 is not `LD (HL),(HL)` but HALT.

```panel
(HL),R 1B 7T
(HL),R: 70+R
LD (HL),N 36 N
(HL),N 2B 10T
(IX+D),R 19T
IX: DD 70+R D
IX: DD 36 D N
(IX+D),N 19T
```

#### Through BC, DE, nn {A ONLY}

<!-- ops: 002 012 022 032 062 072 -->

These forms work with A only:

| Instruction | Opcode | Bytes | T |
|---|---|---|---|
| `LD A,(BC)` | 0A | 1 | 7 |
| `LD A,(DE)` | 1A | 1 | 7 |
| `LD A,(nn)` | 3A nn | 3 | 13 |
| `LD (BC),A` | 02 | 1 | 7 |
| `LD (DE),A` | 12 | 1 | 7 |
| `LD (nn),A` | 32 nn | 3 | 13 |

To load another register from a fixed address, go through A, or point
HL at it.

```panel
(BC): A ONLY
(DE): A ONLY
(BC) (DE) 7T
LD A,(NN) 13T
```

##### LD A,(BC), (DE), (nn) {GET}

`LD A,(BC)` is 0A and `LD A,(DE)` 1A, one byte and 7 T each;
`LD A,(nn)` is 3A nn, three bytes and 13 T.

```panel
LD A,(BC) 0A
LD A,(DE) 1A
(BC) 1B 7T
(DE) 1B 7T
LD A,(NN) 3A
(NN) 3B 13T
```

##### LD (BC), (DE), (nn),A {PUT}

`LD (BC),A` is 02 and `LD (DE),A` 12, one byte and 7 T each;
`LD (nn),A` is 32 nn, three bytes and 13 T.

```panel
LD (BC),A 02
LD (DE),A 12
(BC) 1B 7T
(DE) 1B 7T
LD (NN),A 32
(NN) 3B 13T
```

#### I and R loads {I R}

<!-- ops: ed1[0123]7 -->

| Instruction | Opcode | T | Flags |
|---|---|---|---|
| `LD A,I` | ED 57 | 9 | S Z set by value, H=0, N=0, P/V=IFF2, C kept |
| `LD A,R` | ED 5F | 9 | the same |
| `LD I,A` | ED 47 | 9 | none |
| `LD R,A` | ED 4F | 9 | none |

P/V after `LD A,I` tells whether interrupts were enabled, which lets a
routine disable them and later restore the caller's state:

```asm
        LD      A,I         ; P/V = IFF2
        DI
        PUSH    AF          ; remember it
        ...                 ; work with interrupts off
        POP     AF
        JP      PO,STAYOFF  ; they were off: leave them off
        EI
STAYOFF:
```

On NMOS Z80s, if an interrupt is accepted during `LD A,I` or `LD A,R`
the copied P/V can read 0 even though interrupts were on; code that
must be exact checks twice.

```panel
LD A,I 9T
LD I,A 9T
LD A,I: P=IFF2
```

##### LD A,I and LD A,R {GET}

`LD A,I` is ED 57 and `LD A,R` ED 5F, 9 T. S and Z are set by the
value, H=0, N=0, P/V=IFF2 and C is kept.

```panel
LD A,I ED 57
LD A,R ED 5F
LD A,I 9T
LD A,R 9T
S Z FROM A
H=0 N=0
P/V=IFF2
C SAME
```

##### LD I,A and LD R,A {PUT}

`LD I,A` is ED 47 and `LD R,A` ED 4F, 9 T. No flag changes.

```panel
LD I,A ED 47
LD R,A ED 4F
LD I,A 9T
LD R,A 9T
NO FLAGS
```

### 16-bit load {LD 16}

Loads and stack operations on register pairs and the index registers.
None of them changes a flag, except `POP AF`, which loads F.

| Instruction | Bytes | Opcode | T |
|---|---|---|---|
| `LD rp,nn` | 3 | 01/11/21/31 nn | 10 |
| `LD IX,nn` | 4 | DD 21 nn | 14 |
| `LD HL,(nn)` | 3 | 2A nn | 16 |
| `LD rp,(nn)` | 4 | ED 4B/5B/6B/7B nn | 20 |
| `LD IX,(nn)` | 4 | DD 2A nn | 20 |
| `LD (nn),HL` | 3 | 22 nn | 16 |
| `LD (nn),rp` | 4 | ED 43/53/63/73 nn | 20 |
| `LD (nn),IX` | 4 | DD 22 nn | 20 |
| `LD SP,HL` | 1 | F9 | 6 |
| `LD SP,IX` | 2 | DD F9 | 10 |
| `PUSH qq` | 1 | C5/D5/E5/F5 | 11 |
| `PUSH IX` | 2 | DD E5 | 15 |
| `POP qq` | 1 | C1/D1/E1/F1 | 10 |
| `POP IX` | 2 | DD E1 | 14 |

rp is BC, DE, HL, SP in that order; qq is BC, DE, HL, AF.

```panel
LD: NO FLAGS
POP AF LOADS F
LOW BYTE 1ST
```

#### LD rp,nn {RP,NN}

<!-- ops: 0[0246]1 -->

Loads a 16-bit constant into a pair: 01 BC, 11 DE, 21 HL, 31 SP, then
the constant low byte first; three bytes, 10 T. `LD IX,nn` is DD 21 nn
(four bytes, 14 T), `LD IY,nn` FD 21 nn.

```panel
LD BC,NN 01
LD DE,NN 11
LD HL,NN 21
LD SP,NN 31
LD RP 3B 10T
LD IX,NN DD 21
LD IX 4B 14T
LOW BYTE 1ST
```

#### To and from (nn) {(NN)}

<!-- ops: 042 052 ed1.3 -->

A pair is loaded from, or stored at, a fixed address: the low byte at
nn, the high byte at nn+1.

| | Load from (nn) | Store at (nn) |
|---|---|---|
| HL | 2A nn, 16 T | 22 nn, 16 T |
| BC | ED 4B nn, 20 T | ED 43 nn, 20 T |
| DE | ED 5B nn, 20 T | ED 53 nn, 20 T |
| SP | ED 7B nn, 20 T | ED 73 nn, 20 T |
| IX | DD 2A nn, 20 T | DD 22 nn, 20 T |
| IY | FD 2A nn, 20 T | FD 22 nn, 20 T |

HL has the short three-byte forms from the 8080; the others need a
prefix. (ED 6B and ED 63 also do HL, in four bytes.)

```panel
LD HL,(NN) 16T
OTHER RP 20T
IX IY 20T
LOW BYTE AT NN
```

##### Load from (nn) {LOAD}

A pair is loaded from a fixed address: HL with 2A nn in 16 T; BC, DE
and SP with ED 4B, ED 5B and ED 7B, IX with DD 2A and IY with FD 2A, in
20 T.

```panel
LD HL,(NN) 2A
LD HL,(NN) 16T
BC,(NN) ED 4B
DE,(NN) ED 5B
SP,(NN) ED 7B
IX,(NN) DD 2A
IY,(NN) FD 2A
ALL BUT HL 20T
```

##### Store at (nn) {STORE}

A pair is stored at a fixed address: HL with 22 nn in 16 T; BC, DE and
SP with ED 43, ED 53 and ED 73, IX with DD 22 and IY with FD 22, in
20 T.

```panel
LD (NN),HL 22
LD (NN),HL 16T
(NN),BC ED 43
(NN),DE ED 53
(NN),SP ED 73
(NN),IX DD 22
(NN),IY FD 22
ALL BUT HL 20T
```

#### LD SP,HL {SP,HL}

<!-- ops: 371 -->

Copies HL into SP: F9, one byte, 6 T. `LD SP,IX` is DD F9 and
`LD SP,IY` FD F9, 10 T each. There is no instruction to copy SP out
again; `LD HL,0` then `ADD HL,SP` does it, or `LD (nn),SP`.

```panel
LD SP,HL F9
LD SP,HL 1B 6T
LD SP,IX DD F9
LD SP,IY FD F9
LD SP,IX 10T
NO LD HL,SP
USE ADD HL,SP
```

#### PUSH {PUSH}

<!-- ops: 3[0246]5 -->

Decrements SP by two and stores a pair there, high byte at the higher
address: C5 BC, D5 DE, E5 HL, F5 AF, one byte, 11 T. `PUSH IX` is DD E5
and `PUSH IY` FD E5, 15 T.

```panel
PUSH BC C5
PUSH DE D5
PUSH HL E5
PUSH AF F5
PUSH 1B 11T
PUSH IX DD E5
PUSH IY FD E5
PUSH IX 15T
```

#### POP {POP}

<!-- ops: 3[0246]1 -->

Loads a pair from the top of the stack and adds two to SP: C1 BC, D1 DE,
E1 HL, F1 AF, one byte, 10 T. `POP IX` is DD E1 and `POP IY` FD E1, 14 T.
`POP AF` sets every flag from the popped byte.

```panel
POP BC C1
POP DE D1
POP HL E1
POP AF F1
POP 1B 10T
POP IX DD E1
POP IX 14T
POP AF SETS F
```

### Exchange {TRADE}

Exchanges swap two registers, or a register and the top of the stack,
in one instruction. None changes a flag (EX AF,AF' brings in the other
F).

| Instruction | Opcode | Bytes | T |
|---|---|---|---|
| `EX DE,HL` | EB | 1 | 4 |
| `EX AF,AF'` | 08 | 1 | 4 |
| `EXX` | D9 | 1 | 4 |
| `EX (SP),HL` | E3 | 1 | 19 |
| `EX (SP),IX` | DD E3 | 2 | 23 |

```panel
EX: 1B 4T
EX (SP),HL 19T
EX: NO FLAGS
```

#### EX DE,HL {DE,HL}

<!-- ops: 353 -->

Swaps DE and HL: EB, 4 T. It is the quick way to use DE as a pointer
with the instructions that only take HL, and to move a result from HL to
DE. A DD or FD prefix does not turn it into an IX form.

```panel
EX DE,HL EB
EX DE,HL 1B 4T
NO FLAGS
EX DE,HL NO IX
```

#### EX AF,AF' {AF,AF'}

<!-- ops: 010 -->

Swaps A and F with A' and F': 08, 4 T. See the alternate set under
Registers, and note that the card's interrupt code uses AF' (ASM
389-393).

```panel
EX AF,AF' 08
EX AF,AF' 4T
ISR USES AF'
```

#### EXX {PAIRS}

<!-- ops: 331 -->

Swaps BC, DE and HL with BC', DE' and HL': D9, 4 T. With interrupts off,
EXX gives a routine three more pairs for nothing; with them on, the card's
interrupt code changes HL' (and AF') and v1.5 leaves BC' and DE' alone
(ASM 389-393, 3836-3958).

```panel
EXX D9
EXX 1B 4T
EXX: BC DE HL
ISR USES HL'
ISR USES AF'
```

#### EX (SP),HL {(SP)}

<!-- ops: 343 -->

Swaps HL with the word on top of the stack, leaving SP alone: E3, 19 T.
`EX (SP),IX` is DD E3 and `EX (SP),IY` FD E3, 23 T. Inside a subroutine
the top of the stack is the return address, so `EX (SP),HL` fetches it
for inspection or changes it. The firmware's PRINTI uses this to print a
string placed straight after the CALL and then return past it (ASM
2003-2006).

```panel
EX (SP),HL E3
EX (SP),HL 19T
(SP),IX DD E3
(SP),IY FD E3
EX (SP),IX 23T
SP NOT CHANGED
(SP)=RET ADDR
```

### Block transfer and search {LDIR}

Each of these moves or compares one byte and steps the pointers and the
counter; the repeating forms loop until done. HL is the source pointer,
DE the destination, BC the count. The repeating forms take 21 T for
each byte but the last and 16 T for the last. An interrupt can be taken
between bytes: the instruction is simply restarted afterwards.

If BC is 0 at the start, a repeating form runs 65536 times, not zero.

| Instruction | Opcode | T |
|---|---|---|
| LDI | ED A0 | 16 |
| LDIR | ED B0 | 21/16 |
| LDD | ED A8 | 16 |
| LDDR | ED B8 | 21/16 |
| CPI | ED A1 | 16 |
| CPIR | ED B1 | 21/16 |
| CPD | ED A9 | 16 |
| CPDR | ED B9 | 21/16 |

At 4 MHz, LDIR moves a byte every 5.25 us, about 190 KB a second.

```panel
LDIR HL SOURCE
LDIR DE DEST
LDIR BC COUNT
BC=0 IS 65536
```

#### LDI and LDIR {LDI}

<!-- ops: ed2[46]0 -->

LDI copies the byte at (HL) to (DE), adds one to HL and DE, and
subtracts one from BC. LDIR repeats that until BC is zero, copying a
block upward through memory.

Flags: H=0, N=0, P/V=1 if BC is not zero afterwards (so after LDIR,
P/V=0); S, Z and C kept.

To fill memory, store the first byte and copy the block onto itself one
byte on:

```asm
        LD      HL,BUF
        LD      DE,BUF+1
        LD      BC,LEN-1
        LD      (HL),0
        LDIR                ; BUF..BUF+LEN-1 = 0
```

```panel
LDI ED A0
LDIR ED B0
LDI 16T
LDIR 21/16T
HL+1 DE+1 BC-1
P/V=0 IF BC=0
H=0 N=0
S Z C SAME
```

#### LDD and LDDR {LDD}

<!-- ops: ed2[57]0 -->

LDD is LDI going down: it copies (HL) to (DE), then subtracts one from
HL, DE and BC. LDDR repeats until BC is zero. Flags as LDI.

When source and destination overlap, copy away from the overlap: if the
destination is above the source, start at the top ends with LDDR; if it
is below, use LDIR from the bottom.

```panel
LDD ED A8
LDDR ED B8
LDD 16T
LDDR 21/16T
HL-1 DE-1 BC-1
P/V=0 IF BC=0
DE ABOVE: LDDR
```

#### CPI and CPIR {CPI}

<!-- ops: ed2[46]1 -->

CPI compares A with (HL) as `CP (HL)` would, adds one to HL and
subtracts one from BC. CPIR repeats until it finds a byte equal to A
or BC reaches zero.

Flags: S, Z and H from the compare (Z=1 means a match), P/V=1 if BC is
not zero afterwards, N=1, C kept. After CPIR, Z tells whether the byte
was found, and HL points one past it.

```asm
        LD      HL,TEXT
        LD      BC,LEN
        LD      A,' '
        CPIR                ; find the first space
        JR      NZ,NONE     ; Z=0: no space in LEN bytes
        DEC     HL          ; HL = address of the space
```

```panel
CPI ED A1
CPIR ED B1
CPI 16T
CPIR 21/16T
CPI: CP (HL)
HL+1 BC-1
Z=1 IF FOUND
P/V=0 IF BC=0
```

#### CPD and CPDR {CPD}

<!-- ops: ed2[57]1 -->

CPD and CPDR search downward: as CPI and CPIR, but HL is decremented.
After a successful CPDR, HL points one below the byte found.

```panel
CPD ED A9
CPDR ED B9
CPD 16T
CPDR 21/16T
CPD: CP (HL)
HL-1 BC-1
Z=1 IF FOUND
P/V=0 IF BC=0
```

## Arithmetic and logic {ALU}

The 8-bit operations work on A and one operand. The 16-bit ones add and
subtract on HL, IX and IY, and step any register pair up or down.

```panel
8 BIT: ON A
16 BIT: ON HL
ADD A,R 1B 4T
ADD HL,RP 11T
```

### 8-bit arithmetic and logic {ALU 8}

The eight ALU operations work on A and one operand, and leave the
result in A (CP leaves A alone). INC and DEC work on any register or
memory byte.

| Operand | Form | Bytes | T |
|---|---|---|---|
| register | base + r | 1 | 4 |
| constant | imm n | 2 | 7 |
| (HL) | base + 6 | 1 | 7 |
| (IX+d) | DD, base + 6, d | 3 | 19 |

| Op | base | imm | S | Z | H | P/V | N | C |
|---|---|---|---|---|---|---|---|---|
| ADD | 80 | C6 | * | * | * | V | 0 | * |
| ADC | 88 | CE | * | * | * | V | 0 | * |
| SUB | 90 | D6 | * | * | * | V | 1 | * |
| SBC | 98 | DE | * | * | * | V | 1 | * |
| AND | A0 | E6 | * | * | 1 | P | 0 | 0 |
| XOR | A8 | EE | * | * | 0 | P | 0 | 0 |
| OR | B0 | F6 | * | * | 0 | P | 0 | 0 |
| CP | B8 | FE | * | * | * | V | 1 | * |

`*` is set by the result, V is overflow, P is parity.

The assembler is written `ADD A,B`, `ADC A,B` and `SBC A,B`, but just
`SUB B`, `AND B`, `XOR B`, `OR B` and `CP B`.

```panel
RESULT IN A
CP: A SAME
OP R: 1B 4T
OP N: 2B 7T
```

#### Operand forms {ARGS}

Each operation has four forms. The register form is the base opcode
plus the r code (B=0 ... L=5, A=7); (HL) is r=6. The constant form is
a separate opcode followed by the byte. The index form is DD or FD, the
(HL) opcode, then the displacement.

| | ADD example | Bytes | T |
|---|---|---|---|
| r | `ADD A,C` 81 | 1 | 4 |
| n | `ADD A,5` C6 05 | 2 | 7 |
| (HL) | `ADD A,(HL)` 86 | 1 | 7 |
| (IX+d) | `ADD A,(IX+2)` DD 86 02 | 3 | 19 |

```panel
OP R: BASE+R
OP R: 1B 4T
OP N: 2B 7T
(HL): BASE+6
(HL): 1B 7T
DD BASE+6 D
(IX+D) 3B 19T
```

#### ADD {ADD}

<!-- ops: 20. 306 -->

`ADD A,s` adds s to A. C is the carry out of bit 7, H the carry out of
bit 3, P/V is signed overflow (two positives giving a negative or two
negatives a positive), N=0. `ADD A,A` doubles A, a one-byte shift left.

```panel
ADD A,R 80+R
ADD A,N C6 N
ADD: A=A+S
C=CARRY BIT 7
H=CARRY BIT 3
P/V=OVERFLOW
N=0
```

#### ADC {ADC}

<!-- ops: 21. 316 -->

`ADC A,s` adds s and the carry flag to A. Flags as ADD. It carries a sum
on into the next byte of a longer number:

```asm
        LD      A,(X)       ; 16-bit X = X + Y, low byte first
        LD      HL,Y
        ADD     A,(HL)
        LD      (X),A
        LD      A,(X+1)
        INC     HL
        ADC     A,(HL)      ; plus the carry from the low byte
        LD      (X+1),A
```

```panel
ADC A,R 88+R
ADC A,N CE N
ADC: A=A+S+C
FLAGS AS ADD
```

#### SUB {SUB}

<!-- ops: 22. 326 -->

`SUB s` subtracts s from A. C is set when a borrow was needed (s was
larger than A, unsigned), H on a borrow from bit 4, P/V on signed
overflow, N=1. `SUB A` clears A and sets Z.

```panel
SUB R 90+R
SUB N D6 N
SUB: A=A-S
C=1 IF A LESS
H=BORROW BIT 4
P/V=OVERFLOW
N=1
SUB A: A=0 Z=1
```

#### SBC {SBC}

<!-- ops: 23. 336 -->

`SBC A,s` subtracts s and the carry flag from A. Flags as SUB. It is
the subtract counterpart of ADC, for the higher bytes of a long number.

`SBC A,A` gives 00 when C was 0 and FF when it was 1, a common way to
turn the carry into a mask.

```panel
SBC A,R 98+R
SBC A,N DE N
SBC: A=A-S-C
FLAGS AS SUB
C=0 SBC A,A=00
C=1 SBC A,A=FF
```

#### AND {AND}

<!-- ops: 24. 346 -->

`AND s` keeps the bits set in both. H=1, C=0, N=0, P/V is parity.
`AND n` masks off bits; `AND A` leaves A alone and sets S, Z and P from
it while clearing C.

```panel
AND R A0+R
AND N E6 N
AND H=1
AND C=0
AND N=0
P/V=PARITY
AND A TESTS A
```

#### XOR {XOR}

<!-- ops: 25. 356 -->

`XOR s` flips the bits of A that are set in s. H=0, C=0, N=0, P/V is
parity. `XOR A` is the one-byte way to clear A (and C), and `XOR FF`
inverts it, like CPL but setting the flags.

```panel
XOR R A8+R
XOR N EE N
XOR H=0
XOR C=0
XOR N=0
P/V=PARITY
XOR A: A=0 C=0
```

#### OR {OR}

<!-- ops: 26. 366 -->

`OR s` sets the bits of A that are set in s. H=0, C=0, N=0, P/V is
parity. `OR A` tests A as `AND A` does. To test whether a pair is zero,
`LD A,B` then `OR C`.

```panel
OR R B0+R
OR N F6 N
OR H=0
OR C=0
OR N=0
P/V=PARITY
OR A TESTS A
```

#### CP {CP}

<!-- ops: 27. 376 -->

`CP s` subtracts s from A for the flags only; A is kept. After it:

| Test | Flag | Jump |
|---|---|---|
| A = s | Z=1 | `JR Z` |
| A <> s | Z=0 | `JR NZ` |
| A < s (unsigned) | C=1 | `JR C` |
| A >= s (unsigned) | C=0 | `JR NC` |

For signed bytes, A < s when S and P/V differ: S alone is wrong when the
subtraction overflowed.

```panel
CP R B8+R
CP N FE N
CP: A SAME
Z=1 IF A=S
C=1 IF A LESS
N=1
SIGNED S XOR P
```

#### INC and DEC {INCDEC}

INC and DEC work on any register or memory byte: one byte and 4 T for a
register, 11 T for (HL), three bytes and 23 T for (IX+d). C is kept.

```panel
INC DEC R 4T
INC (HL) 11T
INC (IX+D) 23T
INC: C SAME
```

##### INC {INC}

<!-- ops: 0.4 -->

`INC s` adds one to a register or memory byte. C is kept, which is what
lets INC step a loop counter inside multi-byte arithmetic. P/V=1 when
the value went from 7F to 80; Z=1 when it went from FF to 00; N=0.

| Form | Opcode | Bytes | T |
|---|---|---|---|
| `INC r` | 04+8r | 1 | 4 |
| `INC (HL)` | 34 | 1 | 11 |
| `INC (IX+d)` | DD 34 d | 3 | 23 |

r opcodes: B 04, C 0C, D 14, E 1C, H 24, L 2C, A 3C.

```panel
INC R 04+8*R
INC R 1B 4T
INC (HL) 34
INC (HL) 11T
DD 34 D 3B 23T
C SAME
P/V: 7F TO 80
```

##### DEC {DEC}

<!-- ops: 0.5 -->

`DEC s` subtracts one. C is kept; P/V=1 when the value went from 80 to
7F; Z=1 when it reached 00; N=1.

| Form | Opcode | Bytes | T |
|---|---|---|---|
| `DEC r` | 05+8r | 1 | 4 |
| `DEC (HL)` | 35 | 1 | 11 |
| `DEC (IX+d)` | DD 35 d | 3 | 23 |

r opcodes: B 05, C 0D, D 15, E 1D, H 25, L 2D, A 3D.

```panel
DEC R 05+8*R
DEC R 1B 4T
DEC (HL) 35
DEC (HL) 11T
DD 35 D 3B 23T
C SAME
P/V: 80 TO 7F
```

### 16-bit arithmetic {ALU 16}

Adds and subtracts on HL (or IX, IY), and increments and decrements on
any pair. INC and DEC on pairs change no flag at all.

| Instruction | Opcode | Bytes | T |
|---|---|---|---|
| `ADD HL,rp` | 09/19/29/39 | 1 | 11 |
| `ADC HL,rp` | ED 4A/5A/6A/7A | 2 | 15 |
| `SBC HL,rp` | ED 42/52/62/72 | 2 | 15 |
| `ADD IX,pp` | DD 09/19/29/39 | 2 | 15 |
| `INC rp` | 03/13/23/33 | 1 | 6 |
| `INC IX` | DD 23 | 2 | 10 |
| `DEC rp` | 0B/1B/2B/3B | 1 | 6 |
| `DEC IX` | DD 2B | 2 | 10 |

rp is BC, DE, HL, SP; for `ADD IX`, pp is BC, DE, IX, SP.

```panel
ADD HL,RP 11T
ADC HL,RP 15T
INC RP 6T
INC RP NO FLAG
```

#### ADD HL,rp {ADD HL}

<!-- ops: 0[1357]1 -->

Adds a pair to HL: 09 BC, 19 DE, 29 HL, 39 SP; 11 T. Only H (carry from
bit 11), N=0 and C (carry from bit 15) change; S, Z and P/V are kept, so
Z cannot test the result. `ADD HL,HL` shifts HL left one bit.

```panel
ADD HL,BC 09
ADD HL,DE 19
ADD HL,HL 29
ADD HL,SP 39
ADD HL 1B 11T
C=CARRY BIT 15
H=CARRY BIT 11
S Z P/V SAME
```

#### ADC HL,rp {ADC HL}

<!-- ops: ed1[1357]2 -->

Adds a pair and the carry to HL: ED 4A BC, ED 5A DE, ED 6A HL, ED 7A
SP; 15 T. All flags are set: S, Z, H, P/V (overflow), N=0, C.

```panel
ADC HL,BC ED4A
ADC HL,DE ED5A
ADC HL,HL ED6A
ADC HL,SP ED7A
ADC HL 2B 15T
ALL FLAGS SET
N=0
P/V=OVERFLOW
```

#### SBC HL,rp {SBC HL}

<!-- ops: ed1[0246]2 -->

Subtracts a pair and the carry from HL: ED 42 BC, ED 52 DE, ED 62 HL,
ED 72 SP; 15 T. All flags set, N=1. There is no 16-bit subtract without
carry, so clear C first:

```asm
        OR      A           ; C = 0
        SBC     HL,DE       ; HL = HL - DE, Z=1 if they were equal
        ADD     HL,DE       ; put HL back: a 16-bit compare
```

```panel
SBC HL,BC ED42
SBC HL,DE ED52
SBC HL,HL ED62
SBC HL,SP ED72
SBC HL 2B 15T
ALL FLAGS SET
N=1
CLEAR C: OR A
```

#### ADD IX,pp {ADD IX}

<!-- ops: dd0[1357]1 fd0[1357]1 -->

Adds a pair to IX: DD 09 BC, DD 19 DE, DD 29 IX, DD 39 SP; 15 T. Flags
as `ADD HL`. With FD it adds to IY, and FD 29 is `ADD IY,IY`. There is
no ADC or SBC on IX or IY.

```panel
ADD IX,BC DD09
ADD IX,DE DD19
ADD IX,IX DD29
ADD IX,SP DD39
ADD IX 2B 15T
FD FOR ADD IY
NO ADC IX
NO SBC IX
```

#### INC rp {INC16}

<!-- ops: 0[0246]3 -->

Adds one to a pair: 03 BC, 13 DE, 23 HL, 33 SP; 6 T. `INC IX` is DD 23,
10 T. No flags change, so a loop on a 16-bit count tests it with A:

```asm
LOOP:   ...
        DEC     BC
        LD      A,B
        OR      C
        JR      NZ,LOOP
```

```panel
INC BC 03
INC DE 13
INC HL 23
INC SP 33
INC RP 6T
INC IX DD 23
INC IX 10T
NO FLAGS
```

#### DEC rp {DEC16}

<!-- ops: 0[1357]3 -->

Subtracts one from a pair: 0B BC, 1B DE, 2B HL, 3B SP; 6 T. `DEC IX`
is DD 2B, 10 T. No flags change.

```panel
DEC BC 0B
DEC DE 1B
DEC HL 2B
DEC SP 3B
DEC RP 6T
DEC IX DD 2B
DEC IX 10T
NO FLAGS
```

## Rotate, shift and bit {BIT}

The rotates and shifts move the bits of a byte along; BIT, SET and RES
test, set and clear one bit. All of them take the CB prefix except the
four short rotates of A, and RLD and RRD.

```panel
CB OP R 2B 8T
RLCA 1B 4T
BIT B,R IS CB
```

### Rotate and shift {SHIFT}

Four short rotates work on A alone; the CB-prefixed group rotates or
shifts any register or memory byte; RLD and RRD rotate four-bit digits
between A and memory.

| Group | Opcode | Bytes | T | Flags |
|---|---|---|---|---|
| RLCA RRCA RLA RRA | 07 0F 17 1F | 1 | 4 | H=0 N=0 C; S Z P/V kept |
| op r | CB op+r | 2 | 8 | S Z P set, H=0 N=0 C |
| op (HL) | CB op+6 | 2 | 15 | the same |
| op (IX+d) | DD CB d op+6 | 4 | 23 | the same |
| RLD RRD | ED 6F, ED 67 | 2 | 18 | S Z P set from A, H=0 N=0, C kept |

The CB op bases are RLC 00, RRC 08, RL 10, RR 18, SLA 20, SRA 28, SRL
38. (CB 30-37 is the undocumented SLL, which shifts a 1 into bit 0.)

```panel
RLCA 4T
CB OP R 8T
CB OP (HL) 15T
OP (IX+D) 23T
```

#### Accumulator rotates {ROT A}

Four short rotates work on A alone: RLCA, RRCA, RLA and RRA, one byte
and 4 T each. H=0 and N=0; S, Z and P/V are kept.

```panel
RLCA 1B 4T
RLA 1B 4T
H=0 N=0
S Z P/V SAME
```

##### RLCA {RLCA}

<!-- ops: 007 -->

Rotates A left: bit 7 goes to both bit 0 and C. 07, 4 T. H=0, N=0; S, Z
and P/V kept, unlike `RLC A` (CB 07), which does the same to A in 8 T
and sets them.

```panel
RLCA 07
RLCA 1B 4T
RLCA: A LEFT
BIT 7 TO C
BIT 7 TO BIT 0
H=0 N=0
S Z P/V SAME
```

##### RRCA {RRCA}

<!-- ops: 017 -->

Rotates A right: bit 0 goes to both bit 7 and C. 0F, 4 T. Flags as
RLCA. Four RRCAs swap the two digits of A.

```panel
RRCA 0F
RRCA 1B 4T
RRCA: A RIGHT
BIT 0 TO C
BIT 0 TO BIT 7
H=0 N=0
S Z P/V SAME
```

##### RLA {RLA}

<!-- ops: 027 -->

Rotates A left through the carry: C goes into bit 0 and bit 7 into C,
a nine-bit rotate. 17, 4 T. Flags as RLCA.

```panel
RLA 17
RLA 1B 4T
RLA: A LEFT
C TO BIT 0
BIT 7 TO C
H=0 N=0
S Z P/V SAME
```

##### RRA {RRA}

<!-- ops: 037 -->

Rotates A right through the carry: C goes into bit 7 and bit 0 into C.
1F, 4 T. Flags as RLCA.

```panel
RRA 1F
RRA 1B 4T
RRA: A RIGHT
C TO BIT 7
BIT 0 TO C
H=0 N=0
S Z P/V SAME
```

#### CB forms {CB}

The CB rotates and shifts take any of the eight r operands, (HL) being
r=6, and set S, Z and P (parity) from the result, clear H and N, and put
the bit shifted out in C.

| Operand | Bytes | T | Example |
|---|---|---|---|
| r | 2 | 8 | `SLA B` CB 20 |
| (HL) | 2 | 15 | `SLA (HL)` CB 26 |
| (IX+d) | 4 | 23 | `SLA (IX+3)` DD CB 03 26 |

In the index form the displacement comes before the last opcode byte.

```panel
S Z BY RESULT
P/V=PARITY
H=0 N=0
C=BIT OUT
```

##### Operand forms {ARGS}

A register takes two bytes and 8 T, (HL) two bytes and 15 T, and (IX+d)
four bytes and 23 T. In the index form the displacement comes before
the last opcode byte.

```panel
CB OP+R 2B 8T
(HL): CB OP+6
(HL): 2B 15T
DD CB D OP+6
(IX+D): 4B 23T
```

##### RLC {RLC}

<!-- ops: cb00. -->

`RLC s` rotates left: bit 7 to C and to bit 0. CB 00+r.

```panel
RLC R CB 00+R
RLC: LEFT
BIT 7 TO C
BIT 7 TO BIT 0
```

##### RRC {RRC}

<!-- ops: cb01. -->

`RRC s` rotates right: bit 0 to C and to bit 7. CB 08+r.

```panel
RRC R CB 08+R
RRC: RIGHT
BIT 0 TO C
BIT 0 TO BIT 7
```

##### RL {RL}

<!-- ops: cb02. -->

`RL s` rotates left through the carry: C into bit 0, bit 7 into C.
CB 10+r. `SLA` on the low byte then `RL` on the high one shifts a
16-bit value left.

```panel
RL R CB 10+R
RL LEFT
C TO BIT 0
BIT 7 TO C
16 BIT: SLA+RL
```

##### RR {RR}

<!-- ops: cb03. -->

`RR s` rotates right through the carry: C into bit 7, bit 0 into C.
CB 18+r. `SRL` on the high byte then `RR` on the low one shifts a
16-bit value right.

```panel
RR R CB 18+R
RR: RIGHT
C TO BIT 7
BIT 0 TO C
16 BIT: SRL+RR
```

##### SLA {SLA}

<!-- ops: cb04. -->

`SLA s` shifts left: bit 7 into C, 0 into bit 0. It multiplies by two.
CB 20+r.

```panel
SLA R CB 20+R
SLA: LEFT
BIT 7 TO C
BIT 0=0
SLA: BYTE*2
```

##### SRA {SRA}

<!-- ops: cb05. -->

`SRA s` shifts right keeping the sign: bit 0 into C, bit 7 copied to
itself. It divides a signed byte by two, rounding down. CB 28+r.

```panel
SRA R CB 28+R
SRA: RIGHT
BIT 0 TO C
BIT 7 STAYS
SIGNED BYTE/2
```

##### SRL {SRL}

<!-- ops: cb07. -->

`SRL s` shifts right: bit 0 into C, 0 into bit 7. It divides an
unsigned byte by two. CB 38+r.

```panel
SRL R CB 38+R
SRL: RIGHT
BIT 0 TO C
BIT 7=0
UNSIGNED/2
```

#### RLD {RLD}

<!-- ops: ed157 -->

`RLD` (ED 6F, 18 T) rotates three digits to the left: the low digit
of (HL) moves to its high digit, the high digit of (HL) moves to the
low digit of A, and the low digit of A moves to the low digit of (HL).
The high digit of A is kept. It shifts a string of BCD or hex digits
one place, one byte at a time. The firmware uses RLD and RRD to put
keypad digits into the word being entered (ASM 4426-4432) and RLD to
shift typed hex digits into a buffer (ASM 5460).

```panel
RLD ED 6F
RLD 2B 18T
RLD GOES LEFT
(HL) HIGH TO A
A LOW TO (HL)
A HIGH SAME
C SAME
```

#### RRD {RRD}

<!-- ops: ed147 -->

`RRD` (ED 67, 18 T) rotates the same three digits the other way: the
low digit of A goes to the high digit of (HL), that high digit to the
low digit of (HL), and the low digit of (HL) to A.

```panel
RRD ED 67
RRD 2B 18T
RRD GOES RIGHT
A LOW TO (HL)
(HL) LOW TO A
A HIGH SAME
C SAME
```

### Bit operations {BITS}

Test, set or clear one bit, b = 0 to 7, of a register or memory byte.

| Instruction | r | (HL) | (IX+d) |
|---|---|---|---|
| `BIT b,s` | CB 40+8b+r, 8 T | CB 46+8b, 12 T | DD CB d 46+8b, 20 T |
| `RES b,s` | CB 80+8b+r, 8 T | CB 86+8b, 15 T | DD CB d 86+8b, 23 T |
| `SET b,s` | CB C0+8b+r, 8 T | CB C6+8b, 15 T | DD CB d C6+8b, 23 T |

```panel
BIT B,R 2B 8T
CB OP+8*B+R
B IS BIT 0-7
```

#### BIT {BIT}

<!-- ops: cb1.. -->

`BIT b,s` tests a bit: Z=1 when the bit is 0. H=1, N=0, C kept. S and
P/V are officially undefined. The operand is not changed.

```asm
        IN      A,(40h)
        BIT     7,A         ; test bit 7 of the input
        JR      Z,LOW       ; Z=1: the bit is 0
```

```panel
BIT B,R 2B 8T
CB 40+8*B+R
BIT B,(HL) 12T
BIT (IX+D) 20T
Z=1 IF BIT=0
H=1 N=0
C SAME
```

#### SET {SET}

<!-- ops: cb3.. -->

`SET b,s` sets a bit to 1. No flag changes.

```panel
SET B,R 2B 8T
CB C0+8*B+R
SET B,(HL) 15T
SET (IX+D) 23T
SET: NO FLAGS
```

#### RES {RES}

<!-- ops: cb2.. -->

`RES b,s` resets (clears) a bit to 0. No flag changes. The firmware
uses `SET 0,(HL)` and `RES 0,(HL)` on its interrupt nesting flag (ASM
3947, 4025).

```panel
RES B,R 2B 8T
CB 80+8*B+R
RES B,(HL) 15T
RES (IX+D) 23T
RES: NO FLAGS
```

## Jump, call and return {BRANCH}

A jump loads PC with a new address; a call pushes the return address
first, and a return pops it. None of them changes a flag.

```panel
JP NN 3B 10T
CALL NN 3B 17T
RET 1B 10T
NO FLAGS
```

### Jumps {JP JR}

No jump changes a flag. Conditional jumps test one of the condition
codes (see Flags, CC).

| Instruction | Opcode | Bytes | T |
|---|---|---|---|
| `JP nn` | C3 nn | 3 | 10 |
| `JP cc,nn` | C2+8cc nn | 3 | 10 |
| `JR e` | 18 e | 2 | 12 |
| `JR cc,e` | 20/28/30/38 e | 2 | 12/7 |
| `DJNZ e` | 10 e | 2 | 13/8 |
| `JP (HL)` | E9 | 1 | 4 |
| `JP (IX)` | DD E9 | 2 | 8 |

```panel
JP: NO FLAGS
JP NN 3B 10T
JR E 2B 12T
```

#### JP nn {JP}

<!-- ops: 303 -->

Jumps to an absolute address: C3 then the address, low byte first.
3 bytes, 10 T. It can reach anywhere and its target does not move when
the code around it changes size, but code that uses it cannot simply be
copied to another address.

```panel
JP NN: C3 NN
JP NN 3B 10T
LOW BYTE 1ST
```

#### JP cc,nn {JP CC}

<!-- ops: 3.2 -->

Jumps when the condition holds; 10 T whether or not it jumps. Opcode
C2 + 8 x cc: NZ C2, Z CA, NC D2, C DA, PO E2, PE EA, P F2, M FA. Only JP
can test P/V and S; JR has just the first four conditions.

```panel
JP CC: C2+8*CC
JP CC 3B 10T
JP CC: ANY CC
```

##### Opcodes {CODES}

`JP cc,nn` by condition: NZ C2, Z CA, NC D2, C DA, PO E2, PE EA, P F2,
M FA.

```panel
JP NZ C2
JP Z CA
JP NC D2
JP C DA
JP PO E2
JP PE EA
JP P F2
JP M FA
```

#### JR e {JR}

<!-- ops: 030 -->

Jumps relative to the next instruction: 18 then a signed offset byte.
2 bytes, 12 T. Code built only from relative jumps runs at any address,
and the jump is a byte shorter than JP, but it is two T-states slower
and reaches only about 128 bytes either way.

```panel
JR E: 18 E
JR E 2B 12T
JR IS RELATIVE
```

#### JR cc,e {JR CC}

<!-- ops: 0[4567]0 -->

Relative jump on NZ (20), Z (28), NC (30) or C (38): 12 T when it jumps,
7 when it does not. For a branch that is usually not taken, JR is
faster than JP; for one usually taken, JP is.

```panel
JR NZ 20
JR Z 28
JR NC 30
JR C 38
JR CC 2B
JR CC TRUE 12T
JR CC FALSE 7T
```

#### DJNZ {DJNZ}

<!-- ops: 020 -->

`DJNZ e` (10 e) subtracts one from B and jumps if the result is not
zero: 13 T when it jumps, 8 when it falls through. No flag changes.
With B=0 at the start it loops 256 times.

`DJNZ $` jumps to itself and is a short delay of 13 T per count (8 for
the last). The firmware's 100 ms delay nests one inside an outer DJNZ
loop and starts it from the outer count, so it runs 256 + 255 + ... + 1
times, about 32,900 passes of 13 T, close to 107 ms (ASM 2116-2126).

```panel
DJNZ E: 10 E
DJNZ 2B
DJNZ: B=B-1
DJNZ LOOP 13T
DJNZ LAST 8T
DJNZ: NO FLAGS
B=0 IS 256
```

#### JP (HL) {JP(HL)}

<!-- ops: 351 -->

`JP (HL)` (E9) loads PC from HL, 4 T; it does not read memory, despite
the brackets. `JP (IX)` is DD E9, `JP (IY)` FD E9, 8 T. They jump to a
computed address, through a table or a vector. The card's interrupt
entry and NMI entry both end with `JP (HL)` to an address read from RAM
(ASM 389-393, 406-409).

```panel
JP (HL) E9
JP (HL) 1B 4T
JP (HL): PC=HL
NO MEMORY READ
JP (IX) DD E9
JP (IY) FD E9
JP (IX) 2B 8T
```

#### Offsets {OFFSET}

The offset of JR and DJNZ is a signed byte added to the address of the
next instruction, which is the jump's own address plus 2. So it reaches
from 126 bytes back to 129 bytes ahead of the jump itself. An offset of
FE jumps to the jump; 00 goes on to the next instruction.

To work one out by hand: offset = target - (jump address + 2), taken as
a byte.

| Offset | Target |
|---|---|
| 00 | next instruction |
| 7F | jump + 129 |
| FE | the jump itself |
| 80 | jump - 126 |

```panel
E=TARGET-JR-2
E=00: NEXT OP
E=FE: ITSELF
E=7F: JR+129
E=80: JR-126
```

### Call and return {CALLS}

CALL pushes the address of the next instruction and jumps; RET pops it
back into PC. RST is a one-byte CALL to a fixed address. None changes a
flag.

| Instruction | Opcode | Bytes | T |
|---|---|---|---|
| `CALL nn` | CD nn | 3 | 17 |
| `CALL cc,nn` | C4+8cc nn | 3 | 17/10 |
| `RET` | C9 | 1 | 10 |
| `RET cc` | C0+8cc | 1 | 11/5 |
| `RETI` | ED 4D | 2 | 14 |
| `RETN` | ED 45 | 2 | 14 |
| `RST p` | C7+p | 1 | 11 |

```panel
CALL NN 3B 17T
RET 1B 10T
RST P 1B 11T
NO FLAGS
```

#### CALL nn {CALL}

<!-- ops: 315 -->

`CALL nn` (CD nn, 17 T) pushes the return address, the address of the
byte after the CALL, and jumps to nn. The subroutine ends with RET. A
`CALL` followed at once by `RET` can be replaced by `JP`, which saves
the stack and 17 T.

```panel
CALL NN: CD NN
CALL NN 3B 17T
LOW BYTE 1ST
PUSHES NEXT PC
```

#### CALL cc,nn {CALLCC}

<!-- ops: 3.4 -->

Calls when the condition holds: C4 + 8 x cc, so NZ C4, Z CC, NC D4,
C DC, PO E4, PE EC, P F4, M FC. 17 T when it calls, 10 when it does not.

```panel
CALL: C4+8*CC
CALL CC 3B
CALL TRUE 17T
CALL FALSE 10T
```

##### Opcodes {CODES}

`CALL cc,nn` by condition: NZ C4, Z CC, NC D4, C DC, PO E4, PE EC, P F4,
M FC.

```panel
CALL NZ C4
CALL Z CC
CALL NC D4
CALL C DC
CALL PO E4
CALL PE EC
CALL P F4
CALL M FC
```

#### RET {RET}

<!-- ops: 311 -->

`RET` (C9, 10 T) pops PC. A routine can return early on a condition
with RET cc instead of jumping to its end.

```panel
RET C9
RET 1B 10T
RET: POP PC
```

#### RET cc {RET CC}

<!-- ops: 3.0 -->

Returns when the condition holds: C0 + 8 x cc, so NZ C0, Z C8, NC D0,
C D8, PO E0, PE E8, P F0, M F8. 11 T when it returns, 5 when it does not.

```panel
RET: C0+8*CC
RET CC 1B
RET TRUE 11T
RET FALSE 5T
```

##### Opcodes {CODES}

`RET cc` by condition: NZ C0, Z C8, NC D0, C D8, PO E0, PE E8, P F0,
M F8.

```panel
RET NZ C0
RET Z C8
RET NC D0
RET C D8
RET PO E0
RET PE E8
RET P F0
RET M F8
```

#### RETI {RETI}

<!-- ops: ed115 -->

`RETI` (ED 4D, 14 T) returns from a maskable interrupt. To the CPU it is
RET; Zilog's peripheral chips (PIO, SIO, CTC) watch the bus for it to
know their interrupt is finished. It does not turn interrupts back on,
so the handler runs `EI` just before it, as the card's does (ASM
7003-7005).

```panel
RETI ED 4D
RETI 2B 14T
RETI ENDS INT
EI BEFORE RETI
```

#### RETN {RETN}

<!-- ops: ed105 -->

`RETN` (ED 45, 14 T) returns from a non-maskable interrupt and copies
IFF2 back to IFF1, so interrupts are enabled again if they were enabled
when the NMI came.

```panel
RETN ED 45
RETN 2B 14T
RETN ENDS NMI
IFF1=IFF2
```

#### RST p {RST}

<!-- ops: 3.7 -->

`RST p` pushes the return address and jumps to address p, one of eight:

| RST | 00 | 08 | 10 | 18 | 20 | 28 | 30 | 38 |
|---|---|---|---|---|---|---|---|---|
| Opcode | C7 | CF | D7 | DF | E7 | EF | F7 | FF |

One byte, 11 T. A maskable interrupt in mode 1 behaves like RST 38.

**On this card**, in ROM:

- `RST 0` (C7) enters the monitor through the reset code. The reset code
  pops the address RST pushed, keeps it as the stopped program's PC, and
  sees the C7 before it, so the monitor reports `Rst0` (ASM 359-362,
  430-431, 656-661, 738). It makes a handy one-byte breakpoint or exit.
- `RST 08` to `RST 30` are each a bare `RET` (ASM 364-380): they return
  at once.
- `RST 38` (FF) enters the interrupt code (ASM 389-393). A stray FF
  byte therefore runs the interrupt handler, which returns to the next
  byte with interrupts enabled and the alternate registers changed (ASM
  6988-7005).

Under CP/M the bottom page is RAM and holds CP/M's own vectors; see the
CP/M domain.

```panel
RST P: C7+P
RST P 1B 11T
IM 1: RST 38
```

##### Opcodes {CODES}

`RST p` by address: 00 is C7, 08 CF, 10 D7, 18 DF, 20 E7, 28 EF, 30 F7
and 38 FF.

```panel
RST 00 C7
RST 08 CF
RST 10 D7
RST 18 DF
RST 20 E7
RST 28 EF
RST 30 F7
RST 38 FF
```

##### On this card {CARD}

In ROM, `RST 0` enters the monitor through the reset code (ASM
359-362), `RST 08` to `RST 30` are each a bare `RET` (ASM 364-380), and
`RST 38` enters the interrupt code (ASM 389-393).

```panel
RST 00 MONITOR
RST 08 RET
RST 10 RET
RST 18 RET
RST 20 RET
RST 28 RET
RST 30 RET
RST 38 INT
```

## Input, output and control {IO CTL}

IN and OUT reach the I/O ports. The general-purpose instructions adjust
A and the carry flag, and the control instructions stop the CPU and
manage interrupts.

```panel
IN A,(N) 11T
OUT (N),A 11T
DI F3
EI FB
```

### Input and output {IN OUT}

The Z80 has 256 I/O ports, separate from memory, reached by IN and OUT.
During an I/O cycle the port number is on the low eight address lines,
and A (for the `(n)` forms) or B (for the `(C)` forms) is on the high
eight. An I/O cycle has one built-in wait state, so it is a T-state
longer than a memory access.

On this card the main port, 40, is only partly decoded: any port from 40
to 5F reaches it (ASM 244-246). The latch, SD card and serial chip ports
are at C0-CF (ASM 324-343); the Machine domain has them all.

| Instruction | Opcode | Bytes | T |
|---|---|---|---|
| `IN A,(n)` | DB n | 2 | 11 |
| `IN r,(C)` | ED 40+8r | 2 | 12 |
| `INI` / `INIR` | ED A2 / ED B2 | 2 | 16 / 21,16 |
| `IND` / `INDR` | ED AA / ED BA | 2 | 16 / 21,16 |
| `OUT (n),A` | D3 n | 2 | 11 |
| `OUT (C),r` | ED 41+8r | 2 | 12 |
| `OUTI` / `OTIR` | ED A3 / ED B3 | 2 | 16 / 21,16 |
| `OUTD` / `OTDR` | ED AB / ED BB | 2 | 16 / 21,16 |

```panel
IN A,(N) 11T
OUT (N),A 11T
IN R,(C) 12T
PORT 40-5F=40
```

#### IN A,(n) {IN N}

<!-- ops: 333 -->

`IN A,(n)` (DB n, 11 T) reads port n into A. No flag changes. It is
the only fixed-port input, and it works with A only.

```panel
IN A,(N): DB N
IN A,(N) 11T
NO FLAGS
ONLY INTO A
```

#### IN r,(C) {IN C}

<!-- ops: ed1.0 -->

`IN r,(C)` reads the port in C into any register: ED 40 + 8 x r, so B
ED 40, C ED 48, D ED 50, E ED 58, H ED 60, L ED 68, A ED 78; 12 T. Unlike
`IN A,(n)` it sets the flags: S, Z and P (parity) from the byte, H=0,
N=0, C kept. The firmware's serial code polls the receive line this way
and tests bit 7 with the sign flag straight after the IN (ASM
3606-3607).

ED 70 reads the port and sets the flags without keeping the byte; it is
undocumented, written `IN F,(C)` or `IN (C)`.

```panel
IN R,(C) 12T
IN: ED 40+8*R
IN A,(C) ED 78
S Z FROM BYTE
P/V=PARITY
H=0 N=0
C SAME
```

#### INI and INIR {INI}

<!-- ops: ed2[46]2 -->

`INI` (ED A2, 16 T) reads port C into (HL), adds one to HL and subtracts
one from B. `INIR` (ED B2) repeats until B is zero: 21 T a byte, 16 for
the last; with B=0 it reads 256 bytes. Z=1 when B has reached zero,
N=1; the other flags are officially undefined.

```panel
INI ED A2
INIR ED B2
INI 16T
INIR 21/16T
PORT C TO (HL)
HL+1 B-1
Z=1 IF B=0
B=0 IS 256
```

#### IND and INDR {IND}

<!-- ops: ed2[57]2 -->

`IND` (ED AA) and `INDR` (ED BA) are INI and INIR going downward: HL is
decremented. Timing and flags as INI.

```panel
IND ED AA
INDR ED BA
IND 16T
INDR 21/16T
PORT C TO (HL)
HL-1 B-1
Z=1 IF B=0
```

#### OUT (n),A {OUT N}

<!-- ops: 323 -->

`OUT (n),A` (D3 n, 11 T) writes A to port n. No flag changes.

On this card any write to port 40 also clears the timer interrupt and
steps the display to its next digit (ASM 250), so a program should
leave port 40 to the firmware while interrupts are running.

```panel
OUT (N),A: D3
OUT (N),A 11T
NO FLAGS
OUT 40 CLR INT
40 STEPS DIGIT
```

#### OUT (C),r {OUT C}

<!-- ops: ed1.1 -->

`OUT (C),r` writes any register to the port in C: ED 41 + 8 x r, so B
ED 41, C ED 49, D ED 51, E ED 59, H ED 61, L ED 69, A ED 79; 12 T. No
flag changes. ED 71 (undocumented) writes 0 on most Z80s.

```panel
OUT (C),R 12T
OUT: ED 41+8*R
OUT (C),A ED79
NO FLAGS
```

#### OUTI and OTIR {OUTI}

<!-- ops: ed2[46]3 -->

`OUTI` (ED A3, 16 T) subtracts one from B, writes (HL) to port C, and
adds one to HL. `OTIR` (ED B3) repeats until B is zero, 21 T a byte and
16 for the last. Because B is decremented first, the high address byte
during the write is the new B. Z=1 when B has reached zero, N=1.

```panel
OUTI ED A3
OTIR ED B3
OUTI 16T
OTIR 21/16T
(HL) TO PORT C
B-1 BEFORE OUT
OUTI: HL+1
Z=1 IF B=0
```

#### OUTD and OTDR {OUTD}

<!-- ops: ed2[57]3 -->

`OUTD` (ED AB) and `OTDR` (ED BB) are OUTI and OTIR going downward: HL is
decremented. Timing and flags as OUTI.

```panel
OUTD ED AB
OTDR ED BB
OUTD 16T
OTDR 21/16T
(HL) TO PORT C
B-1 BEFORE OUT
OUTD: HL-1
Z=1 IF B=0
```

### General purpose and control {OTHER}

Single-byte operations on A and the flags, and the instructions that
control the CPU itself.

| Instruction | Opcode | T | Does |
|---|---|---|---|
| DAA | 27 | 4 | decimal adjust A |
| CPL | 2F | 4 | A = NOT A |
| NEG | ED 44 | 8 | A = 0 - A |
| CCF | 3F | 4 | C = NOT C |
| SCF | 37 | 4 | C = 1 |
| NOP | 00 | 4 | nothing |
| HALT | 76 | 4 | wait for an interrupt |
| DI | F3 | 4 | interrupts off |
| EI | FB | 4 | interrupts on |
| IM 0/1/2 | ED 46/56/5E | 8 | interrupt mode |

```panel
MOST ARE 1B 4T
NEG 8T
IM N 8T
```

#### DAA {DAA}

<!-- ops: 047 -->

`DAA` corrects A after an addition or subtraction of two packed BCD
bytes (two decimal digits per byte), so that A holds the decimal result.
It uses N to know whether the last operation was an add or a subtract,
and H and C to see which digits carried. C is set when the decimal
result passed 99 (after a subtraction, when it borrowed), H is changed
by the correction, P/V is parity, S and Z are set by the result, N is
kept.

```asm
        LD      A,19h       ; BCD 19
        ADD     A,23h       ; A = 3C
        DAA                 ; A = 42h, BCD 42
```

```panel
DAA 27
DAA 4T
BCD ADJUST A
C=1 PAST 99
P/V=PARITY
S Z BY RESULT
N SAME
```

#### CPL {CPL}

<!-- ops: 057 -->

`CPL` inverts every bit of A (ones' complement). H=1 and N=1; S, Z,
P/V and C are kept.

```panel
CPL 2F
CPL 4T
CPL: A=NOT A
H=1 N=1
S Z P/V C SAME
```

#### NEG {NEG}

<!-- ops: ed104 -->

`NEG` replaces A with 0 - A (two's complement). Flags as `SUB`: C=1
unless A was 00, P/V=1 when A was 80 (which stays 80), N=1.

```panel
NEG ED 44
NEG 8T
NEG: A=0-A
C=1 UNLESS A=0
P/V=1 IF A=80
N=1
```

#### CCF {CCF}

<!-- ops: 077 -->

`CCF` complements the carry flag. H takes the old C, N=0; S, Z and
P/V are kept.

```panel
CCF 3F
CCF 4T
CCF: C=NOT C
H=OLD C
N=0
S Z P/V SAME
```

#### SCF {SCF}

<!-- ops: 067 -->

`SCF` sets the carry flag: C=1, H=0, N=0; S, Z and P/V kept. To clear
the carry, use `SCF` then `CCF`, or `OR A` (which also changes S, Z and
P/V).

```panel
SCF 37
SCF 4T
SCF C=1
H=0 N=0
S Z P/V SAME
C=0: USE OR A
```

#### NOP {NOP}

<!-- ops: 000 -->

`NOP` (00) does nothing for 4 T-states, 1 us on this card. Zeroed
memory is a run of NOPs, so a program that runs off its end into cleared
RAM slides on through it. FF, the other common fill byte, is `RST 38`
(see Call and return).

```panel
NOP 00
NOP 4T
NOP 1US
```

#### HALT {HALT}

<!-- ops: 166 -->

`HALT` (76) stops the CPU until an interrupt or a reset. While halted
the CPU keeps fetching (and ignoring) NOPs, so memory is still refreshed
and R still counts. When the interrupt comes, its return address is the
instruction after the HALT. With interrupts disabled, only an NMI or a
reset ends it.

**On this card,** HALT is not a quiet wait: the timer interrupt looks at
the instruction before its return address, and if it is a HALT the
firmware stops the program and returns to the monitor, which reports
`HALt` (ASM 3993-4004, 736). It does this only while a program is
running (ASM 4274-4277), and not at all once the SD card's CP/M mode has
set it aside (ASM 5052-5053). See Interrupts for more.

```panel
HALT 76
HALT 4T
HALT STOPS CPU
INT ENDS HALT
CARD: MONITOR
```

#### DI and EI {DI EI}

<!-- ops: 3[67]3 -->

`DI` (F3) clears both interrupt flip-flops; `EI` (FB) sets them. Neither
changes a flag. EI takes effect only after the instruction that follows
it, so `EI` then `RET` returns before any interrupt can be taken.

**On this card,** the display refresh, keypad scan, the bit-banged
serial receive and the 1 ms tick are all done by the interrupt code
(ASM 3761-3782), so a long stretch with interrupts off freezes the
display and loses keys and incoming serial characters.

```panel
DI F3
EI FB
DI EI NO FLAGS
EI AFTER 1 OP
DI: NO DISPLAY
DI: KEYS LOST
```

#### IM 0, 1, 2 {IM}

<!-- ops: ed1[0123]6 -->

`IM 0` (ED 46), `IM 1` (ED 56) and `IM 2` (ED 5E), 8 T each, choose how
the CPU answers a maskable interrupt; see Interrupts. The card's reset
code selects IM 1 (ASM 425) and the firmware depends on it.

```panel
IM 0 ED 46
IM 1 ED 56
IM 2 ED 5E
IM N 8T
CARD USES IM 1
```

## Interrupts {INTS}

An interrupt makes the CPU stop after the instruction it is running,
push PC and jump to a handler. The Z80 has two inputs: /INT, which a
program can switch off (maskable), and /NMI, which it cannot. The
handler must leave every register as it found it.

On this card, interrupts carry most of the firmware's background work:
display refresh, keypad scan, the 1 ms tick and receiving on the
bit-banged serial line (ASM 3761-3782). The firmware runs in interrupt
mode 1.

| Event | IFF1 | IFF2 |
|---|---|---|
| reset | 0 | 0 |
| DI | 0 | 0 |
| EI | 1 | 1 |
| /INT accepted | 0 | 0 |
| /NMI accepted | 0 | kept |
| RETN | = IFF2 | kept |

```panel
CARD USES IM 1
INT TO 0038
NMI TO 0066
```

### IFF1 and IFF2 {IFF}

Two flip-flops hold the interrupt-enable state. IFF1 decides whether
/INT is accepted. IFF2 is a copy that keeps the state while an NMI is
being handled, so that RETN can restore it. `LD A,I` and `LD A,R` copy
IFF2 into P/V, which is how a program reads the state.

When /INT is accepted both are cleared, so a handler runs with
interrupts off until it executes EI.

```panel
EI: IFF1,2=1
DI: IFF1,2=0
INT: IFF1,2=0
NMI: IFF1=0
NMI: IFF2 SAME
RETN IFF1=IFF2
LD A,I: P=IFF2
```

### The EI delay {EI}

After `EI` the CPU does not accept /INT until the next instruction has
also finished. That is what makes `EI` then `RETI` (or `RET`) safe: the
return completes before another interrupt can nest on the handler's
stack.

The card's timer code uses the same delay to make a register swap
indivisible: `EX AF,AF'`, `EI`, `EXX` (ASM 3956-3958). No interrupt can
come between the two swaps, because the EXX is the instruction
following EI.

```panel
EI AFTER 1 OP
EI RETI: SAFE
EI EXX: NO INT
```

### NMI {NMI}

A falling edge on /NMI is always taken, at the end of the current
instruction. The CPU clears IFF1 (IFF2 keeps the old state), pushes PC
and jumps to 0066; 11 T. The handler ends with `RETN`.

**On this card**, 0066 in ROM holds `PUSH HL`, `LD HL,(NMI_VEC)`,
`JP (HL)` (ASM 406-409): it jumps through a vector at FFDC, which the
firmware marks as unused (ASM 7349). That word is cleared at start-up
(ASM 677-679, 7338-7339), so an NMI goes to 0000 and restarts the
monitor. A handler installed in NMI_VEC must `POP HL` before its RETN.

```panel
NMI TO 0066
NMI 11T
NMI: IFF1=0
NMI ENDS: RETN
VECTOR AT FFDC
FFDC=0: RESET
POP HL, RETN
```

### Interrupt modes {IM}

`IM 0`, `IM 1` and `IM 2` choose how the CPU answers a maskable
interrupt. Mode 0 is the default after a reset; the card's reset code
selects mode 1 (ASM 425).

```panel
IM 0 AT RESET
IM 1 ON CARD
IM 2 USES I
```

#### Mode 0 {IM 0}

In mode 0, the default after a reset, the interrupting device puts an
instruction on the data bus during the acknowledge cycle and the CPU
executes it. It is almost always an RST, which takes 13 T with the two
extra wait states of the acknowledge. This is the 8080's scheme.

```panel
IM 0 ED 46
OP FROM BUS
IM 0 RST 13T
AS THE 8080
```

#### Mode 1 {IM 1}

In mode 1 the CPU ignores the data bus and does `RST 38`: it pushes PC
and jumps to 0038, 13 T. Only one handler is possible, which then works
out which device interrupted.

The card's reset code selects mode 1 (ASM 425), and the firmware's
comments describe an interrupt as an RST 38 with two extra wait cycles
(ASM 386).

```panel
IM 1 ED 56
IM 1: RST 38
INT TO 0038
IM 1 INT 13T
CARD USES IM 1
```

#### Mode 2 {IM 2}

In mode 2 the device puts a byte on the bus (bit 0 normally 0). The CPU
joins it with I to form an address, I x 256 + byte, reads a handler
address from that word of memory, pushes PC and jumps there; 19 T. With
I and a table of up to 128 vectors, each device has its own handler.

When nothing drives the bus, the byte read is unknown. A common guard
is a 257-byte table filled with one value, so every vector read gives
the same handler.

**On this card**, nothing in the sources says what the bus holds during
the acknowledge, and the firmware's handling depends on mode 1, so a
program should leave the mode alone.

```panel
IM 2 ED 5E
I=HIGH BYTE
BUS=LOW BYTE
PC=(I*256+BUS)
IM 2 INT 19T
128 VECTORS
NOT ON CARD
```

### Returning {RETURN}

A maskable-interrupt handler saves what it uses, does its work,
restores, and ends with `EI` and `RETI`. An NMI handler ends with
`RETN`, which restores IFF1 from IFF2.

```asm
HANDLER:
        PUSH    AF
        PUSH    HL
        ...                 ; service the device
        POP     HL
        POP     AF
        EI
        RETI
```

```panel
INT: EI, RETI
NMI: RETN
RETN IFF1=IFF2
```

### HALT {HALT}

`HALT` (76) waits for an interrupt: the CPU repeats NOP-like fetches,
keeping refresh going, until /INT (if enabled), /NMI or reset. The
interrupt returns to the instruction after the HALT. The /HALT pin is
low while it waits.

**On this card,** the timer interrupt stops a program that is halted
and returns to the monitor (ASM 3993-4004), but only while the front
panel is in run mode (ASM 4274-4277) and not in SD card mode (ASM
5052-5053). The firmware's own single step uses HALT to start exactly on
a timer tick (ASM 4614-4616).

```panel
HALT 76
INT ENDS HALT
NMI ENDS HALT
HALT PIN LOW
CARD: MONITOR
IF IN RUN MODE
NOT IN SD MODE
```

### The card's handler {CARD}

The card has two interrupt sources: a timer, every 4096 T (1.024 ms),
and the falling edge of a start bit on the bit-banged serial input (ASM
383-386, 3761, 4648). Both arrive on /INT, so both enter at 0038.

1. The entry at 0038 swaps to the alternate registers and jumps through
   the vector INT_VEC at FFCE (ASM 389-393, 7331). Normally that is
   ISR_DISPATCH, a short routine copied into high RAM at start-up
   (ASM 6979-6988, 7152).
2. ISR_DISPATCH selects ROM, reads port 40, and goes to the serial
   receiver if a start bit is coming in, or to the timer code (ASM
   6988-6997).
3. The timer code writes port 40, which clears the interrupt (ASM
   3937-3938), moves to its own stack (ASM 3949-3950) and enables
   interrupts again so that serial input can break in (ASM 3763,
   3956-3958).
4. It calls a user hook, UiVec at FFB0, whose default is a `RET` (ASM
   4267-4271, 612-613, 7309).
5. The exit, ISR_RET, restores the RAM/ROM selection, swaps the
   registers back, and ends `EI`, `RETI` (ASM 6999-7005).

```panel
INT TO 0038
ISR ON ALT SET
VECTOR AT FFCE
TIMER 4096T
RX START BIT
USER HOOK FFB0
ENDS EI, RETI
```

### Entry timing {ENTRY}

The firmware counts the T-states from the interrupt to the dispatch,
because the serial receiver must sample the data bits at the right
times (ASM 383-393):

| Step | T |
|---|---|
| accept, as RST 38 | 13 |
| `EX AF,AF'` | 4 |
| `EXX` | 4 |
| `LD HL,(INT_VEC)` | 16 |
| `JP (HL)` | 4 |
| total | 41 |

Add the time the interrupted instruction still had to run, which the
comments allow 10 T for (ASM 383-388). The single-step code counts the
same steps (ASM 4618-4624).

```panel
INT ACCEPT 13T
EX AF,AF' 4T
EXX 4T
LD HL,(NN) 16T
JP (HL) 4T
TOTAL 41T
ADD 10T FOR OP
```

### Rules for programs {RULES}

What a program must respect while the firmware's interrupts are on:

- **Leave the mode at 1.** The handler at 0038 is the firmware's (ASM
  425).
- **Keep 0038 in place.** The entry is the same in ROM and RAM (ASM
  3766); a program that puts RAM at the bottom of memory must keep it
  there, as the SD card start-up does by copying it (ASM 5045-5048).
- **Do not keep anything in the alternate registers.** The handler runs
  on them (ASM 389-393, 3784).
- **Leave stack room.** The interrupt pushes PC on the program's stack,
  and the serial path uses about two words more there (ASM 6992).
- **Keep DI short.** While interrupts are off the display freezes and
  keys and serial input are lost (ASM 3761-3782). The firmware itself
  wraps only a few instructions in DI and EI (ASM 3533-3537).
- **Do not write port 40.** Any write clears the interrupt and steps the
  display (ASM 250).
- **HALT stops the program** in the monitor, as above.

```panel
STAY IN IM 1
0038 STAYS
DO NOT USE ALT
SP NEEDS ROOM
KEEP DI SHORT
NO OUT TO 40
HALT: MONITOR
```

## Clock and timing {CYCLES}

The card runs the Z80 at 4 MHz (ASM 67): one T-state is 250 ns, a
microsecond is 4 T, and a millisecond 4000 T.

```panel
4 MHZ CLOCK
1T IS 250 NS
1 US IS 4T
1 MS IS 4000T
```

### T-states and cycles {STATES}

Every instruction is made of machine cycles (M-cycles), each of several
T-states:

| Cycle | T |
|---|---|
| opcode fetch (M1) | 4 |
| memory read or write | 3 |
| I/O read or write | 4 |
| interrupt acknowledge | 6 |

A prefix byte is an extra M1 of 4 T, which is why the DD and FD forms
are slower. Some instructions add internal cycles. For example,
`LD A,(nn)` is a fetch, two operand reads and a data read:
4 + 3 + 3 + 3 = 13 T.

R goes up by one on every M1, including the M1 of each prefix byte.

```panel
M1 FETCH 4T
MEM CYCLE 3T
IO CYCLE 4T
INT CYCLE 6T
PREFIX +4T
R+1 EACH M1
```

### Speed {SPEED}

At 4 MHz, a few landmarks:

| Thing | T | Time |
|---|---|---|
| NOP | 4 | 1 us |
| `LD A,(HL)` | 7 | 1.75 us |
| `CALL` and `RET` | 27 | 6.75 us |
| LDIR, per byte | 21 | 5.25 us |
| one bit at 9600 baud | 416.7 | 104 us |

The firmware's bit-banged transmit loop is built to take 418 T a bit
against the ideal 416.7 (ASM 3598, 3609).

```panel
NOP 1US
LD A,(HL) 7T
CALL+RET 27T
LDIR BYTE 21T
9600 BIT 104US
TX LOOP 418T
```

### Interrupt budget {BUDGET}

The timer interrupts every 4096 T, 1.024 ms (ASM 4648, 3815). By the
firmware's own estimate the handler takes about 515 T on average, about
13% of the CPU while the display shows registers (ASM 3810-3816); the
comment above the figures warns that some counts are outdated (ASM
3788).

So with interrupts on, a program gets roughly seven-eighths of the
processor, and any timing loop runs slower than its counted cycles and
with jitter. Code that must be exact runs with interrupts off, and pays
for it as Rules says.

```panel
TIMER 4096T
TIMER 1024 US
ISR ABOUT 515T
ISR 13 PERCENT
TIMING JITTERS
```

### Counting cycles {COUNT}

To time a piece of code, add the T-states of each instruction it runs,
using the taken figure for jumps that jump and the not-taken one for the
last pass. A loop of `DEC A` and `JR NZ` costs 4 + 12 = 16 T a pass and
5 T less on the last.

The single-step code waits out an exact number of cycles this way: it
loads A with 212 and runs that loop, 16 x 212 - 5 = 3387 T, so that the
next timer interrupt falls just after the stepped instruction starts
(ASM 4648-4660).

```asm
        LD      A,212
WAIT:   DEC     A           ; 4
        JR      NZ,WAIT     ; 12 taken, 7 on the last pass
```

```panel
ADD UP EACH T
DEC A 4T
JR NZ 12T
LOOP PASS 16T
LAST PASS -5T
A=212: 3387T
```
