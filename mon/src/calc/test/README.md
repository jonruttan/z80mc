# Tests for calc

A small Z80 simulator in Python (`z80sim.py`, documented instructions
only) runs the code on the host, with the firmware's entry points
trapped. Nothing here needs the card or x-z80mc.

    x -l asm -- -C Z80 -o float.hex float.asm
    python3 test_core.py         # + - x / compare, 12 000 random sums
    python3 test_functions.py    # the functions, decimal in and out
    python3 test_calc.py         # the calculator, keys in and display out (needs ../calc.hex)
    python3 runcalc.py ../calc.hex '/2 /2 1 2 3 c \r'

The first two compare against Python's own single precision and print
the worst difference, in units of the last place. `test_calc.py` prints
what the display said for each sum, to be read. `runcalc.py` takes keys
as the serial line does: `0`-`9` `a`-`f`, `/x` for F+x, `\r` for F+D.

`consts.py` prints the constants at the end of `../real.asm`.
