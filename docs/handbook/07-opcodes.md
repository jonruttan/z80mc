<!-- Made by tools/src/hlp/opcodes.awk. Edit opcodes.awk, not this file. -->

# Opcodes {OPS}

Every documented Z80 instruction, by opcode, decoded by a script from the
octal structure of the opcode byte rather than copied from a table. Each
list gives the opcode in hex and octal, the instruction, its length in
bytes and its time in T-states. The card's Z80 runs at 4 MHz (ASM 67), so
one T-state is 0.25 µs and a 4-T instruction takes 1 µs. Flags and fuller
descriptions are with each instruction in the CPU domain.

Undocumented opcodes are left out of the lists and shown as a dash in the
grids. Most of them do something repeatable, but they are not part of the
instruction set this handbook documents.

This is a domain of its own, with a topic for each page of opcodes: the
unprefixed page, then the pages the CB, ED, DD and FD prefixes open. On
the panel a page is walked by the hex digits of the opcode: first the
quarter of the page it is in (`00-3F`, `40-7F`, `80-BF` or `C0-FF`), then
its row of eight (`00-07`, `08-0F` and so on), which lists its opcodes one
to a line. Where a page has few documented opcodes, rows that follow one
another share a list and the quarters may be left out.

```panel
EVERY DOCUMENTED Z80 INSTRUCTION IS LISTED HERE BY OPCODE. EACH ROW IS THE OPCODE IN HEX, THEN THE INSTRUCTION. FLAGS AND FULLER DESCRIPTIONS ARE WITH EACH INSTRUCTION IN THE CPU DOMAIN.
TO FIND AN OPCODE, CHOOSE ITS PAGE, THEN THE QUARTER OF THE PAGE IT IS IN, SUCH AS 40-7F, THEN ITS ROW OF EIGHT, SUCH AS 48-4F. WHERE A PAGE HAS FEW DOCUMENTED OPCODES, ROWS SHARE A LIST AND THE QUARTERS MAY BE LEFT OUT. UNDOCUMENTED OPCODES ARE NOT LISTED.
```

## Legend {LEGEND}

- `n`: an 8-bit value, the byte after the opcode.
- `nn`: a 16-bit value, two bytes after the opcode, low byte first. So
  `LD HL,1234h` is `21 34 12`.
- `e`: a relative jump, one signed byte after the opcode, counted from
  the address of the next instruction. `18 FE` (`JR $`) jumps to itself.
- `d`: the signed offset in `(IX+d)` and `(IY+d)`, -128 to +127.
- T-states `a/b`: `a` when a jump, call or return is taken, a `DJNZ` loops
  or a repeating block instruction goes round again; `b` when it does not.
- Octal `xyz`: the opcode's three octal digits, bits 7-6, 5-3 and 2-0.
  y splits again into p (bits 5-4) and q (bit 3). Register fields count
  B C D E H L (HL) A as 0 to 7; register pairs BC DE HL SP (or AF for
  PUSH and POP) as 0 to 3; conditions NZ Z NC C PO PE P M as 0 to 7.

On the panel each line is the opcode in hex, then the instruction, with
the operand letters in capitals: `NN`, `N`, `E`, `D`. The bytes, the
octal and the T-states are only in the lists here.

```panel
EACH ROW IS THE OPCODE IN HEX, THEN THE INSTRUCTION. THE LETTERS N, NN, E AND D IN AN INSTRUCTION STAND FOR BYTES THAT FOLLOW THE OPCODE.
N IS AN 8 BIT VALUE, THE BYTE AFTER THE OPCODE. NN IS A 16 BIT VALUE, TWO BYTES AFTER THE OPCODE, LOW BYTE FIRST, SO LD HL,1234 IS 21 34 12.
E IS A RELATIVE JUMP: ONE SIGNED BYTE AFTER THE OPCODE, COUNTED FROM THE ADDRESS OF THE NEXT INSTRUCTION. 18 FE IS A JR THAT JUMPS TO ITSELF. D IS THE SIGNED OFFSET IN (IX+D) AND (IY+D), FROM -128 TO +127.
R IN THE TEXT OF THESE PAGES STANDS FOR A REGISTER. THE OPCODES NUMBER THE REGISTERS B C D E H L (HL) AND A AS 0 TO 7, SO A ROW OF EIGHT OPCODES OFTEN RUNS THROUGH THEM IN THAT ORDER.
THE LENGTH IN BYTES, THE OCTAL FORM AND THE TIME IN T-STATES ARE NOT ON THE PANEL. THEY ARE IN THE OPCODE LISTS OF THE HANDBOOK ITSELF.
```

## The unprefixed page {BASE}

All 256 single-byte opcodes at a glance; row is the high hex digit, column
the low. Instructions with operands take more bytes after the opcode.

| | x0 | x1 | x2 | x3 | x4 | x5 | x6 | x7 | x8 | x9 | xA | xB | xC | xD | xE | xF |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **0x** | `NOP` | `LD BC,nn` | `LD (BC),A` | `INC BC` | `INC B` | `DEC B` | `LD B,n` | `RLCA` | `EX AF,AF'` | `ADD HL,BC` | `LD A,(BC)` | `DEC BC` | `INC C` | `DEC C` | `LD C,n` | `RRCA` |
| **1x** | `DJNZ e` | `LD DE,nn` | `LD (DE),A` | `INC DE` | `INC D` | `DEC D` | `LD D,n` | `RLA` | `JR e` | `ADD HL,DE` | `LD A,(DE)` | `DEC DE` | `INC E` | `DEC E` | `LD E,n` | `RRA` |
| **2x** | `JR NZ,e` | `LD HL,nn` | `LD (nn),HL` | `INC HL` | `INC H` | `DEC H` | `LD H,n` | `DAA` | `JR Z,e` | `ADD HL,HL` | `LD HL,(nn)` | `DEC HL` | `INC L` | `DEC L` | `LD L,n` | `CPL` |
| **3x** | `JR NC,e` | `LD SP,nn` | `LD (nn),A` | `INC SP` | `INC (HL)` | `DEC (HL)` | `LD (HL),n` | `SCF` | `JR C,e` | `ADD HL,SP` | `LD A,(nn)` | `DEC SP` | `INC A` | `DEC A` | `LD A,n` | `CCF` |
| **4x** | `LD B,B` | `LD B,C` | `LD B,D` | `LD B,E` | `LD B,H` | `LD B,L` | `LD B,(HL)` | `LD B,A` | `LD C,B` | `LD C,C` | `LD C,D` | `LD C,E` | `LD C,H` | `LD C,L` | `LD C,(HL)` | `LD C,A` |
| **5x** | `LD D,B` | `LD D,C` | `LD D,D` | `LD D,E` | `LD D,H` | `LD D,L` | `LD D,(HL)` | `LD D,A` | `LD E,B` | `LD E,C` | `LD E,D` | `LD E,E` | `LD E,H` | `LD E,L` | `LD E,(HL)` | `LD E,A` |
| **6x** | `LD H,B` | `LD H,C` | `LD H,D` | `LD H,E` | `LD H,H` | `LD H,L` | `LD H,(HL)` | `LD H,A` | `LD L,B` | `LD L,C` | `LD L,D` | `LD L,E` | `LD L,H` | `LD L,L` | `LD L,(HL)` | `LD L,A` |
| **7x** | `LD (HL),B` | `LD (HL),C` | `LD (HL),D` | `LD (HL),E` | `LD (HL),H` | `LD (HL),L` | `HALT` | `LD (HL),A` | `LD A,B` | `LD A,C` | `LD A,D` | `LD A,E` | `LD A,H` | `LD A,L` | `LD A,(HL)` | `LD A,A` |
| **8x** | `ADD A,B` | `ADD A,C` | `ADD A,D` | `ADD A,E` | `ADD A,H` | `ADD A,L` | `ADD A,(HL)` | `ADD A,A` | `ADC A,B` | `ADC A,C` | `ADC A,D` | `ADC A,E` | `ADC A,H` | `ADC A,L` | `ADC A,(HL)` | `ADC A,A` |
| **9x** | `SUB B` | `SUB C` | `SUB D` | `SUB E` | `SUB H` | `SUB L` | `SUB (HL)` | `SUB A` | `SBC A,B` | `SBC A,C` | `SBC A,D` | `SBC A,E` | `SBC A,H` | `SBC A,L` | `SBC A,(HL)` | `SBC A,A` |
| **Ax** | `AND B` | `AND C` | `AND D` | `AND E` | `AND H` | `AND L` | `AND (HL)` | `AND A` | `XOR B` | `XOR C` | `XOR D` | `XOR E` | `XOR H` | `XOR L` | `XOR (HL)` | `XOR A` |
| **Bx** | `OR B` | `OR C` | `OR D` | `OR E` | `OR H` | `OR L` | `OR (HL)` | `OR A` | `CP B` | `CP C` | `CP D` | `CP E` | `CP H` | `CP L` | `CP (HL)` | `CP A` |
| **Cx** | `RET NZ` | `POP BC` | `JP NZ,nn` | `JP nn` | `CALL NZ,nn` | `PUSH BC` | `ADD A,n` | `RST 00H` | `RET Z` | `RET` | `JP Z,nn` | *CB prefix* | `CALL Z,nn` | `CALL nn` | `ADC A,n` | `RST 08H` |
| **Dx** | `RET NC` | `POP DE` | `JP NC,nn` | `OUT (n),A` | `CALL NC,nn` | `PUSH DE` | `SUB n` | `RST 10H` | `RET C` | `EXX` | `JP C,nn` | `IN A,(n)` | `CALL C,nn` | *DD prefix* | `SBC A,n` | `RST 18H` |
| **Ex** | `RET PO` | `POP HL` | `JP PO,nn` | `EX (SP),HL` | `CALL PO,nn` | `PUSH HL` | `AND n` | `RST 20H` | `RET PE` | `JP (HL)` | `JP PE,nn` | `EX DE,HL` | `CALL PE,nn` | *ED prefix* | `XOR n` | `RST 28H` |
| **Fx** | `RET P` | `POP AF` | `JP P,nn` | `DI` | `CALL P,nn` | `PUSH AF` | `OR n` | `RST 30H` | `RET M` | `LD SP,HL` | `JP M,nn` | `EI` | `CALL M,nn` | *FD prefix* | `CP n` | `RST 38H` |

```panel
THE UNPREFIXED PAGE HOLDS THE 256 SINGLE BYTE OPCODES. AN INSTRUCTION WITH OPERANDS TAKES MORE BYTES AFTER THE OPCODE.
FOUR OF THESE BYTES ARE PREFIXES THAT OPEN FURTHER PAGES: CB, DD, ED AND FD. THE BYTE AFTER A PREFIX IS LOOKED UP ON THAT PREFIX'S PAGE.
```

### Opcodes 00-3F {00-3F}

