<!-- The parts between "begin tables.awk" and "end tables.awk" markers are
     made by tools/src/hlp/tables.awk, the font from the firmware source.
     Edit the script for those; the rest of this file is written by hand. -->

# Tables {TABLES}

Reference tables to keep beside the keypad: the ASCII codes, number
bases and conversions, every byte value as signed and unsigned, and the
seven-segment font the firmware draws characters with. The opcode tables
follow in `07-opcodes.md`, under the same domain.

Numbers next to addresses, bytes and opcodes are hex throughout, as they
are on the panel. In prose a trailing `h` marks a hex number where it
could be read as decimal.

```panel
ASCII
NUMBER BASES
BYTES
LED FONT
OPCODES
```

## ASCII {ASCII}

ASCII is a 7-bit code: 128 values, 00 to 7F. The first 32 and the last
one are control codes; the rest print. The firmware and CP/M read and
write ASCII on the serial console, and the panel draws the printing
characters with its own font (see Seven-segment font below).

```panel
00-1F CTRL
20-7E PRINT
7F DEL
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
30-39 0-9
41-5A A-Z
61-7A a-z
DIGIT = -30
LOWER = +20
CTRL=AND 1F
```

### Codes the card uses {USED}

Most control codes mean nothing to this card. These do:

| Code | Name | Used for |
|---|---|---|
| 00 | NUL | ends a string in the firmware, `EOS` (ASM 209) |
| 01 | SOH | starts each XMODEM block (ASM 2231) |
| 03 | ETX, `^C` | break: a `^C` left unread at the head of the serial input queue is counted down by the timer interrupt and, still there after ten checks, breaks into the monitor (ASM 4285-4294) |
| 04 | EOT | ends an XMODEM transfer (ASM 2232) |
| 06 | ACK | XMODEM: block received (ASM 2233) |
| 0A | LF | line feed, `LF` (ASM 208) |
| 0C | FF | sent to the LED display, clears it (ASM 3422-3430) |
| 0D | CR | carriage return, `CR` (ASM 207); sent to the LED display, returns to the left digit (ASM 3432-3434) |
| 11, 13 | DC1, DC3 | XON and XOFF, named for XMODEM (ASM 2235-2236) |
| 15 | NAK | XMODEM: send that block again (ASM 2237) |
| 18 | CAN | XMODEM: cancel (ASM 2239) |
| 1A | SUB, `^Z` | CP/M: marks the end of a text file |
| 1B | ESC | leaves the monitor's loop-back test (ASM 1316) and continuous memory dump (ASM 1387-1389) |
| 24 | `$` | CP/M: ends the string BDOS function 9 prints |
| 3A | `:` | starts each Intel HEX record the monitor loads (ASM 5441) |
| 7F | DEL | rubout; the CP/M console reads it but never prints it (GO 579-582, 598) |

The firmware ends a line with CR then LF (ASM 2105-2106).

```panel
00 END STR
01 SOH BLOCK
03 ^C BREAK
04 EOT END
06 ACK OK
0A LF
0C LED CLEAR
0D CR
15 NAK AGAIN
18 CAN STOP
1A ^Z EOF
1B ESC EXIT
24 $ BDOS 9
3A : HEX REC
7F DEL
```

<!-- begin tables.awk ascii -->

### Codes 00-0F, control {00-0F}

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
| 08 | 8 | 0001000 | BS | `^H` | backspace |
| 09 | 9 | 0001001 | HT | `^I` | horizontal tab |
| 0A | 10 | 0001010 | LF | `^J` | line feed |
| 0B | 11 | 0001011 | VT | `^K` | vertical tab |
| 0C | 12 | 0001100 | FF | `^L` | form feed, new page; clears the LED line |
| 0D | 13 | 0001101 | CR | `^M` | carriage return |
| 0E | 14 | 0001110 | SO | `^N` | shift out |
| 0F | 15 | 0001111 | SI | `^O` | shift in |

```panel
00 NUL ^@ 0
01 SOH ^A 1
02 STX ^B 2
03 ETX ^C 3
04 EOT ^D 4
05 ENQ ^E 5
06 ACK ^F 6
07 BEL ^G 7
08 BS ^H 8
09 HT ^I 9
0A LF ^J 10
0B VT ^K 11
0C FF ^L 12
0D CR ^M 13
0E SO ^N 14
0F SI ^O 15
```

