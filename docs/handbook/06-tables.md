<!-- The parts between "begin tables.awk" and "end tables.awk" markers are
     made by tools/src/hlp/tables.awk, the font from the firmware source.
     Edit the script for those; the rest of this file is written by hand. -->

# Tables {TABLES}

Reference tables to keep beside the keypad: the ASCII codes, notes on
number bases, and the seven-segment font the firmware draws characters
with. The calculator converts between bases, so there are no conversion
tables here. The opcode lists
are in the OPS domain (`07-opcodes.md`).

Numbers next to addresses, bytes and opcodes are hex throughout, as they
are on the panel. In prose a trailing `h` marks a hex number where it
could be read as decimal.

```panel
THESE ARE REFERENCE TABLES TO KEEP BESIDE THE KEYPAD. ALL NUMBERS IN THEM ARE IN HEX, AS THEY ARE ON THE PANEL.
THE CALCULATOR CONVERTS BETWEEN NUMBER BASES, SO NO CONVERSION TABLES ARE HERE. THE OPCODE LISTS ARE IN THE OPS DOMAIN.
```

## ASCII {ASCII}

ASCII is a 7-bit code: 128 values, 00 to 7F. The first 32 and the last
one are control codes; the rest print. The firmware and CP/M read and
write ASCII on the serial console, and the panel draws the printing
characters with its own font (see Seven-segment font below).

```panel
ASCII IS A 7 BIT CODE OF 128 VALUES, 00 TO 7F. THE FIRST 32, 00-1F, AND THE LAST ONE, 7F, ARE CONTROL CODES. THE REST, 20-7E, PRINT.
THE ROM AND CP/M READ AND WRITE ASCII ON THE SERIAL CONSOLE, AND THE PANEL DRAWS THE PRINTING CHARACTERS IN ITS OWN FONT.
```

### Ranges {RANGES}