x = 0: relative jumps, 16-bit loads and adds, indirect loads, INC and DEC,
8-bit immediate loads, and the accumulator rotates and flag operations. z
picks the type of operation and y (or p and q) its operands.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `NOP` | `LD BC,nn` | `LD (BC),A` | `INC BC` | `INC B` | `DEC B` | `LD B,n` | `RLCA` |
| **1** | `EX AF,AF'` | `ADD HL,BC` | `LD A,(BC)` | `DEC BC` | `INC C` | `DEC C` | `LD C,n` | `RRCA` |
| **2** | `DJNZ e` | `LD DE,nn` | `LD (DE),A` | `INC DE` | `INC D` | `DEC D` | `LD D,n` | `RLA` |
| **3** | `JR e` | `ADD HL,DE` | `LD A,(DE)` | `DEC DE` | `INC E` | `DEC E` | `LD E,n` | `RRA` |
| **4** | `JR NZ,e` | `LD HL,nn` | `LD (nn),HL` | `INC HL` | `INC H` | `DEC H` | `LD H,n` | `DAA` |
| **5** | `JR Z,e` | `ADD HL,HL` | `LD HL,(nn)` | `DEC HL` | `INC L` | `DEC L` | `LD L,n` | `CPL` |
| **6** | `JR NC,e` | `LD SP,nn` | `LD (nn),A` | `INC SP` | `INC (HL)` | `DEC (HL)` | `LD (HL),n` | `SCF` |
| **7** | `JR C,e` | `ADD HL,SP` | `LD A,(nn)` | `DEC SP` | `INC A` | `DEC A` | `LD A,n` | `CCF` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| 00 | 000 | `NOP` | 1 | 4 |
| 01 | 001 | `LD BC,nn` | 3 | 10 |
| 02 | 002 | `LD (BC),A` | 1 | 7 |
| 03 | 003 | `INC BC` | 1 | 6 |
| 04 | 004 | `INC B` | 1 | 4 |
| 05 | 005 | `DEC B` | 1 | 4 |
| 06 | 006 | `LD B,n` | 2 | 7 |
| 07 | 007 | `RLCA` | 1 | 4 |
| 08 | 010 | `EX AF,AF'` | 1 | 4 |
| 09 | 011 | `ADD HL,BC` | 1 | 11 |
| 0A | 012 | `LD A,(BC)` | 1 | 7 |
| 0B | 013 | `DEC BC` | 1 | 6 |
| 0C | 014 | `INC C` | 1 | 4 |
| 0D | 015 | `DEC C` | 1 | 4 |
| 0E | 016 | `LD C,n` | 2 | 7 |
| 0F | 017 | `RRCA` | 1 | 4 |
| 10 | 020 | `DJNZ e` | 2 | 13/8 |
| 11 | 021 | `LD DE,nn` | 3 | 10 |
| 12 | 022 | `LD (DE),A` | 1 | 7 |
| 13 | 023 | `INC DE` | 1 | 6 |
| 14 | 024 | `INC D` | 1 | 4 |
| 15 | 025 | `DEC D` | 1 | 4 |
| 16 | 026 | `LD D,n` | 2 | 7 |
| 17 | 027 | `RLA` | 1 | 4 |
| 18 | 030 | `JR e` | 2 | 12 |
| 19 | 031 | `ADD HL,DE` | 1 | 11 |
| 1A | 032 | `LD A,(DE)` | 1 | 7 |
| 1B | 033 | `DEC DE` | 1 | 6 |
| 1C | 034 | `INC E` | 1 | 4 |
| 1D | 035 | `DEC E` | 1 | 4 |
| 1E | 036 | `LD E,n` | 2 | 7 |
| 1F | 037 | `RRA` | 1 | 4 |
| 20 | 040 | `JR NZ,e` | 2 | 12/7 |
| 21 | 041 | `LD HL,nn` | 3 | 10 |
| 22 | 042 | `LD (nn),HL` | 3 | 16 |
| 23 | 043 | `INC HL` | 1 | 6 |
| 24 | 044 | `INC H` | 1 | 4 |
| 25 | 045 | `DEC H` | 1 | 4 |
| 26 | 046 | `LD H,n` | 2 | 7 |
| 27 | 047 | `DAA` | 1 | 4 |
| 28 | 050 | `JR Z,e` | 2 | 12/7 |
| 29 | 051 | `ADD HL,HL` | 1 | 11 |
| 2A | 052 | `LD HL,(nn)` | 3 | 16 |
| 2B | 053 | `DEC HL` | 1 | 6 |
| 2C | 054 | `INC L` | 1 | 4 |
| 2D | 055 | `DEC L` | 1 | 4 |
| 2E | 056 | `LD L,n` | 2 | 7 |
| 2F | 057 | `CPL` | 1 | 4 |
| 30 | 060 | `JR NC,e` | 2 | 12/7 |
| 31 | 061 | `LD SP,nn` | 3 | 10 |
| 32 | 062 | `LD (nn),A` | 3 | 13 |
| 33 | 063 | `INC SP` | 1 | 6 |
| 34 | 064 | `INC (HL)` | 1 | 11 |
| 35 | 065 | `DEC (HL)` | 1 | 11 |
| 36 | 066 | `LD (HL),n` | 2 | 10 |
| 37 | 067 | `SCF` | 1 | 4 |
| 38 | 070 | `JR C,e` | 2 | 12/7 |
| 39 | 071 | `ADD HL,SP` | 1 | 11 |
| 3A | 072 | `LD A,(nn)` | 3 | 13 |
| 3B | 073 | `DEC SP` | 1 | 6 |
| 3C | 074 | `INC A` | 1 | 4 |
| 3D | 075 | `DEC A` | 1 | 4 |
| 3E | 076 | `LD A,n` | 2 | 7 |
| 3F | 077 | `CCF` | 1 | 4 |

```panel
OPCODES 00-3F ARE THE RELATIVE JUMPS, THE 16 BIT LOADS AND ADDS, THE INDIRECT LOADS, INC AND DEC, THE 8 BIT IMMEDIATE LOADS, AND THE ACCUMULATOR ROTATES AND FLAG OPERATIONS.
```

#### Opcodes 00-07 {00-07}

```panel
00 NOP
01 LD BC,NN
02 LD (BC),A
03 INC BC
04 INC B
05 DEC B
06 LD B,N
07 RLCA
```

#### Opcodes 08-0F {08-0F}

```panel
08 EX AF,AF'
09 ADD HL,BC
0A LD A,(BC)
0B DEC BC
0C INC C
0D DEC C
0E LD C,N
0F RRCA
```

#### Opcodes 10-17 {10-17}

```panel
10 DJNZ E
11 LD DE,NN
12 LD (DE),A
13 INC DE
14 INC D
15 DEC D
16 LD D,N
17 RLA
```

#### Opcodes 18-1F {18-1F}

```panel
18 JR E
19 ADD HL,DE
1A LD A,(DE)
1B DEC DE
1C INC E
1D DEC E
1E LD E,N
1F RRA
```

#### Opcodes 20-27 {20-27}

```panel
20 JR NZ,E
21 LD HL,NN
22 LD (NN),HL
23 INC HL
24 INC H
25 DEC H
26 LD H,N
27 DAA
```

#### Opcodes 28-2F {28-2F}

```panel
28 JR Z,E
29 ADD HL,HL
2A LD HL,(NN)
2B DEC HL
2C INC L
2D DEC L
2E LD L,N
2F CPL
```

#### Opcodes 30-37 {30-37}

```panel
30 JR NC,E
31 LD SP,NN
32 LD (NN),A
33 INC SP
34 INC (HL)
35 DEC (HL)
36 LD (HL),N
37 SCF
```

#### Opcodes 38-3F {38-3F}

```panel
38 JR C,E
39 ADD HL,SP
3A LD A,(NN)
3B DEC SP
3C INC A
3D DEC A
3E LD A,N
3F CCF
```

### Opcodes 40-7F {40-7F}

x = 1: `LD r[y],r[z]`, every register to every register. The one slot that
would be `LD (HL),(HL)`, 76, is `HALT`. Octal makes this page easy: 1yz
copies register z into register y, with B C D E H L (HL) A numbered 0 to
7.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `LD B,B` | `LD B,C` | `LD B,D` | `LD B,E` | `LD B,H` | `LD B,L` | `LD B,(HL)` | `LD B,A` |
| **1** | `LD C,B` | `LD C,C` | `LD C,D` | `LD C,E` | `LD C,H` | `LD C,L` | `LD C,(HL)` | `LD C,A` |
| **2** | `LD D,B` | `LD D,C` | `LD D,D` | `LD D,E` | `LD D,H` | `LD D,L` | `LD D,(HL)` | `LD D,A` |
| **3** | `LD E,B` | `LD E,C` | `LD E,D` | `LD E,E` | `LD E,H` | `LD E,L` | `LD E,(HL)` | `LD E,A` |
| **4** | `LD H,B` | `LD H,C` | `LD H,D` | `LD H,E` | `LD H,H` | `LD H,L` | `LD H,(HL)` | `LD H,A` |
| **5** | `LD L,B` | `LD L,C` | `LD L,D` | `LD L,E` | `LD L,H` | `LD L,L` | `LD L,(HL)` | `LD L,A` |
| **6** | `LD (HL),B` | `LD (HL),C` | `LD (HL),D` | `LD (HL),E` | `LD (HL),H` | `LD (HL),L` | `HALT` | `LD (HL),A` |
| **7** | `LD A,B` | `LD A,C` | `LD A,D` | `LD A,E` | `LD A,H` | `LD A,L` | `LD A,(HL)` | `LD A,A` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| 40 | 100 | `LD B,B` | 1 | 4 |
| 41 | 101 | `LD B,C` | 1 | 4 |
| 42 | 102 | `LD B,D` | 1 | 4 |
| 43 | 103 | `LD B,E` | 1 | 4 |
| 44 | 104 | `LD B,H` | 1 | 4 |
| 45 | 105 | `LD B,L` | 1 | 4 |
| 46 | 106 | `LD B,(HL)` | 1 | 7 |
| 47 | 107 | `LD B,A` | 1 | 4 |
| 48 | 110 | `LD C,B` | 1 | 4 |
| 49 | 111 | `LD C,C` | 1 | 4 |
| 4A | 112 | `LD C,D` | 1 | 4 |
| 4B | 113 | `LD C,E` | 1 | 4 |
| 4C | 114 | `LD C,H` | 1 | 4 |
| 4D | 115 | `LD C,L` | 1 | 4 |
| 4E | 116 | `LD C,(HL)` | 1 | 7 |
| 4F | 117 | `LD C,A` | 1 | 4 |
| 50 | 120 | `LD D,B` | 1 | 4 |
| 51 | 121 | `LD D,C` | 1 | 4 |
| 52 | 122 | `LD D,D` | 1 | 4 |
| 53 | 123 | `LD D,E` | 1 | 4 |
| 54 | 124 | `LD D,H` | 1 | 4 |
| 55 | 125 | `LD D,L` | 1 | 4 |
| 56 | 126 | `LD D,(HL)` | 1 | 7 |
| 57 | 127 | `LD D,A` | 1 | 4 |
| 58 | 130 | `LD E,B` | 1 | 4 |
| 59 | 131 | `LD E,C` | 1 | 4 |
| 5A | 132 | `LD E,D` | 1 | 4 |
| 5B | 133 | `LD E,E` | 1 | 4 |
| 5C | 134 | `LD E,H` | 1 | 4 |
| 5D | 135 | `LD E,L` | 1 | 4 |
| 5E | 136 | `LD E,(HL)` | 1 | 7 |
| 5F | 137 | `LD E,A` | 1 | 4 |
| 60 | 140 | `LD H,B` | 1 | 4 |
| 61 | 141 | `LD H,C` | 1 | 4 |
| 62 | 142 | `LD H,D` | 1 | 4 |
| 63 | 143 | `LD H,E` | 1 | 4 |
| 64 | 144 | `LD H,H` | 1 | 4 |
| 65 | 145 | `LD H,L` | 1 | 4 |
| 66 | 146 | `LD H,(HL)` | 1 | 7 |
| 67 | 147 | `LD H,A` | 1 | 4 |
| 68 | 150 | `LD L,B` | 1 | 4 |
| 69 | 151 | `LD L,C` | 1 | 4 |
| 6A | 152 | `LD L,D` | 1 | 4 |
| 6B | 153 | `LD L,E` | 1 | 4 |
| 6C | 154 | `LD L,H` | 1 | 4 |
| 6D | 155 | `LD L,L` | 1 | 4 |
| 6E | 156 | `LD L,(HL)` | 1 | 7 |
| 6F | 157 | `LD L,A` | 1 | 4 |
| 70 | 160 | `LD (HL),B` | 1 | 7 |
| 71 | 161 | `LD (HL),C` | 1 | 7 |
| 72 | 162 | `LD (HL),D` | 1 | 7 |
| 73 | 163 | `LD (HL),E` | 1 | 7 |
| 74 | 164 | `LD (HL),H` | 1 | 7 |
| 75 | 165 | `LD (HL),L` | 1 | 7 |
| 76 | 166 | `HALT` | 1 | 4 |
| 77 | 167 | `LD (HL),A` | 1 | 7 |
| 78 | 170 | `LD A,B` | 1 | 4 |
| 79 | 171 | `LD A,C` | 1 | 4 |
| 7A | 172 | `LD A,D` | 1 | 4 |
| 7B | 173 | `LD A,E` | 1 | 4 |
| 7C | 174 | `LD A,H` | 1 | 4 |
| 7D | 175 | `LD A,L` | 1 | 4 |
| 7E | 176 | `LD A,(HL)` | 1 | 7 |
| 7F | 177 | `LD A,A` | 1 | 4 |

```panel
OPCODES 40-7F ARE LD R,R, FROM EVERY REGISTER TO EVERY REGISTER. THE ONE SLOT THAT WOULD BE LD (HL),(HL), 76, IS HALT.
EACH ROW OF EIGHT LOADS ONE REGISTER FROM B C D E H L (HL) AND A IN TURN. THE ROWS THEMSELVES RUN THROUGH THE REGISTERS IN THE SAME ORDER, FROM LD B AT 40-47 TO LD A AT 78-7F.
```

#### Opcodes 40-47 {40-47}

```panel
40 LD B,B
41 LD B,C
42 LD B,D
43 LD B,E
44 LD B,H
45 LD B,L
46 LD B,(HL)
47 LD B,A
```

#### Opcodes 48-4F {48-4F}

```panel
48 LD C,B
49 LD C,C
4A LD C,D
4B LD C,E
4C LD C,H
4D LD C,L
4E LD C,(HL)
4F LD C,A
```

#### Opcodes 50-57 {50-57}

```panel
50 LD D,B
51 LD D,C
52 LD D,D
53 LD D,E
54 LD D,H
55 LD D,L
56 LD D,(HL)
57 LD D,A
```

#### Opcodes 58-5F {58-5F}

```panel
58 LD E,B
59 LD E,C
5A LD E,D
5B LD E,E
5C LD E,H
5D LD E,L
5E LD E,(HL)
5F LD E,A
```

#### Opcodes 60-67 {60-67}

```panel
60 LD H,B
61 LD H,C
62 LD H,D
63 LD H,E
64 LD H,H
65 LD H,L
66 LD H,(HL)
67 LD H,A
```

#### Opcodes 68-6F {68-6F}

```panel
68 LD L,B
69 LD L,C
6A LD L,D
6B LD L,E
6C LD L,H
6D LD L,L
6E LD L,(HL)
6F LD L,A
```

#### Opcodes 70-77 {70-77}

```panel
70 LD (HL),B
71 LD (HL),C
72 LD (HL),D
73 LD (HL),E
74 LD (HL),H
75 LD (HL),L
76 HALT
77 LD (HL),A
```

#### Opcodes 78-7F {78-7F}

```panel
78 LD A,B
79 LD A,C
7A LD A,D
7B LD A,E
7C LD A,H
7D LD A,L
7E LD A,(HL)
7F LD A,A
```

