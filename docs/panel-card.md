# The panel on one card

The keys at a glance. The [user's guide](panel-guide.md) has the rest.

A hex editor, disassembler and debugger. F is the shift: hold it for
F+key. F on its own is the key F. Start it with C in the monitor (or
`PANEL.HEX` at the SD menu); menu, `SYS`, `End` leaves.

## The keys, wherever they can

```
 7 help        8 up           9 breakpoint  A find again
 4 left, out   5 the menu     6 right, in   B back
 1 go to       2 down         3 undo        C next view
 0 -           F              E -           D enter
```

In the byte, ASCII and line views a digit is data, so these are F+key
there. In the code and debug views and the menus the plain key does it.

C goes round `bYtE`, `AScii`, `codE`, `dEbuG`, and says which.

## Byte view, `C000 3E`, with F held

```
 7 help        8 16 back      9 breakpoint  A find again
 4 back one    5 the menu     6 on one      B drop; come back
 1 go to       2 16 on        3 undo        C next view
 0 (reset)     F              E (monitor)   D follow
```

| Keys | |
|---|---|
| 0-F | Type a byte: two digits store it and move on |
| F+D / F+B | Follow a jump or call / come back from it |
| F+B | Also drops half a byte typed |
| F+3 | Undo (64 kept); it says how many are left |

The ASCII view is the same with seven characters for the byte, and
F+2 / F+8 move 7. The line view (`Edit`, `LinES`) shows text line by
line: F+2 / F+8 are the next line / the one before. Hold F in either to
see the address.

## Code view, `C000 Ld A,01`

```
 7 help        8 the one before  9 breakpoint  A find again
 4 slide back  5 the menu        6 slide on    B come back
 1 go to       2 next            3 undo        C next view
 0 to point    F write here      E set point   D follow
```

| Keys | |
|---|---|
| 2 / 8 | The next instruction / the one before |
| 6 / 4 | Slide a line too long for the display |
| D / B | Follow a jump, call or restart / come back (16 kept) |
| E / 0 | Set the point here / go to it |
| F | Write an instruction here: the chooser |

After the address: `-` a breakpoint, `_` PC, `=` both.

## Writing an instruction (F in the code view)

| Keys | By name | By octal, `176 Ld A,(HL)` |
|---|---|---|
| 8 / 2 | The group; inside a mnemonic, the first operand | y |
| 4 / 6 | The mnemonic; inside one, the second operand | z |
| 9 | Inside a mnemonic: the next sort of operand (register, memory, number) | |
| 1 / 3 | | The quarter of the table, then CB, ED |
| D or 5 | Into the mnemonic; then take the form | Take it |
| A | To octal | To names |
| 0 | HL, then IX, then IY | The same |
| B or F | Back; from the mnemonics, cancel | Cancel |

```
LoAd  brAnch  Arith  LoGic  bit  rot  ShiFt  bLoc  in out  CPU
```

Operands go `A b C d E H L`, `HL bC dE SP`, then memory `(HL) (bC) (dE)
(nn)`, then a number. A value shows as `n`, `nn`, `d` or `Ad`.

Then it asks for what the instruction needs, `n`, `d`, `nn` or `Ad`,
writes it over what is there, and moves on.

## An entry, `Ad C000` or `n  0000`

| Keys | |
|---|---|
| 0-F | Digits shift in |
| F+4 | Rub one out |
| F+D / F+B | Take it / cancel |

## Debug view, `C000_Ld A,01`

```
 7 help        8 registers    9 breakpoint  A trace
 4 step out    5 the menu     6 step into   B code view
 1 set PC      2 step over    3 -           C next view
 0 -           F              E -           D run
```

| Keys | |
|---|---|
| 6 / 2 / 4 | Step into / over a call / out of this routine |
| D / A | Run / trace, until a breakpoint, a return or any key |
| 8 | The registers: 8 / 2 move, D or 5 changes one, 6 looks where it points, B back |
| 9 | A breakpoint at PC, on or off |
| F+4 / F+6 | Slide the line |

Breakpoints are for RAM, 8 at most. A step skips DI. The program's
stack must be in RAM.

## In the menu

| Keys | |
|---|---|
| 8 / 2 | Up and down the list |
| 6 / 4 | Into a list / back out |
| D or 5 | Do it |
| B | Back out; from the top, back to the view |
| F | Back to the view; the menu opens here again |

```
Edit   bYtE AScii LinES diS Goto undo inSt rAnGE
rAnGE  From to FiLL coPY diFF SuM
Find   bYtE StrinG AGAin
run    Go dEbuG HErE trAcE SPY bPtS
SYS    Lo PAGE Port bAud bEEP LoAd boot rESEt End
HELP   the .HLP files on the SD card
```

The left digit: `-` the top list, `┌` first, `├` middle, `└` last. Its
low right segment: a list under this item.

## In HELP

| Keys | |
|---|---|
| 8 / 2 | Up and down the headings; reading, the line before / the next |
| 6 | Into a heading's headings, or its text if it has none |
| D or 5 | Read a heading's text |
| D, or 2 at the last line | Reading: on into the headings under this one |
| 6 / 4 | Reading: slide a long line a window; with F, one character |
| 4 at the start, 5 or B | Reading: back to the heading |
| F | Back to the view; HELP opens here again |

Hold F while reading for the line of how many, `03 - 14`; slid into a
long line, the window of how many, `2 oF 18`.

## From a terminal

`B` at the monitor's menu opens it. `0`-`9` `a`-`f` are the keys, `/`
then a key is F+key, Return is D, Esc is B, Backspace is 4, `?` is
help, and the arrows are 8 2 4 6. Return, Esc, Backspace, `?` and the
arrows work the same in every view. The display is written as a line,
with the lamps after it: `C000 3E ......`.

## The lamps

1 F held, 2 entry, 3 half a byte or more to the right, 4 code, 5 menu,
6 run, 7 beep.

## When it says

| | |
|---|---|
| `Err` | That key does nothing here |
| `no JP` / `nonE` | Nothing to follow / not found |
| `in roM` | No breakpoint, fill or copy in ROM |
| `SYS rAM` / `PAnEL` | A fill or copy would write there |
| `too FAr` | A JR or DJNZ cannot reach |
| `ALiGn` | The debugger is timing its step |
| `StoP` / `rEt` / `bP C007` | A run ended: a key / a return / a breakpoint |
| `no Sd` / `no HLP` | No card / no help files on it |

Stuck: B backs out of most things. F+E is the monitor, and C opens the
panel again. F+0 resets the card.
