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
THE CARD'S PROCESSOR IS A Z80 ON A 4 MHZ CLOCK, SO ONE T-STATE, OR CLOCK PERIOD, IS 250 NS. TIMINGS ARE IN T-STATES, WRITTEN LIKE 4T. TWO TIMINGS SUCH AS 12/7 ARE FOR CONDITION TRUE AND FALSE, OR FOR REPEATING AND LAST TIME.
OPCODES ARE IN HEX. N IS A BYTE, NN IS A 16 BIT VALUE STORED LOW BYTE FIRST, D IS A SIGNED DISPLACEMENT AND E IS A RELATIVE JUMP OFFSET. R IS ONE OF B C D E H L AND A. IY CAN BE USED WHEREVER IX CAN, WITH FD IN PLACE OF DD.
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

```panel
THE Z80 HAS EIGHT 8 BIT REGISTERS, A SECOND COPY OF THEM, TWO 16 BIT INDEX REGISTERS, THE STACK POINTER, THE PROGRAM COUNTER, AND TWO SPECIAL REGISTERS, I AND R.
ON THIS CARD THE ROM SAVES EVERY REGISTER WHEN IT IS ENTERED AT 0000, AND THE MONITOR CAN SHOW AND CHANGE THEM.
```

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
A IS THE ACCUMULATOR. THE 8 BIT ARITHMETIC AND LOGIC INSTRUCTIONS TAKE ONE OPERAND FROM A AND LEAVE THE RESULT THERE. A IS ALSO THE ONLY REGISTER FOR IN A,(N), OUT (N),A, THE LOADS THROUGH BC, DE AND A FIXED ADDRESS, THE FAST ROTATES, DAA, CPL, NEG, RLD AND RRD.
F HOLDS THE FLAGS. IT IS NOT LOADED DIRECTLY. IT IS WRITTEN BY THE INSTRUCTIONS THAT AFFECT FLAGS, BY POP AF AND BY EX AF,AF'.
B C D E H AND L ARE GENERAL REGISTERS, BUT SOME HAVE A FIXED JOB. B COUNTS FOR DJNZ AND FOR THE BLOCK INPUT AND OUTPUT INSTRUCTIONS. C HOLDS THE PORT NUMBER FOR IN R,(C), OUT (C),R AND BLOCK INPUT AND OUTPUT.
BC COUNTS FOR THE BLOCK COPIES AND SEARCHES SUCH AS LDIR AND CPIR. DE IS THE DESTINATION POINTER OF LDI, LDIR, LDD AND LDDR.
HL IS THE MAIN POINTER INTO MEMORY. (HL) IS AN OPERAND OF ALMOST EVERY 8 BIT INSTRUCTION, AND HL IS THE ACCUMULATOR OF 16 BIT ARITHMETIC.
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
THE 8 BIT REGISTERS PAIR UP AS BC, DE AND HL FOR 16 BIT USE, AND A PAIRS WITH F AS AF FOR PUSH AND POP. THE FIRST LETTER IS THE HIGH BYTE: IN BC, B IS BITS 15-8 AND C IS BITS 7-0.
IN MEMORY A 16 BIT VALUE IS STORED LOW BYTE FIRST. LD (NN),HL PUTS L AT NN AND H AT NN+1. THE ADDRESS BYTES OF AN INSTRUCTION ARE ALSO LOW BYTE FIRST, SO JP 1234 IS C3 34 12.
THE STACK HAS THE SAME ORDER. AFTER PUSH BC THE BYTE AT SP IS C AND THE BYTE AT SP+1 IS B.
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
THE Z80 HAS A SECOND SET OF A F B C D E H AND L, CALLED AF' BC' DE' AND HL'. NO INSTRUCTION READS THEM DIRECTLY.
EX AF,AF' IS 08 AND SWAPS AF WITH AF'. EXX IS D9 AND SWAPS BC DE AND HL WITH BC' DE' AND HL'. BOTH TAKE 4T AND CHANGE NO FLAGS.
ON THIS CARD THE INTERRUPT CODE USES AF' AND HL', SO KEEP NOTHING IN THEM WHILE INTERRUPTS ARE ON. BC' AND DE' ARE LEFT ALONE.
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
IX AND IY ARE 16 BIT INDEX REGISTERS. THEIR MAIN USE IS THE OPERAND (IX+D), THE BYTE AT IX PLUS A SIGNED DISPLACEMENT D FROM -128 TO +127. THAT SUITS RECORDS AND TABLES, WHERE IX POINTS AT THE START AND D PICKS THE FIELD.
A PREFIX BYTE BEFORE AN HL INSTRUCTION SELECTS AN INDEX REGISTER: DD FOR IX, FD FOR IY. LD HL,NN IS 21 AND LD IX,NN IS DD 21. LD A,(HL) IS 7E AND LD A,(IX+D) IS DD 7E D.
THE PREFIX COSTS 1 BYTE AND 4T, AND (IX+D) COSTS MORE AGAIN BECAUSE D IS READ AND ADDED. LD A,(HL) IS 7T AND LD A,(IX+D) IS 19T.
NO INDEX FORM EXISTS FOR EX DE,HL, EXX, ADC HL, SBC HL OR ANY ED INSTRUCTION. THOSE USE HL ONLY.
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
SP IS THE STACK POINTER. IT HOLDS THE ADDRESS OF THE LAST BYTE PUSHED. THE STACK GROWS DOWN: A PUSH FIRST SUBTRACTS FROM SP AND THEN STORES, AND A POP READS AND THEN ADDS TO SP.
PUSH AND POP TRANSFER REGISTER PAIRS. CALL, RST AND INTERRUPTS PUSH THE RETURN ADDRESS, AND RET, RETI AND RETN POP IT.
SP IS LOADED BY LD SP,NN, LD SP,(NN) AND LD SP,HL, STEPPED BY INC SP AND DEC SP, ADDED TO HL BY ADD HL,SP AND STORED BY LD (NN),SP. EX (SP),HL SWAPS HL WITH THE TOP OF THE STACK AND LEAVES SP ALONE.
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
PC IS THE PROGRAM COUNTER, THE ADDRESS OF THE NEXT BYTE TO BE FETCHED. JUMPS, CALLS, RETURNS, RESTARTS AND INTERRUPTS CHANGE IT. NO INSTRUCTION READS IT DIRECTLY.
TO FIND WHERE IT IS RUNNING, A PROGRAM CALLS THE NEXT INSTRUCTION AND POPS THE RETURN ADDRESS: CALL HERE, THEN AT HERE, POP HL.
AT RESET PC IS 0000. ON THIS CARD 0000 IS THE ROM'S ENTRY, WHICH TURNS INTERRUPTS OFF AND JUMPS TO ITS START CODE AT 0100.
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
I IS THE INTERRUPT PAGE REGISTER. IN INTERRUPT MODE 2 IT GIVES THE HIGH BYTE OF THE ADDRESS OF THE VECTOR TABLE. LD I,A IS ED 47 AND LD A,I IS ED 57.
R IS THE REFRESH REGISTER. ITS LOW SEVEN BITS GO UP BY ONE ON EVERY OPCODE FETCH, SO A PREFIXED INSTRUCTION ADDS TWO. BIT 7 CHANGES ONLY ON LD R,A, WHICH IS ED 4F. PROGRAMS READ R WITH LD A,R, WHICH IS ED 5F, USUALLY AS A CHEAP CHANGING NUMBER.
LD A,I AND LD A,R TAKE 9T AND SET FLAGS: S AND Z FROM THE VALUE, H AND N CLEARED, C KEPT, AND P/V A COPY OF IFF2. THAT IS THE ONE WAY TO READ WHETHER INTERRUPTS ARE ON.
```

### At reset {RESET}

A reset sets PC to 0000, clears I and R, disables interrupts (IFF1 and
IFF2 both 0) and selects interrupt mode 0. The other registers are not
set to anything in particular and should be treated as unknown.

On this card the reset code starts by saving whatever the registers held,
so that a program stopped by a reset can be examined (ASM 147-149,
422-459), and then selects interrupt mode 1 itself (ASM 425).

```panel
A RESET SETS PC TO 0000, CLEARS I AND R, TURNS INTERRUPTS OFF AND SELECTS INTERRUPT MODE 0. THE OTHER REGISTERS ARE NOT SET TO ANYTHING AND SHOULD BE TREATED AS UNKNOWN.
ON THIS CARD THE RESET CODE FIRST SAVES WHAT THE REGISTERS HELD, SO THAT A PROGRAM STOPPED BY A RESET CAN BE EXAMINED. IT THEN SELECTS INTERRUPT MODE 1 ITSELF.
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
THE F REGISTER HOLDS SIX DOCUMENTED FLAGS. CONDITIONAL JUMPS, CALLS AND RETURNS CAN TEST FOUR OF THEM: S, Z, P/V AND C. H AND N EXIST FOR DAA AND ARE NOT TESTED DIRECTLY.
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
F HAS A FLAG IN SIX OF ITS EIGHT BITS, LISTED BELOW BY BIT NUMBER. BITS 5 AND 3 ARE NOT DOCUMENTED. TO SEE F AS A BYTE, PUSH AF THEN POP HL LEAVES THE FLAGS IN L.
7 S SIGN
6 Z ZERO
4 H HALF CARRY
2 P/V PARITY OR OVERFLOW
1 N ADD OR SUBTRACT
0 C CARRY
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
S IS A COPY OF THE TOP BIT OF THE RESULT: BIT 7 OF AN 8 BIT RESULT, BIT 15 FOR ADC HL AND SBC HL. READ AS A SIGNED NUMBER, S=1 IS NEGATIVE. CONDITION P, PLUS, IS S=0 AND CONDITION M, MINUS, IS S=1.
S IS SET BY THE 8 BIT ARITHMETIC AND LOGIC, 8 BIT INC AND DEC, THE CB ROTATES AND SHIFTS, ADC HL, SBC HL, DAA, NEG, RLD, RRD, IN R,(C), LD A,I AND LD A,R.
S IS KEPT BY ADD HL, 16 BIT INC AND DEC, AND THE ROTATES OF A SUCH AS RLCA.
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
Z IS 1 WHEN THE RESULT IS ZERO. THE CONDITIONS ARE Z AND NZ.
BIT SETS Z TO THE INVERSE OF THE BIT TESTED, SO Z=1 SAYS THE BIT WAS 0. CPI, CPIR, CPD AND CPDR SET Z WHEN A EQUALS THE BYTE. INI, OUTI AND THE OTHER BLOCK INPUT AND OUTPUT INSTRUCTIONS SET Z WHEN B REACHES ZERO.
INC AND DEC OF A PAIR DO NOT CHANGE Z. A LOOP THAT COUNTS BC DOWN TESTS IT ANOTHER WAY: DEC BC, LD A,B, OR C, THEN JR NZ.
```

### Half carry {H}

H is the carry out of bit 3 into bit 4 of an 8-bit addition, or the
borrow into bit 4 of a subtraction. For ADD HL, ADC HL and SBC HL it is
the carry or borrow between bits 11 and 12. DAA uses it, with N, to
correct a BCD result; nothing else reads it. AND sets it to 1; OR, XOR
and the shifts clear it. There is no condition for it.

```panel
H IS THE CARRY OUT OF BIT 3 INTO BIT 4 OF AN 8 BIT ADD, OR THE BORROW INTO BIT 4 OF A SUBTRACT. FOR ADD HL, ADC HL AND SBC HL IT IS THE CARRY OR BORROW BETWEEN BITS 11 AND 12.
DAA USES H, WITH N, TO CORRECT A BCD RESULT. NOTHING ELSE READS IT AND NO CONDITION TESTS IT. AND SETS H TO 1. OR, XOR AND THE SHIFTS CLEAR IT.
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
P/V HAS FOUR MEANINGS, ONE FOR EACH GROUP OF INSTRUCTIONS. THE CONDITIONS ARE PE FOR P/V=1 AND PO FOR P/V=0.
PARITY: AFTER AND, OR, XOR, THE CB ROTATES AND SHIFTS, DAA, RLD, RRD AND IN R,(C), P/V=1 WHEN THE RESULT HAS AN EVEN NUMBER OF 1 BITS.
OVERFLOW: AFTER ADD, ADC, SUB, SBC, CP, NEG, 8 BIT INC AND DEC, ADC HL AND SBC HL, P/V=1 WHEN THE RESULT, READ AS SIGNED, IS OUT OF RANGE, AS WHEN 7F+01 GIVES 80.
COUNT: AFTER LDI, LDD, CPI, CPD AND THEIR REPEATING FORMS, P/V=1 WHILE BC IS NOT YET ZERO.
INTERRUPT STATE: AFTER LD A,I AND LD A,R, P/V IS A COPY OF IFF2.
```

### Subtract {N}

N records whether the last arithmetic was a subtraction (1) or an
addition (0), so that DAA knows which correction to make. SUB, SBC, CP,
NEG, DEC, CPL, SBC HL and the block compares set it; additions, INC,
the logical operations and the rotates clear it. There is no condition
for it.

```panel
N RECORDS WHETHER THE LAST ARITHMETIC WAS A SUBTRACT, N=1, OR AN ADD, N=0, SO THAT DAA CAN TELL WHICH CORRECTION TO APPLY. NO CONDITION TESTS IT.
N IS SET BY SUB, SBC, CP, NEG, DEC, CPL, SBC HL AND THE BLOCK COMPARES. IT IS CLEARED BY THE ADDS, INC, THE LOGIC OPERATIONS AND THE ROTATES.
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
C IS THE CARRY OUT OF BIT 7 OF AN 8 BIT ADD, OR OUT OF BIT 15 OF A 16 BIT ONE, OR THE BORROW OF A SUBTRACT. AFTER CP N OR SUB N, C=1 SAYS A WAS LESS THAN N, UNSIGNED. THE CONDITIONS ARE C AND NC.
ROTATES AND SHIFTS PUT THE BIT THEY PUSH OUT INTO C. AND, OR AND XOR CLEAR IT, SCF SETS IT AND CCF INVERTS IT.
INC AND DEC KEEP C, 8 BIT AND 16 BIT ALIKE. THAT LETS A LOOP OVER SEVERAL BYTES COUNT WITH INC OR DEC AND CARRY WITH ADC.
```

### Bits 5 and 3 {B5 B3}

Bits 5 and 3 of F are not documented. On most instructions they take
copies of bits 5 and 3 of the result (with some odd exceptions), and
programs should not depend on them. `POP AF` can set them to anything.

```panel
BITS 5 AND 3 OF F ARE NOT DOCUMENTED. ON MOST INSTRUCTIONS THEY TAKE COPIES OF BITS 5 AND 3 OF THE RESULT, WITH SOME ODD EXCEPTIONS. PROGRAMS SHOULD NOT DEPEND ON THEM. POP AF CAN SET THEM TO ANYTHING.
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
A CONDITIONAL INSTRUCTION NAMES ONE OF EIGHT CONDITIONS, NUMBERED 0-7 IN THE Y FIELD OF THE OPCODE. JR HAS ONLY THE FIRST FOUR. AFTER A COMPARE, C IS BELOW, UNSIGNED, NC IS SAME OR ABOVE, AND Z IS EQUAL.
0 NZ Z=0
1 Z Z=1
2 NC C=0
3 C C=1
4 PO P/V=0
5 PE P/V=1
6 P S=0
7 M S=1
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
Z80 OPCODES ARE EASIEST TO READ IN OCTAL. THE OPCODE BYTE SPLITS INTO THREE FIELDS: X IS BITS 7-6, Y IS BITS 5-3 AND Z IS BITS 2-0. THE THREE OCTAL DIGITS OF THE BYTE ARE X, Y AND Z.
78 HEX IS 170 OCTAL, SO X=1, Y=7 AND Z=0, WHICH IS LD A,B.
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
FROM A HEX OPCODE, X IS THE OPCODE DIVIDED BY 64, Y IS THE OPCODE DIVIDED BY 8 THEN AND 7, AND Z IS THE OPCODE AND 7. Y SPLITS AGAIN: P IS Y DIVIDED BY 2, AND Q IS Y AND 1.
IN MOST GROUPS Z PICKS THE SOURCE REGISTER AND Y THE DESTINATION, AN OPERATION OR A CONDITION. FOR EXAMPLE 21 HEX IS 00 100 001, SO X=0, Z=1, Q=0 AND P=2, WHICH IS LD HL,NN.
X BITS 7-6
Y BITS 5-3
Z BITS 2-0
P BITS 5-4
Q BIT 3
```

### Code tables {CODES}

Four tables say what a field selects: the 8-bit register code, used in y
and z; the 16-bit register-pair code, in p; the arithmetic and logic
operation, in y; and the rotate or shift, in y of a CB-prefixed opcode.

```panel
THESE TABLES SAY WHAT A FIELD SELECTS. THE 8 BIT REGISTER CODE IS USED IN Y AND Z, THE REGISTER PAIR CODE IN P, AND THE OPERATION AND THE ROTATE OR SHIFT IN Y.
```

#### r table {R}

The 8-bit register code, used in y and z:

| r | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| | B | C | D | E | H | L | (HL) | A |

Code 6 is the memory operand (HL), which is slower than a register. With
a DD or FD prefix it becomes (IX+d) or (IY+d).

```panel
THE 8 BIT REGISTER CODE IS USED IN Y AND Z. CODE 6 IS THE MEMORY OPERAND (HL), WHICH IS SLOWER THAN A REGISTER. WITH A DD OR FD PREFIX IT IS (IX+D) OR (IY+D).
0 B
1 C
2 D
3 E
4 H
5 L
6 (HL)
7 A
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
THE REGISTER PAIR CODE IS IN P. THE 16 BIT LOADS, INC, DEC, ADD HL, ADC HL AND SBC HL USE IT AS LISTED BELOW. FOR PUSH AND POP, CODE 3 IS AF IN PLACE OF SP.
0 BC
1 DE
2 HL
3 SP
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
THE ARITHMETIC OR LOGIC OPERATION IS IN Y. IT APPEARS TWICE IN THE OPCODES: WITH A REGISTER OPERAND AS 2 Y Z OCTAL, WHICH IS 80-BF, AND WITH A CONSTANT AS 3 Y 6 OCTAL, WHICH IS C6, CE, D6, DE, E6, EE, F6 AND FE.
0 ADD A,
1 ADC A,
2 SUB
3 SBC A,
4 AND
5 XOR
6 OR
7 CP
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
THE ROTATE OR SHIFT IS IN Y OF A CB OPCODE. CODE 6, SLL, IS NOT DOCUMENTED: IT SHIFTS LEFT AND PUTS A 1 IN BIT 0. THE PLAIN OPCODES 07, 0F, 17 AND 1F ARE THE SHORT FORMS FOR A OF THE FIRST FOUR: RLCA, RRCA, RLA AND RRA.
0 RLC
1 RRC
2 RL
3 RR
4 SLA
5 SRA
6 SLL
7 SRL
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