| Codes | Hold |
|---|---|
| 00-1F | control codes |
| 20 | space |
| 21-2F | punctuation `! " # $ % & ' ( ) * + , - . /` |
| 30-39 | the digits 0-9 |
| 3A-40 | punctuation `: ; < = > ? @` |
| 41-5A | the capitals A-Z |
| 5B-60 | punctuation ``[ \ ] ^ _ ` `` |
| 61-7A | the small letters a-z |
| 7B-7E | punctuation `{ \| } ~` |
| 7F | DEL |

The layout makes some arithmetic easy:

- A digit's value is its code minus 30h: `SUB '0'` turns `'7'` (37h)
  into 7. For the hex letters, `'A'` (41h) minus 37h is 0Ah.
- A small letter is its capital plus 20h; the two cases differ only in
  bit 5. `AND 5Fh` makes a letter a capital and `OR 20h` makes it small,
  but only for letters: `AND 5Fh` turns `'1'` (31h) into 11h. The
  firmware upper-cases serial input this way (ASM 3333).
- A control code is the letter key with Ctrl held, which clears bits 5
  and 6: Ctrl-C is `'C'` (43h) `AND 1Fh` = 03. The tables below write
  this `^C`. DEL is written `^?`.
- Bit 7 is not part of ASCII. Serial input can arrive with it set; the
  CP/M console clears it (GO 579).

```panel
A DIGIT'S VALUE IS ITS CODE LESS 30: SUB 30 TURNS THE CODE 37 INTO 7. FOR THE HEX LETTERS TAKE OFF 37, SO 41, THE CAPITAL A, GIVES 0A.
A SMALL LETTER IS ITS CAPITAL PLUS 20, SO THE TWO CASES DIFFER ONLY IN BIT 5. THE INSTRUCTION AND 5F MAKES A LETTER A CAPITAL AND OR 20 MAKES IT SMALL, BUT ONLY FOR LETTERS: AND 5F TURNS 31, THE DIGIT 1, INTO 11. THE ROM CAPITALISES SERIAL INPUT THIS WAY.
A CONTROL CODE IS THE LETTER WITH CTRL HELD, WHICH CLEARS BITS 5 AND 6. CTRL-C IS 43, THE CAPITAL C, AND 1F, WHICH IS 03. THE TABLES WRITE THIS ^C, AND WRITE DEL AS ^?.
BIT 7 IS NOT PART OF ASCII. SERIAL INPUT CAN ARRIVE WITH IT SET, AND THE CP/M CONSOLE CLEARS IT.
20 SPACE
30-39 0-9
41-5A CAPITAL A-Z
61-7A SMALL A-Z
```

### Codes the card uses {USED}

Most control codes mean nothing to this card. These do:

```panel
MOST CONTROL CODES MEAN NOTHING TO THIS CARD. THE PAGES UNDER THIS ONE LIST THE CODES THAT THE ROM AND CP/M DO ACT ON, WITH WHAT EACH IS USED FOR.
```

#### XMODEM {XMODEM}

The codes of an XMODEM transfer:

| Code | Name | Used for |
|---|---|---|
| 01 | SOH | starts each XMODEM block (ASM 2231) |
| 04 | EOT | ends an XMODEM transfer (ASM 2232) |
| 06 | ACK | XMODEM: block received (ASM 2233) |
| 11, 13 | DC1, DC3 | XON and XOFF, named for XMODEM (ASM 2235-2236) |
| 15 | NAK | XMODEM: send that block again (ASM 2237) |
| 18 | CAN | XMODEM: cancel (ASM 2239) |

```panel
XMODEM TRANSFERS USE THESE CONTROL CODES. 11 AND 13, XON AND XOFF, ARE NAMED IN THE ROM SOURCE FOR XMODEM.
01 SOH BLOCK START
04 EOT TRANSFER END
06 ACK RECEIVED
11 DC1 XON
13 DC3 XOFF
15 NAK SEND AGAIN
18 CAN CANCEL
```

#### Strings, lines and the display {LINES}

The codes that end a string or a line, and the two the LED display acts
on:

| Code | Name | Used for |
|---|---|---|
| 00 | NUL | ends a string in the firmware, `EOS` (ASM 209) |
| 0A | LF | line feed, `LF` (ASM 208) |
| 0C | FF | sent to the LED display, clears it (ASM 3422-3430) |
| 0D | CR | carriage return, `CR` (ASM 207); sent to the LED display, returns to the left digit (ASM 3432-3434) |

The firmware ends a line with CR then LF (ASM 2105-2106).

```panel
A STRING IN THE ROM ENDS WITH 00, WHICH THE SOURCE CALLS EOS. THE ROM ENDS A LINE WITH CR THEN LF, 0D THEN 0A.
THE LED DISPLAY ACTS ON TWO CODES SENT TO IT. 0C, FF, CLEARS IT, AND 0D, CR, RETURNS TO THE LEFT DIGIT.
00 NUL STRING END
0A LF LINE FEED
0C FF LED CLEAR
0D CR RETURN
```

#### Monitor and CP/M {REST}

The codes the monitor and CP/M give a meaning to:

| Code | Name | Used for |
|---|---|---|
| 03 | ETX, `^C` | break: a `^C` left unread at the head of the serial input queue is counted down by the timer interrupt and, still there after ten checks, breaks into the monitor (ASM 4285-4294) |
| 1A | SUB, `^Z` | CP/M: marks the end of a text file |
| 1B | ESC | leaves the monitor's loop-back test (ASM 1316) and continuous memory dump (ASM 1387-1389) |
| 24 | `$` | CP/M: ends the string BDOS function 9 prints |
| 3A | `:` | starts each Intel HEX record the monitor loads (ASM 5441) |
| 7F | DEL | rubout; the CP/M console reads it but never prints it (GO 579-582, 598) |

```panel
BREAK IS 03, CTRL-C. A ^C LEFT UNREAD AT THE HEAD OF THE SERIAL INPUT QUEUE IS COUNTED DOWN BY THE TIMER INTERRUPT AND, IF IT IS STILL THERE AFTER TEN CHECKS, BREAKS INTO THE MONITOR.
ESC, 1B, LEAVES THE MONITOR'S LOOP-BACK TEST AND ITS CONTINUOUS MEMORY DUMP. IN CP/M 1A ENDS A TEXT FILE AND 24 ENDS THE STRING THAT BDOS FUNCTION 9 PRINTS. THE CP/M CONSOLE READS DEL, 7F, BUT NEVER PRINTS IT.
03 ^C BREAK
1A ^Z TEXT FILE END
1B ESC LEAVE
24 $ BDOS 9 STRING END
3A : INTEL HEX RECORD
7F DEL RUBOUT
```

<!-- begin tables.awk ascii -->

### Control codes 00-1F {00-1F}

The first 32 codes are the control codes. Key is the key to press with
Ctrl held.

```panel
CODES 00-1F, THE FIRST 32, ARE THE CONTROL CODES. EACH ROW IS THE CODE, ITS NAME, THEN THE KEY TO PRESS WITH CTRL HELD, SO 0D CR ^M IS CARRIAGE RETURN, TYPED AS CTRL AND M.
```

#### Codes 00-07 {00-07}

| Hex | Dec | Binary | Name | Key | Meaning |
|---|---|---|---|---|---|
| 00 | 0 | 0000000 | NUL | `^@` | null, the firmware's end of string |
| 01 | 1 | 0000001 | SOH | `^A` | start of heading; starts an XMODEM block |
| 02 | 2 | 0000010 | STX | `^B` | start of text |
| 03 | 3 | 0000011 | ETX | `^C` | end of text; Ctrl-C, break |
| 04 | 4 | 0000100 | EOT | `^D` | end of transmission; ends an XMODEM transfer |
| 05 | 5 | 0000101 | ENQ | `^E` | enquiry |
| 06 | 6 | 0000110 | ACK | `^F` | acknowledge; XMODEM block received |
| 07 | 7 | 0000111 | BEL | `^G` | bell |

```panel
00 NUL ^@
01 SOH ^A
02 STX ^B
03 ETX ^C
04 EOT ^D
05 ENQ ^E
06 ACK ^F
07 BEL ^G
```

#### Codes 08-0F {08-0F}

| Hex | Dec | Binary | Name | Key | Meaning |
|---|---|---|---|---|---|
| 08 | 8 | 0001000 | BS | `^H` | backspace |
| 09 | 9 | 0001001 | HT | `^I` | horizontal tab |
| 0A | 10 | 0001010 | LF | `^J` | line feed |
| 0B | 11 | 0001011 | VT | `^K` | vertical tab |
| 0C | 12 | 0001100 | FF | `^L` | form feed, new page; clears the LED line |
| 0D | 13 | 0001101 | CR | `^M` | carriage return |
| 0E | 14 | 0001110 | SO | `^N` | shift out |
| 0F | 15 | 0001111 | SI | `^O` | shift in |

```panel
08 BS ^H
09 HT ^I
0A LF ^J
0B VT ^K
0C FF ^L
0D CR ^M
0E SO ^N
0F SI ^O
```

#### Codes 10-17 {10-17}

| Hex | Dec | Binary | Name | Key | Meaning |
|---|---|---|---|---|---|
| 10 | 16 | 0010000 | DLE | `^P` | data link escape |
| 11 | 17 | 0010001 | DC1 | `^Q` | device control 1, XON: resume sending |
| 12 | 18 | 0010010 | DC2 | `^R` | device control 2 |
| 13 | 19 | 0010011 | DC3 | `^S` | device control 3, XOFF: pause sending |
| 14 | 20 | 0010100 | DC4 | `^T` | device control 4 |
| 15 | 21 | 0010101 | NAK | `^U` | negative acknowledge; XMODEM resend |
| 16 | 22 | 0010110 | SYN | `^V` | synchronous idle |
| 17 | 23 | 0010111 | ETB | `^W` | end of transmission block |

```panel
10 DLE ^P
11 DC1 ^Q
12 DC2 ^R
13 DC3 ^S
14 DC4 ^T
15 NAK ^U
16 SYN ^V
17 ETB ^W
```

#### Codes 18-1F {18-1F}

| Hex | Dec | Binary | Name | Key | Meaning |
|---|---|---|---|---|---|
| 18 | 24 | 0011000 | CAN | `^X` | cancel; aborts XMODEM |
| 19 | 25 | 0011001 | EM | `^Y` | end of medium |
| 1A | 26 | 0011010 | SUB | `^Z` | substitute; Ctrl-Z, CP/M's end of a text file |
| 1B | 27 | 0011011 | ESC | `^[` | escape; leaves monitor commands |
| 1C | 28 | 0011100 | FS | `^\` | file separator |
| 1D | 29 | 0011101 | GS | `^]` | group separator |
| 1E | 30 | 0011110 | RS | `^^` | record separator |
| 1F | 31 | 0011111 | US | `^_` | unit separator |

```panel
18 CAN ^X
19 EM ^Y
1A SUB ^Z
1B ESC ^[
1C FS ^\
1D GS ^]
1E RS ^^
1F US ^_
```

### Codes 20-3F {20-3F}

Space, punctuation and the digits.

```panel
CODES 20-3F ARE THE SPACE, PUNCTUATION AND THE DIGITS. THE SPACE IS 20 AND THE DIGITS 0 TO 9 ARE 30-39.
```

#### Codes 20-27 {20-27}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 20 | 32 | 0100000 | space |
| 21 | 33 | 0100001 | `!` |
| 22 | 34 | 0100010 | `"` |
| 23 | 35 | 0100011 | `#` |
| 24 | 36 | 0100100 | `$` |
| 25 | 37 | 0100101 | `%` |
| 26 | 38 | 0100110 | `&` |
| 27 | 39 | 0100111 | `'` |