### Codes 10-1F, control {10-1F}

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
| 18 | 24 | 0011000 | CAN | `^X` | cancel; aborts XMODEM |
| 19 | 25 | 0011001 | EM | `^Y` | end of medium |
| 1A | 26 | 0011010 | SUB | `^Z` | substitute; Ctrl-Z, CP/M's end of a text file |
| 1B | 27 | 0011011 | ESC | `^[` | escape; leaves monitor commands |
| 1C | 28 | 0011100 | FS | `^\` | file separator |
| 1D | 29 | 0011101 | GS | `^]` | group separator |
| 1E | 30 | 0011110 | RS | `^^` | record separator |
| 1F | 31 | 0011111 | US | `^_` | unit separator |

```panel
10 DLE ^P 16
11 DC1 ^Q 17
12 DC2 ^R 18
13 DC3 ^S 19
14 DC4 ^T 20
15 NAK ^U 21
16 SYN ^V 22
17 ETB ^W 23
18 CAN ^X 24
19 EM ^Y 25
1A SUB ^Z 26
1B ESC ^[ 27
1C FS ^\ 28
1D GS ^] 29
1E RS ^^ 30
1F US ^_ 31
```

### Codes 20-2F {20-2F}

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
| 28 | 40 | 0101000 | `(` |
| 29 | 41 | 0101001 | `)` |
| 2A | 42 | 0101010 | `*` |
| 2B | 43 | 0101011 | `+` |
| 2C | 44 | 0101100 | `,` |
| 2D | 45 | 0101101 | `-` |
| 2E | 46 | 0101110 | `.` |
| 2F | 47 | 0101111 | `/` |

```panel
20 SP 32
21 ! 33
22 " 34
23 # 35
24 $ 36
25 % 37
26 & 38
27 ' 39
28 ( 40
29 ) 41
2A * 42
2B + 43
2C , 44
2D - 45
2E . 46
2F / 47
```

### Codes 30-3F {30-3F}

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
| 38 | 56 | 0111000 | `8` |
| 39 | 57 | 0111001 | `9` |
| 3A | 58 | 0111010 | `:` |
| 3B | 59 | 0111011 | `;` |
| 3C | 60 | 0111100 | `<` |
| 3D | 61 | 0111101 | `=` |
| 3E | 62 | 0111110 | `>` |
| 3F | 63 | 0111111 | `?` |

```panel
30 0 48
31 1 49
32 2 50
33 3 51
34 4 52
35 5 53
36 6 54
37 7 55
38 8 56
39 9 57
3A : 58
3B ; 59
3C < 60
3D = 61
3E > 62
3F ? 63
```

### Codes 40-4F {40-4F}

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
| 48 | 72 | 1001000 | `H` |
| 49 | 73 | 1001001 | `I` |
| 4A | 74 | 1001010 | `J` |
| 4B | 75 | 1001011 | `K` |
| 4C | 76 | 1001100 | `L` |
| 4D | 77 | 1001101 | `M` |
| 4E | 78 | 1001110 | `N` |
| 4F | 79 | 1001111 | `O` |

```panel
40 @ 64
41 A 65
42 B 66
43 C 67
44 D 68
45 E 69
46 F 70
47 G 71
48 H 72
49 I 73
4A J 74
4B K 75
4C L 76
4D M 77
4E N 78
4F O 79
```

### Codes 50-5F {50-5F}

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
| 58 | 88 | 1011000 | `X` |
| 59 | 89 | 1011001 | `Y` |
| 5A | 90 | 1011010 | `Z` |
| 5B | 91 | 1011011 | `[` |
| 5C | 92 | 1011100 | `\` |
| 5D | 93 | 1011101 | `]` |
| 5E | 94 | 1011110 | `^` |
| 5F | 95 | 1011111 | `_` |

```panel
50 P 80
51 Q 81
52 R 82
53 S 83
54 T 84
55 U 85
56 V 86
57 W 87
58 X 88
59 Y 89
5A Z 90
5B [ 91
5C \ 92
5D ] 93
5E ^ 94
5F _ 95
```

### Codes 60-6F {60-6F}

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
| 68 | 104 | 1101000 | `h` |
| 69 | 105 | 1101001 | `i` |
| 6A | 106 | 1101010 | `j` |
| 6B | 107 | 1101011 | `k` |
| 6C | 108 | 1101100 | `l` |
| 6D | 109 | 1101101 | `m` |
| 6E | 110 | 1101110 | `n` |
| 6F | 111 | 1101111 | `o` |

```panel
60 ` 96
61 a 97
62 b 98
63 c 99
64 d 100
65 e 101
66 f 102
67 g 103
68 h 104
69 i 105
6A j 106
6B k 107
6C l 108
6D m 109
6E n 110
6F o 111
```