z=0, by y: 0 NOP, 1 `EX AF,AF'`, 2 `DJNZ e`, 3 `JR e`, 4-7
`JR cc[y-4],e`, the conditions NZ, Z, NC and C.

z=1 to 6 are the loads, the 16-bit arithmetic and INC/DEC. In z=1, 2
and 3, q picks between two instructions and p the register pair.

z=7 is the accumulator operations, by y: 0 RLCA, 1 RRCA, 2 RLA, 3 RRA,
4 DAA, 5 CPL, 6 SCF, 7 CCF.

```panel
X=0 HOLDS THE LOADS, THE 16 BIT ARITHMETIC, INC AND DEC, THE RELATIVE JUMPS AND THE OPERATIONS ON A. READ Z FIRST, THEN Y, OR P AND Q.
Z=0 GOES BY Y: 0 IS NOP, 1 IS EX AF,AF', 2 IS DJNZ, 3 IS JR, AND 4 TO 7 ARE JR NZ, JR Z, JR NC AND JR C.
Z=1 IS LD RP,NN WHEN Q=0 AND ADD HL,RP WHEN Q=1. Z=3 IS INC RP WHEN Q=0 AND DEC RP WHEN Q=1. P PICKS THE PAIR. Z=4 IS INC R, Z=5 IS DEC R AND Z=6 IS LD R,N, WITH THE REGISTER CODE IN Y.
Z=2 GOES BY P. WHEN Q=0 THE FOUR ARE LD (BC),A, LD (DE),A, LD (NN),HL AND LD (NN),A. WHEN Q=1 THEY ARE LD A,(BC), LD A,(DE), LD HL,(NN) AND LD A,(NN).
Z=7 GOES BY Y: 0 IS RLCA, 1 IS RRCA, 2 IS RLA, 3 IS RRA, 4 IS DAA, 5 IS CPL, 6 IS SCF AND 7 IS CCF.
```

### 40-7F {40-7F}

x=1 is `LD r[y],r[z]`: every register-to-register load, plus the loads
between a register and (HL). The one exception is 76, which would be
`LD (HL),(HL)` and is HALT instead.

```panel
X=1 IS LD FROM ONE REGISTER CODE TO ANOTHER: Y IS THE DESTINATION AND Z IS THE SOURCE. IT COVERS EVERY LOAD BETWEEN REGISTERS, AND THE LOADS BETWEEN A REGISTER AND (HL). THE ONE EXCEPTION IS 76, WHICH WOULD BE LD (HL),(HL) AND IS HALT.
```

### 80-BF {80-BF}

x=2 is `alu[y] r[z]`: the eight arithmetic and logic operations with A
and a register or (HL). 80-87 is ADD, 88-8F ADC, 90-97 SUB, 98-9F SBC,
A0-A7 AND, A8-AF XOR, B0-B7 OR, B8-BF CP; the low three bits pick the
operand from the r table.

```panel
X=2 IS THE EIGHT ARITHMETIC AND LOGIC OPERATIONS ON A WITH A REGISTER OR (HL). Y PICKS THE OPERATION, AND THE LOW THREE BITS PICK THE OPERAND FROM THE R TABLE.
THE RANGES ARE 80-87 ADD, 88-8F ADC, 90-97 SUB, 98-9F SBC, A0-A7 AND, A8-AF XOR, B0-B7 OR AND B8-BF CP.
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

x=3 by z: returns, jumps, calls, the stack, and the prefixes. z=1, 3
and 5 each hold several instructions.

z=1: with q=0, `POP rp2[p]`. With q=1, by p: 0 RET, 1 EXX, 2 `JP (HL)`,
3 `LD SP,HL`.

z=3, by y: 0 `JP nn`, 1 CB prefix, 2 `OUT (n),A`, 3 `IN A,(n)`,
4 `EX (SP),HL`, 5 `EX DE,HL`, 6 DI, 7 EI.

z=5: with q=0, `PUSH rp2[p]`. With q=1, by p: 0 `CALL nn`, 1 DD prefix,
2 ED prefix, 3 FD prefix.

```panel
X=3 HOLDS THE RETURNS, JUMPS, CALLS, THE STACK AND THE PREFIXES. READ Z FIRST. Z=0 IS RET CC, Z=2 IS JP CC,NN AND Z=4 IS CALL CC,NN, WITH THE CONDITION IN Y. Z=6 IS AN ARITHMETIC OR LOGIC OPERATION, PICKED BY Y, ON A CONSTANT. Z=7 IS RST TO Y TIMES 8.
Z=1 WITH Q=0 IS POP, AND P PICKS BC, DE, HL OR AF. WITH Q=1 IT GOES BY P: 0 IS RET, 1 IS EXX, 2 IS JP (HL) AND 3 IS LD SP,HL.
Z=3 GOES BY Y: 0 IS JP NN, 1 IS THE CB PREFIX, 2 IS OUT (N),A, 3 IS IN A,(N), 4 IS EX (SP),HL, 5 IS EX DE,HL, 6 IS DI AND 7 IS EI.
Z=5 WITH Q=0 IS PUSH, AND P PICKS BC, DE, HL OR AF. WITH Q=1 IT GOES BY P: 0 IS CALL NN, 1 IS THE DD PREFIX, 2 IS THE ED PREFIX AND 3 IS THE FD PREFIX.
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
AFTER CB THE NEXT BYTE IS DECODED BY THE SAME X, Y AND Z FIELDS. X=0 IS A ROTATE OR SHIFT, PICKED BY Y. X=1 IS BIT, X=2 IS RES AND X=3 IS SET, AND FOR THOSE THREE Y IS THE BIT NUMBER. Z IS THE REGISTER CODE.
BIT 7,A IS CB 7F, WHICH IS 01 111 111. SET 0,(HL) IS CB C6.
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

x=1, by z: 0 `IN r[y],(C)`, 1 `OUT (C),r[y]`, 2 `SBC HL,rp[p]` with q=0
and `ADC HL,rp[p]` with q=1, 3 `LD (nn),rp[p]` with q=0 and
`LD rp[p],(nn)` with q=1. For IN and OUT, y=6 is undocumented.

x=1, by z: 4 NEG, 5 RETN and RETI, 6 IM 0, IM 1 and IM 2, and 7, by y:
0 `LD I,A`, 1 `LD R,A`, 2 `LD A,I`, 3 `LD A,R`, 4 RRD, 5 RLD.

x=1, z=7, by y: 0 `LD I,A`, 1 `LD R,A`, 2 `LD A,I`, 3 `LD A,R`, 4 RRD,
5 RLD.

For x=2, z=0-3 with y=4-7 are the block instructions: z picks LD, CP,
IN or OUT, and y the direction and whether it repeats.

ED 63 and ED 6B are long forms of `LD (nn),HL` and `LD HL,(nn)`: four
bytes and 20 T, against three bytes and 16 T for 22 and 2A.