### Opcodes 80-BF {80-BF}

x = 2: the eight arithmetic and logic operations on A, with y the
operation (ADD ADC SUB SBC AND XOR OR CP) and z the register (B C D E H L
(HL) A).

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `ADD A,B` | `ADD A,C` | `ADD A,D` | `ADD A,E` | `ADD A,H` | `ADD A,L` | `ADD A,(HL)` | `ADD A,A` |
| **1** | `ADC A,B` | `ADC A,C` | `ADC A,D` | `ADC A,E` | `ADC A,H` | `ADC A,L` | `ADC A,(HL)` | `ADC A,A` |
| **2** | `SUB B` | `SUB C` | `SUB D` | `SUB E` | `SUB H` | `SUB L` | `SUB (HL)` | `SUB A` |
| **3** | `SBC A,B` | `SBC A,C` | `SBC A,D` | `SBC A,E` | `SBC A,H` | `SBC A,L` | `SBC A,(HL)` | `SBC A,A` |
| **4** | `AND B` | `AND C` | `AND D` | `AND E` | `AND H` | `AND L` | `AND (HL)` | `AND A` |
| **5** | `XOR B` | `XOR C` | `XOR D` | `XOR E` | `XOR H` | `XOR L` | `XOR (HL)` | `XOR A` |
| **6** | `OR B` | `OR C` | `OR D` | `OR E` | `OR H` | `OR L` | `OR (HL)` | `OR A` |
| **7** | `CP B` | `CP C` | `CP D` | `CP E` | `CP H` | `CP L` | `CP (HL)` | `CP A` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| 80 | 200 | `ADD A,B` | 1 | 4 |
| 81 | 201 | `ADD A,C` | 1 | 4 |
| 82 | 202 | `ADD A,D` | 1 | 4 |
| 83 | 203 | `ADD A,E` | 1 | 4 |
| 84 | 204 | `ADD A,H` | 1 | 4 |
| 85 | 205 | `ADD A,L` | 1 | 4 |
| 86 | 206 | `ADD A,(HL)` | 1 | 7 |
| 87 | 207 | `ADD A,A` | 1 | 4 |
| 88 | 210 | `ADC A,B` | 1 | 4 |
| 89 | 211 | `ADC A,C` | 1 | 4 |
| 8A | 212 | `ADC A,D` | 1 | 4 |
| 8B | 213 | `ADC A,E` | 1 | 4 |
| 8C | 214 | `ADC A,H` | 1 | 4 |
| 8D | 215 | `ADC A,L` | 1 | 4 |
| 8E | 216 | `ADC A,(HL)` | 1 | 7 |
| 8F | 217 | `ADC A,A` | 1 | 4 |
| 90 | 220 | `SUB B` | 1 | 4 |
| 91 | 221 | `SUB C` | 1 | 4 |
| 92 | 222 | `SUB D` | 1 | 4 |
| 93 | 223 | `SUB E` | 1 | 4 |
| 94 | 224 | `SUB H` | 1 | 4 |
| 95 | 225 | `SUB L` | 1 | 4 |
| 96 | 226 | `SUB (HL)` | 1 | 7 |
| 97 | 227 | `SUB A` | 1 | 4 |
| 98 | 230 | `SBC A,B` | 1 | 4 |
| 99 | 231 | `SBC A,C` | 1 | 4 |
| 9A | 232 | `SBC A,D` | 1 | 4 |
| 9B | 233 | `SBC A,E` | 1 | 4 |
| 9C | 234 | `SBC A,H` | 1 | 4 |
| 9D | 235 | `SBC A,L` | 1 | 4 |
| 9E | 236 | `SBC A,(HL)` | 1 | 7 |
| 9F | 237 | `SBC A,A` | 1 | 4 |
| A0 | 240 | `AND B` | 1 | 4 |
| A1 | 241 | `AND C` | 1 | 4 |
| A2 | 242 | `AND D` | 1 | 4 |
| A3 | 243 | `AND E` | 1 | 4 |
| A4 | 244 | `AND H` | 1 | 4 |
| A5 | 245 | `AND L` | 1 | 4 |
| A6 | 246 | `AND (HL)` | 1 | 7 |
| A7 | 247 | `AND A` | 1 | 4 |
| A8 | 250 | `XOR B` | 1 | 4 |
| A9 | 251 | `XOR C` | 1 | 4 |
| AA | 252 | `XOR D` | 1 | 4 |
| AB | 253 | `XOR E` | 1 | 4 |
| AC | 254 | `XOR H` | 1 | 4 |
| AD | 255 | `XOR L` | 1 | 4 |
| AE | 256 | `XOR (HL)` | 1 | 7 |
| AF | 257 | `XOR A` | 1 | 4 |
| B0 | 260 | `OR B` | 1 | 4 |
| B1 | 261 | `OR C` | 1 | 4 |
| B2 | 262 | `OR D` | 1 | 4 |
| B3 | 263 | `OR E` | 1 | 4 |
| B4 | 264 | `OR H` | 1 | 4 |
| B5 | 265 | `OR L` | 1 | 4 |
| B6 | 266 | `OR (HL)` | 1 | 7 |
| B7 | 267 | `OR A` | 1 | 4 |
| B8 | 270 | `CP B` | 1 | 4 |
| B9 | 271 | `CP C` | 1 | 4 |
| BA | 272 | `CP D` | 1 | 4 |
| BB | 273 | `CP E` | 1 | 4 |
| BC | 274 | `CP H` | 1 | 4 |
| BD | 275 | `CP L` | 1 | 4 |
| BE | 276 | `CP (HL)` | 1 | 7 |
| BF | 277 | `CP A` | 1 | 4 |

```panel
OPCODES 80-BF ARE THE EIGHT ARITHMETIC AND LOGIC OPERATIONS ON A. EACH ROW OF EIGHT IS ONE OPERATION, IN THE ORDER ADD, ADC, SUB, SBC, AND, XOR, OR, THEN CP.
WITHIN A ROW THE OPERAND IS B C D E H L (HL) AND A IN TURN.
```

#### Opcodes 80-87 {80-87}

```panel
80 ADD A,B
81 ADD A,C
82 ADD A,D
83 ADD A,E
84 ADD A,H
85 ADD A,L
86 ADD A,(HL)
87 ADD A,A
```

#### Opcodes 88-8F {88-8F}

```panel
88 ADC A,B
89 ADC A,C
8A ADC A,D
8B ADC A,E
8C ADC A,H
8D ADC A,L
8E ADC A,(HL)
8F ADC A,A
```

#### Opcodes 90-97 {90-97}

```panel
90 SUB B
91 SUB C
92 SUB D
93 SUB E
94 SUB H
95 SUB L
96 SUB (HL)
97 SUB A
```

#### Opcodes 98-9F {98-9F}

```panel
98 SBC A,B
99 SBC A,C
9A SBC A,D
9B SBC A,E
9C SBC A,H
9D SBC A,L
9E SBC A,(HL)
9F SBC A,A
```

#### Opcodes A0-A7 {A0-A7}

```panel
A0 AND B
A1 AND C
A2 AND D
A3 AND E
A4 AND H
A5 AND L
A6 AND (HL)
A7 AND A
```

#### Opcodes A8-AF {A8-AF}

```panel
A8 XOR B
A9 XOR C
AA XOR D
AB XOR E
AC XOR H
AD XOR L
AE XOR (HL)
AF XOR A
```

#### Opcodes B0-B7 {B0-B7}

```panel
B0 OR B
B1 OR C
B2 OR D
B3 OR E
B4 OR H
B5 OR L
B6 OR (HL)
B7 OR A
```

#### Opcodes B8-BF {B8-BF}

```panel
B8 CP B
B9 CP C
BA CP D
BB CP E
BC CP H
BD CP L
BE CP (HL)
BF CP A
```

### Opcodes C0-FF {C0-FF}

x = 3: conditional and plain returns, jumps and calls, PUSH and POP, the
immediate forms of the eight ALU operations, the RST restarts, and the
four prefix bytes.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `RET NZ` | `POP BC` | `JP NZ,nn` | `JP nn` | `CALL NZ,nn` | `PUSH BC` | `ADD A,n` | `RST 00H` |
| **1** | `RET Z` | `RET` | `JP Z,nn` | *CB prefix* | `CALL Z,nn` | `CALL nn` | `ADC A,n` | `RST 08H` |
| **2** | `RET NC` | `POP DE` | `JP NC,nn` | `OUT (n),A` | `CALL NC,nn` | `PUSH DE` | `SUB n` | `RST 10H` |
| **3** | `RET C` | `EXX` | `JP C,nn` | `IN A,(n)` | `CALL C,nn` | *DD prefix* | `SBC A,n` | `RST 18H` |
| **4** | `RET PO` | `POP HL` | `JP PO,nn` | `EX (SP),HL` | `CALL PO,nn` | `PUSH HL` | `AND n` | `RST 20H` |
| **5** | `RET PE` | `JP (HL)` | `JP PE,nn` | `EX DE,HL` | `CALL PE,nn` | *ED prefix* | `XOR n` | `RST 28H` |
| **6** | `RET P` | `POP AF` | `JP P,nn` | `DI` | `CALL P,nn` | `PUSH AF` | `OR n` | `RST 30H` |
| **7** | `RET M` | `LD SP,HL` | `JP M,nn` | `EI` | `CALL M,nn` | *FD prefix* | `CP n` | `RST 38H` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| C0 | 300 | `RET NZ` | 1 | 11/5 |
| C1 | 301 | `POP BC` | 1 | 10 |
| C2 | 302 | `JP NZ,nn` | 3 | 10 |
| C3 | 303 | `JP nn` | 3 | 10 |
| C4 | 304 | `CALL NZ,nn` | 3 | 17/10 |
| C5 | 305 | `PUSH BC` | 1 | 11 |
| C6 | 306 | `ADD A,n` | 2 | 7 |
| C7 | 307 | `RST 00H` | 1 | 11 |
| C8 | 310 | `RET Z` | 1 | 11/5 |
| C9 | 311 | `RET` | 1 | 10 |
| CA | 312 | `JP Z,nn` | 3 | 10 |
| CB | 313 | *CB prefix* | | |
| CC | 314 | `CALL Z,nn` | 3 | 17/10 |
| CD | 315 | `CALL nn` | 3 | 17 |
| CE | 316 | `ADC A,n` | 2 | 7 |
| CF | 317 | `RST 08H` | 1 | 11 |
| D0 | 320 | `RET NC` | 1 | 11/5 |
| D1 | 321 | `POP DE` | 1 | 10 |
| D2 | 322 | `JP NC,nn` | 3 | 10 |
| D3 | 323 | `OUT (n),A` | 2 | 11 |
| D4 | 324 | `CALL NC,nn` | 3 | 17/10 |
| D5 | 325 | `PUSH DE` | 1 | 11 |
| D6 | 326 | `SUB n` | 2 | 7 |
| D7 | 327 | `RST 10H` | 1 | 11 |
| D8 | 330 | `RET C` | 1 | 11/5 |
| D9 | 331 | `EXX` | 1 | 4 |
| DA | 332 | `JP C,nn` | 3 | 10 |
| DB | 333 | `IN A,(n)` | 2 | 11 |
| DC | 334 | `CALL C,nn` | 3 | 17/10 |
| DD | 335 | *DD prefix* | | |
| DE | 336 | `SBC A,n` | 2 | 7 |
| DF | 337 | `RST 18H` | 1 | 11 |
| E0 | 340 | `RET PO` | 1 | 11/5 |
| E1 | 341 | `POP HL` | 1 | 10 |
| E2 | 342 | `JP PO,nn` | 3 | 10 |
| E3 | 343 | `EX (SP),HL` | 1 | 19 |
| E4 | 344 | `CALL PO,nn` | 3 | 17/10 |
| E5 | 345 | `PUSH HL` | 1 | 11 |
| E6 | 346 | `AND n` | 2 | 7 |
| E7 | 347 | `RST 20H` | 1 | 11 |
| E8 | 350 | `RET PE` | 1 | 11/5 |
| E9 | 351 | `JP (HL)` | 1 | 4 |
| EA | 352 | `JP PE,nn` | 3 | 10 |
| EB | 353 | `EX DE,HL` | 1 | 4 |
| EC | 354 | `CALL PE,nn` | 3 | 17/10 |
| ED | 355 | *ED prefix* | | |
| EE | 356 | `XOR n` | 2 | 7 |
| EF | 357 | `RST 28H` | 1 | 11 |
| F0 | 360 | `RET P` | 1 | 11/5 |
| F1 | 361 | `POP AF` | 1 | 10 |
| F2 | 362 | `JP P,nn` | 3 | 10 |
| F3 | 363 | `DI` | 1 | 4 |
| F4 | 364 | `CALL P,nn` | 3 | 17/10 |
| F5 | 365 | `PUSH AF` | 1 | 11 |
| F6 | 366 | `OR n` | 2 | 7 |
| F7 | 367 | `RST 30H` | 1 | 11 |
| F8 | 370 | `RET M` | 1 | 11/5 |
| F9 | 371 | `LD SP,HL` | 1 | 6 |
| FA | 372 | `JP M,nn` | 3 | 10 |
| FB | 373 | `EI` | 1 | 4 |
| FC | 374 | `CALL M,nn` | 3 | 17/10 |
| FD | 375 | *FD prefix* | | |
| FE | 376 | `CP n` | 2 | 7 |
| FF | 377 | `RST 38H` | 1 | 11 |