### Codes 70-7F {70-7F}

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
| 78 | 120 | 1111000 | `x` |
| 79 | 121 | 1111001 | `y` |
| 7A | 122 | 1111010 | `z` |
| 7B | 123 | 1111011 | `{` |
| 7C | 124 | 1111100 | `\|` |
| 7D | 125 | 1111101 | `}` |
| 7E | 126 | 1111110 | `~` |
| 7F | 127 | 1111111 | DEL, delete (rubout), `^?` |

```panel
70 p 112
71 q 113
72 r 114
73 s 115
74 t 116
75 u 117
76 v 118
77 w 119
78 x 120
79 y 121
7A z 122
7B { 123
7C | 124
7D } 125
7E ~ 126
7F DEL 127
```

<!-- end tables.awk ascii -->

## Number bases {BASES}

The Z80 counts in binary; people read it in hex, four bits to a digit;
and most of the world outside the card counts in decimal. These tables
go between the three.

```panel
HEX BASE 16
2 DIGITS
 = 1 BYTE
```

<!-- begin tables.awk powers -->

### Nibbles {NIBBLE}

A hex digit is four bits, a nibble; a byte is two of them.

| Hex | Dec | Binary |
|---|---|---|
| 0 | 0 | 0000 |
| 1 | 1 | 0001 |
| 2 | 2 | 0010 |
| 3 | 3 | 0011 |
| 4 | 4 | 0100 |
| 5 | 5 | 0101 |
| 6 | 6 | 0110 |
| 7 | 7 | 0111 |
| 8 | 8 | 1000 |
| 9 | 9 | 1001 |
| A | 10 | 1010 |
| B | 11 | 1011 |
| C | 12 | 1100 |
| D | 13 | 1101 |
| E | 14 | 1110 |
| F | 15 | 1111 |

```panel
0 0 0000
1 1 0001
2 2 0010
3 3 0011
4 4 0100
5 5 0101
6 6 0110
7 7 0111
8 8 1000
9 9 1001
A 10 1010
B 11 1011
C 12 1100
D 13 1101
E 14 1110
F 15 1111
```

### Powers of two {2^N}

2 to the power n is a 1 followed by n zero bits. The 2^n up to 2^16 cover
every size in a 64K address space; 2^19 and 2^20 are 512K and 1M.

| n | 2^n | Hex |
|---|---|---|
| 0 | 1 | 1 |
| 1 | 2 | 2 |
| 2 | 4 | 4 |
| 3 | 8 | 8 |
| 4 | 16 | 10 |
| 5 | 32 | 20 |
| 6 | 64 | 40 |
| 7 | 128 | 80 |
| 8 | 256 | 100 |
| 9 | 512 | 200 |
| 10 | 1024 | 400 |
| 11 | 2048 | 800 |
| 12 | 4096 | 1000 |
| 13 | 8192 | 2000 |
| 14 | 16384 | 4000 |
| 15 | 32768 | 8000 |
| 16 | 65536 | 10000 |
| 19 | 524288 | 80000 |
| 20 | 1048576 | 100000 |

```panel
2^0 1
2^1 2
2^2 4
2^3 8
2^4 16
2^5 32
2^6 64
2^7 128
2^8 256
2^9 512
2^10 1024
2^11 2048
2^12 4096
2^13 8192
2^14 16384
2^15 32768
2^16 65536
2^19 524288
2^20 1048576
```