```panel
ED HOLDS THE INSTRUCTIONS ADDED TO THE SET OF THE 8080. ONLY X=1 AND PART OF X=2 ARE USED. THE OTHER ED OPCODES EITHER REPEAT THESE OR DO NOTHING, AND ARE NOT DOCUMENTED.
X=1 GOES BY Z. 0 IS IN R,(C) AND 1 IS OUT (C),R, WITH THE REGISTER IN Y, AND Y=6 IS NOT DOCUMENTED. 2 IS SBC HL,RP WHEN Q=0 AND ADC HL,RP WHEN Q=1. 3 IS LD (NN),RP WHEN Q=0 AND LD RP,(NN) WHEN Q=1.
X=1 WITH Z=4 IS NEG, ED 44. Z=5 IS RETN, ED 45, AND RETI, ED 4D. Z=6 IS IM 0, ED 46, IM 1, ED 56, AND IM 2, ED 5E. Z=7 GOES BY Y: 0 IS LD I,A, 1 IS LD R,A, 2 IS LD A,I, 3 IS LD A,R, 4 IS RRD AND 5 IS RLD.
X=2 HOLDS THE BLOCK INSTRUCTIONS, WHERE Z IS 0-3 AND Y IS 4-7. Z PICKS LD, CP, IN OR OUT. Y=4 STEPS UP ONCE, AS LDI DOES. Y=5 STEPS DOWN ONCE, AS LDD. Y=6 STEPS UP AND REPEATS, AS LDIR. Y=7 STEPS DOWN AND REPEATS, AS LDDR.
ED 63 AND ED 6B ARE LONG FORMS OF LD (NN),HL AND LD HL,(NN): 4 BYTES AND 20T, AGAINST 3 BYTES AND 16T FOR 22 AND 2A. ASSEMBLERS USE THE SHORT ONES.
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
DD CHANGES THE INSTRUCTION THAT FOLLOWS TO USE IX, AND FD TO USE IY. HL TURNS INTO IX: LD HL,NN IS 21 AND LD IX,NN IS DD 21. JP (HL), LD SP,HL, EX (SP),HL, PUSH HL, POP HL, INC HL AND DEC HL TAKE IX THE SAME WAY.
(HL) TURNS INTO (IX+D), WITH THE DISPLACEMENT BYTE AFTER THE OPCODE: LD (HL),N IS 36 N AND LD (IX+D),N IS DD 36 D N. IN AN INSTRUCTION THAT USES (IX+D), H AND L ELSEWHERE STAY H AND L, SO DD 66 D IS LD H,(IX+D).
EACH PREFIX ADDS 4T, AND THE (IX+D) FORMS ADD MORE FOR THE DISPLACEMENT. THE PREFIX HAS NO EFFECT ON EX DE,HL, EXX OR ANY ED INSTRUCTION.
ON AN INSTRUCTION THAT USES H OR L BUT NOT (HL), THE PREFIX GIVES FORMS THAT ARE NOT DOCUMENTED AND ARE NOT COVERED HERE.
```

### DD CB, FD CB {DDCB}

Rotates, shifts and bit operations on (IX+d) put the displacement before
the operation byte: `DD CB d op`, where op is the CB opcode that would
act on (HL) (z=6). `RLC (IX+5)` is DD CB 05 06; `SET 3,(IY-1)` is
FD CB FF DE. These are four bytes long; BIT takes 20 T, the others 23 T.

```panel
A ROTATE, SHIFT OR BIT OPERATION ON (IX+D) IS DD CB D OP: THE DISPLACEMENT COMES BEFORE THE OPERATION BYTE. OP IS THE CB OPCODE THAT ACTS ON (HL), THE ONE WITH Z=6. FD IN PLACE OF DD USES IY.
THESE ARE 4 BYTES LONG. BIT TAKES 20T AND THE OTHERS 23T. RLC (IX+5) IS DD CB 05 06, AND SET 3,(IY-1) IS FD CB FF DE.
```

## Load and exchange {LOAD}

The loads, the stack operations, the exchanges and the block instructions
copy or swap bytes between registers and memory. Only the block
instructions, `LD A,I`, `LD A,R` and `POP AF` change a flag, and
`EX AF,AF'` swaps in the other F.

```panel
THE LOADS, THE STACK OPERATIONS, THE EXCHANGES AND THE BLOCK INSTRUCTIONS COPY OR SWAP BYTES BETWEEN REGISTERS AND MEMORY. ONLY THE BLOCK INSTRUCTIONS, LD A,I, LD A,R AND POP AF CHANGE A FLAG, AND EX AF,AF' SWAPS IN THE OTHER F.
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
LD DEST,SOURCE COPIES A BYTE. NONE OF THE 8 BIT LOADS CHANGES A FLAG, EXCEPT LD A,I AND LD A,R.
REGISTER CODES IN THESE OPCODES COME FROM THE R TABLE: B IS 0, C IS 1, D IS 2, E IS 3, H IS 4, L IS 5 AND A IS 7.
```

#### LD r,r' {R,R}

<!-- ops: 1.. -->

Copies one register to another: opcode 40 + 8 x dest + source, one
byte, 4 T. `LD A,B` is 78, `LD B,A` is 47, `LD H,L` is 65. Loading a
register into itself (40, 49 ...) is legal and does nothing.

```panel
LD R,R' COPIES ONE REGISTER TO ANOTHER IN 1 BYTE AND 4T. THE OPCODE IS 40 PLUS 8 TIMES THE DESTINATION CODE PLUS THE SOURCE CODE. NO FLAGS CHANGE.
LD A,B IS 78, LD B,A IS 47 AND LD H,L IS 65. LOADING A REGISTER INTO ITSELF, AS 40 AND 49 DO, IS LEGAL AND DOES NOTHING.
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
LD R,N LOADS A CONSTANT IN 2 BYTES AND 7T: THE OPCODE BELOW, THEN THE BYTE. NO FLAGS CHANGE. XOR A, WHICH IS AF, CLEARS A IN 1 BYTE AND 4T BUT ALSO CHANGES THE FLAGS.
B 06
C 0E
D 16
E 1E
H 26
L 2E
A 3E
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
A REGISTER IS LOADED FROM (HL) IN 1 BYTE AND 7T, BY THE OPCODE BELOW. FROM (IX+D) IT IS DD, THE SAME OPCODE, THEN D, IN 3 BYTES AND 19T. FD IS FOR IY. LD H,(HL) AND LD L,(HL) ARE ALLOWED: THE POINTER IS USED BEFORE IT IS REPLACED.
B 46
C 4E
D 56
E 5E
H 66
L 6E
A 7E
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
A REGISTER IS STORED AT (HL) IN 1 BYTE AND 7T. THE OPCODE IS 70 PLUS THE REGISTER CODE, SO B IS 70 AND A IS 77. AT (IX+D) IT IS DD, THE SAME OPCODE, THEN D, IN 3 BYTES AND 19T. 76 IS NOT LD (HL),(HL) BUT HALT.
A CONSTANT IS STORED BY LD (HL),N, WHICH IS 36 N, IN 2 BYTES AND 10T, OR BY LD (IX+D),N, WHICH IS DD 36 D N, IN 4 BYTES AND 19T. THE DISPLACEMENT COMES BEFORE THE CONSTANT.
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

`LD A,(BC)` is 0A and `LD A,(DE)` 1A, one byte and 7 T each;
`LD A,(nn)` is 3A nn, three bytes and 13 T.

`LD (BC),A` is 02 and `LD (DE),A` 12, one byte and 7 T each;
`LD (nn),A` is 32 nn, three bytes and 13 T.

```panel
THESE LOADS USE A ONLY. THROUGH BC OR DE THEY ARE 1 BYTE AND 7T. TO OR FROM A FIXED ADDRESS THEY ARE 3 BYTES AND 13T: THE OPCODE, THEN THE ADDRESS.
TO LOAD ANOTHER REGISTER FROM A FIXED ADDRESS, GO THROUGH A, OR POINT HL AT IT.
A,(BC) 0A
A,(DE) 1A
A,(NN) 3A
(BC),A 02
(DE),A 12
(NN),A 32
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

`LD A,I` is ED 57 and `LD A,R` ED 5F, 9 T. S and Z are set by the
value, H=0, N=0, P/V=IFF2 and C is kept.

`LD I,A` is ED 47 and `LD R,A` ED 4F, 9 T. No flag changes.

```panel
LD A,I AND LD A,R TAKE 9T AND SET FLAGS: S AND Z FROM THE VALUE, H=0, N=0, C KEPT, AND P/V A COPY OF IFF2. LD I,A AND LD R,A TAKE 9T AND CHANGE NO FLAGS.
P/V AFTER LD A,I SAYS WHETHER INTERRUPTS WERE ON. A ROUTINE CAN RUN LD A,I, DI AND PUSH AF, DO ITS TASK, THEN POP AF AND RUN EI ONLY IF THE CONDITION IS PE. THAT RESTORES THE STATE OF ITS CALLER.
A,I ED 57
A,R ED 5F
I,A ED 47
R,A ED 4F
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
THESE ARE THE LOADS AND STACK OPERATIONS ON REGISTER PAIRS AND THE INDEX REGISTERS. NONE OF THEM CHANGES A FLAG, EXCEPT POP AF, WHICH LOADS F. IN THE OPCODES RP IS BC, DE, HL OR SP, AND QQ IS BC, DE, HL OR AF.
```

#### LD rp,nn {RP,NN}

<!-- ops: 0[0246]1 -->

Loads a 16-bit constant into a pair: 01 BC, 11 DE, 21 HL, 31 SP, then
the constant low byte first; three bytes, 10 T. `LD IX,nn` is DD 21 nn
(four bytes, 14 T), `LD IY,nn` FD 21 nn.