```panel
OPCODES C0-FF ARE THE CONDITIONAL AND PLAIN RETURNS, JUMPS AND CALLS, PUSH AND POP, THE IMMEDIATE FORMS OF THE EIGHT ARITHMETIC AND LOGIC OPERATIONS, THE RST RESTARTS, AND THE FOUR PREFIX BYTES.
```

#### Opcodes C0-C7 {C0-C7}

```panel
C0 RET NZ
C1 POP BC
C2 JP NZ,NN
C3 JP NN
C4 CALL NZ,NN
C5 PUSH BC
C6 ADD A,N
C7 RST 00H
```

#### Opcodes C8-CF {C8-CF}

```panel
C8 RET Z
C9 RET
CA JP Z,NN
CB PREFIX
CC CALL Z,NN
CD CALL NN
CE ADC A,N
CF RST 08H
```

#### Opcodes D0-D7 {D0-D7}

```panel
D0 RET NC
D1 POP DE
D2 JP NC,NN
D3 OUT (N),A
D4 CALL NC,NN
D5 PUSH DE
D6 SUB N
D7 RST 10H
```

#### Opcodes D8-DF {D8-DF}

```panel
D8 RET C
D9 EXX
DA JP C,NN
DB IN A,(N)
DC CALL C,NN
DD PREFIX
DE SBC A,N
DF RST 18H
```

#### Opcodes E0-E7 {E0-E7}

```panel
E0 RET PO
E1 POP HL
E2 JP PO,NN
E3 EX (SP),HL
E4 CALL PO,NN
E5 PUSH HL
E6 AND N
E7 RST 20H
```

#### Opcodes E8-EF {E8-EF}

```panel
E8 RET PE
E9 JP (HL)
EA JP PE,NN
EB EX DE,HL
EC CALL PE,NN
ED PREFIX
EE XOR N
EF RST 28H
```

#### Opcodes F0-F7 {F0-F7}

```panel
F0 RET P
F1 POP AF
F2 JP P,NN
F3 DI
F4 CALL P,NN
F5 PUSH AF
F6 OR N
F7 RST 30H
```

#### Opcodes F8-FF {F8-FF}

```panel
F8 RET M
F9 LD SP,HL
FA JP M,NN
FB EI
FC CALL M,NN
FD PREFIX
FE CP N
FF RST 38H
```

## The CB page {CB}

Two bytes, `CB` then the opcode: the rotates and shifts of any register,
and the test, reset and set of any bit of any register. z is the
register, B C D E H L (HL) A as 0 to 7, in every quarter of the page.

```panel
THE CB PAGE IS TWO BYTES, CB THEN THE OPCODE. IT HOLDS THE ROTATES AND SHIFTS OF ANY REGISTER, AND THE TEST, RESET AND SET OF ANY BIT OF ANY REGISTER.
IN EVERY QUARTER OF THE CB PAGE A ROW OF EIGHT RUNS THROUGH THE REGISTERS B C D E H L (HL) AND A IN TURN.
```

### CB 00-3F, rotates and shifts {00-3F}

Two bytes, `CB` then the opcode. x = 0: rotate or shift r[z]; y is the
operation (RLC RRC RL RR SLA SRA, -, SRL). y = 6 is the undocumented SLL.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `RLC B` | `RLC C` | `RLC D` | `RLC E` | `RLC H` | `RLC L` | `RLC (HL)` | `RLC A` |
| **1** | `RRC B` | `RRC C` | `RRC D` | `RRC E` | `RRC H` | `RRC L` | `RRC (HL)` | `RRC A` |
| **2** | `RL B` | `RL C` | `RL D` | `RL E` | `RL H` | `RL L` | `RL (HL)` | `RL A` |
| **3** | `RR B` | `RR C` | `RR D` | `RR E` | `RR H` | `RR L` | `RR (HL)` | `RR A` |
| **4** | `SLA B` | `SLA C` | `SLA D` | `SLA E` | `SLA H` | `SLA L` | `SLA (HL)` | `SLA A` |
| **5** | `SRA B` | `SRA C` | `SRA D` | `SRA E` | `SRA H` | `SRA L` | `SRA (HL)` | `SRA A` |
| **6** | — | — | — | — | — | — | — | — |
| **7** | `SRL B` | `SRL C` | `SRL D` | `SRL E` | `SRL H` | `SRL L` | `SRL (HL)` | `SRL A` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| CB 00 | 000 | `RLC B` | 2 | 8 |
| CB 01 | 001 | `RLC C` | 2 | 8 |
| CB 02 | 002 | `RLC D` | 2 | 8 |
| CB 03 | 003 | `RLC E` | 2 | 8 |
| CB 04 | 004 | `RLC H` | 2 | 8 |
| CB 05 | 005 | `RLC L` | 2 | 8 |
| CB 06 | 006 | `RLC (HL)` | 2 | 15 |
| CB 07 | 007 | `RLC A` | 2 | 8 |
| CB 08 | 010 | `RRC B` | 2 | 8 |
| CB 09 | 011 | `RRC C` | 2 | 8 |
| CB 0A | 012 | `RRC D` | 2 | 8 |
| CB 0B | 013 | `RRC E` | 2 | 8 |
| CB 0C | 014 | `RRC H` | 2 | 8 |
| CB 0D | 015 | `RRC L` | 2 | 8 |
| CB 0E | 016 | `RRC (HL)` | 2 | 15 |
| CB 0F | 017 | `RRC A` | 2 | 8 |
| CB 10 | 020 | `RL B` | 2 | 8 |
| CB 11 | 021 | `RL C` | 2 | 8 |
| CB 12 | 022 | `RL D` | 2 | 8 |
| CB 13 | 023 | `RL E` | 2 | 8 |
| CB 14 | 024 | `RL H` | 2 | 8 |
| CB 15 | 025 | `RL L` | 2 | 8 |
| CB 16 | 026 | `RL (HL)` | 2 | 15 |
| CB 17 | 027 | `RL A` | 2 | 8 |
| CB 18 | 030 | `RR B` | 2 | 8 |
| CB 19 | 031 | `RR C` | 2 | 8 |
| CB 1A | 032 | `RR D` | 2 | 8 |
| CB 1B | 033 | `RR E` | 2 | 8 |
| CB 1C | 034 | `RR H` | 2 | 8 |
| CB 1D | 035 | `RR L` | 2 | 8 |
| CB 1E | 036 | `RR (HL)` | 2 | 15 |
| CB 1F | 037 | `RR A` | 2 | 8 |
| CB 20 | 040 | `SLA B` | 2 | 8 |
| CB 21 | 041 | `SLA C` | 2 | 8 |
| CB 22 | 042 | `SLA D` | 2 | 8 |
| CB 23 | 043 | `SLA E` | 2 | 8 |
| CB 24 | 044 | `SLA H` | 2 | 8 |
| CB 25 | 045 | `SLA L` | 2 | 8 |
| CB 26 | 046 | `SLA (HL)` | 2 | 15 |
| CB 27 | 047 | `SLA A` | 2 | 8 |
| CB 28 | 050 | `SRA B` | 2 | 8 |
| CB 29 | 051 | `SRA C` | 2 | 8 |
| CB 2A | 052 | `SRA D` | 2 | 8 |
| CB 2B | 053 | `SRA E` | 2 | 8 |
| CB 2C | 054 | `SRA H` | 2 | 8 |
| CB 2D | 055 | `SRA L` | 2 | 8 |
| CB 2E | 056 | `SRA (HL)` | 2 | 15 |
| CB 2F | 057 | `SRA A` | 2 | 8 |
| CB 38 | 070 | `SRL B` | 2 | 8 |
| CB 39 | 071 | `SRL C` | 2 | 8 |
| CB 3A | 072 | `SRL D` | 2 | 8 |
| CB 3B | 073 | `SRL E` | 2 | 8 |
| CB 3C | 074 | `SRL H` | 2 | 8 |
| CB 3D | 075 | `SRL L` | 2 | 8 |
| CB 3E | 076 | `SRL (HL)` | 2 | 15 |
| CB 3F | 077 | `SRL A` | 2 | 8 |

```panel
CB 00-3F ROTATE OR SHIFT A REGISTER. EACH ROW OF EIGHT IS ONE OPERATION, IN THE ORDER RLC, RRC, RL, RR, SLA, SRA, THEN SRL AT 38-3F. THE ROW 30-37 IS THE UNDOCUMENTED SLL AND IS NOT LISTED.
```

#### CB 00-07 {00-07}

```panel
00 RLC B
01 RLC C
02 RLC D
03 RLC E
04 RLC H
05 RLC L
06 RLC (HL)
07 RLC A
```

#### CB 08-0F {08-0F}

```panel
08 RRC B
09 RRC C
0A RRC D
0B RRC E
0C RRC H
0D RRC L
0E RRC (HL)
0F RRC A
```

#### CB 10-17 {10-17}

```panel
10 RL B
11 RL C
12 RL D
13 RL E
14 RL H
15 RL L
16 RL (HL)
17 RL A
```

#### CB 18-1F {18-1F}

```panel
18 RR B
19 RR C
1A RR D
1B RR E
1C RR H
1D RR L
1E RR (HL)
1F RR A
```

#### CB 20-27 {20-27}

```panel
20 SLA B
21 SLA C
22 SLA D
23 SLA E
24 SLA H
25 SLA L
26 SLA (HL)
27 SLA A
```

#### CB 28-2F {28-2F}

```panel
28 SRA B
29 SRA C
2A SRA D
2B SRA E
2C SRA H
2D SRA L
2E SRA (HL)
2F SRA A
```

#### CB 38-3F {38-3F}

```panel
38 SRL B
39 SRL C
3A SRL D
3B SRL E
3C SRL H
3D SRL L
3E SRL (HL)
3F SRL A
```

### CB 40-7F, bit tests {40-7F}

Two bytes, `CB` then the opcode. x = 1: `BIT y,r[z]` sets Z when bit y of
the register is 0.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `BIT 0,B` | `BIT 0,C` | `BIT 0,D` | `BIT 0,E` | `BIT 0,H` | `BIT 0,L` | `BIT 0,(HL)` | `BIT 0,A` |
| **1** | `BIT 1,B` | `BIT 1,C` | `BIT 1,D` | `BIT 1,E` | `BIT 1,H` | `BIT 1,L` | `BIT 1,(HL)` | `BIT 1,A` |
| **2** | `BIT 2,B` | `BIT 2,C` | `BIT 2,D` | `BIT 2,E` | `BIT 2,H` | `BIT 2,L` | `BIT 2,(HL)` | `BIT 2,A` |
| **3** | `BIT 3,B` | `BIT 3,C` | `BIT 3,D` | `BIT 3,E` | `BIT 3,H` | `BIT 3,L` | `BIT 3,(HL)` | `BIT 3,A` |
| **4** | `BIT 4,B` | `BIT 4,C` | `BIT 4,D` | `BIT 4,E` | `BIT 4,H` | `BIT 4,L` | `BIT 4,(HL)` | `BIT 4,A` |
| **5** | `BIT 5,B` | `BIT 5,C` | `BIT 5,D` | `BIT 5,E` | `BIT 5,H` | `BIT 5,L` | `BIT 5,(HL)` | `BIT 5,A` |
| **6** | `BIT 6,B` | `BIT 6,C` | `BIT 6,D` | `BIT 6,E` | `BIT 6,H` | `BIT 6,L` | `BIT 6,(HL)` | `BIT 6,A` |
| **7** | `BIT 7,B` | `BIT 7,C` | `BIT 7,D` | `BIT 7,E` | `BIT 7,H` | `BIT 7,L` | `BIT 7,(HL)` | `BIT 7,A` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| CB 40 | 100 | `BIT 0,B` | 2 | 8 |
| CB 41 | 101 | `BIT 0,C` | 2 | 8 |
| CB 42 | 102 | `BIT 0,D` | 2 | 8 |
| CB 43 | 103 | `BIT 0,E` | 2 | 8 |
| CB 44 | 104 | `BIT 0,H` | 2 | 8 |
| CB 45 | 105 | `BIT 0,L` | 2 | 8 |
| CB 46 | 106 | `BIT 0,(HL)` | 2 | 12 |
| CB 47 | 107 | `BIT 0,A` | 2 | 8 |
| CB 48 | 110 | `BIT 1,B` | 2 | 8 |
| CB 49 | 111 | `BIT 1,C` | 2 | 8 |
| CB 4A | 112 | `BIT 1,D` | 2 | 8 |
| CB 4B | 113 | `BIT 1,E` | 2 | 8 |
| CB 4C | 114 | `BIT 1,H` | 2 | 8 |
| CB 4D | 115 | `BIT 1,L` | 2 | 8 |
| CB 4E | 116 | `BIT 1,(HL)` | 2 | 12 |
| CB 4F | 117 | `BIT 1,A` | 2 | 8 |
| CB 50 | 120 | `BIT 2,B` | 2 | 8 |
| CB 51 | 121 | `BIT 2,C` | 2 | 8 |
| CB 52 | 122 | `BIT 2,D` | 2 | 8 |
| CB 53 | 123 | `BIT 2,E` | 2 | 8 |
| CB 54 | 124 | `BIT 2,H` | 2 | 8 |
| CB 55 | 125 | `BIT 2,L` | 2 | 8 |
| CB 56 | 126 | `BIT 2,(HL)` | 2 | 12 |
| CB 57 | 127 | `BIT 2,A` | 2 | 8 |
| CB 58 | 130 | `BIT 3,B` | 2 | 8 |
| CB 59 | 131 | `BIT 3,C` | 2 | 8 |
| CB 5A | 132 | `BIT 3,D` | 2 | 8 |
| CB 5B | 133 | `BIT 3,E` | 2 | 8 |
| CB 5C | 134 | `BIT 3,H` | 2 | 8 |
| CB 5D | 135 | `BIT 3,L` | 2 | 8 |
| CB 5E | 136 | `BIT 3,(HL)` | 2 | 12 |
| CB 5F | 137 | `BIT 3,A` | 2 | 8 |
| CB 60 | 140 | `BIT 4,B` | 2 | 8 |
| CB 61 | 141 | `BIT 4,C` | 2 | 8 |
| CB 62 | 142 | `BIT 4,D` | 2 | 8 |
| CB 63 | 143 | `BIT 4,E` | 2 | 8 |
| CB 64 | 144 | `BIT 4,H` | 2 | 8 |
| CB 65 | 145 | `BIT 4,L` | 2 | 8 |
| CB 66 | 146 | `BIT 4,(HL)` | 2 | 12 |
| CB 67 | 147 | `BIT 4,A` | 2 | 8 |
| CB 68 | 150 | `BIT 5,B` | 2 | 8 |
| CB 69 | 151 | `BIT 5,C` | 2 | 8 |
| CB 6A | 152 | `BIT 5,D` | 2 | 8 |
| CB 6B | 153 | `BIT 5,E` | 2 | 8 |
| CB 6C | 154 | `BIT 5,H` | 2 | 8 |
| CB 6D | 155 | `BIT 5,L` | 2 | 8 |
| CB 6E | 156 | `BIT 5,(HL)` | 2 | 12 |
| CB 6F | 157 | `BIT 5,A` | 2 | 8 |
| CB 70 | 160 | `BIT 6,B` | 2 | 8 |
| CB 71 | 161 | `BIT 6,C` | 2 | 8 |
| CB 72 | 162 | `BIT 6,D` | 2 | 8 |
| CB 73 | 163 | `BIT 6,E` | 2 | 8 |
| CB 74 | 164 | `BIT 6,H` | 2 | 8 |
| CB 75 | 165 | `BIT 6,L` | 2 | 8 |
| CB 76 | 166 | `BIT 6,(HL)` | 2 | 12 |
| CB 77 | 167 | `BIT 6,A` | 2 | 8 |
| CB 78 | 170 | `BIT 7,B` | 2 | 8 |
| CB 79 | 171 | `BIT 7,C` | 2 | 8 |
| CB 7A | 172 | `BIT 7,D` | 2 | 8 |
| CB 7B | 173 | `BIT 7,E` | 2 | 8 |
| CB 7C | 174 | `BIT 7,H` | 2 | 8 |
| CB 7D | 175 | `BIT 7,L` | 2 | 8 |
| CB 7E | 176 | `BIT 7,(HL)` | 2 | 12 |
| CB 7F | 177 | `BIT 7,A` | 2 | 8 |