```panel
20 SPACE
21 !
22 "
23 #
24 $
25 %
26 &
27 '
```

#### Codes 28-2F {28-2F}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 28 | 40 | 0101000 | `(` |
| 29 | 41 | 0101001 | `)` |
| 2A | 42 | 0101010 | `*` |
| 2B | 43 | 0101011 | `+` |
| 2C | 44 | 0101100 | `,` |
| 2D | 45 | 0101101 | `-` |
| 2E | 46 | 0101110 | `.` |
| 2F | 47 | 0101111 | `/` |

```panel
28 (
29 )
2A *
2B +
2C ,
2D -
2E .
2F /
```

#### Codes 30-37 {30-37}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 30 | 48 | 0110000 | `0` |
| 31 | 49 | 0110001 | `1` |
| 32 | 50 | 0110010 | `2` |
| 33 | 51 | 0110011 | `3` |
| 34 | 52 | 0110100 | `4` |
| 35 | 53 | 0110101 | `5` |
| 36 | 54 | 0110110 | `6` |
| 37 | 55 | 0110111 | `7` |

```panel
30 0
31 1
32 2
33 3
34 4
35 5
36 6
37 7
```

#### Codes 38-3F {38-3F}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 38 | 56 | 0111000 | `8` |
| 39 | 57 | 0111001 | `9` |
| 3A | 58 | 0111010 | `:` |
| 3B | 59 | 0111011 | `;` |
| 3C | 60 | 0111100 | `<` |
| 3D | 61 | 0111101 | `=` |
| 3E | 62 | 0111110 | `>` |
| 3F | 63 | 0111111 | `?` |

```panel
38 8
39 9
3A :
3B ;
3C <
3D =
3E >
3F ?
```

### Codes 40-5F {40-5F}

The capitals, with `@` before them and punctuation after.

```panel
CODES 40-5F ARE THE CAPITALS, A TO Z AT 41-5A, WITH @ BEFORE THEM AND PUNCTUATION AFTER.
```

#### Codes 40-47 {40-47}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 40 | 64 | 1000000 | `@` |
| 41 | 65 | 1000001 | `A` |
| 42 | 66 | 1000010 | `B` |
| 43 | 67 | 1000011 | `C` |
| 44 | 68 | 1000100 | `D` |
| 45 | 69 | 1000101 | `E` |
| 46 | 70 | 1000110 | `F` |
| 47 | 71 | 1000111 | `G` |

```panel
40 @
41 A
42 B
43 C
44 D
45 E
46 F
47 G
```

#### Codes 48-4F {48-4F}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 48 | 72 | 1001000 | `H` |
| 49 | 73 | 1001001 | `I` |
| 4A | 74 | 1001010 | `J` |
| 4B | 75 | 1001011 | `K` |
| 4C | 76 | 1001100 | `L` |
| 4D | 77 | 1001101 | `M` |
| 4E | 78 | 1001110 | `N` |
| 4F | 79 | 1001111 | `O` |

```panel
48 H
49 I
4A J
4B K
4C L
4D M
4E N
4F O
```

#### Codes 50-57 {50-57}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 50 | 80 | 1010000 | `P` |
| 51 | 81 | 1010001 | `Q` |
| 52 | 82 | 1010010 | `R` |
| 53 | 83 | 1010011 | `S` |
| 54 | 84 | 1010100 | `T` |
| 55 | 85 | 1010101 | `U` |
| 56 | 86 | 1010110 | `V` |
| 57 | 87 | 1010111 | `W` |

```panel
50 P
51 Q
52 R
53 S
54 T
55 U
56 V
57 W
```