```panel
LD RP,NN LOADS A 16 BIT CONSTANT INTO A PAIR IN 3 BYTES AND 10T: THE OPCODE BELOW, THEN THE CONSTANT LOW BYTE FIRST. LD IX,NN AND LD IY,NN ARE 4 BYTES AND 14T.
BC 01
DE 11
HL 21
SP 31
IX DD 21
IY FD 21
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

A pair is loaded from a fixed address: HL with 2A nn in 16 T; BC, DE
and SP with ED 4B, ED 5B and ED 7B, IX with DD 2A and IY with FD 2A, in
20 T.

A pair is stored at a fixed address: HL with 22 nn in 16 T; BC, DE and
SP with ED 43, ED 53 and ED 73, IX with DD 22 and IY with FD 22, in
20 T.

```panel
A PAIR IS LOADED FROM, OR STORED AT, A FIXED ADDRESS: THE LOW BYTE AT NN AND THE HIGH BYTE AT NN+1. EACH ROW BELOW GIVES THE PAIR, THEN THE OPCODE THAT LOADS IT FROM (NN), THEN THE OPCODE THAT STORES IT AT (NN).
HL HAS THE SHORT FORMS FROM THE 8080, 3 BYTES AND 16T. THE OTHERS NEED A PREFIX AND ARE 4 BYTES AND 20T. ED 6B AND ED 63 ALSO DO HL, IN 4 BYTES.
HL 2A, 22
BC ED 4B, ED 43
DE ED 5B, ED 53
SP ED 7B, ED 73
IX DD 2A, DD 22
IY FD 2A, FD 22
```

#### LD SP,HL {SP,HL}

<!-- ops: 371 -->

Copies HL into SP: F9, one byte, 6 T. `LD SP,IX` is DD F9 and
`LD SP,IY` FD F9, 10 T each. There is no instruction to copy SP out
again; `LD HL,0` then `ADD HL,SP` does it, or `LD (nn),SP`.

```panel
LD SP,HL IS F9 AND COPIES HL INTO SP IN 1 BYTE AND 6T. LD SP,IX IS DD F9 AND LD SP,IY IS FD F9, 10T EACH.
NO INSTRUCTION COPIES SP OUT AGAIN. LD HL,0 THEN ADD HL,SP DOES IT, OR LD (NN),SP.
```

#### PUSH {PUSH}

<!-- ops: 3[0246]5 -->

Decrements SP by two and stores a pair there, high byte at the higher
address: C5 BC, D5 DE, E5 HL, F5 AF, one byte, 11 T. `PUSH IX` is DD E5
and `PUSH IY` FD E5, 15 T.

```panel
PUSH SUBTRACTS 2 FROM SP AND STORES A PAIR THERE, HIGH BYTE AT THE HIGHER ADDRESS. IT IS 1 BYTE AND 11T, OR 15T FOR IX AND IY.
BC C5
DE D5
HL E5
AF F5
IX DD E5
IY FD E5
```

#### POP {POP}

<!-- ops: 3[0246]1 -->

Loads a pair from the top of the stack and adds two to SP: C1 BC, D1 DE,
E1 HL, F1 AF, one byte, 10 T. `POP IX` is DD E1 and `POP IY` FD E1, 14 T.
`POP AF` sets every flag from the popped byte.

```panel
POP LOADS A PAIR FROM THE TOP OF THE STACK AND ADDS 2 TO SP. IT IS 1 BYTE AND 10T, OR 14T FOR IX AND IY. POP AF SETS EVERY FLAG FROM THE POPPED BYTE.
BC C1
DE D1
HL E1
AF F1
IX DD E1
IY FD E1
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
AN EXCHANGE SWAPS TWO REGISTERS, OR A REGISTER AND THE TOP OF THE STACK, IN ONE INSTRUCTION. NONE CHANGES A FLAG, THOUGH EX AF,AF' BRINGS IN THE OTHER F.
```

#### EX DE,HL {DE,HL}

<!-- ops: 353 -->

Swaps DE and HL: EB, 4 T. It is the quick way to use DE as a pointer
with the instructions that only take HL, and to move a result from HL to
DE. A DD or FD prefix does not turn it into an IX form.

```panel
EX DE,HL IS EB AND SWAPS DE WITH HL IN 1 BYTE AND 4T. NO FLAGS CHANGE.
IT IS THE QUICK WAY TO USE DE AS A POINTER WITH THE INSTRUCTIONS THAT ONLY TAKE HL, AND TO PASS A RESULT FROM HL TO DE. A DD OR FD PREFIX DOES NOT TURN IT INTO AN IX FORM.
```

#### EX AF,AF' {AF,AF'}

<!-- ops: 010 -->

Swaps A and F with A' and F': 08, 4 T. See the alternate set under
Registers, and note that the card's interrupt code uses AF' (ASM
389-393).

```panel
EX AF,AF' IS 08 AND SWAPS A AND F WITH A' AND F' IN 1 BYTE AND 4T.
ON THIS CARD THE INTERRUPT CODE USES AF', SO KEEP NOTHING THERE WHILE INTERRUPTS ARE ON.
```

#### EXX {PAIRS}

<!-- ops: 331 -->

Swaps BC, DE and HL with BC', DE' and HL': D9, 4 T. With interrupts off,
EXX gives a routine three more pairs for nothing; with them on, the card's
interrupt code changes HL' (and AF') and v1.5 leaves BC' and DE' alone
(ASM 389-393, 3836-3958).

```panel
EXX IS D9 AND SWAPS BC DE AND HL WITH BC' DE' AND HL' IN 1 BYTE AND 4T. NO FLAGS CHANGE.
WITH INTERRUPTS OFF, EXX GIVES A ROUTINE THREE MORE PAIRS FOR NOTHING. WITH THEM ON, THE CARD'S INTERRUPT CODE CHANGES HL' AND AF' AND LEAVES BC' AND DE' ALONE.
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
EX (SP),HL IS E3 AND SWAPS HL WITH THE VALUE ON TOP OF THE STACK IN 1 BYTE AND 19T. SP IS LEFT ALONE. EX (SP),IX IS DD E3 AND EX (SP),IY IS FD E3, 23T.
INSIDE A SUBROUTINE THE TOP OF THE STACK IS THE RETURN ADDRESS, SO EX (SP),HL FETCHES IT OR CHANGES IT. THE ROM'S PRINTI USES THIS TO PRINT A STRING PLACED STRAIGHT AFTER THE CALL AND THEN RETURN PAST IT.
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
EACH OF THESE COPIES OR COMPARES ONE BYTE AND STEPS THE POINTERS AND THE COUNT. HL IS THE SOURCE POINTER, DE THE DESTINATION AND BC THE COUNT. THE REPEATING FORMS TAKE 21T FOR EACH BYTE BUT THE LAST AND 16T FOR THE LAST.
BC=0 AT THE START RUNS A REPEATING FORM 65536 TIMES, NOT ZERO. AN INTERRUPT CAN BE TAKEN BETWEEN BYTES, AND THE INSTRUCTION IS SIMPLY RESTARTED AFTER IT.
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
LDI IS ED A0 AND TAKES 16T. IT COPIES THE BYTE AT (HL) TO (DE), ADDS 1 TO HL AND DE, AND SUBTRACTS 1 FROM BC. LDIR IS ED B0 AND REPEATS THAT UNTIL BC IS ZERO, COPYING A BLOCK UP THROUGH MEMORY AT 21T A BYTE AND 16T FOR THE LAST.
THE FLAGS: H=0 AND N=0. P/V=1 IF BC IS NOT ZERO AFTER, SO P/V=0 AFTER LDIR. S, Z AND C ARE KEPT.
TO FILL MEMORY, STORE THE FIRST BYTE, POINT HL AT IT AND DE ONE BYTE ON, SET BC TO THE LENGTH LESS 1, AND RUN LDIR.
```

#### LDD and LDDR {LDD}

<!-- ops: ed2[57]0 -->

LDD is LDI going down: it copies (HL) to (DE), then subtracts one from
HL, DE and BC. LDDR repeats until BC is zero. Flags as LDI.

When source and destination overlap, copy away from the overlap: if the
destination is above the source, start at the top ends with LDDR; if it
is below, use LDIR from the bottom.

```panel
LDD IS ED A8 AND TAKES 16T. IT IS LDI GOING DOWN: IT COPIES (HL) TO (DE), THEN SUBTRACTS 1 FROM HL, DE AND BC. LDDR IS ED B8 AND REPEATS UNTIL BC IS ZERO, AT 21T A BYTE AND 16T FOR THE LAST. THE FLAGS ARE AS FOR LDI.
OVERLAP: WHEN SOURCE AND DESTINATION OVERLAP, COPY AWAY FROM THE OVERLAP. IF THE DESTINATION IS ABOVE THE SOURCE, START AT THE TOP ENDS WITH LDDR. IF IT IS BELOW, USE LDIR FROM THE BOTTOM.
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
CPI IS ED A1 AND TAKES 16T. IT COMPARES A WITH (HL) AS CP (HL) DOES, ADDS 1 TO HL AND SUBTRACTS 1 FROM BC. CPIR IS ED B1 AND REPEATS UNTIL IT FINDS A BYTE EQUAL TO A OR BC REACHES ZERO, AT 21T A BYTE AND 16T FOR THE LAST.
THE FLAGS: S, Z AND H COME FROM THE COMPARE, AND Z=1 SAYS THE BYTE EQUALS A. P/V=1 IF BC IS NOT ZERO AFTER. N=1 AND C IS KEPT.
AFTER CPIR, Z SAYS WHETHER THE BYTE WAS FOUND, AND HL POINTS ONE PAST IT.
```

#### CPD and CPDR {CPD}

<!-- ops: ed2[57]1 -->

CPD and CPDR search downward: as CPI and CPIR, but HL is decremented.
After a successful CPDR, HL points one below the byte found.

```panel
CPD IS ED A9 AND TAKES 16T. CPDR IS ED B9 AND TAKES 21T A BYTE AND 16T FOR THE LAST. THEY SEARCH DOWN: THEY ACT AS CPI AND CPIR DO, BUT 1 IS SUBTRACTED FROM HL.
AFTER A CPDR THAT FINDS THE BYTE, HL POINTS ONE BELOW IT.
```

## Arithmetic and logic {ALU}

The 8-bit operations work on A and one operand. The 16-bit ones add and
subtract on HL, IX and IY, and step any register pair up or down.

```panel
THE 8 BIT OPERATIONS ACT ON A AND ONE OPERAND. THE 16 BIT ONES ADD AND SUBTRACT ON HL, IX AND IY, AND STEP ANY REGISTER PAIR UP OR DOWN.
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

INC and DEC work on any register or memory byte: one byte and 4 T for a
register, 11 T for (HL), three bytes and 23 T for (IX+d). C is kept.

```panel
THE EIGHT OPERATIONS ACT ON A AND ONE OPERAND AND LEAVE THE RESULT IN A, EXCEPT THAT CP LEAVES A ALONE. INC AND DEC ACT ON ANY REGISTER OR MEMORY BYTE.
EACH OPERATION HAS FOUR FORMS. A REGISTER IS THE BASE OPCODE PLUS THE R CODE, 1 BYTE AND 4T. (HL) IS THE BASE PLUS 6, 1 BYTE AND 7T. A CONSTANT IS A SEPARATE OPCODE THEN THE BYTE, 2 BYTES AND 7T. (IX+D) IS DD, THE (HL) OPCODE, THEN D, 3 BYTES AND 19T.
```

#### ADD {ADD}

<!-- ops: 20. 306 -->

`ADD A,s` adds s to A. C is the carry out of bit 7, H the carry out of
bit 3, P/V is signed overflow (two positives giving a negative or two
negatives a positive), N=0. `ADD A,A` doubles A, a one-byte shift left.

```panel
ADD A,S ADDS S TO A. C IS THE CARRY OUT OF BIT 7, H IS THE CARRY OUT OF BIT 3, P/V IS SIGNED OVERFLOW AND N=0. S AND Z ARE SET BY THE RESULT.
ADD A,A DOUBLES A, A SHIFT LEFT IN 1 BYTE.
R 80+R 4T
(HL) 86 7T
N C6 N 7T
(IX+D) DD 86 D 19T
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
ADC A,S ADDS S AND THE CARRY FLAG TO A. THE FLAGS ARE AS FOR ADD.
IT CARRIES A SUM ON INTO THE NEXT BYTE OF A LONGER NUMBER: ADD THE LOW BYTES WITH ADD, THEN EACH HIGHER BYTE WITH ADC.
R 88+R 4T
(HL) 8E 7T
N CE N 7T
(IX+D) DD 8E D 19T
```

#### SUB {SUB}

<!-- ops: 22. 326 -->

`SUB s` subtracts s from A. C is set when a borrow was needed (s was
larger than A, unsigned), H on a borrow from bit 4, P/V on signed
overflow, N=1. `SUB A` clears A and sets Z.

```panel
SUB S SUBTRACTS S FROM A. C=1 WHEN A BORROW WAS NEEDED, WHICH IS WHEN S WAS LARGER THAN A, UNSIGNED. H IS SET ON A BORROW FROM BIT 4, P/V ON SIGNED OVERFLOW, AND N=1. S AND Z ARE SET BY THE RESULT.
SUB A CLEARS A AND SETS Z.
R 90+R 4T
(HL) 96 7T
N D6 N 7T
(IX+D) DD 96 D 19T
```

#### SBC {SBC}

<!-- ops: 23. 336 -->

`SBC A,s` subtracts s and the carry flag from A. Flags as SUB. It is
the subtract counterpart of ADC, for the higher bytes of a long number.

`SBC A,A` gives 00 when C was 0 and FF when it was 1, a common way to
turn the carry into a mask.

```panel
SBC A,S SUBTRACTS S AND THE CARRY FLAG FROM A. THE FLAGS ARE AS FOR SUB. IT DOES FOR SUBTRACTING WHAT ADC DOES FOR ADDING, ON THE HIGHER BYTES OF A LONG NUMBER.
SBC A,A GIVES 00 WHEN C WAS 0 AND FF WHEN C WAS 1, A COMMON WAY TO TURN THE CARRY INTO A BIT PATTERN.
R 98+R 4T
(HL) 9E 7T
N DE N 7T
(IX+D) DD 9E D 19T
```

#### AND {AND}

<!-- ops: 24. 346 -->

`AND s` keeps the bits set in both. H=1, C=0, N=0, P/V is parity.
`AND n` masks off bits; `AND A` leaves A alone and sets S, Z and P from
it while clearing C.

```panel
AND S KEEPS THE BITS THAT ARE SET IN BOTH A AND S. H=1, C=0 AND N=0. P/V IS PARITY. S AND Z ARE SET BY THE RESULT.
AND N CLEARS THE BITS OF A THAT ARE 0 IN N. AND A LEAVES A ALONE, SETS S, Z AND P/V FROM IT, AND CLEARS C.
R A0+R 4T
(HL) A6 7T
N E6 N 7T
(IX+D) DD A6 D 19T
```

#### XOR {XOR}

<!-- ops: 25. 356 -->

`XOR s` flips the bits of A that are set in s. H=0, C=0, N=0, P/V is
parity. `XOR A` is the one-byte way to clear A (and C), and `XOR FF`
inverts it, like CPL but setting the flags.

```panel
XOR S FLIPS THE BITS OF A THAT ARE SET IN S. H=0, C=0 AND N=0. P/V IS PARITY. S AND Z ARE SET BY THE RESULT.
XOR A IS THE 1 BYTE WAY TO CLEAR A AND C. XOR FF INVERTS A, AS CPL DOES, BUT SETS THE FLAGS.
R A8+R 4T
(HL) AE 7T
N EE N 7T
(IX+D) DD AE D 19T
```

#### OR {OR}

<!-- ops: 26. 366 -->

`OR s` sets the bits of A that are set in s. H=0, C=0, N=0, P/V is
parity. `OR A` tests A as `AND A` does. To test whether a pair is zero,
`LD A,B` then `OR C`.

```panel
OR S SETS THE BITS OF A THAT ARE SET IN S. H=0, C=0 AND N=0. P/V IS PARITY. S AND Z ARE SET BY THE RESULT.
OR A TESTS A AS AND A DOES. TO TEST WHETHER A PAIR IS ZERO, USE LD A,B THEN OR C.
R B0+R 4T
(HL) B6 7T
N F6 N 7T
(IX+D) DD B6 D 19T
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
CP S SUBTRACTS S FROM A FOR THE FLAGS ONLY, AND A IS KEPT. Z=1 SAYS A EQUALS S. C=1 SAYS A IS LESS THAN S, UNSIGNED, AND C=0 SAYS A IS THE SAME OR GREATER. N=1.
SIGNED BYTES: A IS LESS THAN THE OPERAND WHEN THE FLAGS S AND P/V DIFFER. THE S FLAG ALONE IS WRONG WHEN THE SUBTRACT OVERFLOWED.
R B8+R 4T
(HL) BE 7T
N FE N 7T
(IX+D) DD BE D 19T
```