```panel
CB 40-7F ARE THE BIT TESTS. BIT WITH A BIT NUMBER AND A REGISTER SETS THE Z FLAG WHEN THAT BIT OF THE REGISTER IS 0. EACH ROW OF EIGHT TESTS ONE BIT, FROM BIT 0 AT 40-47 TO BIT 7 AT 78-7F.
```

#### CB 40-47 {40-47}

```panel
40 BIT 0,B
41 BIT 0,C
42 BIT 0,D
43 BIT 0,E
44 BIT 0,H
45 BIT 0,L
46 BIT 0,(HL)
47 BIT 0,A
```

#### CB 48-4F {48-4F}

```panel
48 BIT 1,B
49 BIT 1,C
4A BIT 1,D
4B BIT 1,E
4C BIT 1,H
4D BIT 1,L
4E BIT 1,(HL)
4F BIT 1,A
```

#### CB 50-57 {50-57}

```panel
50 BIT 2,B
51 BIT 2,C
52 BIT 2,D
53 BIT 2,E
54 BIT 2,H
55 BIT 2,L
56 BIT 2,(HL)
57 BIT 2,A
```

#### CB 58-5F {58-5F}

```panel
58 BIT 3,B
59 BIT 3,C
5A BIT 3,D
5B BIT 3,E
5C BIT 3,H
5D BIT 3,L
5E BIT 3,(HL)
5F BIT 3,A
```

#### CB 60-67 {60-67}

```panel
60 BIT 4,B
61 BIT 4,C
62 BIT 4,D
63 BIT 4,E
64 BIT 4,H
65 BIT 4,L
66 BIT 4,(HL)
67 BIT 4,A
```

#### CB 68-6F {68-6F}

```panel
68 BIT 5,B
69 BIT 5,C
6A BIT 5,D
6B BIT 5,E
6C BIT 5,H
6D BIT 5,L
6E BIT 5,(HL)
6F BIT 5,A
```

#### CB 70-77 {70-77}

```panel
70 BIT 6,B
71 BIT 6,C
72 BIT 6,D
73 BIT 6,E
74 BIT 6,H
75 BIT 6,L
76 BIT 6,(HL)
77 BIT 6,A
```

#### CB 78-7F {78-7F}

```panel
78 BIT 7,B
79 BIT 7,C
7A BIT 7,D
7B BIT 7,E
7C BIT 7,H
7D BIT 7,L
7E BIT 7,(HL)
7F BIT 7,A
```

### CB 80-BF, bit resets {80-BF}

Two bytes, `CB` then the opcode. x = 2: `RES y,r[z]` clears bit y.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `RES 0,B` | `RES 0,C` | `RES 0,D` | `RES 0,E` | `RES 0,H` | `RES 0,L` | `RES 0,(HL)` | `RES 0,A` |
| **1** | `RES 1,B` | `RES 1,C` | `RES 1,D` | `RES 1,E` | `RES 1,H` | `RES 1,L` | `RES 1,(HL)` | `RES 1,A` |
| **2** | `RES 2,B` | `RES 2,C` | `RES 2,D` | `RES 2,E` | `RES 2,H` | `RES 2,L` | `RES 2,(HL)` | `RES 2,A` |
| **3** | `RES 3,B` | `RES 3,C` | `RES 3,D` | `RES 3,E` | `RES 3,H` | `RES 3,L` | `RES 3,(HL)` | `RES 3,A` |
| **4** | `RES 4,B` | `RES 4,C` | `RES 4,D` | `RES 4,E` | `RES 4,H` | `RES 4,L` | `RES 4,(HL)` | `RES 4,A` |
| **5** | `RES 5,B` | `RES 5,C` | `RES 5,D` | `RES 5,E` | `RES 5,H` | `RES 5,L` | `RES 5,(HL)` | `RES 5,A` |
| **6** | `RES 6,B` | `RES 6,C` | `RES 6,D` | `RES 6,E` | `RES 6,H` | `RES 6,L` | `RES 6,(HL)` | `RES 6,A` |
| **7** | `RES 7,B` | `RES 7,C` | `RES 7,D` | `RES 7,E` | `RES 7,H` | `RES 7,L` | `RES 7,(HL)` | `RES 7,A` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| CB 80 | 200 | `RES 0,B` | 2 | 8 |
| CB 81 | 201 | `RES 0,C` | 2 | 8 |
| CB 82 | 202 | `RES 0,D` | 2 | 8 |
| CB 83 | 203 | `RES 0,E` | 2 | 8 |
| CB 84 | 204 | `RES 0,H` | 2 | 8 |
| CB 85 | 205 | `RES 0,L` | 2 | 8 |
| CB 86 | 206 | `RES 0,(HL)` | 2 | 15 |
| CB 87 | 207 | `RES 0,A` | 2 | 8 |
| CB 88 | 210 | `RES 1,B` | 2 | 8 |
| CB 89 | 211 | `RES 1,C` | 2 | 8 |
| CB 8A | 212 | `RES 1,D` | 2 | 8 |
| CB 8B | 213 | `RES 1,E` | 2 | 8 |
| CB 8C | 214 | `RES 1,H` | 2 | 8 |
| CB 8D | 215 | `RES 1,L` | 2 | 8 |
| CB 8E | 216 | `RES 1,(HL)` | 2 | 15 |
| CB 8F | 217 | `RES 1,A` | 2 | 8 |
| CB 90 | 220 | `RES 2,B` | 2 | 8 |
| CB 91 | 221 | `RES 2,C` | 2 | 8 |
| CB 92 | 222 | `RES 2,D` | 2 | 8 |
| CB 93 | 223 | `RES 2,E` | 2 | 8 |
| CB 94 | 224 | `RES 2,H` | 2 | 8 |
| CB 95 | 225 | `RES 2,L` | 2 | 8 |
| CB 96 | 226 | `RES 2,(HL)` | 2 | 15 |
| CB 97 | 227 | `RES 2,A` | 2 | 8 |
| CB 98 | 230 | `RES 3,B` | 2 | 8 |
| CB 99 | 231 | `RES 3,C` | 2 | 8 |
| CB 9A | 232 | `RES 3,D` | 2 | 8 |
| CB 9B | 233 | `RES 3,E` | 2 | 8 |
| CB 9C | 234 | `RES 3,H` | 2 | 8 |
| CB 9D | 235 | `RES 3,L` | 2 | 8 |
| CB 9E | 236 | `RES 3,(HL)` | 2 | 15 |
| CB 9F | 237 | `RES 3,A` | 2 | 8 |
| CB A0 | 240 | `RES 4,B` | 2 | 8 |
| CB A1 | 241 | `RES 4,C` | 2 | 8 |
| CB A2 | 242 | `RES 4,D` | 2 | 8 |
| CB A3 | 243 | `RES 4,E` | 2 | 8 |
| CB A4 | 244 | `RES 4,H` | 2 | 8 |
| CB A5 | 245 | `RES 4,L` | 2 | 8 |
| CB A6 | 246 | `RES 4,(HL)` | 2 | 15 |
| CB A7 | 247 | `RES 4,A` | 2 | 8 |
| CB A8 | 250 | `RES 5,B` | 2 | 8 |
| CB A9 | 251 | `RES 5,C` | 2 | 8 |
| CB AA | 252 | `RES 5,D` | 2 | 8 |
| CB AB | 253 | `RES 5,E` | 2 | 8 |
| CB AC | 254 | `RES 5,H` | 2 | 8 |
| CB AD | 255 | `RES 5,L` | 2 | 8 |
| CB AE | 256 | `RES 5,(HL)` | 2 | 15 |
| CB AF | 257 | `RES 5,A` | 2 | 8 |
| CB B0 | 260 | `RES 6,B` | 2 | 8 |
| CB B1 | 261 | `RES 6,C` | 2 | 8 |
| CB B2 | 262 | `RES 6,D` | 2 | 8 |
| CB B3 | 263 | `RES 6,E` | 2 | 8 |
| CB B4 | 264 | `RES 6,H` | 2 | 8 |
| CB B5 | 265 | `RES 6,L` | 2 | 8 |
| CB B6 | 266 | `RES 6,(HL)` | 2 | 15 |
| CB B7 | 267 | `RES 6,A` | 2 | 8 |
| CB B8 | 270 | `RES 7,B` | 2 | 8 |
| CB B9 | 271 | `RES 7,C` | 2 | 8 |
| CB BA | 272 | `RES 7,D` | 2 | 8 |
| CB BB | 273 | `RES 7,E` | 2 | 8 |
| CB BC | 274 | `RES 7,H` | 2 | 8 |
| CB BD | 275 | `RES 7,L` | 2 | 8 |
| CB BE | 276 | `RES 7,(HL)` | 2 | 15 |
| CB BF | 277 | `RES 7,A` | 2 | 8 |

```panel
CB 80-BF ARE THE BIT RESETS. RES WITH A BIT NUMBER AND A REGISTER CLEARS THAT BIT OF THE REGISTER. EACH ROW OF EIGHT CLEARS ONE BIT, FROM BIT 0 AT 80-87 TO BIT 7 AT B8-BF.
```

#### CB 80-87 {80-87}

```panel
80 RES 0,B
81 RES 0,C
82 RES 0,D
83 RES 0,E
84 RES 0,H
85 RES 0,L
86 RES 0,(HL)
87 RES 0,A
```

#### CB 88-8F {88-8F}

```panel
88 RES 1,B
89 RES 1,C
8A RES 1,D
8B RES 1,E
8C RES 1,H
8D RES 1,L
8E RES 1,(HL)
8F RES 1,A
```

#### CB 90-97 {90-97}

```panel
90 RES 2,B
91 RES 2,C
92 RES 2,D
93 RES 2,E
94 RES 2,H
95 RES 2,L
96 RES 2,(HL)
97 RES 2,A
```

#### CB 98-9F {98-9F}

```panel
98 RES 3,B
99 RES 3,C
9A RES 3,D
9B RES 3,E
9C RES 3,H
9D RES 3,L
9E RES 3,(HL)
9F RES 3,A
```

#### CB A0-A7 {A0-A7}

```panel
A0 RES 4,B
A1 RES 4,C
A2 RES 4,D
A3 RES 4,E
A4 RES 4,H
A5 RES 4,L
A6 RES 4,(HL)
A7 RES 4,A
```