#### Codes 58-5F {58-5F}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 58 | 88 | 1011000 | `X` |
| 59 | 89 | 1011001 | `Y` |
| 5A | 90 | 1011010 | `Z` |
| 5B | 91 | 1011011 | `[` |
| 5C | 92 | 1011100 | `\` |
| 5D | 93 | 1011101 | `]` |
| 5E | 94 | 1011110 | `^` |
| 5F | 95 | 1011111 | `_` |

```panel
58 X
59 Y
5A Z
5B [
5C \
5D ]
5E ^
5F _
```

### Codes 60-7F {60-7F}

The small letters, with `` ` `` before them and punctuation and DEL
after.

```panel
CODES 60-7F ARE THE SMALL LETTERS, AT 61-7A, WITH ` BEFORE THEM AND PUNCTUATION AND DEL AFTER. DEL IS 7F.
```

#### Codes 60-67 {60-67}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 60 | 96 | 1100000 | `` ` `` |
| 61 | 97 | 1100001 | `a` |
| 62 | 98 | 1100010 | `b` |
| 63 | 99 | 1100011 | `c` |
| 64 | 100 | 1100100 | `d` |
| 65 | 101 | 1100101 | `e` |
| 66 | 102 | 1100110 | `f` |
| 67 | 103 | 1100111 | `g` |