#### INC {INC}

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
INC ADDS 1 TO A REGISTER OR MEMORY BYTE. C IS KEPT, WHICH LETS INC STEP A LOOP COUNT INSIDE ARITHMETIC ON SEVERAL BYTES. P/V=1 WHEN THE VALUE WENT FROM 7F TO 80, Z=1 WHEN IT WENT FROM FF TO 00, AND N=0.
THE REGISTER OPCODES ARE B 04, C 0C, D 14, E 1C, H 24, L 2C AND A 3C. EACH IS 04 PLUS 8 TIMES THE R CODE.
R 1 BYTE 4T
(HL) 34 11T
(IX+D) DD 34 D 23T
```

#### DEC {DEC}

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
DEC SUBTRACTS 1 FROM A REGISTER OR MEMORY BYTE. C IS KEPT. P/V=1 WHEN THE VALUE WENT FROM 80 TO 7F, Z=1 WHEN IT REACHED 00, AND N=1.
THE REGISTER OPCODES ARE B 05, C 0D, D 15, E 1D, H 25, L 2D AND A 3D. EACH IS 05 PLUS 8 TIMES THE R CODE.
R 1 BYTE 4T
(HL) 35 11T
(IX+D) DD 35 D 23T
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
THESE ADD AND SUBTRACT ON HL, IX AND IY, AND STEP ANY PAIR UP OR DOWN. INC AND DEC OF A PAIR CHANGE NO FLAG AT ALL. IN THE OPCODES RP IS BC, DE, HL OR SP.
```

#### ADD HL,rp {ADD HL}

<!-- ops: 0[1357]1 -->

Adds a pair to HL: 09 BC, 19 DE, 29 HL, 39 SP; 11 T. Only H (carry from
bit 11), N=0 and C (carry from bit 15) change; S, Z and P/V are kept, so
Z cannot test the result. `ADD HL,HL` shifts HL left one bit.

```panel
ADD HL,RP ADDS A PAIR TO HL IN 1 BYTE AND 11T. ONLY H, N AND C CHANGE: H IS THE CARRY FROM BIT 11, C IS THE CARRY FROM BIT 15, AND N=0. S, Z AND P/V ARE KEPT, SO Z CANNOT TEST THE RESULT.
ADD HL,HL SHIFTS HL LEFT ONE BIT.
BC 09
DE 19
HL 29
SP 39
```

#### ADC HL,rp {ADC HL}

<!-- ops: ed1[1357]2 -->

Adds a pair and the carry to HL: ED 4A BC, ED 5A DE, ED 6A HL, ED 7A
SP; 15 T. All flags are set: S, Z, H, P/V (overflow), N=0, C.

```panel
ADC HL,RP ADDS A PAIR AND THE CARRY TO HL IN 2 BYTES AND 15T. ALL THE FLAGS ARE SET: S, Z, H AND C BY THE RESULT, P/V IS OVERFLOW, AND N=0.
BC ED 4A
DE ED 5A
HL ED 6A
SP ED 7A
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
SBC HL,RP SUBTRACTS A PAIR AND THE CARRY FROM HL IN 2 BYTES AND 15T. ALL THE FLAGS ARE SET, AND N=1.
NO 16 BIT SUBTRACT EXISTS THAT LEAVES OUT THE CARRY, SO CLEAR C FIRST WITH OR A. TO COMPARE HL WITH DE, USE OR A THEN SBC HL,DE, WHICH GIVES Z=1 IF THEY WERE EQUAL, THEN ADD HL,DE TO PUT HL BACK.
BC ED 42
DE ED 52
HL ED 62
SP ED 72
```

#### ADD IX,pp {ADD IX}

<!-- ops: dd0[1357]1 fd0[1357]1 -->

Adds a pair to IX: DD 09 BC, DD 19 DE, DD 29 IX, DD 39 SP; 15 T. Flags
as `ADD HL`. With FD it adds to IY, and FD 29 is `ADD IY,IY`. There is
no ADC or SBC on IX or IY.

```panel
ADD IX,PP ADDS A PAIR TO IX IN 2 BYTES AND 15T. THE FLAGS ARE AS FOR ADD HL. WITH FD IN PLACE OF DD IT ADDS TO IY, AND FD 29 IS ADD IY,IY. NO ADC OR SBC EXISTS FOR IX OR IY.
BC DD 09
DE DD 19
IX DD 29
SP DD 39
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
INC RP ADDS 1 TO A PAIR IN 1 BYTE AND 6T. INC IX IS DD 23 AND TAKES 10T. NO FLAGS CHANGE, SO A LOOP ON A 16 BIT COUNT TESTS IT THROUGH A: LD A,B, OR C, THEN JR NZ.
BC 03
DE 13
HL 23
SP 33
```

#### DEC rp {DEC16}

<!-- ops: 0[1357]3 -->

Subtracts one from a pair: 0B BC, 1B DE, 2B HL, 3B SP; 6 T. `DEC IX`
is DD 2B, 10 T. No flags change.

```panel
DEC RP SUBTRACTS 1 FROM A PAIR IN 1 BYTE AND 6T. DEC IX IS DD 2B AND TAKES 10T. NO FLAGS CHANGE.
BC 0B
DE 1B
HL 2B
SP 3B
```

## Rotate, shift and bit {BIT}