### Powers of sixteen {16^N}

Each hex digit to the left is worth sixteen times the one to its right.

| n | 16^n | Hex |
|---|---|---|
| 0 | 1 | 1 |
| 1 | 16 | 10 |
| 2 | 256 | 100 |
| 3 | 4096 | 1000 |
| 4 | 65536 | 10000 |
| 5 | 1048576 | 100000 |

```panel
16^0 1
16^1 16
16^2 256
16^3 4096
16^4 65536
16^5 1048576
```

<!-- end tables.awk powers -->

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
80 128
100 256 PAGE
400 1K
1000 4K
2000 8K
4000 16K
7FFF 32767
8000 32K
FFFF 65535
10000 64K
80000 512K
```

<!-- begin tables.awk convert -->

### Hex to decimal {TO 10}

Look up each digit in its column and add. For example 1234h is
1000h + 200h + 30h + 4 = 4096 + 512 + 48 + 4 = 4660. On the panel, each
line is a hex digit in its place, then its decimal value.

| Digit | d000h | d00h | d0h |
|---|---|---|---|
| 1 | 4096 | 256 | 16 |
| 2 | 8192 | 512 | 32 |
| 3 | 12288 | 768 | 48 |
| 4 | 16384 | 1024 | 64 |
| 5 | 20480 | 1280 | 80 |
| 6 | 24576 | 1536 | 96 |
| 7 | 28672 | 1792 | 112 |
| 8 | 32768 | 2048 | 128 |
| 9 | 36864 | 2304 | 144 |
| A | 40960 | 2560 | 160 |
| B | 45056 | 2816 | 176 |
| C | 49152 | 3072 | 192 |
| D | 53248 | 3328 | 208 |
| E | 57344 | 3584 | 224 |
| F | 61440 | 3840 | 240 |

```panel
1000 4096
2000 8192
3000 12288
4000 16384
5000 20480
6000 24576
7000 28672
8000 32768
9000 36864
A000 40960
B000 45056
C000 49152
D000 53248
E000 57344
F000 61440
100 256
200 512
300 768
400 1024
500 1280
600 1536
700 1792
800 2048
900 2304
A00 2560
B00 2816
C00 3072
D00 3328
E00 3584
F00 3840
10 16
20 32
30 48
40 64
50 80
60 96
70 112
80 128
90 144
A0 160
B0 176
C0 192
D0 208
E0 224
F0 240
```

### Decimal to hex {TO 16}

The other way round: split the number into its decimal digits, look up
each in its column, and add in hex. For example 4660 is 4000 + 600 + 60,
which is FA0h + 258h + 3Ch = 1234h. The d0000 column stops at 60000, the
last that fits in 16 bits.

| Digit | d0000 | d000 | d00 | d0 |
|---|---|---|---|---|
| 1 | 2710 | 3E8 | 64 | A |
| 2 | 4E20 | 7D0 | C8 | 14 |
| 3 | 7530 | BB8 | 12C | 1E |
| 4 | 9C40 | FA0 | 190 | 28 |
| 5 | C350 | 1388 | 1F4 | 32 |
| 6 | EA60 | 1770 | 258 | 3C |
| 7 | — | 1B58 | 2BC | 46 |
| 8 | — | 1F40 | 320 | 50 |
| 9 | — | 2328 | 384 | 5A |

```panel
10 A
20 14
30 1E
40 28
50 32
60 3C
70 46
80 50
90 5A
100 64
200 C8
300 12C
400 190
500 1F4
600 258
700 2BC
800 320
900 384
1000 3E8
2000 7D0
3000 BB8
4000 FA0
5000 1388
6000 1770
7000 1B58
8000 1F40
9000 2328
10000 2710
20000 4E20
30000 7530
40000 9C40
50000 C350
60000 EA60
```

<!-- end tables.awk convert -->

### Signed bytes {SIGNED}

A byte read as signed uses two's complement: 00-7F are 0 to 127, and
80-FF are -128 to -1, the unsigned value less 256. Bit 7 is the sign,
and the S flag copies it after arithmetic. The same ADD and SUB work for
both readings; only the flags you test differ (C for unsigned, S and P/V
for signed).

To negate a value, invert every bit and add one: `CPL` then `INC A`, or
`NEG`, which does both. -1 is FF, -2 is FE, -16 is F0, -128 is 80. 80
has no positive partner in a byte: negating it gives 80 again.

The Bytes tables below list every byte both ways.

```panel
BIT 7 SIGN
7F 127
01 1
FF -1
FE -2
F0 -16
C0 -64
81 -127
80 -128
-N = CPL +1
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
LO BYTE 1ST
1234 = 34 12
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
E=TO-AT-2
FE TO SELF
00 NEXT
7F +127
80 -128
FROM THE JR:
-126 TO +129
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
4 BITS/DIGIT
42 = 42H
00-99
ADD THEN DAA
```

## Bytes {BYTES}

Every byte from 00 to FF in hex and decimal, with the signed value for
80 and up. On the panel each sub-topic holds 32 bytes; each line is the
hex, the unsigned value and, from 80, the signed one.

```panel
HEX DEC
 SIGNED