```panel
60 `
61 a
62 b
63 c
64 d
65 e
66 f
67 g
```

#### Codes 68-6F {68-6F}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 68 | 104 | 1101000 | `h` |
| 69 | 105 | 1101001 | `i` |
| 6A | 106 | 1101010 | `j` |
| 6B | 107 | 1101011 | `k` |
| 6C | 108 | 1101100 | `l` |
| 6D | 109 | 1101101 | `m` |
| 6E | 110 | 1101110 | `n` |
| 6F | 111 | 1101111 | `o` |

```panel
68 h
69 i
6A j
6B k
6C l
6D m
6E n
6F o
```

#### Codes 70-77 {70-77}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 70 | 112 | 1110000 | `p` |
| 71 | 113 | 1110001 | `q` |
| 72 | 114 | 1110010 | `r` |
| 73 | 115 | 1110011 | `s` |
| 74 | 116 | 1110100 | `t` |
| 75 | 117 | 1110101 | `u` |
| 76 | 118 | 1110110 | `v` |
| 77 | 119 | 1110111 | `w` |

```panel
70 p
71 q
72 r
73 s
74 t
75 u
76 v
77 w
```

#### Codes 78-7F {78-7F}

| Hex | Dec | Binary | Char |
|---|---|---|---|
| 78 | 120 | 1111000 | `x` |
| 79 | 121 | 1111001 | `y` |
| 7A | 122 | 1111010 | `z` |
| 7B | 123 | 1111011 | `{` |
| 7C | 124 | 1111100 | `\|` |
| 7D | 125 | 1111101 | `}` |
| 7E | 126 | 1111110 | `~` |
| 7F | 127 | 1111111 | DEL, delete (rubout), `^?` |

```panel
78 x
79 y
7A z
7B {
7C |
7D }
7E ~
7F DEL ^?
```

<!-- end tables.awk ascii -->

## Number bases {BASES}

The Z80 counts in binary; people read it in hex, four bits to a digit;
and most of the world outside the card counts in decimal. These pages
give the round numbers and the rules; the calculator does the
conversions.

```panel
THE Z80 COUNTS IN BINARY, PEOPLE READ IT IN HEX, FOUR BITS TO A DIGIT, AND MOST OF THE WORLD OUTSIDE THE CARD COUNTS IN DECIMAL. THESE PAGES HOLD THE ROUND NUMBERS AND THE RULES. THE CALCULATOR DOES THE CONVERSIONS.
```

### Round numbers {ROUND}

Round hex numbers are round sizes in K, where 1K is 400h, 1024 bytes:

| Hex | Decimal | Size | On this card |
|---|---|---|---|
| 80 | 128 | | a CP/M record |
| 100 | 256 | | a page: the high byte of an address picks it |
| 400 | 1024 | 1K | |
| 1000 | 4096 | 4K | |
| 2000 | 8192 | 8K | |
| 4000 | 16384 | 16K | |
| 8000 | 32768 | 32K | the line between the EPROM or a RAM bank below and the fixed RAM above (ASM 214-215) |
| 10000 | 65536 | 64K | the whole address space |
| 80000 | 524288 | 512K | the most RAM the SIO board holds (ASM 70): 16 banks of 32K, picked by 4 bits (ASM 309-314) |

One less than a round number is all ones: 7FFF is 32767, the top of the
low half; FFFF is 65535, the last address.

```panel
ROUND HEX NUMBERS ARE ROUND SIZES IN K, WHERE 1K IS 400, OR 1024 BYTES. ONE LESS THAN A ROUND NUMBER IS ALL ONES: 7FFF IS 32767, THE TOP OF THE LOW HALF, AND FFFF IS 65535, THE LAST ADDRESS.
ON THIS CARD 80, OR 128 BYTES, IS A CP/M RECORD, AND 100, OR 256 BYTES, IS A PAGE, PICKED BY THE HIGH BYTE OF AN ADDRESS. 8000 IS THE LINE BETWEEN THE EPROM OR A RAM BANK BELOW AND THE FIXED RAM ABOVE. 80000, OR 512K, IS THE MOST RAM THE SIO BOARD HOLDS, AS 16 BANKS OF 32K.
400 1K 1024
1000 4K 4096
2000 8K 8192
4000 16K 16384
8000 32K 32768
10000 64K 65536
```

### Signed bytes {SIGNED}

A byte read as signed uses two's complement: 00-7F are 0 to 127, and
80-FF are -128 to -1, the unsigned value less 256. Bit 7 is the sign,
and the S flag copies it after arithmetic. The same ADD and SUB work for
both readings; only the flags you test differ (C for unsigned, S and P/V
for signed).

To negate a value, invert every bit and add one: `CPL` then `INC A`, or
`NEG`, which does both. -1 is FF, -2 is FE, -16 is F0, -128 is 80. 80
has no positive partner in a byte: negating it gives 80 again.

```panel
A SIGNED BYTE USES TWO'S COMPLEMENT. 00-7F ARE 0 TO 127, AND 80-FF ARE -128 TO -1, THE UNSIGNED NUMBER LESS 256. BIT 7 IS THE SIGN, AND THE S FLAG COPIES IT AFTER ARITHMETIC.
ADD AND SUB ARE THE SAME FOR BOTH READINGS. ONLY THE FLAGS TO TEST DIFFER: C FOR UNSIGNED, S AND P/V FOR SIGNED.
TO NEGATE A BYTE, INVERT EVERY BIT AND ADD ONE: CPL THEN INC A, OR NEG, WHICH DOES BOTH. 80 HAS NO POSITIVE PARTNER IN A BYTE, SO NEGATING IT GIVES 80 AGAIN.
7F 127
80 -128
F0 -16
FE -2
FF -1
```

### Sixteen bits {16 BIT}

The Z80 stores a 16-bit value low byte first: `LD (8000h),HL` puts L at
8000 and H at 8001, and the word 1234h sits in memory as `34 12`. The
same order holds for the operand of every instruction with `nn`.

Read as signed, 0000-7FFF are 0 to 32767 and 8000-FFFF are -32768 to
-1. To widen a signed byte in A to HL, copy bit 7 into every bit of H:

```
LD L,A
RLA        ; bit 7 into carry
SBC A,A    ; 00 if it was 0, FF if it was 1
LD H,A
```

```panel
A 16 BIT NUMBER IS STORED LOW BYTE FIRST. LD (8000),HL PUTS L AT 8000 AND H AT 8001, AND 1234 SITS IN MEMORY AS 34 12. THE NN OF EVERY INSTRUCTION IS IN THE SAME ORDER.
READ AS SIGNED, 0000-7FFF ARE 0 TO 32767 AND 8000-FFFF ARE -32768 TO -1.
TO WIDEN A SIGNED BYTE IN A TO HL, COPY BIT 7 INTO EVERY BIT OF H: LD L,A THEN RLA THEN SBC A,A THEN LD H,A. RLA PUTS BIT 7 IN CARRY, AND SBC A,A THEN LEAVES 00 IF IT WAS 0 OR FF IF IT WAS 1.
7FFF 32767
8000 -32768
FFFF -1
```

### Relative jumps {JR}

`JR` and `DJNZ` carry a signed byte, e, counted from the address of the
next instruction, which is the jump's own address plus 2:

    e = target - (address of JR + 2)

So e reaches from -126 to +129 bytes from the `JR` itself. `18 FE` jumps
to itself; `18 00` goes on to the next instruction. To jump backwards by
n bytes from the `JR`, e is 100h - n - 2: back 10h bytes is `18 EE`.

```panel
JR AND DJNZ CARRY A SIGNED BYTE E, COUNTED FROM THE ADDRESS OF THE NEXT INSTRUCTION, WHICH IS THE JUMP'S OWN ADDRESS PLUS 2. SO E IS THE TARGET LESS THE ADDRESS OF THE JR, LESS 2.
E REACHES FROM 126 BYTES BEFORE THE JR ITSELF TO 129 BYTES AFTER IT. 18 FE JUMPS TO ITSELF, AND 18 00 GOES ON TO THE NEXT INSTRUCTION.
TO JUMP BACK N BYTES FROM THE JR, E IS 100 LESS N LESS 2, IN HEX. BACK 10 BYTES IS 18 EE.
00 NEXT INSTRUCTION
7F AHEAD 129
80 BACK 126
FE ITSELF
```

### BCD {BCD}

Binary-coded decimal keeps one decimal digit, 0 to 9, in each nibble, so
a byte holds 00 to 99 and reads the same in hex as in decimal: 42 is
42h. Nibble values A to F are not BCD.

Add or subtract two BCD bytes with the ordinary instructions, then
`DAA` to correct A back to BCD; the carry out is the hundreds digit.
`DAA` needs the H and N flags the add or subtract left, so it goes
straight after. `RLD` and `RRD` move single digits between A and (HL).

To turn a BCD byte into binary, multiply the high digit by ten and add
the low: 42h is 4 x 10 + 2 = 42 = 2Ah.

```panel
BCD, BINARY CODED DECIMAL, HOLDS ONE DECIMAL DIGIT, 0 TO 9, IN EACH NIBBLE. A BYTE HOLDS 00 TO 99 AND READS THE SAME IN HEX AS IN DECIMAL. NIBBLES A TO F ARE NOT BCD.
ADD OR SUBTRACT TWO BCD BYTES WITH THE ORDINARY INSTRUCTIONS, THEN USE DAA TO CORRECT A BACK TO BCD. THE CARRY OUT IS THE HUNDREDS DIGIT. DAA NEEDS THE H AND N FLAGS THE ADD OR SUBTRACT LEFT, SO IT GOES STRAIGHT AFTER.
RLD AND RRD PASS SINGLE DIGITS BETWEEN A AND (HL).
TO TURN A BCD BYTE INTO BINARY, MULTIPLY THE HIGH DIGIT BY TEN AND ADD THE LOW. BCD 42 IS 4 TIMES TEN PLUS 2, WHICH IS 2A.
```

## Seven-segment font {FONT}

The firmware draws characters on the display from two tables in the
EPROM, `LED_HEX` at 2900 and `LED_FONT` at 2920 (ASM 7063-7081; LST
7259, 7265). The tables below are read from the firmware source by
`tables.awk`, so they are the bytes the EPROM holds. Machine › Front
panel says how the display is driven.

```panel
THE ROM DRAWS CHARACTERS ON THE DISPLAY FROM TWO TABLES IN THE EPROM, LED_HEX AT 2900 AND LED_FONT AT 2920. THE BYTES LISTED HERE ARE READ FROM THE ROM SOURCE, SO THEY ARE THE BYTES THE EPROM HOLDS.
```

### Segments {SEGS}

```
    --A--
   |     |
   F     B
   |     |
    --G--
   |     |
   E     C
   |     |
    --D--