The rotates and shifts move the bits of a byte along; BIT, SET and RES
test, set and clear one bit. All of them take the CB prefix except the
four short rotates of A, and RLD and RRD.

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
THE ROTATES AND SHIFTS PASS THE BITS OF A BYTE ALONG. BIT, SET AND RES TEST, SET AND CLEAR ONE BIT. ALL OF THEM TAKE THE CB PREFIX, EXCEPT THE FOUR SHORT ROTATES OF A, AND RLD AND RRD, WHICH ROTATE 4 BIT DIGITS BETWEEN A AND MEMORY.
```

### Accumulator rotates {ROT A}

Four short rotates work on A alone: RLCA, RRCA, RLA and RRA, one byte
and 4 T each. H=0 and N=0; S, Z and P/V are kept.

```panel
THE FOUR SHORT ROTATES ACT ON A ALONE, IN 1 BYTE AND 4T EACH. H=0 AND N=0, C TAKES THE BIT ROTATED OUT, AND S, Z AND P/V ARE KEPT.
```

#### RLCA {RLCA}

<!-- ops: 007 -->

Rotates A left: bit 7 goes to both bit 0 and C. 07, 4 T. H=0, N=0; S, Z
and P/V kept, unlike `RLC A` (CB 07), which does the same to A in 8 T
and sets them.

```panel
RLCA IS 07 AND ROTATES A LEFT IN 1 BYTE AND 4T. BIT 7 GOES TO BOTH BIT 0 AND C.
THE FLAGS: H=0 AND N=0. S, Z AND P/V ARE KEPT, UNLIKE RLC A, WHICH IS CB 07, DOES THE SAME TO A IN 8T AND SETS THEM.
```

#### RRCA {RRCA}

<!-- ops: 017 -->

Rotates A right: bit 0 goes to both bit 7 and C. 0F, 4 T. Flags as
RLCA. Four RRCAs swap the two digits of A.

```panel
RRCA IS 0F AND ROTATES A RIGHT IN 1 BYTE AND 4T. BIT 0 GOES TO BOTH BIT 7 AND C. H=0 AND N=0, AND S, Z AND P/V ARE KEPT.
FOUR RRCA IN A ROW SWAP THE TWO DIGITS OF A.
```

#### RLA {RLA}

<!-- ops: 027 -->

Rotates A left through the carry: C goes into bit 0 and bit 7 into C,
a nine-bit rotate. 17, 4 T. Flags as RLCA.

```panel
RLA IS 17 AND ROTATES A LEFT THROUGH THE CARRY IN 1 BYTE AND 4T. C GOES INTO BIT 0 AND BIT 7 INTO C, A NINE BIT ROTATE. H=0 AND N=0, AND S, Z AND P/V ARE KEPT.
```

#### RRA {RRA}

<!-- ops: 037 -->

Rotates A right through the carry: C goes into bit 7 and bit 0 into C.
1F, 4 T. Flags as RLCA.

```panel
RRA IS 1F AND ROTATES A RIGHT THROUGH THE CARRY IN 1 BYTE AND 4T. C GOES INTO BIT 7 AND BIT 0 INTO C. H=0 AND N=0, AND S, Z AND P/V ARE KEPT.
```

### CB rotates and shifts {SHIFT}

The CB rotates and shifts take any of the eight r operands, (HL) being
r=6, and set S, Z and P (parity) from the result, clear H and N, and put
the bit shifted out in C.

| Operand | Bytes | T | Example |
|---|---|---|---|
| r | 2 | 8 | `SLA B` CB 20 |
| (HL) | 2 | 15 | `SLA (HL)` CB 26 |
| (IX+d) | 4 | 23 | `SLA (IX+3)` DD CB 03 26 |

In the index form the displacement comes before the last opcode byte.

A register takes two bytes and 8 T, (HL) two bytes and 15 T, and (IX+d)
four bytes and 23 T. In the index form the displacement comes before
the last opcode byte.

```panel
THE CB ROTATES AND SHIFTS TAKE ANY REGISTER OR (HL). THEY SET S, Z AND PARITY IN P/V FROM THE RESULT, CLEAR H AND N, AND PUT THE BIT SHIFTED OUT IN C.
A REGISTER IS CB THEN THE BASE PLUS THE R CODE, 2 BYTES AND 8T. (HL) IS CB THEN THE BASE PLUS 6, 2 BYTES AND 15T. (IX+D) IS DD CB D THEN THE BASE PLUS 6, 4 BYTES AND 23T: THE DISPLACEMENT COMES BEFORE THE LAST OPCODE BYTE.
```

#### RLC {RLC}

<!-- ops: cb00. -->

`RLC s` rotates left: bit 7 to C and to bit 0. CB 00+r.

```panel
RLC S ROTATES LEFT: BIT 7 GOES TO BOTH C AND BIT 0. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
R CB 00+R 8T
(HL) CB 06 15T
(IX+D) DD CB D 06 23T
```

#### RRC {RRC}

<!-- ops: cb01. -->

`RRC s` rotates right: bit 0 to C and to bit 7. CB 08+r.

```panel
RRC S ROTATES RIGHT: BIT 0 GOES TO BOTH C AND BIT 7. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
R CB 08+R 8T
(HL) CB 0E 15T
(IX+D) DD CB D 0E 23T
```

#### RL {RL}

<!-- ops: cb02. -->

`RL s` rotates left through the carry: C into bit 0, bit 7 into C.
CB 10+r. `SLA` on the low byte then `RL` on the high one shifts a
16-bit value left.

```panel
RL S ROTATES LEFT THROUGH THE CARRY: C GOES INTO BIT 0 AND BIT 7 INTO C. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
SLA ON THE LOW BYTE THEN RL ON THE HIGH BYTE SHIFTS A 16 BIT VALUE LEFT.
R CB 10+R 8T
(HL) CB 16 15T
(IX+D) DD CB D 16 23T
```

#### RR {RR}

<!-- ops: cb03. -->

`RR s` rotates right through the carry: C into bit 7, bit 0 into C.
CB 18+r. `SRL` on the high byte then `RR` on the low one shifts a
16-bit value right.

```panel
RR S ROTATES RIGHT THROUGH THE CARRY: C GOES INTO BIT 7 AND BIT 0 INTO C. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
SRL ON THE HIGH BYTE THEN RR ON THE LOW BYTE SHIFTS A 16 BIT VALUE RIGHT.
R CB 18+R 8T
(HL) CB 1E 15T
(IX+D) DD CB D 1E 23T
```

#### SLA {SLA}

<!-- ops: cb04. -->

`SLA s` shifts left: bit 7 into C, 0 into bit 0. It multiplies by two.
CB 20+r.

```panel
SLA S SHIFTS LEFT: BIT 7 GOES INTO C AND 0 INTO BIT 0. IT DOUBLES THE BYTE. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
R CB 20+R 8T
(HL) CB 26 15T
(IX+D) DD CB D 26 23T
```

#### SRA {SRA}

<!-- ops: cb05. -->

`SRA s` shifts right keeping the sign: bit 0 into C, bit 7 copied to
itself. It divides a signed byte by two, rounding down. CB 28+r.

```panel
SRA S SHIFTS RIGHT AND KEEPS THE SIGN: BIT 0 GOES INTO C AND BIT 7 IS COPIED TO ITSELF. IT HALVES A SIGNED BYTE, ROUNDING DOWN. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
R CB 28+R 8T
(HL) CB 2E 15T
(IX+D) DD CB D 2E 23T
```

#### SRL {SRL}

<!-- ops: cb07. -->

`SRL s` shifts right: bit 0 into C, 0 into bit 7. It divides an
unsigned byte by two. CB 38+r.

```panel
SRL S SHIFTS RIGHT: BIT 0 GOES INTO C AND 0 INTO BIT 7. IT HALVES AN UNSIGNED BYTE. S, Z AND PARITY ARE SET BY THE RESULT, AND H=0 AND N=0.
R CB 38+R 8T
(HL) CB 3E 15T
(IX+D) DD CB D 3E 23T
```

### RLD {RLD}

<!-- ops: ed157 -->

`RLD` (ED 6F, 18 T) rotates three digits to the left: the low digit
of (HL) moves to its high digit, the high digit of (HL) moves to the
low digit of A, and the low digit of A moves to the low digit of (HL).
The high digit of A is kept. It shifts a string of BCD or hex digits
one place, one byte at a time. The firmware uses RLD and RRD to put
keypad digits into the word being entered (ASM 4426-4432) and RLD to
shift typed hex digits into a buffer (ASM 5460).

```panel
RLD IS ED 6F, 2 BYTES AND 18T. IT ROTATES THREE DIGITS LEFT: THE LOW DIGIT OF (HL) GOES TO ITS HIGH DIGIT, THE HIGH DIGIT OF (HL) TO THE LOW DIGIT OF A, AND THE LOW DIGIT OF A TO THE LOW DIGIT OF (HL). THE HIGH DIGIT OF A IS KEPT.
THE FLAGS: S, Z AND PARITY ARE SET FROM A, H=0 AND N=0, AND C IS KEPT.
IT SHIFTS A STRING OF BCD OR HEX DIGITS ONE PLACE, ONE BYTE AT A TIME. THE ROM USES RLD TO SHIFT TYPED HEX DIGITS INTO A BUFFER.
```

### RRD {RRD}

<!-- ops: ed147 -->

`RRD` (ED 67, 18 T) rotates the same three digits the other way: the
low digit of A goes to the high digit of (HL), that high digit to the
low digit of (HL), and the low digit of (HL) to A.

```panel
RRD IS ED 67, 2 BYTES AND 18T. IT ROTATES THE SAME THREE DIGITS AS RLD THE OTHER WAY: THE LOW DIGIT OF A GOES TO THE HIGH DIGIT OF (HL), THAT HIGH DIGIT TO THE LOW DIGIT OF (HL), AND THE LOW DIGIT OF (HL) TO A.
THE FLAGS: S, Z AND PARITY ARE SET FROM A, H=0 AND N=0, AND C IS KEPT.
```

### Bit operations {BITS}

Test, set or clear one bit, b = 0 to 7, of a register or memory byte.

| Instruction | r | (HL) | (IX+d) |
|---|---|---|---|
| `BIT b,s` | CB 40+8b+r, 8 T | CB 46+8b, 12 T | DD CB d 46+8b, 20 T |
| `RES b,s` | CB 80+8b+r, 8 T | CB 86+8b, 15 T | DD CB d 86+8b, 23 T |
| `SET b,s` | CB C0+8b+r, 8 T | CB C6+8b, 15 T | DD CB d C6+8b, 23 T |

```panel
THESE TEST, SET OR CLEAR ONE BIT, NUMBERED 0 TO 7, OF A REGISTER OR MEMORY BYTE. THE OPCODE IS CB THEN A BASE PLUS 8 TIMES THE BIT NUMBER PLUS THE R CODE, WHERE (HL) IS CODE 6. (IX+D) IS DD CB D THEN THE (HL) OPCODE.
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
BIT B,S TESTS A BIT: Z=1 WHEN THE BIT IS 0. H=1 AND N=0, AND C IS KEPT. S AND P/V ARE OFFICIALLY UNDEFINED. THE OPERAND IS NOT CHANGED.
THE OPCODE IS CB THEN 40 PLUS 8 TIMES THE BIT NUMBER PLUS THE R CODE.
R 8T
(HL) 12T
(IX+D) 20T
```

#### SET {SET}

<!-- ops: cb3.. -->

`SET b,s` sets a bit to 1. No flag changes.

```panel
SET B,S SETS A BIT TO 1. NO FLAGS CHANGE. THE OPCODE IS CB THEN C0 PLUS 8 TIMES THE BIT NUMBER PLUS THE R CODE.
R 8T
(HL) 15T
(IX+D) 23T
```

#### RES {RES}

<!-- ops: cb2.. -->

`RES b,s` resets (clears) a bit to 0. No flag changes. The firmware
uses `SET 0,(HL)` and `RES 0,(HL)` on its interrupt nesting flag (ASM
3947, 4025).

```panel
RES B,S CLEARS A BIT TO 0. NO FLAGS CHANGE. THE OPCODE IS CB THEN 80 PLUS 8 TIMES THE BIT NUMBER PLUS THE R CODE.
R 8T
(HL) 15T
(IX+D) 23T
```

## Jump, call and return {BRANCH}

A jump loads PC with a new address; a call pushes the return address
first, and a return pops it. None of them changes a flag.

```panel
A JUMP LOADS PC WITH A NEW ADDRESS. A CALL PUSHES THE RETURN ADDRESS FIRST, AND A RETURN POPS IT. NONE OF THEM CHANGES A FLAG.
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
NO JUMP CHANGES A FLAG. A CONDITIONAL JUMP TESTS ONE OF THE CONDITION CODES LISTED UNDER FLAGS.
```

#### JP nn {JP}

<!-- ops: 303 -->

Jumps to an absolute address: C3 then the address, low byte first.
3 bytes, 10 T. It can reach anywhere and its target does not move when
the code around it changes size, but code that uses it cannot simply be
copied to another address.

```panel
JP NN IS C3 THEN THE ADDRESS, LOW BYTE FIRST, IN 3 BYTES AND 10T. IT JUMPS TO AN ABSOLUTE ADDRESS.
IT CAN REACH ANY ADDRESS, AND ITS TARGET STAYS PUT WHEN THE CODE AROUND IT CHANGES SIZE. BUT CODE THAT USES IT CANNOT SIMPLY BE COPIED TO ANOTHER ADDRESS.
```

#### JP cc,nn {JP CC}

<!-- ops: 3.2 -->

Jumps when the condition holds; 10 T whether or not it jumps. Opcode
C2 + 8 x cc: NZ C2, Z CA, NC D2, C DA, PO E2, PE EA, P F2, M FA. Only JP
can test P/V and S; JR has just the first four conditions.

`JP cc,nn` by condition: NZ C2, Z CA, NC D2, C DA, PO E2, PE EA, P F2,
M FA.

```panel
JP CC,NN JUMPS WHEN THE CONDITION HOLDS. IT IS 3 BYTES AND 10T, JUMP OR NOT. ONLY JP CAN TEST P/V AND S, FOR JR HAS JUST THE FIRST FOUR CONDITIONS.
NZ C2
Z CA
NC D2
C DA
PO E2
PE EA
P F2
M FA
```

#### JR e {JR}

<!-- ops: 030 -->

Jumps relative to the next instruction: 18 then a signed offset byte.
2 bytes, 12 T. Code built only from relative jumps runs at any address,
and the jump is a byte shorter than JP, but it is two T-states slower
and reaches only about 128 bytes either way.

```panel
JR E IS 18 THEN A SIGNED OFFSET BYTE, IN 2 BYTES AND 12T. IT JUMPS RELATIVE TO THE NEXT INSTRUCTION.
CODE BUILT ONLY FROM RELATIVE JUMPS RUNS AT ANY ADDRESS, AND JR IS A BYTE SHORTER THAN JP. BUT IT IS 2T SLOWER AND REACHES ONLY ABOUT 128 BYTES EITHER WAY.
```

#### JR cc,e {JR CC}

<!-- ops: 0[4567]0 -->

Relative jump on NZ (20), Z (28), NC (30) or C (38): 12 T when it jumps,
7 when it does not. For a branch that is usually not taken, JR is
faster than JP; for one usually taken, JP is.

```panel
JR CC,E IS A RELATIVE JUMP ON NZ, Z, NC OR C. IT IS 2 BYTES, AND TAKES 12T WHEN IT JUMPS AND 7T WHEN IT DOES NOT.
FOR A BRANCH THAT USUALLY DOES NOT JUMP, JR IS FASTER THAN JP. FOR ONE THAT USUALLY JUMPS, JP IS FASTER.
NZ 20
Z 28
NC 30
C 38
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
DJNZ E IS 10 THEN AN OFFSET BYTE, 2 BYTES. IT SUBTRACTS 1 FROM B AND JUMPS IF THE RESULT IS NOT ZERO: 13T WHEN IT JUMPS AND 8T WHEN IT FALLS THROUGH. NO FLAGS CHANGE.
B=0 AT THE START LOOPS 256 TIMES.
A DJNZ THAT JUMPS TO ITSELF IS A SHORT DELAY OF 13T A COUNT AND 8T FOR THE LAST.
```

#### JP (HL) {JP(HL)}

<!-- ops: 351 -->

`JP (HL)` (E9) loads PC from HL, 4 T; it does not read memory, despite
the brackets. `JP (IX)` is DD E9, `JP (IY)` FD E9, 8 T. They jump to a
computed address, through a table or a vector. The card's interrupt
entry and NMI entry both end with `JP (HL)` to an address read from RAM
(ASM 389-393, 406-409).

```panel
JP (HL) IS E9 AND LOADS PC FROM HL IN 1 BYTE AND 4T. DESPITE THE BRACKETS IT DOES NOT READ MEMORY. JP (IX) IS DD E9 AND JP (IY) IS FD E9, 2 BYTES AND 8T.
IT JUMPS TO A COMPUTED ADDRESS, THROUGH A TABLE OR A VECTOR. THE CARD'S INTERRUPT ENTRY AND NMI ENTRY BOTH END WITH JP (HL) TO AN ADDRESS READ FROM RAM.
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
THE OFFSET OF JR AND DJNZ IS A SIGNED BYTE ADDED TO THE ADDRESS OF THE NEXT INSTRUCTION, WHICH IS THE ADDRESS OF THE JUMP PLUS 2. SO IT REACHES FROM 126 BYTES BACK TO 129 BYTES AHEAD OF THE JUMP ITSELF.
TO FIND ONE BY HAND, TAKE THE TARGET LESS THE ADDRESS OF THE JUMP LESS 2, AS A BYTE.
00 NEXT INSTRUCTION
7F JUMP+129
FE THE JUMP ITSELF
80 JUMP-126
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
CALL PUSHES THE ADDRESS OF THE NEXT INSTRUCTION AND JUMPS, AND RET POPS IT BACK INTO PC. RST IS A 1 BYTE CALL TO A FIXED ADDRESS. NONE CHANGES A FLAG.
```

#### CALL nn {CALL}

<!-- ops: 315 -->

`CALL nn` (CD nn, 17 T) pushes the return address, the address of the
byte after the CALL, and jumps to nn. The subroutine ends with RET. A
`CALL` followed at once by `RET` can be replaced by `JP`, which saves
the stack and 17 T.

```panel
CALL NN IS CD THEN THE ADDRESS, IN 3 BYTES AND 17T. IT PUSHES THE RETURN ADDRESS, WHICH IS THE ADDRESS OF THE BYTE AFTER THE CALL, AND JUMPS TO NN. THE SUBROUTINE ENDS WITH RET.
A CALL FOLLOWED AT ONCE BY RET CAN BE REPLACED BY JP, WHICH SAVES THE STACK AND 17T.
```

#### CALL cc,nn {CALLCC}

<!-- ops: 3.4 -->

Calls when the condition holds: C4 + 8 x cc, so NZ C4, Z CC, NC D4,
C DC, PO E4, PE EC, P F4, M FC. 17 T when it calls, 10 when it does not.

`CALL cc,nn` by condition: NZ C4, Z CC, NC D4, C DC, PO E4, PE EC, P F4,
M FC.

```panel
CALL CC,NN CALLS WHEN THE CONDITION HOLDS. IT IS 3 BYTES, AND TAKES 17T WHEN IT CALLS AND 10T WHEN IT DOES NOT.
NZ C4
Z CC
NC D4
C DC
PO E4
PE EC
P F4
M FC
```

#### RET {RET}

<!-- ops: 311 -->

`RET` (C9, 10 T) pops PC. A routine can return early on a condition
with RET cc instead of jumping to its end.

```panel
RET IS C9 AND POPS PC IN 1 BYTE AND 10T.
A ROUTINE CAN RETURN EARLY ON A CONDITION WITH RET CC, RATHER THAN JUMP TO ITS END.
```

#### RET cc {RET CC}

<!-- ops: 3.0 -->

Returns when the condition holds: C0 + 8 x cc, so NZ C0, Z C8, NC D0,
C D8, PO E0, PE E8, P F0, M F8. 11 T when it returns, 5 when it does not.

`RET cc` by condition: NZ C0, Z C8, NC D0, C D8, PO E0, PE E8, P F0,
M F8.

```panel
RET CC RETURNS WHEN THE CONDITION HOLDS. IT IS 1 BYTE, AND TAKES 11T WHEN IT RETURNS AND 5T WHEN IT DOES NOT.
NZ C0
Z C8
NC D0
C D8
PO E0
PE E8
P F0
M F8
```

#### RETI {RETI}

<!-- ops: ed115 -->

`RETI` (ED 4D, 14 T) returns from a maskable interrupt. To the CPU it is
RET; Zilog's peripheral chips (PIO, SIO, CTC) watch the bus for it to
know their interrupt is finished. It does not turn interrupts back on,
so the handler runs `EI` just before it, as the card's does (ASM
7003-7005).

```panel
RETI IS ED 4D, 2 BYTES AND 14T, AND RETURNS FROM A MASKABLE INTERRUPT. TO THE CPU IT IS RET. THE PERIPHERAL CHIPS OF ZILOG, THE PIO, SIO AND CTC, WATCH THE BUS FOR IT TO KNOW THEIR INTERRUPT IS FINISHED.
RETI DOES NOT TURN INTERRUPTS BACK ON, SO THE HANDLER RUNS EI JUST BEFORE IT, AS THE CARD'S DOES.
```

#### RETN {RETN}

<!-- ops: ed105 -->

`RETN` (ED 45, 14 T) returns from a non-maskable interrupt and copies
IFF2 back to IFF1, so interrupts are enabled again if they were enabled
when the NMI came.

```panel
RETN IS ED 45, 2 BYTES AND 14T, AND RETURNS FROM A NON-MASKABLE INTERRUPT. IT COPIES IFF2 BACK TO IFF1, SO INTERRUPTS ARE ON AGAIN IF THEY WERE ON WHEN THE NMI CAME.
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