```

<!-- begin tables.awk bytes -->

Unsigned value of every byte; the row is the high digit, the column the low.

| | x0 | x1 | x2 | x3 | x4 | x5 | x6 | x7 | x8 | x9 | xA | xB | xC | xD | xE | xF |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **0x** | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 |
| **1x** | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 | 24 | 25 | 26 | 27 | 28 | 29 | 30 | 31 |
| **2x** | 32 | 33 | 34 | 35 | 36 | 37 | 38 | 39 | 40 | 41 | 42 | 43 | 44 | 45 | 46 | 47 |
| **3x** | 48 | 49 | 50 | 51 | 52 | 53 | 54 | 55 | 56 | 57 | 58 | 59 | 60 | 61 | 62 | 63 |
| **4x** | 64 | 65 | 66 | 67 | 68 | 69 | 70 | 71 | 72 | 73 | 74 | 75 | 76 | 77 | 78 | 79 |
| **5x** | 80 | 81 | 82 | 83 | 84 | 85 | 86 | 87 | 88 | 89 | 90 | 91 | 92 | 93 | 94 | 95 |
| **6x** | 96 | 97 | 98 | 99 | 100 | 101 | 102 | 103 | 104 | 105 | 106 | 107 | 108 | 109 | 110 | 111 |
| **7x** | 112 | 113 | 114 | 115 | 116 | 117 | 118 | 119 | 120 | 121 | 122 | 123 | 124 | 125 | 126 | 127 |
| **8x** | 128 | 129 | 130 | 131 | 132 | 133 | 134 | 135 | 136 | 137 | 138 | 139 | 140 | 141 | 142 | 143 |
| **9x** | 144 | 145 | 146 | 147 | 148 | 149 | 150 | 151 | 152 | 153 | 154 | 155 | 156 | 157 | 158 | 159 |
| **Ax** | 160 | 161 | 162 | 163 | 164 | 165 | 166 | 167 | 168 | 169 | 170 | 171 | 172 | 173 | 174 | 175 |
| **Bx** | 176 | 177 | 178 | 179 | 180 | 181 | 182 | 183 | 184 | 185 | 186 | 187 | 188 | 189 | 190 | 191 |
| **Cx** | 192 | 193 | 194 | 195 | 196 | 197 | 198 | 199 | 200 | 201 | 202 | 203 | 204 | 205 | 206 | 207 |
| **Dx** | 208 | 209 | 210 | 211 | 212 | 213 | 214 | 215 | 216 | 217 | 218 | 219 | 220 | 221 | 222 | 223 |
| **Ex** | 224 | 225 | 226 | 227 | 228 | 229 | 230 | 231 | 232 | 233 | 234 | 235 | 236 | 237 | 238 | 239 |
| **Fx** | 240 | 241 | 242 | 243 | 244 | 245 | 246 | 247 | 248 | 249 | 250 | 251 | 252 | 253 | 254 | 255 |

Read as signed (two's complement), rows 0 to 7 are the same and rows 8 to F are
negative:

| | x0 | x1 | x2 | x3 | x4 | x5 | x6 | x7 | x8 | x9 | xA | xB | xC | xD | xE | xF |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **8x** | -128 | -127 | -126 | -125 | -124 | -123 | -122 | -121 | -120 | -119 | -118 | -117 | -116 | -115 | -114 | -113 |
| **9x** | -112 | -111 | -110 | -109 | -108 | -107 | -106 | -105 | -104 | -103 | -102 | -101 | -100 | -99 | -98 | -97 |
| **Ax** | -96 | -95 | -94 | -93 | -92 | -91 | -90 | -89 | -88 | -87 | -86 | -85 | -84 | -83 | -82 | -81 |
| **Bx** | -80 | -79 | -78 | -77 | -76 | -75 | -74 | -73 | -72 | -71 | -70 | -69 | -68 | -67 | -66 | -65 |
| **Cx** | -64 | -63 | -62 | -61 | -60 | -59 | -58 | -57 | -56 | -55 | -54 | -53 | -52 | -51 | -50 | -49 |
| **Dx** | -48 | -47 | -46 | -45 | -44 | -43 | -42 | -41 | -40 | -39 | -38 | -37 | -36 | -35 | -34 | -33 |
| **Ex** | -32 | -31 | -30 | -29 | -28 | -27 | -26 | -25 | -24 | -23 | -22 | -21 | -20 | -19 | -18 | -17 |
| **Fx** | -16 | -15 | -14 | -13 | -12 | -11 | -10 | -9 | -8 | -7 | -6 | -5 | -4 | -3 | -2 | -1 |

### Bytes 00-1F {00-1F}

Hex and decimal; as signed bytes these are the same, 0 to 31.

```panel
00 0
01 1
02 2
03 3
04 4
05 5
06 6
07 7
08 8
09 9
0A 10
0B 11
0C 12
0D 13
0E 14
0F 15
10 16
11 17
12 18
13 19
14 20
15 21
16 22
17 23
18 24
19 25
1A 26
1B 27
1C 28
1D 29
1E 30
1F 31
```

### Bytes 20-3F {20-3F}

Hex and decimal; as signed bytes these are the same, 32 to 63.

```panel
20 32
21 33
22 34
23 35
24 36
25 37
26 38
27 39
28 40
29 41
2A 42
2B 43
2C 44
2D 45
2E 46
2F 47
30 48
31 49
32 50
33 51
34 52
35 53
36 54
37 55
38 56
39 57
3A 58
3B 59
3C 60
3D 61
3E 62
3F 63
```

### Bytes 40-5F {40-5F}

Hex and decimal; as signed bytes these are the same, 64 to 95.

```panel
40 64
41 65
42 66
43 67
44 68
45 69
46 70
47 71
48 72
49 73
4A 74
4B 75
4C 76
4D 77
4E 78
4F 79
50 80
51 81
52 82
53 83
54 84
55 85
56 86
57 87
58 88
59 89
5A 90
5B 91
5C 92
5D 93
5E 94
5F 95
```

### Bytes 60-7F {60-7F}

Hex and decimal; as signed bytes these are the same, 96 to 127.

```panel
60 96
61 97
62 98
63 99
64 100
65 101
66 102
67 103
68 104
69 105
6A 106
6B 107
6C 108
6D 109
6E 110
6F 111
70 112
71 113
72 114
73 115
74 116
75 117
76 118
77 119
78 120
79 121
7A 122
7B 123
7C 124
7D 125
7E 126
7F 127
```

### Bytes 80-9F {80-9F}

Hex, unsigned decimal, signed decimal (-128 to -97).

```panel
80 128 -128
81 129 -127
82 130 -126
83 131 -125
84 132 -124
85 133 -123
86 134 -122
87 135 -121
88 136 -120
89 137 -119
8A 138 -118
8B 139 -117
8C 140 -116
8D 141 -115
8E 142 -114
8F 143 -113
90 144 -112
91 145 -111
92 146 -110
93 147 -109
94 148 -108
95 149 -107
96 150 -106
97 151 -105
98 152 -104
99 153 -103
9A 154 -102
9B 155 -101
9C 156 -100
9D 157 -99
9E 158 -98
9F 159 -97
```

### Bytes A0-BF {A0-BF}

Hex, unsigned decimal, signed decimal (-96 to -65).

```panel
A0 160 -96
A1 161 -95
A2 162 -94
A3 163 -93
A4 164 -92
A5 165 -91
A6 166 -90
A7 167 -89
A8 168 -88
A9 169 -87
AA 170 -86
AB 171 -85
AC 172 -84
AD 173 -83
AE 174 -82
AF 175 -81
B0 176 -80
B1 177 -79
B2 178 -78
B3 179 -77
B4 180 -76
B5 181 -75
B6 182 -74
B7 183 -73
B8 184 -72
B9 185 -71
BA 186 -70
BB 187 -69
BC 188 -68
BD 189 -67
BE 190 -66
BF 191 -65
```

### Bytes C0-DF {C0-DF}

Hex, unsigned decimal, signed decimal (-64 to -33).

```panel
C0 192 -64
C1 193 -63
C2 194 -62
C3 195 -61
C4 196 -60
C5 197 -59
C6 198 -58
C7 199 -57
C8 200 -56
C9 201 -55
CA 202 -54
CB 203 -53
CC 204 -52
CD 205 -51
CE 206 -50
CF 207 -49
D0 208 -48
D1 209 -47
D2 210 -46
D3 211 -45
D4 212 -44
D5 213 -43
D6 214 -42
D7 215 -41
D8 216 -40
D9 217 -39
DA 218 -38
DB 219 -37
DC 220 -36
DD 221 -35
DE 222 -34
DF 223 -33
```

### Bytes E0-FF {E0-FF}

Hex, unsigned decimal, signed decimal (-32 to -1).

```panel
E0 224 -32
E1 225 -31
E2 226 -30
E3 227 -29
E4 228 -28
E5 229 -27
E6 230 -26
E7 231 -25
E8 232 -24
E9 233 -23
EA 234 -22
EB 235 -21
EC 236 -20
ED 237 -19
EE 238 -18
EF 239 -17
F0 240 -16
F1 241 -15
F2 242 -14
F3 243 -13
F4 244 -12
F5 245 -11
F6 246 -10
F7 247 -9
F8 248 -8
F9 249 -7
FA 250 -6
FB 251 -5
FC 252 -4
FD 253 -3
FE 254 -2
FF 255 -1
```

<!-- end tables.awk bytes -->

## Seven-segment font {FONT}

The firmware draws characters on the display from two tables in the
EPROM, `LED_HEX` at 2900 and `LED_FONT` at 2920 (ASM 7063-7081; LST
7259, 7265). The tables below are read from the firmware source by
`tables.awk`, so they are the bytes the EPROM holds. Machine › Front
panel says how the display is driven.

```panel
2900 HEX 0-F
2920 ASCII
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
A TOP 10
B UP R 08
C LO R 40
D BOT 01
E LO L 02
F UP L 04
G MID 20
PLUS 80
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
GOOD: A b C
d E F G H I
J L n o P q
r S t U y Z
BAD: K M X
V = W = U
O=0 I=1 S=5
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
0C CLEAR
0D HOME
00-1F ELSE
 IGNORED