```

| Segment | Bit | Value |
|---|---|---|
| A, top | 4 | 10 |
| B, top right | 3 | 08 |
| C, bottom right | 6 | 40 |
| D, bottom | 0 | 01 |
| E, bottom left | 1 | 02 |
| F, top left | 2 | 04 |
| G, middle | 5 | 20 |
| serial TX | 7 | 80 |

(ASM 251-258.) To make a pattern, add the values of the segments to be
lit, and 80: bit 7 is the serial transmit line, which must stay 1 or the
display scan sends a start bit (ASM 258, 3417). An `L` is D + E + F + 80
= 87. A blank digit is 80.

```panel
TO MAKE A PATTERN, ADD THE VALUES OF THE SEGMENTS TO BE LIT, WHICH THE ROWS AFTER THIS LIST, AND ADD 80. BIT 7 IS THE SERIAL TRANSMIT LINE AND MUST STAY 1, OR THE DISPLAY SCAN SENDS A START BIT. AN L IS D PLUS E PLUS F PLUS 80, WHICH IS 87. A BLANK DIGIT IS 80.
A TOP 10
B TOP RIGHT 08
C BOTTOM RIGHT 40
D BOTTOM 01
E BOTTOM LEFT 02
F TOP LEFT 04
G CENTRE 20
```

### Letters {LETTER}

Seven segments draw most letters in one case or the other, and the font
picks a shape for each code (ASM 7074-7081):

- Readable: A b C d E F G H h I i J L n o P q r S t U u y Z.
- One shape for both cases: B b, D d, F f, J j, K k, M m, P p, Q q, R r,
  S s, X x, Y y, Z z. So `b`, `d`, `q`, `r` and `y` show small even when
  the capital is sent.
- Two shapes: A a, C c, E e, G g, H h, I i, L l, N n, O o, T t, U u.
- Badly drawn: K (segments BEFG), M (BCEG) and X (CG) have no clear
  shape; V and W draw exactly as U, and v and w as u. The handbook keeps
  K, M, V, W and X out of menu names for this reason.
- Easily confused: O and 0 share a pattern, as do I and 1, S and 5, Q
  and 9, @ and a; `(`, `C`, `[` and `{`; `)`, `]` and `}`; `!`, `l` and
  `|`; `,` and `>`; `.` and `_`. DEL draws as d.

```panel
SEVEN SEGMENTS DRAW MOST LETTERS IN ONE CASE OR THE OTHER, AND THE FONT PICKS A SHAPE FOR EACH CODE. B D F J K M P Q R S X Y AND Z HAVE ONE SHAPE FOR BOTH CASES, AND B D Q R AND Y SHOW SMALL EVEN WHEN THE CAPITAL IS SENT.
TWO SHAPES, ONE FOR EACH CASE, ARE DRAWN FOR A C E G H I L N O T AND U.
BADLY DRAWN LETTERS ARE K, M AND X, WHICH HAVE NO CLEAR SHAPE, AND V AND W, WHICH DRAW EXACTLY AS U. THE HANDBOOK KEEPS K M V W AND X OUT OF MENU NAMES FOR THIS REASON.
EASILY CONFUSED, BECAUSE THEY SHARE A PATTERN, ARE O AND 0, I AND 1, S AND 5, Q AND 9, AND @ AND SMALL A. SO ARE C WITH ( [ AND {, THE THREE CLOSING BRACKETS ) ] AND }, SMALL L WITH ! AND |, AND THE FULL STOP WITH _. DEL DRAWS AS SMALL D.
```

### Other codes {OTHER}

The firmware's routine for a character on the LED display, `PC_LED`,
reached through the entry at 00C8, takes it in C (LST 9734). It treats codes outside 20-7F this
way (ASM 3409-3435):

- 00-1F are tested first. 0C sets all eight bytes of the display buffer,
  the annunciators included, to 80 and returns to the left digit; 0D
  returns to the left digit. The rest are ignored.
- 80-FF are drawn with bit 7 cleared, as an index from 2900 (LST 3565-3566).
  So 80-8F index `LED_HEX` and draw the hex digits 0-F: sending 80h plus
  a value 0-15 shows it as one hex digit. A0-FF draw the same as 20-7F.
- 90-9F index 2910-291F, between the two tables. The firmware's HEX file
  has no bytes there (the `ORG` before `LED_FONT` skips them, ASM 7068),
  so what shows is whatever the EPROM was programmed with; an erased
  EPROM reads FF, which lights every segment.

The cursor runs from FFE0 to FFE7 and wraps, so an eighth character in a
row lands on the annunciator byte (ASM 3418-3419, 3435).

```panel
PC_LED, ENTERED AT 00C8, PUTS THE CHARACTER IN C ON THE LED DISPLAY. CODES OUTSIDE 20-7F ARE TREATED IN THEIR OWN WAYS.
CODES 00-1F ARE TESTED FIRST. 0C CLEARS THE DISPLAY, THE ANNUNCIATORS INCLUDED, AND RETURNS TO THE LEFT DIGIT. 0D RETURNS TO THE LEFT DIGIT. THE REST ARE IGNORED.
CODES 80-FF ARE DRAWN WITH BIT 7 CLEARED, AS AN INDEX FROM 2900. SO 80-8F DRAW THE HEX DIGITS 0 TO F: SEND 80 PLUS A NUMBER 0 TO F TO SHOW IT AS ONE HEX DIGIT. A0-FF DRAW THE SAME AS 20-7F.
CODES 90-9F INDEX 2910-291F, BETWEEN THE TWO TABLES, WHERE THE ROM'S HEX FILE HAS NO BYTES. WHAT SHOWS IS WHATEVER THE EPROM HOLDS THERE. AN ERASED EPROM READS FF, WHICH LIGHTS EVERY SEGMENT.
THE CURSOR RUNS FROM FFE0 TO FFE7 AND WRAPS, SO AN EIGHTH CHARACTER IN A ROW LANDS ON THE ANNUNCIATOR BYTE.
```

<!-- begin tables.awk font -->

### Hex digits {DIGITS}

The firmware's own table for hex digits, `LED_HEX` (ASM 7064-7065), assembled at
2900 (LST 7259). The digit's value is the low byte of its address, so
`LD H,29h : LD L,A : LD A,(HL)` turns a value 0-F in A into its pattern
(ASM 4938-4942). These are the same bytes as the digits and capitals in
the character font below.

```panel
LED_HEX AT 2900-290F IS THE ROM'S OWN TABLE OF PATTERNS FOR THE HEX DIGITS 0 TO F. EACH ROW IS THE DIGIT, THEN ITS PATTERN BYTE. THEY ARE THE SAME BYTES AS THE DIGITS AND CAPITALS IN THE CHARACTER FONT.
THE DIGIT IS THE LOW BYTE OF ITS PATTERN'S ADDRESS, SO LD H,29 THEN LD L,A THEN LD A,(HL) TURNS A VALUE 0 TO F IN A INTO ITS PATTERN.
```

#### Digits 0-7 {0-7}

From `LED_HEX` (ASM 7064), at 2900-2907.

| Digit | Byte | Segments |
|---|---|---|
| 0 | DF | ABCDEF |
| 1 | C8 | BC |
| 2 | BB | ABDEG |
| 3 | F9 | ABCDG |
| 4 | EC | BCFG |
| 5 | F5 | ACDFG |
| 6 | F7 | ACDEFG |
| 7 | D8 | ABC |

```panel
0 DF
1 C8
2 BB
3 F9
4 EC
5 F5
6 F7
7 D8
```

#### Digits 8-F {8-F}

From `LED_HEX` (ASM 7065), at 2908-290F.

| Digit | Byte | Segments |
|---|---|---|
| 8 | FF | ABCDEFG |
| 9 | FC | ABCFG |
| A | FE | ABCEFG |
| B | E7 | CDEFG |
| C | 97 | ADEF |
| D | EB | BCDEG |
| E | B7 | ADEFG |
| F | B6 | AEFG |

```panel
8 FF
9 FC
A FE
B E7
C 97
D EB
E B7
F B6
```

### Font 20-3F {20-3F}

Space, punctuation and the digits, from `LED_FONT` (ASM 7070-7073), at 2920-293F.

```panel
THE FONT FOR CODES 20-3F, THE SPACE, PUNCTUATION AND THE DIGITS, IS AT 2920-293F IN LED_FONT. EACH ROW IS THE CODE, THE CHARACTER, THEN ITS PATTERN BYTE.
```

#### Font 20-27 {20-27}

From `LED_FONT` (ASM 7070), at 2920-2927.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 20 | space | 80 | none |
| 21 | `!` | 86 | EF |
| 22 | `"` | 8C | BF |
| 23 | `#` | BC | ABFG |
| 24 | `$` | D5 | ACDF |
| 25 | `%` | A8 | BG |
| 26 | `&` | A9 | BDG |
| 27 | `'` | 84 | F |