`RST p` by address: 00 is C7, 08 CF, 10 D7, 18 DF, 20 E7, 28 EF, 30 F7
and 38 FF.

In ROM, `RST 0` enters the monitor through the reset code (ASM
359-362), `RST 08` to `RST 30` are each a bare `RET` (ASM 364-380), and
`RST 38` enters the interrupt code (ASM 389-393).

```panel
RST P PUSHES THE RETURN ADDRESS AND JUMPS TO ADDRESS P, ONE OF THE EIGHT BELOW, IN 1 BYTE AND 11T. A MASKABLE INTERRUPT IN MODE 1 ACTS LIKE RST 38.
ON THIS CARD, IN ROM, RST 00 ENTERS THE MONITOR THROUGH THE RESET CODE, A HANDY 1 BYTE BREAKPOINT OR EXIT. RST 08 TO RST 30 ARE EACH A BARE RET. RST 38 ENTERS THE INTERRUPT CODE, SO A STRAY FF BYTE RUNS THE INTERRUPT HANDLER.
00 C7
08 CF
10 D7
18 DF
20 E7
28 EF
30 F7
38 FF
```

## Input, output and control {IO CTL}

IN and OUT reach the I/O ports. The general-purpose instructions adjust
A and the carry flag, and the control instructions stop the CPU and
manage interrupts.

```panel
IN AND OUT REACH THE INPUT AND OUTPUT PORTS. THE GENERAL INSTRUCTIONS ADJUST A AND THE CARRY FLAG, AND THE CONTROL INSTRUCTIONS STOP THE CPU AND MANAGE INTERRUPTS.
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
THE Z80 HAS 256 PORTS, SEPARATE FROM MEMORY, REACHED BY IN AND OUT. THE PORT NUMBER IS ON THE LOW EIGHT ADDRESS LINES. THE HIGH EIGHT CARRY A FOR THE (N) FORMS AND B FOR THE (C) FORMS.
ON THIS CARD THE MAIN PORT, 40, IS ONLY PARTLY DECODED: ANY PORT FROM 40 TO 5F REACHES IT. THE LATCH, SD CARD AND SERIAL CHIP PORTS ARE AT C0-CF.
```

#### IN A,(n) {IN N}

<!-- ops: 333 -->

`IN A,(n)` (DB n, 11 T) reads port n into A. No flag changes. It is
the only fixed-port input, and it works with A only.

```panel
IN A,(N) IS DB N AND READS PORT N INTO A IN 2 BYTES AND 11T. NO FLAGS CHANGE. IT IS THE ONLY INPUT FROM A FIXED PORT, AND IT USES A ONLY.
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
IN R,(C) READS THE PORT IN C INTO ANY REGISTER IN 2 BYTES AND 12T. UNLIKE IN A,(N) IT SETS FLAGS: S, Z AND PARITY FROM THE BYTE, H=0 AND N=0, AND C IS KEPT.
B ED 40
C ED 48
D ED 50
E ED 58
H ED 60
L ED 68
A ED 78
```

#### INI and INIR {INI}

<!-- ops: ed2[46]2 -->

`INI` (ED A2, 16 T) reads port C into (HL), adds one to HL and subtracts
one from B. `INIR` (ED B2) repeats until B is zero: 21 T a byte, 16 for
the last; with B=0 it reads 256 bytes. Z=1 when B has reached zero,
N=1; the other flags are officially undefined.

```panel
INI IS ED A2 AND TAKES 16T. IT READS THE PORT IN C INTO (HL), ADDS 1 TO HL AND SUBTRACTS 1 FROM B. INIR IS ED B2 AND REPEATS UNTIL B IS ZERO, AT 21T A BYTE AND 16T FOR THE LAST. WITH B=0 AT THE START IT READS 256 BYTES.
THE FLAGS: Z=1 WHEN B HAS REACHED ZERO, AND N=1. THE OTHERS ARE OFFICIALLY UNDEFINED.
```

#### IND and INDR {IND}

<!-- ops: ed2[57]2 -->

`IND` (ED AA) and `INDR` (ED BA) are INI and INIR going downward: HL is
decremented. Timing and flags as INI.

```panel
IND IS ED AA AND INDR IS ED BA. THEY ARE INI AND INIR GOING DOWN: 1 IS SUBTRACTED FROM HL. TIMING AND FLAGS ARE AS FOR INI.
```

#### OUT (n),A {OUT N}

<!-- ops: 323 -->

`OUT (n),A` (D3 n, 11 T) writes A to port n. No flag changes.

On this card any write to port 40 also clears the timer interrupt and
steps the display to its next digit (ASM 250), so a program should
leave port 40 to the firmware while interrupts are running.

```panel
OUT (N),A IS D3 N AND WRITES A TO PORT N IN 2 BYTES AND 11T. NO FLAGS CHANGE.
ON THIS CARD ANY WRITE TO PORT 40 ALSO CLEARS THE TIMER INTERRUPT AND STEPS THE DISPLAY TO ITS NEXT DIGIT. A PROGRAM SHOULD LEAVE PORT 40 TO THE ROM WHILE INTERRUPTS ARE RUNNING.
```

#### OUT (C),r {OUT C}

<!-- ops: ed1.1 -->

`OUT (C),r` writes any register to the port in C: ED 41 + 8 x r, so B
ED 41, C ED 49, D ED 51, E ED 59, H ED 61, L ED 69, A ED 79; 12 T. No
flag changes. ED 71 (undocumented) writes 0 on most Z80s.

```panel
OUT (C),R WRITES ANY REGISTER TO THE PORT IN C IN 2 BYTES AND 12T. NO FLAGS CHANGE.
B ED 41
C ED 49
D ED 51
E ED 59
H ED 61
L ED 69
A ED 79
```

#### OUTI and OTIR {OUTI}

<!-- ops: ed2[46]3 -->

`OUTI` (ED A3, 16 T) subtracts one from B, writes (HL) to port C, and
adds one to HL. `OTIR` (ED B3) repeats until B is zero, 21 T a byte and
16 for the last. Because B is decremented first, the high address byte
during the write is the new B. Z=1 when B has reached zero, N=1.

```panel
OUTI IS ED A3 AND TAKES 16T. IT SUBTRACTS 1 FROM B, WRITES (HL) TO THE PORT IN C, AND ADDS 1 TO HL. OTIR IS ED B3 AND REPEATS UNTIL B IS ZERO, AT 21T A BYTE AND 16T FOR THE LAST.
THE FLAGS: Z=1 WHEN B HAS REACHED ZERO, AND N=1. BECAUSE B IS STEPPED FIRST, THE HIGH ADDRESS BYTE DURING THE WRITE IS THE NEW B.
```

#### OUTD and OTDR {OUTD}

<!-- ops: ed2[57]3 -->

`OUTD` (ED AB) and `OTDR` (ED BB) are OUTI and OTIR going downward: HL is
decremented. Timing and flags as OUTI.

```panel
OUTD IS ED AB AND OTDR IS ED BB. THEY ARE OUTI AND OTIR GOING DOWN: 1 IS SUBTRACTED FROM HL. TIMING AND FLAGS ARE AS FOR OUTI.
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
THESE ARE THE SHORT OPERATIONS ON A AND THE FLAGS, AND THE INSTRUCTIONS THAT CONTROL THE CPU ITSELF. ALL TAKE 4T, EXCEPT NEG AND IM, WHICH HAVE THE ED PREFIX AND TAKE 8T.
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
DAA IS 27 AND TAKES 4T. IT CORRECTS A AFTER TWO PACKED BCD BYTES HAVE BEEN ADDED OR SUBTRACTED, SO THAT A HOLDS THE DECIMAL RESULT. IT USES N TO TELL AN ADD FROM A SUBTRACT, AND H AND C TO SEE WHICH DIGITS CARRIED.
THE FLAGS: C=1 WHEN THE DECIMAL RESULT PASSED 99, OR AFTER A SUBTRACT WHEN IT BORROWED. H IS CHANGED BY THE CORRECTION, P/V IS PARITY, S AND Z ARE SET BY THE RESULT, AND N IS KEPT.
AN EXAMPLE: WITH A AT 19, ADD A,23 GIVES 3C AND DAA THEN GIVES 42.
```

#### CPL {CPL}

<!-- ops: 057 -->