#### CB A8-AF {A8-AF}

```panel
A8 RES 5,B
A9 RES 5,C
AA RES 5,D
AB RES 5,E
AC RES 5,H
AD RES 5,L
AE RES 5,(HL)
AF RES 5,A
```

#### CB B0-B7 {B0-B7}

```panel
B0 RES 6,B
B1 RES 6,C
B2 RES 6,D
B3 RES 6,E
B4 RES 6,H
B5 RES 6,L
B6 RES 6,(HL)
B7 RES 6,A
```

#### CB B8-BF {B8-BF}

```panel
B8 RES 7,B
B9 RES 7,C
BA RES 7,D
BB RES 7,E
BC RES 7,H
BD RES 7,L
BE RES 7,(HL)
BF RES 7,A
```

### CB C0-FF, bit sets {C0-FF}

Two bytes, `CB` then the opcode. x = 3: `SET y,r[z]` sets bit y.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `SET 0,B` | `SET 0,C` | `SET 0,D` | `SET 0,E` | `SET 0,H` | `SET 0,L` | `SET 0,(HL)` | `SET 0,A` |
| **1** | `SET 1,B` | `SET 1,C` | `SET 1,D` | `SET 1,E` | `SET 1,H` | `SET 1,L` | `SET 1,(HL)` | `SET 1,A` |
| **2** | `SET 2,B` | `SET 2,C` | `SET 2,D` | `SET 2,E` | `SET 2,H` | `SET 2,L` | `SET 2,(HL)` | `SET 2,A` |
| **3** | `SET 3,B` | `SET 3,C` | `SET 3,D` | `SET 3,E` | `SET 3,H` | `SET 3,L` | `SET 3,(HL)` | `SET 3,A` |
| **4** | `SET 4,B` | `SET 4,C` | `SET 4,D` | `SET 4,E` | `SET 4,H` | `SET 4,L` | `SET 4,(HL)` | `SET 4,A` |
| **5** | `SET 5,B` | `SET 5,C` | `SET 5,D` | `SET 5,E` | `SET 5,H` | `SET 5,L` | `SET 5,(HL)` | `SET 5,A` |
| **6** | `SET 6,B` | `SET 6,C` | `SET 6,D` | `SET 6,E` | `SET 6,H` | `SET 6,L` | `SET 6,(HL)` | `SET 6,A` |
| **7** | `SET 7,B` | `SET 7,C` | `SET 7,D` | `SET 7,E` | `SET 7,H` | `SET 7,L` | `SET 7,(HL)` | `SET 7,A` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| CB C0 | 300 | `SET 0,B` | 2 | 8 |
| CB C1 | 301 | `SET 0,C` | 2 | 8 |
| CB C2 | 302 | `SET 0,D` | 2 | 8 |
| CB C3 | 303 | `SET 0,E` | 2 | 8 |
| CB C4 | 304 | `SET 0,H` | 2 | 8 |
| CB C5 | 305 | `SET 0,L` | 2 | 8 |
| CB C6 | 306 | `SET 0,(HL)` | 2 | 15 |
| CB C7 | 307 | `SET 0,A` | 2 | 8 |
| CB C8 | 310 | `SET 1,B` | 2 | 8 |
| CB C9 | 311 | `SET 1,C` | 2 | 8 |
| CB CA | 312 | `SET 1,D` | 2 | 8 |
| CB CB | 313 | `SET 1,E` | 2 | 8 |
| CB CC | 314 | `SET 1,H` | 2 | 8 |
| CB CD | 315 | `SET 1,L` | 2 | 8 |
| CB CE | 316 | `SET 1,(HL)` | 2 | 15 |
| CB CF | 317 | `SET 1,A` | 2 | 8 |
| CB D0 | 320 | `SET 2,B` | 2 | 8 |
| CB D1 | 321 | `SET 2,C` | 2 | 8 |
| CB D2 | 322 | `SET 2,D` | 2 | 8 |
| CB D3 | 323 | `SET 2,E` | 2 | 8 |
| CB D4 | 324 | `SET 2,H` | 2 | 8 |
| CB D5 | 325 | `SET 2,L` | 2 | 8 |
| CB D6 | 326 | `SET 2,(HL)` | 2 | 15 |
| CB D7 | 327 | `SET 2,A` | 2 | 8 |
| CB D8 | 330 | `SET 3,B` | 2 | 8 |
| CB D9 | 331 | `SET 3,C` | 2 | 8 |
| CB DA | 332 | `SET 3,D` | 2 | 8 |
| CB DB | 333 | `SET 3,E` | 2 | 8 |
| CB DC | 334 | `SET 3,H` | 2 | 8 |
| CB DD | 335 | `SET 3,L` | 2 | 8 |
| CB DE | 336 | `SET 3,(HL)` | 2 | 15 |
| CB DF | 337 | `SET 3,A` | 2 | 8 |
| CB E0 | 340 | `SET 4,B` | 2 | 8 |
| CB E1 | 341 | `SET 4,C` | 2 | 8 |
| CB E2 | 342 | `SET 4,D` | 2 | 8 |
| CB E3 | 343 | `SET 4,E` | 2 | 8 |
| CB E4 | 344 | `SET 4,H` | 2 | 8 |
| CB E5 | 345 | `SET 4,L` | 2 | 8 |
| CB E6 | 346 | `SET 4,(HL)` | 2 | 15 |
| CB E7 | 347 | `SET 4,A` | 2 | 8 |
| CB E8 | 350 | `SET 5,B` | 2 | 8 |
| CB E9 | 351 | `SET 5,C` | 2 | 8 |
| CB EA | 352 | `SET 5,D` | 2 | 8 |
| CB EB | 353 | `SET 5,E` | 2 | 8 |
| CB EC | 354 | `SET 5,H` | 2 | 8 |
| CB ED | 355 | `SET 5,L` | 2 | 8 |
| CB EE | 356 | `SET 5,(HL)` | 2 | 15 |
| CB EF | 357 | `SET 5,A` | 2 | 8 |
| CB F0 | 360 | `SET 6,B` | 2 | 8 |
| CB F1 | 361 | `SET 6,C` | 2 | 8 |
| CB F2 | 362 | `SET 6,D` | 2 | 8 |
| CB F3 | 363 | `SET 6,E` | 2 | 8 |
| CB F4 | 364 | `SET 6,H` | 2 | 8 |
| CB F5 | 365 | `SET 6,L` | 2 | 8 |
| CB F6 | 366 | `SET 6,(HL)` | 2 | 15 |
| CB F7 | 367 | `SET 6,A` | 2 | 8 |
| CB F8 | 370 | `SET 7,B` | 2 | 8 |
| CB F9 | 371 | `SET 7,C` | 2 | 8 |
| CB FA | 372 | `SET 7,D` | 2 | 8 |
| CB FB | 373 | `SET 7,E` | 2 | 8 |
| CB FC | 374 | `SET 7,H` | 2 | 8 |
| CB FD | 375 | `SET 7,L` | 2 | 8 |
| CB FE | 376 | `SET 7,(HL)` | 2 | 15 |
| CB FF | 377 | `SET 7,A` | 2 | 8 |

```panel
CB C0-FF ARE THE BIT SETS. SET WITH A BIT NUMBER AND A REGISTER SETS THAT BIT OF THE REGISTER. EACH ROW OF EIGHT SETS ONE BIT, FROM BIT 0 AT C0-C7 TO BIT 7 AT F8-FF.
```

#### CB C0-C7 {C0-C7}

```panel
C0 SET 0,B
C1 SET 0,C
C2 SET 0,D
C3 SET 0,E
C4 SET 0,H
C5 SET 0,L
C6 SET 0,(HL)
C7 SET 0,A
```

#### CB C8-CF {C8-CF}

```panel
C8 SET 1,B
C9 SET 1,C
CA SET 1,D
CB SET 1,E
CC SET 1,H
CD SET 1,L
CE SET 1,(HL)
CF SET 1,A
```

#### CB D0-D7 {D0-D7}

```panel
D0 SET 2,B
D1 SET 2,C
D2 SET 2,D
D3 SET 2,E
D4 SET 2,H
D5 SET 2,L
D6 SET 2,(HL)
D7 SET 2,A
```

#### CB D8-DF {D8-DF}

```panel
D8 SET 3,B
D9 SET 3,C
DA SET 3,D
DB SET 3,E
DC SET 3,H
DD SET 3,L
DE SET 3,(HL)
DF SET 3,A
```

#### CB E0-E7 {E0-E7}

```panel
E0 SET 4,B
E1 SET 4,C
E2 SET 4,D
E3 SET 4,E
E4 SET 4,H
E5 SET 4,L
E6 SET 4,(HL)
E7 SET 4,A
```

#### CB E8-EF {E8-EF}

```panel
E8 SET 5,B
E9 SET 5,C
EA SET 5,D
EB SET 5,E
EC SET 5,H
ED SET 5,L
EE SET 5,(HL)
EF SET 5,A
```

#### CB F0-F7 {F0-F7}

```panel
F0 SET 6,B
F1 SET 6,C
F2 SET 6,D
F3 SET 6,E
F4 SET 6,H
F5 SET 6,L
F6 SET 6,(HL)
F7 SET 6,A
```

#### CB F8-FF {F8-FF}

```panel
F8 SET 7,B
F9 SET 7,C
FA SET 7,D
FB SET 7,E
FC SET 7,H
FD SET 7,L
FE SET 7,(HL)
FF SET 7,A
```

## The ED page {ED}

Two bytes or more, `ED` then the opcode. Only two parts of the page are
documented: most of 40-7F, and the sixteen block instructions in A0-BB.

```panel
THE ED PAGE IS TWO BYTES OR MORE, ED THEN THE OPCODE. ONLY TWO PARTS OF THE PAGE ARE DOCUMENTED: MOST OF 40-7F, AND THE SIXTEEN BLOCK INSTRUCTIONS IN A0-BB.
```

### ED 40-7F {40-7F}

Two bytes or more, `ED` then the opcode: port I/O through C, 16-bit
arithmetic with carry, 16-bit loads to and from memory for every pair,
`NEG`, the interrupt returns and modes, the I and R registers, and the
decimal digit rotates. The other slots of x = 1, ED 70 and ED 71 among
them, mostly repeat these and are undocumented.

| y \ z | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| **0** | `IN B,(C)` | `OUT (C),B` | `SBC HL,BC` | `LD (nn),BC` | `NEG` | `RETN` | `IM 0` | `LD I,A` |
| **1** | `IN C,(C)` | `OUT (C),C` | `ADC HL,BC` | `LD BC,(nn)` | — | `RETI` | — | `LD R,A` |
| **2** | `IN D,(C)` | `OUT (C),D` | `SBC HL,DE` | `LD (nn),DE` | — | — | `IM 1` | `LD A,I` |
| **3** | `IN E,(C)` | `OUT (C),E` | `ADC HL,DE` | `LD DE,(nn)` | — | — | `IM 2` | `LD A,R` |
| **4** | `IN H,(C)` | `OUT (C),H` | `SBC HL,HL` | `LD (nn),HL` | — | — | — | `RRD` |
| **5** | `IN L,(C)` | `OUT (C),L` | `ADC HL,HL` | `LD HL,(nn)` | — | — | — | `RLD` |
| **6** | — | — | `SBC HL,SP` | `LD (nn),SP` | — | — | — | — |
| **7** | `IN A,(C)` | `OUT (C),A` | `ADC HL,SP` | `LD SP,(nn)` | — | — | — | — |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| ED 40 | 100 | `IN B,(C)` | 2 | 12 |
| ED 41 | 101 | `OUT (C),B` | 2 | 12 |
| ED 42 | 102 | `SBC HL,BC` | 2 | 15 |
| ED 43 | 103 | `LD (nn),BC` | 4 | 20 |
| ED 44 | 104 | `NEG` | 2 | 8 |
| ED 45 | 105 | `RETN` | 2 | 14 |
| ED 46 | 106 | `IM 0` | 2 | 8 |
| ED 47 | 107 | `LD I,A` | 2 | 9 |
| ED 48 | 110 | `IN C,(C)` | 2 | 12 |
| ED 49 | 111 | `OUT (C),C` | 2 | 12 |
| ED 4A | 112 | `ADC HL,BC` | 2 | 15 |
| ED 4B | 113 | `LD BC,(nn)` | 4 | 20 |
| ED 4D | 115 | `RETI` | 2 | 14 |
| ED 4F | 117 | `LD R,A` | 2 | 9 |
| ED 50 | 120 | `IN D,(C)` | 2 | 12 |
| ED 51 | 121 | `OUT (C),D` | 2 | 12 |
| ED 52 | 122 | `SBC HL,DE` | 2 | 15 |
| ED 53 | 123 | `LD (nn),DE` | 4 | 20 |
| ED 56 | 126 | `IM 1` | 2 | 8 |
| ED 57 | 127 | `LD A,I` | 2 | 9 |
| ED 58 | 130 | `IN E,(C)` | 2 | 12 |
| ED 59 | 131 | `OUT (C),E` | 2 | 12 |
| ED 5A | 132 | `ADC HL,DE` | 2 | 15 |
| ED 5B | 133 | `LD DE,(nn)` | 4 | 20 |
| ED 5E | 136 | `IM 2` | 2 | 8 |
| ED 5F | 137 | `LD A,R` | 2 | 9 |
| ED 60 | 140 | `IN H,(C)` | 2 | 12 |
| ED 61 | 141 | `OUT (C),H` | 2 | 12 |
| ED 62 | 142 | `SBC HL,HL` | 2 | 15 |
| ED 63 | 143 | `LD (nn),HL` (same as 22, slower) | 4 | 20 |
| ED 67 | 147 | `RRD` | 2 | 18 |
| ED 68 | 150 | `IN L,(C)` | 2 | 12 |
| ED 69 | 151 | `OUT (C),L` | 2 | 12 |
| ED 6A | 152 | `ADC HL,HL` | 2 | 15 |
| ED 6B | 153 | `LD HL,(nn)` (same as 2A, slower) | 4 | 20 |
| ED 6F | 157 | `RLD` | 2 | 18 |
| ED 72 | 162 | `SBC HL,SP` | 2 | 15 |
| ED 73 | 163 | `LD (nn),SP` | 4 | 20 |
| ED 78 | 170 | `IN A,(C)` | 2 | 12 |
| ED 79 | 171 | `OUT (C),A` | 2 | 12 |
| ED 7A | 172 | `ADC HL,SP` | 2 | 15 |
| ED 7B | 173 | `LD SP,(nn)` | 4 | 20 |