```panel
20 SPACE 80
21 ! 86
22 " 8C
23 # BC
24 $ D5
25 % A8
26 & A9
27 ' 84
```

#### Font 28-2F {28-2F}

From `LED_FONT` (ASM 7071), at 2928-292F.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 28 | `(` | 97 | ADEF |
| 29 | `)` | D9 | ABCD |
| 2A | `*` | 94 | AF |
| 2B | `+` | A6 | EFG |
| 2C | `,` | C1 | CD |
| 2D | `-` | A0 | G |
| 2E | `.` | 81 | D |
| 2F | `/` | AA | BEG |

```panel
28 ( 97
29 ) D9
2A * 94
2B + A6
2C , C1
2D - A0
2E . 81
2F / AA
```

#### Font 30-37 {30-37}

From `LED_FONT` (ASM 7072), at 2930-2937.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 30 | `0` | DF | ABCDEF |
| 31 | `1` | C8 | BC |
| 32 | `2` | BB | ABDEG |
| 33 | `3` | F9 | ABCDG |
| 34 | `4` | EC | BCFG |
| 35 | `5` | F5 | ACDFG |
| 36 | `6` | F7 | ACDEFG |
| 37 | `7` | D8 | ABC |

```panel
30 0 DF
31 1 C8
32 2 BB
33 3 F9
34 4 EC
35 5 F5
36 6 F7
37 7 D8
```

#### Font 38-3F {38-3F}

From `LED_FONT` (ASM 7073), at 2938-293F.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 38 | `8` | FF | ABCDEFG |
| 39 | `9` | FC | ABCFG |
| 3A | `:` | 91 | AD |
| 3B | `;` | D1 | ACD |
| 3C | `<` | 83 | DE |
| 3D | `=` | A1 | DG |
| 3E | `>` | C1 | CD |
| 3F | `?` | BA | ABEG |

```panel
38 8 FF
39 9 FC
3A : 91
3B ; D1
3C < 83
3D = A1
3E > C1
3F ? BA
```

### Font 40-5F {40-5F}

The capitals and the punctuation around them, from `LED_FONT` (ASM 7074-7077), at 2940-295F.

