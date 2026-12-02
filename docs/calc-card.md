# The calculator on one card

The keys at a glance. The [user's guide](calc-guide.md) has the rest.

RPN, a 16-deep stack. F is the shift: hold it for F+key. F on its own
is the key F.

## With F held

```
 7 help        8 base up      9 record      A again
 4 slide left  5 the tree     6 slide right B clear
 1 -           2 base down    3 undo        C -
 0 (reset)     F              E (monitor)   D enter
```

| Keys | |
|---|---|
| F+D | Enter: X is copied into Y, and the number ends |
| F+5 | The tree of operations; D or 5 does one |
| F+A | Again: the last operation (or the recording) once more |
| F+3 | Undo (8 kept); while typing, drops the number |
| F+8 / F+2 | The base: the line above / below in the table below, round and round |
| F+4 / F+6 | Slide a number too long for six places. bin: the nibble to the left / right. Typing: F+4 rubs out |
| F+7 | Help on what is in front of you (in the tree and LooK: 7) |
| F+9 | Record keys; F+9 again stops, and F+A plays them |
| F+B | Clear: drops the number being typed, else clears X; twice running, clears the stack |
| F+E | Back to the monitor; `G8000` comes back |

## The lines

The left digit says which. A word has all ten; a real has `r`, `h` and
`F`.

| | Line | Type | A B C D | E | F |
|---|---|---|---|---|---|
| `h` | hex | 0-F | digits | digit | digit |
| `u` | unsigned | 0-9 | + - x / | tens: `1E4` | point: a real |
| `c` | low byte as a char | | | | |
| `b` | binary | 0 1; 4 6 move a nibble | | | |
| `d` | signed | 0-9 | + - x / | sign; `EE` tens | point: a real |
| `i` | X as an opcode | | | | |
| `o` | octal, byte by byte | 0-7 | | | |
| `F` | flags `S Z h P n C` | | C: carry | | |
| `q` | 8.8 fixed point | 0-9 | + - x / | sign | point |
| `r` | real | 0-9 | + - x / | sign; `EE` exponent, then E its sign | point |

On `F`, `c` and `i` a digit starts a number on the line last typed on.

## In the tree

| Keys | |
|---|---|
| 8 / 2 | Up and down the list |
| 6 or D / 4 | Into a list / back out |
| D or 5 | Do it, and back to the number |
| 7 | Help on this item |
| B | Back out; from the top, back to the number |
| F | Back to the number |

```
AritH  LoGiC  SHiFt  bit  StAC  bASE  Conv  PEEh
CArrY  dbL    bLoc   ConSt  SCi  SEt   HELP
```

## In LooK (`StAC`, `LooK`)

| Keys | |
|---|---|
| 8 / 2 | Up and down the stack: 0 is X, 1 is Y |
| D or 5 | Copy the one shown into X |
| B, 4 or F | Back to the number |

## In help

| Keys | |
|---|---|
| 2 / 8 | The next and the last line |
| 6 / 4 | Slide a long line a window; with F, one character |
| 4 at the start, 5, B or 7 | Back to where you were |
| D | The manual |
| F | Back to the number |

## The lamps

1 F held, 2 typing, 3 carry, 4 zero, 5 tree, LooK or help, 6 recording.

## From a terminal

`CALC.HEX` takes a line of numbers and words, and writes X out in full:

```
0> 12 34 +
h 002E  u 46  d 46  b 0000 0000 0010 1110  c 2E '.'  F ------
```

| Type | For |
|---|---|
| `12` `-5` `$1F` `1Fh` `%101` `0o17` `'A` | a word |
| `1.5` `2e10` | a real |
| `+ - * /` and the tree's names: `sin` `swap` `16bit` | an operation |
| `sqrt` `exp` `pow` `mod` `not` `peek` `poke` | `root` `E to` `rAiSE` `rESt` `CPL` `bYtE` `Put bY` |
| `enter` `undo` `again` | F+D F+3 F+A |
| `.s` | the stack |
| `?`, `arith.`, `help sin` | the lists; a list's names; what a name does |
| `conv.real` | the `rEAL` in `Conv`, not the first of that name |
| Tab | the keys, and back |

With the keys (Tab, or in the ROM): `0`-`9` `a`-`f` are the keys, `/`
then a key is F+key, Return is F+D, Esc is F+B, Backspace is F+4, `?`
is F+7, and the arrows are F+8 F+2 F+4 F+6. A line that slides on the
display is written whole.