80-8F = 0-F
90-9F UNSET
A0-FF=20-7F
```

<!-- begin tables.awk font -->

### Hex digits {DIGITS}

The firmware's own table for hex digits, `LED_HEX` (ASM 7064-7065), assembled at
2900 (LST 7259). The digit's value is the low byte of its address, so
`LD H,29h : LD L,A : LD A,(HL)` turns a value 0-F in A into its pattern
(ASM 4938-4942). These are the same bytes as the digits and capitals in
the character font below.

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
| 8 | FF | ABCDEFG |
| 9 | FC | ABCFG |
| A | FE | ABCEFG |
| B | E7 | CDEFG |
| C | 97 | ADEF |
| D | EB | BCDEG |
| E | B7 | ADEFG |
| F | B6 | AEFG |

```panel
0 DF
1 C8
2 BB
3 F9
4 EC
5 F5
6 F7
7 D8
8 FF
9 FC
A FE
B E7
C 97
D EB
E B7
F B6
```

### Font 20-2F {20-2F}

From `LED_FONT` (ASM 7070-7071), at 2920-292F.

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
| 28 | `(` | 97 | ADEF |
| 29 | `)` | D9 | ABCD |
| 2A | `*` | 94 | AF |
| 2B | `+` | A6 | EFG |
| 2C | `,` | C1 | CD |
| 2D | `-` | A0 | G |
| 2E | `.` | 81 | D |
| 2F | `/` | AA | BEG |

```panel
20 SP 80
21 ! 86
22 " 8C
23 # BC
24 $ D5
25 % A8
26 & A9
27 ' 84
28 ( 97
29 ) D9
2A * 94
2B + A6
2C , C1
2D - A0
2E . 81
2F / AA
```

### Font 30-3F {30-3F}

From `LED_FONT` (ASM 7072-7073), at 2930-293F.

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
| 38 | `8` | FF | ABCDEFG |
| 39 | `9` | FC | ABCFG |
| 3A | `:` | 91 | AD |
| 3B | `;` | D1 | ACD |
| 3C | `<` | 83 | DE |
| 3D | `=` | A1 | DG |
| 3E | `>` | C1 | CD |
| 3F | `?` | BA | ABEG |

```panel
30 0 DF
31 1 C8
32 2 BB
33 3 F9
34 4 EC
35 5 F5
36 6 F7
37 7 D8
38 8 FF
39 9 FC
3A : 91
3B ; D1
3C < 83
3D = A1
3E > C1
3F ? BA
```

### Font 40-4F {40-4F}

From `LED_FONT` (ASM 7074-7075), at 2940-294F.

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
| 48 | `H` | EE | BCEFG |
| 49 | `I` | C8 | BC |
| 4A | `J` | CB | BCDE |
| 4B | `K` | AE | BEFG |
| 4C | `L` | 87 | DEF |
| 4D | `M` | EA | BCEG |
| 4E | `N` | DE | ABCEF |
| 4F | `O` | DF | ABCDEF |

```panel
40 @ FB
41 A FE
42 B E7
43 C 97
44 D EB
45 E B7
46 F B6
47 G D7
48 H EE
49 I C8
4A J CB
4B K AE
4C L 87
4D M EA
4E N DE
4F O DF
```

### Font 50-5F {50-5F}

From `LED_FONT` (ASM 7076-7077), at 2950-295F.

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
| 58 | `X` | E0 | CG |
| 59 | `Y` | ED | BCDFG |
| 5A | `Z` | 9B | ABDE |
| 5B | `[` | 97 | ADEF |
| 5C | `\` | E4 | CFG |
| 5D | `]` | D9 | ABCD |
| 5E | `^` | 9C | ABF |
| 5F | `_` | 81 | D |

```panel
50 P BE
51 Q FC
52 R A2
53 S F5
54 T 96
55 U CF
56 V CF
57 W CF
58 X E0
59 Y ED
5A Z 9B
5B [ 97
5C \ E4
5D ] D9
5E ^ 9C
5F _ 81
```

### Font 60-6F {60-6F}

From `LED_FONT` (ASM 7078-7079), at 2960-296F.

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
| 68 | `h` | E6 | CEFG |
| 69 | `i` | C0 | C |
| 6A | `j` | CB | BCDE |
| 6B | `k` | AE | BEFG |
| 6C | `l` | 86 | EF |
| 6D | `m` | EA | BCEG |
| 6E | `n` | E2 | CEG |
| 6F | `o` | E3 | CDEG |

```panel
60 ` 88
61 a FB
62 b E7
63 c A3
64 d EB
65 e BF
66 f B6
67 g FD
68 h E6
69 i C0
6A j CB
6B k AE
6C l 86
6D m EA
6E n E2
6F o E3
```

### Font 70-7F {70-7F}

From `LED_FONT` (ASM 7080-7081), at 2970-297F.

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
| 78 | `x` | E0 | CG |
| 79 | `y` | ED | BCDFG |
| 7A | `z` | 9B | ABDE |
| 7B | `{` | 97 | ADEF |
| 7C | `\|` | 86 | EF |
| 7D | `}` | D9 | ABCD |
| 7E | `~` | 90 | A |
| 7F | DEL | EB | BCDEG |

```panel
70 p BE
71 q FC
72 r A2
73 s F5
74 t A7
75 u C3
76 v C3
77 w C3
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