```panel
THE FONT FOR CODES 40-5F, THE CAPITALS AND THE PUNCTUATION AROUND THEM, IS AT 2940-295F IN LED_FONT. EACH ROW IS THE CODE, THE CHARACTER, THEN ITS PATTERN BYTE.
```

#### Font 40-47 {40-47}

From `LED_FONT` (ASM 7074), at 2940-2947.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 40 | `@` | FB | ABCDEG |
| 41 | `A` | FE | ABCEFG |
| 42 | `B` | E7 | CDEFG |
| 43 | `C` | 97 | ADEF |
| 44 | `D` | EB | BCDEG |
| 45 | `E` | B7 | ADEFG |
| 46 | `F` | B6 | AEFG |
| 47 | `G` | D7 | ACDEF |

```panel
40 @ FB
41 A FE
42 B E7
43 C 97
44 D EB
45 E B7
46 F B6
47 G D7
```

#### Font 48-4F {48-4F}

From `LED_FONT` (ASM 7075), at 2948-294F.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 48 | `H` | EE | BCEFG |
| 49 | `I` | C8 | BC |
| 4A | `J` | CB | BCDE |
| 4B | `K` | AE | BEFG |
| 4C | `L` | 87 | DEF |
| 4D | `M` | EA | BCEG |
| 4E | `N` | DE | ABCEF |
| 4F | `O` | DF | ABCDEF |

```panel
48 H EE
49 I C8
4A J CB
4B K AE
4C L 87
4D M EA
4E N DE
4F O DF
```

#### Font 50-57 {50-57}

From `LED_FONT` (ASM 7076), at 2950-2957.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 50 | `P` | BE | ABEFG |
| 51 | `Q` | FC | ABCFG |
| 52 | `R` | A2 | EG |
| 53 | `S` | F5 | ACDFG |
| 54 | `T` | 96 | AEF |
| 55 | `U` | CF | BCDEF |
| 56 | `V` | CF | BCDEF |
| 57 | `W` | CF | BCDEF |

```panel
50 P BE
51 Q FC
52 R A2
53 S F5
54 T 96
55 U CF
56 V CF
57 W CF
```

#### Font 58-5F {58-5F}

From `LED_FONT` (ASM 7077), at 2958-295F.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 58 | `X` | E0 | CG |
| 59 | `Y` | ED | BCDFG |
| 5A | `Z` | 9B | ABDE |
| 5B | `[` | 97 | ADEF |
| 5C | `\` | E4 | CFG |
| 5D | `]` | D9 | ABCD |
| 5E | `^` | 9C | ABF |
| 5F | `_` | 81 | D |

```panel
58 X E0
59 Y ED
5A Z 9B
5B [ 97
5C \ E4
5D ] D9
5E ^ 9C
5F _ 81
```

### Font 60-7F {60-7F}

The small letters, the punctuation around them and DEL, from `LED_FONT` (ASM 7078-7081), at 2960-297F.

```panel
THE FONT FOR CODES 60-7F, THE SMALL LETTERS, THE PUNCTUATION AROUND THEM AND DEL, IS AT 2960-297F IN LED_FONT. EACH ROW IS THE CODE, THE CHARACTER, THEN ITS PATTERN BYTE.
```

#### Font 60-67 {60-67}

From `LED_FONT` (ASM 7078), at 2960-2967.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 60 | `` ` `` | 88 | B |
| 61 | `a` | FB | ABCDEG |
| 62 | `b` | E7 | CDEFG |
| 63 | `c` | A3 | DEG |
| 64 | `d` | EB | BCDEG |
| 65 | `e` | BF | ABDEFG |
| 66 | `f` | B6 | AEFG |
| 67 | `g` | FD | ABCDFG |

```panel
60 ` 88
61 a FB
62 b E7
63 c A3
64 d EB
65 e BF
66 f B6
67 g FD
```

#### Font 68-6F {68-6F}

From `LED_FONT` (ASM 7079), at 2968-296F.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 68 | `h` | E6 | CEFG |
| 69 | `i` | C0 | C |
| 6A | `j` | CB | BCDE |
| 6B | `k` | AE | BEFG |
| 6C | `l` | 86 | EF |
| 6D | `m` | EA | BCEG |
| 6E | `n` | E2 | CEG |
| 6F | `o` | E3 | CDEG |

```panel
68 h E6
69 i C0
6A j CB
6B k AE
6C l 86
6D m EA
6E n E2
6F o E3
```

#### Font 70-77 {70-77}

From `LED_FONT` (ASM 7080), at 2970-2977.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 70 | `p` | BE | ABEFG |
| 71 | `q` | FC | ABCFG |
| 72 | `r` | A2 | EG |
| 73 | `s` | F5 | ACDFG |
| 74 | `t` | A7 | DEFG |
| 75 | `u` | C3 | CDE |
| 76 | `v` | C3 | CDE |
| 77 | `w` | C3 | CDE |

```panel
70 p BE
71 q FC
72 r A2
73 s F5
74 t A7
75 u C3
76 v C3
77 w C3
```

#### Font 78-7F {78-7F}

From `LED_FONT` (ASM 7081), at 2978-297F.

| Code | Char | Byte | Segments |
|---|---|---|---|
| 78 | `x` | E0 | CG |
| 79 | `y` | ED | BCDFG |
| 7A | `z` | 9B | ABDE |
| 7B | `{` | 97 | ADEF |
| 7C | `\|` | 86 | EF |
| 7D | `}` | D9 | ABCD |
| 7E | `~` | 90 | A |
| 7F | DEL | EB | BCDEG |

```panel
78 x E0
79 y ED
7A z 9B
7B { 97
7C | 86
7D } D9
7E ~ 90
7F DEL EB
```

<!-- end tables.awk font -->