`CPL` inverts every bit of A (ones' complement). H=1 and N=1; S, Z,
P/V and C are kept.

```panel
CPL IS 2F AND TAKES 4T. IT INVERTS EVERY BIT OF A. H=1 AND N=1, AND S, Z, P/V AND C ARE KEPT.
```

#### NEG {NEG}

<!-- ops: ed104 -->

`NEG` replaces A with 0 - A (two's complement). Flags as `SUB`: C=1
unless A was 00, P/V=1 when A was 80 (which stays 80), N=1.

```panel
NEG IS ED 44 AND TAKES 8T. IT REPLACES A WITH 0 LESS A, THE TWO'S COMPLEMENT. THE FLAGS ARE AS FOR SUB: C=1 UNLESS A WAS 00, P/V=1 WHEN A WAS 80, WHICH STAYS 80, AND N=1.
```

#### CCF {CCF}

<!-- ops: 077 -->

`CCF` complements the carry flag. H takes the old C, N=0; S, Z and
P/V are kept.

```panel
CCF IS 3F AND TAKES 4T. IT INVERTS THE CARRY FLAG. H TAKES THE OLD C, AND N=0. S, Z AND P/V ARE KEPT.
```

#### SCF {SCF}

<!-- ops: 067 -->

`SCF` sets the carry flag: C=1, H=0, N=0; S, Z and P/V kept. To clear
the carry, use `SCF` then `CCF`, or `OR A` (which also changes S, Z and
P/V).

```panel
SCF IS 37 AND TAKES 4T. IT SETS THE CARRY FLAG: C=1, H=0 AND N=0. S, Z AND P/V ARE KEPT.
TO CLEAR THE CARRY, USE SCF THEN CCF, OR USE OR A, WHICH ALSO CHANGES S, Z AND P/V.
```

#### NOP {NOP}

<!-- ops: 000 -->

`NOP` (00) does nothing for 4 T-states, 1 us on this card. Zeroed
memory is a run of NOPs, so a program that runs off its end into cleared
RAM slides on through it. FF, the other common fill byte, is `RST 38`
(see Call and return).

```panel
NOP IS 00 AND DOES NOTHING FOR 4T, WHICH IS 1 US ON THIS CARD.
ZEROED MEMORY IS A RUN OF NOP, SO A PROGRAM THAT RUNS OFF ITS END INTO CLEARED RAM SLIDES ON THROUGH IT. FF, THE OTHER COMMON FILL BYTE, IS RST 38.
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
HALT IS 76 AND TAKES 4T. IT STOPS THE CPU UNTIL AN INTERRUPT OR A RESET. THE RETURN ADDRESS OF THAT INTERRUPT IS THE INSTRUCTION AFTER THE HALT. WITH INTERRUPTS OFF, ONLY AN NMI OR A RESET ENDS IT.
ON THIS CARD HALT IS NOT A QUIET WAIT. THE TIMER INTERRUPT LOOKS AT THE INSTRUCTION BEFORE ITS RETURN ADDRESS, AND IF IT IS A HALT THE ROM STOPS THE PROGRAM AND RETURNS TO THE MONITOR, WHICH REPORTS HALT.
THE ROM DOES THIS ONLY WHILE A PROGRAM IS RUNNING, AND NOT AT ALL ONCE THE CP/M MODE OF THE SD CARD HAS SET IT ASIDE.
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
DI IS F3 AND CLEARS BOTH INTERRUPT FLIP-FLOPS. EI IS FB AND SETS THEM. BOTH TAKE 4T AND CHANGE NO FLAGS.
EI TAKES EFFECT ONLY AFTER THE INSTRUCTION THAT FOLLOWS IT, SO EI THEN RET RETURNS BEFORE ANY INTERRUPT CAN BE TAKEN.
ON THIS CARD THE INTERRUPT CODE DOES THE DISPLAY REFRESH, THE KEYPAD SCAN, THE SERIAL RECEIVE AND THE 1 MS TICK. A LONG STRETCH WITH INTERRUPTS OFF FREEZES THE DISPLAY AND LOSES KEYS AND INCOMING SERIAL CHARACTERS.
```

#### IM 0, 1, 2 {IM}

<!-- ops: ed1[0123]6 -->

`IM 0` (ED 46), `IM 1` (ED 56) and `IM 2` (ED 5E), 8 T each, choose how
the CPU answers a maskable interrupt; see Interrupts. The card's reset
code selects IM 1 (ASM 425) and the firmware depends on it.

```panel
IM 0 IS ED 46, IM 1 IS ED 56 AND IM 2 IS ED 5E, 8T EACH. THEY CHOOSE HOW THE CPU ANSWERS A MASKABLE INTERRUPT.
ON THIS CARD THE RESET CODE SELECTS IM 1 AND THE ROM DEPENDS ON IT.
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
AN INTERRUPT STOPS THE CPU AFTER THE INSTRUCTION IT IS RUNNING, PUSHES PC AND JUMPS TO A HANDLER, WHICH MUST LEAVE EVERY REGISTER AS IT FOUND IT. A PROGRAM CAN TURN THE INT INPUT OFF BUT NOT THE NMI INPUT.
ON THIS CARD INTERRUPTS DO THE DISPLAY REFRESH, THE KEYPAD SCAN, THE 1 MS TICK AND THE SERIAL RECEIVE, AND THE ROM RUNS IN INTERRUPT MODE 1.
```

### IFF1 and IFF2 {IFF}

Two flip-flops hold the interrupt-enable state. IFF1 decides whether
/INT is accepted. IFF2 is a copy that keeps the state while an NMI is
being handled, so that RETN can restore it. `LD A,I` and `LD A,R` copy
IFF2 into P/V, which is how a program reads the state.

When /INT is accepted both are cleared, so a handler runs with
interrupts off until it executes EI.

```panel
IFF1 AND IFF2 ARE TWO FLIP-FLOPS THAT HOLD THE INTERRUPT STATE. IFF1 DECIDES WHETHER INT IS ACCEPTED. IFF2 IS A COPY THAT KEEPS THE STATE DURING AN NMI, SO THAT RETN CAN RESTORE IT.
EI SETS BOTH. DI AND A RESET CLEAR BOTH. ACCEPTING INT ALSO CLEARS BOTH, SO A HANDLER RUNS WITH INTERRUPTS OFF UNTIL IT RUNS EI.
AN NMI CLEARS IFF1 AND KEEPS IFF2. RETN THEN COPIES IFF2 BACK TO IFF1.
LD A,I AND LD A,R COPY IFF2 INTO P/V, WHICH IS HOW A PROGRAM READS THE STATE.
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
EI IS DELAYED BY ONE INSTRUCTION: AFTER EI THE CPU DOES NOT ACCEPT INT UNTIL THE NEXT INSTRUCTION HAS ALSO FINISHED. SO EI THEN RETI, OR RET, IS SAFE: THE RETURN COMPLETES BEFORE ANOTHER INTERRUPT CAN NEST ON THE STACK OF THE HANDLER.
THE CARD'S TIMER CODE USES THE SAME DELAY TO KEEP A REGISTER SWAP WHOLE: EX AF,AF', EI, EXX. NO INTERRUPT CAN COME BETWEEN THE TWO SWAPS, BECAUSE EXX IS THE INSTRUCTION AFTER EI.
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
NMI IS ALWAYS TAKEN, ON A FALLING EDGE OF ITS INPUT, AT THE END OF THE CURRENT INSTRUCTION. THE CPU CLEARS IFF1, KEEPS IFF2, PUSHES PC AND JUMPS TO 0066, IN 11T. THE HANDLER ENDS WITH RETN.
ON THIS CARD 0066 IN ROM HOLDS PUSH HL, THEN LOADS HL FROM A VECTOR AT FFDC, THEN JP (HL). THE ROM CLEARS THAT VECTOR AT START, SO AN NMI GOES TO 0000 AND RESTARTS THE MONITOR.
A HANDLER PUT IN THE VECTOR AT FFDC MUST POP HL BEFORE ITS RETN.
```

### Interrupt modes {IM}

`IM 0`, `IM 1` and `IM 2` choose how the CPU answers a maskable
interrupt. Mode 0 is the default after a reset; the card's reset code
selects mode 1 (ASM 425).

```panel
IM 0, IM 1 AND IM 2 CHOOSE HOW THE CPU ANSWERS A MASKABLE INTERRUPT. MODE 0 IS THE DEFAULT AFTER A RESET. THE CARD'S RESET CODE SELECTS MODE 1.
```

#### Mode 0 {IM 0}

In mode 0, the default after a reset, the interrupting device puts an
instruction on the data bus during the acknowledge cycle and the CPU
executes it. It is almost always an RST, which takes 13 T with the two
extra wait states of the acknowledge. This is the 8080's scheme.

```panel
MODE 0 HAS THE INTERRUPTING DEVICE PUT AN INSTRUCTION ON THE DATA BUS DURING THE ACKNOWLEDGE CYCLE, AND THE CPU RUNS IT. IT IS ALMOST ALWAYS AN RST, WHICH TAKES 13T WITH THE TWO EXTRA WAIT STATES OF THE ACKNOWLEDGE.
MODE 0 IS THE DEFAULT AFTER A RESET, AND IS THE SCHEME OF THE 8080. IM 0 IS ED 46.
```

#### Mode 1 {IM 1}

In mode 1 the CPU ignores the data bus and does `RST 38`: it pushes PC
and jumps to 0038, 13 T. Only one handler is possible, which then works
out which device interrupted.

The card's reset code selects mode 1 (ASM 425), and the firmware's
comments describe an interrupt as an RST 38 with two extra wait cycles
(ASM 386).

```panel
MODE 1 IGNORES THE DATA BUS AND DOES RST 38: THE CPU PUSHES PC AND JUMPS TO 0038, IN 13T. ONLY ONE HANDLER IS POSSIBLE, AND IT MUST FIND WHICH DEVICE INTERRUPTED. IM 1 IS ED 56.
ON THIS CARD THE RESET CODE SELECTS MODE 1.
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
MODE 2 TAKES A BYTE FROM THE DEVICE, JOINS IT TO I AS THE HIGH BYTE TO FORM AN ADDRESS, READS A HANDLER ADDRESS FROM THERE, PUSHES PC AND JUMPS TO THE HANDLER, IN 19T. IM 2 IS ED 5E.
WITH I AND A TABLE OF UP TO 128 VECTORS, EACH DEVICE HAS ITS OWN HANDLER. BIT 0 OF THE BYTE IS NORMALLY 0.
AN UNDRIVEN BUS GIVES AN UNKNOWN BYTE. A COMMON GUARD IS A TABLE OF 257 BYTES FILLED WITH ONE VALUE, SO EVERY VECTOR READ GIVES THE SAME HANDLER.
ON THIS CARD NOTHING IN THE SOURCES SAYS WHAT THE BUS HOLDS DURING THE ACKNOWLEDGE, AND THE ROM DEPENDS ON MODE 1, SO A PROGRAM SHOULD LEAVE THE MODE ALONE.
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
A HANDLER FOR A MASKABLE INTERRUPT SAVES WHAT IT USES, DOES ITS TASK, RESTORES, AND ENDS WITH EI THEN RETI. A TYPICAL ONE IS PUSH AF, PUSH HL, THE TASK, POP HL, POP AF, EI, RETI.
AN NMI HANDLER ENDS WITH RETN, WHICH RESTORES IFF1 FROM IFF2.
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
HALT IS 76 AND WAITS FOR AN INTERRUPT. THE CPU REPEATS FETCHES LIKE NOP, WHICH KEEPS REFRESH GOING, UNTIL INT IF IT IS ON, NMI OR A RESET. THE INTERRUPT RETURNS TO THE INSTRUCTION AFTER THE HALT. THE HALT PIN IS LOW DURING THE WAIT.
ON THIS CARD THE TIMER INTERRUPT STOPS A PROGRAM THAT IS HALTED AND RETURNS TO THE MONITOR, BUT ONLY WHILE THE FRONT PANEL IS IN RUN MODE AND NOT IN SD CARD MODE.
THE ROM'S OWN SINGLE STEP USES HALT TO START EXACTLY ON A TIMER TICK.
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
THE CARD HAS TWO INTERRUPT SOURCES: A TIMER EVERY 4096T, WHICH IS 1024 US, AND THE FALLING EDGE OF A START BIT ON THE SERIAL INPUT. BOTH ARRIVE ON INT, SO BOTH ENTER AT 0038.
THE ENTRY AT 0038 SWAPS TO THE ALTERNATE REGISTERS AND JUMPS THROUGH THE VECTOR AT FFCE. NORMALLY THAT POINTS AT A SHORT DISPATCH ROUTINE COPIED INTO HIGH RAM AT START.
THE DISPATCH ROUTINE SELECTS ROM, READS PORT 40, AND GOES TO THE SERIAL RECEIVER IF A START BIT IS COMING IN, OR ELSE TO THE TIMER CODE.
THE TIMER CODE WRITES PORT 40, WHICH CLEARS THE INTERRUPT, SWITCHES TO ITS OWN STACK AND TURNS INTERRUPTS ON AGAIN SO THAT SERIAL INPUT CAN BREAK IN. IT CALLS A USER HOOK AT FFB0, WHICH BY DEFAULT IS A RET.
THE EXIT RESTORES THE RAM OR ROM SELECTION, SWAPS THE REGISTERS BACK, AND ENDS WITH EI THEN RETI.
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
THE ROM COUNTS THE T-STATES FROM THE INTERRUPT TO THE DISPATCH, BECAUSE THE SERIAL RECEIVER MUST SAMPLE THE DATA BITS AT THE RIGHT TIMES. ADD TO THE TOTAL THE TIME THE INTERRUPTED INSTRUCTION STILL HAD TO RUN, FOR WHICH THE COMMENTS ALLOW 10T.
ACCEPT AS RST 38 13T
EX AF,AF' 4T
EXX 4T
LD HL,(FFCE) 16T
JP (HL) 4T
TOTAL 41T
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
LEAVE THE INTERRUPT MODE AT 1 AND KEEP THE ENTRY AT 0038 IN PLACE WHILE THE ROM'S INTERRUPTS ARE ON. A PROGRAM THAT PUTS RAM AT THE BOTTOM OF MEMORY MUST KEEP THE ENTRY THERE, AS THE SD CARD START DOES BY COPYING IT.
DO NOT KEEP ANYTHING IN THE ALTERNATE REGISTERS. THE HANDLER RUNS ON THEM.
LEAVE STACK ROOM. THE INTERRUPT PUSHES PC ON THE STACK OF THE PROGRAM, AND THE SERIAL PATH USES ABOUT TWO 16 BIT VALUES MORE THERE.
KEEP DI SHORT. WHILE INTERRUPTS ARE OFF THE DISPLAY FREEZES, AND KEYS AND SERIAL INPUT ARE LOST.
DO NOT WRITE PORT 40. ANY WRITE CLEARS THE INTERRUPT AND STEPS THE DISPLAY. AND HALT STOPS THE PROGRAM IN THE MONITOR.
```

## Clock and timing {CYCLES}

The card runs the Z80 at 4 MHz (ASM 67): one T-state is 250 ns, a
microsecond is 4 T, and a millisecond 4000 T.

```panel
THE CARD RUNS THE Z80 AT 4 MHZ. ONE T-STATE IS 250 NS, A MICROSECOND IS 4T AND A MILLISECOND IS 4000T.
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
EVERY INSTRUCTION IS BUILT OF MACHINE CYCLES, EACH OF SEVERAL T-STATES. A PREFIX BYTE IS AN EXTRA OPCODE FETCH OF 4T, WHICH IS WHY THE DD AND FD FORMS ARE SLOWER. SOME INSTRUCTIONS ADD INTERNAL CYCLES.
LD A,(NN) IS A FETCH, TWO OPERAND READS AND A DATA READ, SO 4 AND 3 AND 3 AND 3 GIVE 13T.
R GOES UP BY ONE ON EVERY OPCODE FETCH, AND THAT INCLUDES THE FETCH OF EACH PREFIX BYTE.
OPCODE FETCH 4T
MEMORY READ OR WRITE 3T
PORT READ OR WRITE 4T
INTERRUPT ACKNOWLEDGE 6T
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
AT 4 MHZ THESE ARE A FEW TIMES TO KNOW. ONE BIT AT 9600 BAUD IS ABOUT 417T, AND THE SERIAL TRANSMIT LOOP IN THE ROM IS BUILT TO TAKE 418T A BIT.
NOP 4T, 1 US
LD A,(HL) 7T
CALL AND RET 27T
LDIR 21T A BYTE
9600 BAUD BIT 104 US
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
THE TIMER INTERRUPTS EVERY 4096T, WHICH IS 1024 US. BY THE ROM'S OWN ESTIMATE THE HANDLER TAKES ABOUT 515T ON AVERAGE, ABOUT 13 PERCENT OF THE CPU WHILE THE DISPLAY SHOWS REGISTERS.
A PROGRAM GETS ROUGHLY SEVEN EIGHTHS OF THE PROCESSOR WITH INTERRUPTS ON, AND ANY TIMING LOOP RUNS SLOWER THAN ITS COUNTED CYCLES AND WITH JITTER. CODE THAT MUST BE EXACT RUNS WITH INTERRUPTS OFF.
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
TO TIME A PIECE OF CODE, ADD THE T-STATES OF EACH INSTRUCTION IT RUNS. USE THE FIRST FIGURE FOR A JUMP THAT JUMPS AND THE SECOND FOR THE LAST PASS.
A LOOP OF DEC A AND JR NZ COSTS 4T AND 12T, WHICH IS 16T A PASS, AND 5T LESS ON THE LAST.
THE ROM'S SINGLE STEP WAITS THIS WAY. IT LOADS A WITH 212 AND RUNS THAT LOOP FOR 3387T, SO THAT THE NEXT TIMER INTERRUPT FALLS JUST AFTER THE STEPPED INSTRUCTION STARTS.
```