```panel
ED 40-7F HOLD PORT INPUT AND OUTPUT THROUGH C, 16 BIT ARITHMETIC WITH CARRY, 16 BIT LOADS TO AND FROM MEMORY FOR EVERY PAIR, NEG, THE INTERRUPT RETURNS AND MODES, THE I AND R REGISTERS, AND THE DECIMAL DIGIT ROTATES.
ED 63 AND ED 6B, THE LOADS FOR HL, DO THE SAME AS 22 AND 2A BUT ARE SLOWER. THE OTHER SLOTS OF ED 40-7F MOSTLY REPEAT THE LISTED ONES AND ARE UNDOCUMENTED.
```

#### ED 40-47 {40-47}

```panel
40 IN B,(C)
41 OUT (C),B
42 SBC HL,BC
43 LD (NN),BC
44 NEG
45 RETN
46 IM 0
47 LD I,A
```

#### ED 48-4F {48-4F}

```panel
48 IN C,(C)
49 OUT (C),C
4A ADC HL,BC
4B LD BC,(NN)
4D RETI
4F LD R,A
```

#### ED 50-57 {50-57}

```panel
50 IN D,(C)
51 OUT (C),D
52 SBC HL,DE
53 LD (NN),DE
56 IM 1
57 LD A,I
```

#### ED 58-5F {58-5F}

```panel
58 IN E,(C)
59 OUT (C),E
5A ADC HL,DE
5B LD DE,(NN)
5E IM 2
5F LD A,R
```

#### ED 60-67 {60-67}

```panel
60 IN H,(C)
61 OUT (C),H
62 SBC HL,HL
63 LD (NN),HL
67 RRD
```

#### ED 68-77 {68-77}

```panel
68 IN L,(C)
69 OUT (C),L
6A ADC HL,HL
6B LD HL,(NN)
6F RLD
72 SBC HL,SP
73 LD (NN),SP
```

#### ED 78-7F {78-7F}

```panel
78 IN A,(C)
79 OUT (C),A
7A ADC HL,SP
7B LD SP,(NN)
```

### ED A0-BB, block {A0-BB}

The block instructions: x = 2, y from 4 to 7, z from 0 to 3. y = 4
steps up once, 5 steps down once, 6 repeats up, 7 repeats down; z = 0
moves memory to memory, 1 compares A with memory, 2 inputs from port C
to memory, 3 outputs from memory to port C. Every other ED opcode outside
40-7F and these sixteen is undocumented.

| y \ z | 0 | 1 | 2 | 3 |
|---|---|---|---|---|
| **4** | `LDI` | `CPI` | `INI` | `OUTI` |
| **5** | `LDD` | `CPD` | `IND` | `OUTD` |
| **6** | `LDIR` | `CPIR` | `INIR` | `OTIR` |
| **7** | `LDDR` | `CPDR` | `INDR` | `OTDR` |

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| ED A0 | 240 | `LDI` | 2 | 16 |
| ED A1 | 241 | `CPI` | 2 | 16 |
| ED A2 | 242 | `INI` | 2 | 16 |
| ED A3 | 243 | `OUTI` | 2 | 16 |
| ED A8 | 250 | `LDD` | 2 | 16 |
| ED A9 | 251 | `CPD` | 2 | 16 |
| ED AA | 252 | `IND` | 2 | 16 |
| ED AB | 253 | `OUTD` | 2 | 16 |
| ED B0 | 260 | `LDIR` | 2 | 21/16 |
| ED B1 | 261 | `CPIR` | 2 | 21/16 |
| ED B2 | 262 | `INIR` | 2 | 21/16 |
| ED B3 | 263 | `OTIR` | 2 | 21/16 |
| ED B8 | 270 | `LDDR` | 2 | 21/16 |
| ED B9 | 271 | `CPDR` | 2 | 21/16 |
| ED BA | 272 | `INDR` | 2 | 21/16 |
| ED BB | 273 | `OTDR` | 2 | 21/16 |

```panel
ED A0-BB ARE THE SIXTEEN BLOCK INSTRUCTIONS. A0-A3 STEP UP ONCE AND A8-AB STEP DOWN ONCE. B0-B3 REPEAT UPWARDS AND B8-BB REPEAT DOWNWARDS.
IN EACH OF THOSE FOUR GROUPS THE OPCODES COPY MEMORY TO MEMORY, COMPARE A WITH MEMORY, INPUT FROM PORT C TO MEMORY, AND OUTPUT FROM MEMORY TO PORT C, IN THAT ORDER.
```

#### ED A0-AF {A0-AF}

```panel
A0 LDI
A1 CPI
A2 INI
A3 OUTI
A8 LDD
A9 CPD
AA IND
AB OUTD
```

#### ED B0-BF {B0-BF}

```panel
B0 LDIR
B1 CPIR
B2 INIR
B3 OTIR
B8 LDDR
B9 CPDR
BA INDR
BB OTDR
```

## DD, the IX forms {DD}

`DD` before an instruction that uses HL makes it use IX instead, and
turns `(HL)` into `(IX+d)`, with the offset byte straight after the
opcode (before any `n`: `DD 36 d n` is `LD (IX+d),n`). In an
instruction with `(IX+d)`, H and L still mean H and L: `DD 66 d` is
`LD H,(IX+d)`. Using H or L alone as the halves of IX, and the prefix
before an instruction with no HL in it, are undocumented. `EX DE,HL` and
the block instructions ignore the prefix.

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| DD 09 | 011 | `ADD IX,BC` | 2 | 15 |
| DD 19 | 031 | `ADD IX,DE` | 2 | 15 |
| DD 21 | 041 | `LD IX,nn` | 4 | 14 |
| DD 22 | 042 | `LD (nn),IX` | 4 | 20 |
| DD 23 | 043 | `INC IX` | 2 | 10 |
| DD 29 | 051 | `ADD IX,IX` | 2 | 15 |
| DD 2A | 052 | `LD IX,(nn)` | 4 | 20 |
| DD 2B | 053 | `DEC IX` | 2 | 10 |
| DD 34 | 064 | `INC (IX+d)` | 3 | 23 |
| DD 35 | 065 | `DEC (IX+d)` | 3 | 23 |
| DD 36 | 066 | `LD (IX+d),n` | 4 | 19 |
| DD 39 | 071 | `ADD IX,SP` | 2 | 15 |
| DD 46 | 106 | `LD B,(IX+d)` | 3 | 19 |
| DD 4E | 116 | `LD C,(IX+d)` | 3 | 19 |
| DD 56 | 126 | `LD D,(IX+d)` | 3 | 19 |
| DD 5E | 136 | `LD E,(IX+d)` | 3 | 19 |
| DD 66 | 146 | `LD H,(IX+d)` | 3 | 19 |
| DD 6E | 156 | `LD L,(IX+d)` | 3 | 19 |
| DD 70 | 160 | `LD (IX+d),B` | 3 | 19 |
| DD 71 | 161 | `LD (IX+d),C` | 3 | 19 |
| DD 72 | 162 | `LD (IX+d),D` | 3 | 19 |
| DD 73 | 163 | `LD (IX+d),E` | 3 | 19 |
| DD 74 | 164 | `LD (IX+d),H` | 3 | 19 |
| DD 75 | 165 | `LD (IX+d),L` | 3 | 19 |
| DD 77 | 167 | `LD (IX+d),A` | 3 | 19 |
| DD 7E | 176 | `LD A,(IX+d)` | 3 | 19 |
| DD 86 | 206 | `ADD A,(IX+d)` | 3 | 19 |
| DD 8E | 216 | `ADC A,(IX+d)` | 3 | 19 |
| DD 96 | 226 | `SUB (IX+d)` | 3 | 19 |
| DD 9E | 236 | `SBC A,(IX+d)` | 3 | 19 |
| DD A6 | 246 | `AND (IX+d)` | 3 | 19 |
| DD AE | 256 | `XOR (IX+d)` | 3 | 19 |
| DD B6 | 266 | `OR (IX+d)` | 3 | 19 |
| DD BE | 276 | `CP (IX+d)` | 3 | 19 |
| DD E1 | 341 | `POP IX` | 2 | 14 |
| DD E3 | 343 | `EX (SP),IX` | 2 | 23 |
| DD E5 | 345 | `PUSH IX` | 2 | 15 |
| DD E9 | 351 | `JP (IX)` | 2 | 8 |
| DD F9 | 371 | `LD SP,IX` | 2 | 10 |

The panel lists only these opcodes, the ones the prefix changes, a few
rows of eight to a page. To fit the display's 14 characters it writes
`ADD A,(IX+d)`, `ADC A,(IX+d)` and `SBC A,(IX+d)` without the `A,`:
`86 ADD (IX+D)`.

```panel
DD BEFORE AN INSTRUCTION THAT USES HL MAKES IT USE IX INSTEAD, AND TURNS (HL) INTO (IX+D). THE OFFSET BYTE D COMES STRAIGHT AFTER THE OPCODE, BEFORE ANY N: DD 36 D N IS LD (IX+D),N.
H AND L STILL MEAN H AND L BESIDE (IX+D): DD 66 D IS LD H,(IX+D). EX DE,HL AND THE BLOCK INSTRUCTIONS IGNORE THE PREFIX. ONLY THE OPCODES THE PREFIX CHANGES ARE LISTED, AND ADD, ADC AND SBC ARE WRITTEN WITHOUT THE A, AS IN 86 ADD (IX+D).
```

### DD 08-2F {08-2F}

```panel
09 ADD IX,BC
19 ADD IX,DE
21 LD IX,NN
22 LD (NN),IX
23 INC IX
29 ADD IX,IX
2A LD IX,(NN)
2B DEC IX
```

### DD 30-3F {30-3F}

```panel
34 INC (IX+D)
35 DEC (IX+D)
36 LD (IX+D),N
39 ADD IX,SP
```

### DD 40-6F {40-6F}

```panel
46 LD B,(IX+D)
4E LD C,(IX+D)
56 LD D,(IX+D)
5E LD E,(IX+D)
66 LD H,(IX+D)
6E LD L,(IX+D)
```

### DD 70-7F {70-7F}

```panel
70 LD (IX+D),B
71 LD (IX+D),C
72 LD (IX+D),D
73 LD (IX+D),E
74 LD (IX+D),H
75 LD (IX+D),L
77 LD (IX+D),A
7E LD A,(IX+D)
```

### DD 80-BF {80-BF}

```panel
86 ADD (IX+D)
8E ADC (IX+D)
96 SUB (IX+D)
9E SBC (IX+D)
A6 AND (IX+D)
AE XOR (IX+D)
B6 OR (IX+D)
BE CP (IX+D)
```

### DD E0-FF {E0-FF}

```panel
E1 POP IX
E3 EX (SP),IX
E5 PUSH IX
E9 JP (IX)
F9 LD SP,IX
```

## FD, the IY forms {FD}

`FD` before an instruction that uses HL makes it use IY instead, and
turns `(HL)` into `(IY+d)`, with the offset byte straight after the
opcode (before any `n`: `FD 36 d n` is `LD (IY+d),n`). In an
instruction with `(IY+d)`, H and L still mean H and L: `FD 66 d` is
`LD H,(IY+d)`. Using H or L alone as the halves of IY, and the prefix
before an instruction with no HL in it, are undocumented. `EX DE,HL` and
the block instructions ignore the prefix.

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| FD 09 | 011 | `ADD IY,BC` | 2 | 15 |
| FD 19 | 031 | `ADD IY,DE` | 2 | 15 |
| FD 21 | 041 | `LD IY,nn` | 4 | 14 |
| FD 22 | 042 | `LD (nn),IY` | 4 | 20 |
| FD 23 | 043 | `INC IY` | 2 | 10 |
| FD 29 | 051 | `ADD IY,IY` | 2 | 15 |
| FD 2A | 052 | `LD IY,(nn)` | 4 | 20 |
| FD 2B | 053 | `DEC IY` | 2 | 10 |
| FD 34 | 064 | `INC (IY+d)` | 3 | 23 |
| FD 35 | 065 | `DEC (IY+d)` | 3 | 23 |
| FD 36 | 066 | `LD (IY+d),n` | 4 | 19 |
| FD 39 | 071 | `ADD IY,SP` | 2 | 15 |
| FD 46 | 106 | `LD B,(IY+d)` | 3 | 19 |
| FD 4E | 116 | `LD C,(IY+d)` | 3 | 19 |
| FD 56 | 126 | `LD D,(IY+d)` | 3 | 19 |
| FD 5E | 136 | `LD E,(IY+d)` | 3 | 19 |
| FD 66 | 146 | `LD H,(IY+d)` | 3 | 19 |
| FD 6E | 156 | `LD L,(IY+d)` | 3 | 19 |
| FD 70 | 160 | `LD (IY+d),B` | 3 | 19 |
| FD 71 | 161 | `LD (IY+d),C` | 3 | 19 |
| FD 72 | 162 | `LD (IY+d),D` | 3 | 19 |
| FD 73 | 163 | `LD (IY+d),E` | 3 | 19 |
| FD 74 | 164 | `LD (IY+d),H` | 3 | 19 |
| FD 75 | 165 | `LD (IY+d),L` | 3 | 19 |
| FD 77 | 167 | `LD (IY+d),A` | 3 | 19 |
| FD 7E | 176 | `LD A,(IY+d)` | 3 | 19 |
| FD 86 | 206 | `ADD A,(IY+d)` | 3 | 19 |
| FD 8E | 216 | `ADC A,(IY+d)` | 3 | 19 |
| FD 96 | 226 | `SUB (IY+d)` | 3 | 19 |
| FD 9E | 236 | `SBC A,(IY+d)` | 3 | 19 |
| FD A6 | 246 | `AND (IY+d)` | 3 | 19 |
| FD AE | 256 | `XOR (IY+d)` | 3 | 19 |
| FD B6 | 266 | `OR (IY+d)` | 3 | 19 |
| FD BE | 276 | `CP (IY+d)` | 3 | 19 |
| FD E1 | 341 | `POP IY` | 2 | 14 |
| FD E3 | 343 | `EX (SP),IY` | 2 | 23 |
| FD E5 | 345 | `PUSH IY` | 2 | 15 |
| FD E9 | 351 | `JP (IY)` | 2 | 8 |
| FD F9 | 371 | `LD SP,IY` | 2 | 10 |

The panel lists only these opcodes, the ones the prefix changes, a few
rows of eight to a page. To fit the display's 14 characters it writes
`ADD A,(IY+d)`, `ADC A,(IY+d)` and `SBC A,(IY+d)` without the `A,`:
`86 ADD (IY+D)`.

```panel
FD BEFORE AN INSTRUCTION THAT USES HL MAKES IT USE IY INSTEAD, AND TURNS (HL) INTO (IY+D). THE OFFSET BYTE D COMES STRAIGHT AFTER THE OPCODE, BEFORE ANY N: FD 36 D N IS LD (IY+D),N.
H AND L STILL MEAN H AND L BESIDE (IY+D): FD 66 D IS LD H,(IY+D). EX DE,HL AND THE BLOCK INSTRUCTIONS IGNORE THE PREFIX. ONLY THE OPCODES THE PREFIX CHANGES ARE LISTED, AND ADD, ADC AND SBC ARE WRITTEN WITHOUT THE A, AS IN 86 ADD (IY+D).
```

### FD 08-2F {08-2F}

```panel
09 ADD IY,BC
19 ADD IY,DE
21 LD IY,NN
22 LD (NN),IY
23 INC IY
29 ADD IY,IY
2A LD IY,(NN)
2B DEC IY
```

### FD 30-3F {30-3F}

```panel
34 INC (IY+D)
35 DEC (IY+D)
36 LD (IY+D),N
39 ADD IY,SP
```

### FD 40-6F {40-6F}

```panel
46 LD B,(IY+D)
4E LD C,(IY+D)
56 LD D,(IY+D)
5E LD E,(IY+D)
66 LD H,(IY+D)
6E LD L,(IY+D)
```

### FD 70-7F {70-7F}

```panel
70 LD (IY+D),B
71 LD (IY+D),C
72 LD (IY+D),D
73 LD (IY+D),E
74 LD (IY+D),H
75 LD (IY+D),L
77 LD (IY+D),A
7E LD A,(IY+D)
```

### FD 80-BF {80-BF}

```panel
86 ADD (IY+D)
8E ADC (IY+D)
96 SUB (IY+D)
9E SBC (IY+D)
A6 AND (IY+D)
AE XOR (IY+D)
B6 OR (IY+D)
BE CP (IY+D)
```

### FD E0-FF {E0-FF}

```panel
E1 POP IY
E3 EX (SP),IY
E5 PUSH IY
E9 JP (IY)
F9 LD SP,IY
```

## DD CB, IX bit operations {DD CB}

Four bytes, and the offset comes before the opcode: `DD CB d op`. So
`BIT 0,(IX+5)` is `DD CB 05 46`. Only the forms with z = 6 are
documented. In the others, undocumented, a rotate, RES or SET also copies
the result into register z; a BIT acts as its z = 6 form.

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| DD CB d 06 | 006 | `RLC (IX+d)` | 4 | 23 |
| DD CB d 0E | 016 | `RRC (IX+d)` | 4 | 23 |
| DD CB d 16 | 026 | `RL (IX+d)` | 4 | 23 |
| DD CB d 1E | 036 | `RR (IX+d)` | 4 | 23 |
| DD CB d 26 | 046 | `SLA (IX+d)` | 4 | 23 |
| DD CB d 2E | 056 | `SRA (IX+d)` | 4 | 23 |
| DD CB d 3E | 076 | `SRL (IX+d)` | 4 | 23 |
| DD CB d 46 | 106 | `BIT 0,(IX+d)` | 4 | 20 |
| DD CB d 4E | 116 | `BIT 1,(IX+d)` | 4 | 20 |
| DD CB d 56 | 126 | `BIT 2,(IX+d)` | 4 | 20 |
| DD CB d 5E | 136 | `BIT 3,(IX+d)` | 4 | 20 |
| DD CB d 66 | 146 | `BIT 4,(IX+d)` | 4 | 20 |
| DD CB d 6E | 156 | `BIT 5,(IX+d)` | 4 | 20 |
| DD CB d 76 | 166 | `BIT 6,(IX+d)` | 4 | 20 |
| DD CB d 7E | 176 | `BIT 7,(IX+d)` | 4 | 20 |
| DD CB d 86 | 206 | `RES 0,(IX+d)` | 4 | 23 |
| DD CB d 8E | 216 | `RES 1,(IX+d)` | 4 | 23 |
| DD CB d 96 | 226 | `RES 2,(IX+d)` | 4 | 23 |
| DD CB d 9E | 236 | `RES 3,(IX+d)` | 4 | 23 |
| DD CB d A6 | 246 | `RES 4,(IX+d)` | 4 | 23 |
| DD CB d AE | 256 | `RES 5,(IX+d)` | 4 | 23 |
| DD CB d B6 | 266 | `RES 6,(IX+d)` | 4 | 23 |
| DD CB d BE | 276 | `RES 7,(IX+d)` | 4 | 23 |
| DD CB d C6 | 306 | `SET 0,(IX+d)` | 4 | 23 |
| DD CB d CE | 316 | `SET 1,(IX+d)` | 4 | 23 |
| DD CB d D6 | 326 | `SET 2,(IX+d)` | 4 | 23 |
| DD CB d DE | 336 | `SET 3,(IX+d)` | 4 | 23 |
| DD CB d E6 | 346 | `SET 4,(IX+d)` | 4 | 23 |
| DD CB d EE | 356 | `SET 5,(IX+d)` | 4 | 23 |
| DD CB d F6 | 366 | `SET 6,(IX+d)` | 4 | 23 |
| DD CB d FE | 376 | `SET 7,(IX+d)` | 4 | 23 |

On the panel the operand, always `(IX+d)`, is left off each line.

```panel
DD CB OPCODES ARE FOUR BYTES, AND THE OFFSET COMES BEFORE THE OPCODE: DD CB, THEN D, THEN THE OPCODE. SO BIT 0,(IX+5) IS DD CB 05 46.
EVERY ROW ACTS ON (IX+D), SO THE OPERAND IS LEFT OFF: 06 RLC IS RLC (IX+D). ONLY THESE FORMS ARE DOCUMENTED.
```

### DD CB 00-3F {00-3F}

```panel
06 RLC
0E RRC
16 RL
1E RR
26 SLA
2E SRA
3E SRL
```

### DD CB 40-7F {40-7F}

```panel
46 BIT 0
4E BIT 1
56 BIT 2
5E BIT 3
66 BIT 4
6E BIT 5
76 BIT 6
7E BIT 7
```

### DD CB 80-BF {80-BF}

```panel
86 RES 0
8E RES 1
96 RES 2
9E RES 3
A6 RES 4
AE RES 5
B6 RES 6
BE RES 7
```

### DD CB C0-FF {C0-FF}

```panel
C6 SET 0
CE SET 1
D6 SET 2
DE SET 3
E6 SET 4
EE SET 5
F6 SET 6
FE SET 7
```

## FD CB, IY bit operations {FD CB}

Four bytes, and the offset comes before the opcode: `FD CB d op`. So
`BIT 0,(IY+5)` is `FD CB 05 46`. Only the forms with z = 6 are
documented. In the others, undocumented, a rotate, RES or SET also copies
the result into register z; a BIT acts as its z = 6 form.

| Opcode | Octal | Instruction | Bytes | T-states |
|---|---|---|---|---|
| FD CB d 06 | 006 | `RLC (IY+d)` | 4 | 23 |
| FD CB d 0E | 016 | `RRC (IY+d)` | 4 | 23 |
| FD CB d 16 | 026 | `RL (IY+d)` | 4 | 23 |
| FD CB d 1E | 036 | `RR (IY+d)` | 4 | 23 |
| FD CB d 26 | 046 | `SLA (IY+d)` | 4 | 23 |
| FD CB d 2E | 056 | `SRA (IY+d)` | 4 | 23 |
| FD CB d 3E | 076 | `SRL (IY+d)` | 4 | 23 |
| FD CB d 46 | 106 | `BIT 0,(IY+d)` | 4 | 20 |
| FD CB d 4E | 116 | `BIT 1,(IY+d)` | 4 | 20 |
| FD CB d 56 | 126 | `BIT 2,(IY+d)` | 4 | 20 |
| FD CB d 5E | 136 | `BIT 3,(IY+d)` | 4 | 20 |
| FD CB d 66 | 146 | `BIT 4,(IY+d)` | 4 | 20 |
| FD CB d 6E | 156 | `BIT 5,(IY+d)` | 4 | 20 |
| FD CB d 76 | 166 | `BIT 6,(IY+d)` | 4 | 20 |
| FD CB d 7E | 176 | `BIT 7,(IY+d)` | 4 | 20 |
| FD CB d 86 | 206 | `RES 0,(IY+d)` | 4 | 23 |
| FD CB d 8E | 216 | `RES 1,(IY+d)` | 4 | 23 |
| FD CB d 96 | 226 | `RES 2,(IY+d)` | 4 | 23 |
| FD CB d 9E | 236 | `RES 3,(IY+d)` | 4 | 23 |
| FD CB d A6 | 246 | `RES 4,(IY+d)` | 4 | 23 |
| FD CB d AE | 256 | `RES 5,(IY+d)` | 4 | 23 |
| FD CB d B6 | 266 | `RES 6,(IY+d)` | 4 | 23 |
| FD CB d BE | 276 | `RES 7,(IY+d)` | 4 | 23 |
| FD CB d C6 | 306 | `SET 0,(IY+d)` | 4 | 23 |
| FD CB d CE | 316 | `SET 1,(IY+d)` | 4 | 23 |
| FD CB d D6 | 326 | `SET 2,(IY+d)` | 4 | 23 |
| FD CB d DE | 336 | `SET 3,(IY+d)` | 4 | 23 |
| FD CB d E6 | 346 | `SET 4,(IY+d)` | 4 | 23 |
| FD CB d EE | 356 | `SET 5,(IY+d)` | 4 | 23 |
| FD CB d F6 | 366 | `SET 6,(IY+d)` | 4 | 23 |
| FD CB d FE | 376 | `SET 7,(IY+d)` | 4 | 23 |

On the panel the operand, always `(IY+d)`, is left off each line.

```panel
FD CB OPCODES ARE FOUR BYTES, AND THE OFFSET COMES BEFORE THE OPCODE: FD CB, THEN D, THEN THE OPCODE. SO BIT 0,(IY+5) IS FD CB 05 46.
EVERY ROW ACTS ON (IY+D), SO THE OPERAND IS LEFT OFF: 06 RLC IS RLC (IY+D). ONLY THESE FORMS ARE DOCUMENTED.
```

### FD CB 00-3F {00-3F}

```panel
06 RLC
0E RRC
16 RL
1E RR
26 SLA
2E SRA
3E SRL
```

### FD CB 40-7F {40-7F}

```panel
46 BIT 0
4E BIT 1
56 BIT 2
5E BIT 3
66 BIT 4
6E BIT 5
76 BIT 6
7E BIT 7
```

### FD CB 80-BF {80-BF}

```panel
86 RES 0
8E RES 1
96 RES 2
9E RES 3
A6 RES 4
AE RES 5
B6 RES 6
BE RES 7
```

### FD CB C0-FF {C0-FF}

```panel
C6 SET 0
CE SET 1
D6 SET 2
DE SET 3
E6 SET 4
EE SET 5
F6 SET 6
FE SET 7
```
