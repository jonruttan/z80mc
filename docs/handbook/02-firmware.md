# Firmware v1.5 {SYS15}

The EPROM holds Josh Bensadon's monitor, version 1.5 of July 23, 2017,
for the Z80 Membership Card with the micro-SD board (ASM 1-5, 51; MAN
p.13). It has two monitors: one in the interrupt handler, worked from the
keypad and display, which keeps running while your program runs; and one
for a serial terminal, which stops while your program runs (MAN p.7). It
also has a table of entry points your program can call, a loader for
HEX files from the SD card, and Dave Dunfield's BASIC.

This repository also builds v1.5.1, which is v1.5 with two changes; see
Versions.

```panel
THE EPROM HOLDS JOSH BENSADON'S MONITOR, V15 OF JULY 2017, FOR THE CARD WITH THE MICRO-SD BOARD. IT HAS TWO MONITORS. ONE IS IN THE INTERRUPT HANDLER, IS USED FROM THE KEYPAD AND DISPLAY, AND GOES ON RUNNING WHILE YOUR PROGRAM RUNS. THE OTHER IS FOR A SERIAL TERMINAL, AND STOPS WHILE IT RUNS.
IT ALSO HAS A TABLE OF ENTRY POINTS YOUR PROGRAM CAN CALL, A LOADER FOR HEX FILES FROM THE SD CARD, AND DAVE DUNFIELD'S BASIC. V151, BUILT IN THIS REPOSITORY, IS V15 WITH TWO CHANGES.
```

## Start-up {START}

Every reset, of whatever type, enters at 0000 and runs the same start-up
code. It saves the registers, finds the boards, decides why it was
reset, and then shows the reason with a count of how many times it has
happened (ASM 420-817; MAN p.12).

```panel
EVERY RESET, OF ANY TYPE, ENTERS AT 0000 AND RUNS THE SAME START-UP CODE. IT SAVES THE REGISTERS, FINDS THE BOARDS, DECIDES WHY IT WAS RESET, AND SHOWS THE REASON WITH A COUNT OF HOW MANY TIMES IT HAS HAPPENED.
```

### What it does {STEPS}

<!-- ops: a0000 -->

1. `DI`, `JP 0100` (ASM 359-362). The code at 0100 sets interrupt mode 1,
   puts the ACE in reset, and saves every register, including the
   alternate set, I and R, into FF96-FFAF (ASM 422-462). The PC it saves
   is the word on top of the stack, which is the right PC only when the
   reset came from an RST 0 or from the interrupt handler (MAN p.12).
2. It tests for the front panel and the SIO board and stores the result
   in `HW_LIST` (ASM 488-539).
3. It checks the RAM signature at FF78 to tell a cold start from a warm
   one, and works out the cause (ASM 559-668).
4. It clears FFD4-FFFF, sets up the display, keypad and interrupt
   variables, copies its interrupt dispatch code to FB2A, and enables
   interrupts (ASM 677-760, 6979-6983).
5. It shows the cause on the display. On the console it prints the
   cause, then the version after a cold start, or the count and the
   registers after any other (ASM 712-739, 783-817).
6. On a cold start or a hard reset it offers to boot from the SD card;
   otherwise it goes to the terminal's main menu (ASM 842-875).

```panel
AT 0000 THE EPROM HAS DI AND JP 0100. THE CODE AT 0100 SETS INTERRUPT MODE 1, PUTS THE ACE IN RESET, AND SAVES EVERY REGISTER, WITH THE ALTERNATE SET, I AND R, IN FF96-FFAF.
THE SAVED PC IS THE WORD ON TOP OF THE STACK. IT IS THE RIGHT PC ONLY WHEN THE RESET CAME FROM AN RST 0 OR FROM THE INTERRUPT HANDLER.
NEXT IT TESTS FOR THE FRONT PANEL AND THE SIO BOARD AND STORES THE RESULT IN HW_LIST. IT CHECKS THE SIGNATURE AT FF78 TO TELL A COLD START FROM A WARM ONE, AND FINDS THE CAUSE OF THE RESET.
THEN IT CLEARS FFD4-FFFF, SETS UP THE DISPLAY, KEYPAD AND INTERRUPT VARIABLES, COPIES ITS INTERRUPT DISPATCH CODE TO FB2A, AND ENABLES INTERRUPTS.
LAST IT SHOWS THE CAUSE ON THE DISPLAY AND PRINTS IT ON THE CONSOLE, WITH THE VERSION AFTER A COLD START, OR THE COUNT AND THE REGISTERS AFTER ANY OTHER. AFTER A COLD START OR A HARD RESET IT OFFERS TO BOOT FROM THE SD CARD. OTHERWISE IT GOES TO THE TERMINAL'S MAIN MENU.
```

### Cold or warm {COLD}

<!-- ops: aFF78 -->

Eight bytes at FF78-FF7F hold a signature: F0, E1, D2, C3, B4, A5, 96,
87, each 0F less than the one before (ASM 7264, 579-587, 774-780). When
they are wrong, as after power-up, the start is cold: the reset counters,
error counters and the ACE speed are cleared or set to their defaults,
the console is chosen from the boards found, the user interrupt hook is
pointed at a `RET`, and the saved PC and SP are set to 8000 and FAFC
(ASM 589-624, 7120, 7143). A warm start keeps all of those.

A program that overwrites FF78-FF7F makes the next reset a cold one.

A cold start clears the reset counters, points the user interrupt hook
at a `RET`, and sets the saved PC and SP to 8000 and FAFC (ASM 589-624,
7120, 7143).

```panel
THE SIGNATURE AT FF78-FF7F IS EIGHT BYTES: F0 E1 D2 C3 B4 A5 96 87, EACH 0F LESS THAN THE ONE BEFORE. WHEN THEY ARE WRONG, AS AFTER POWER-UP, THE START IS COLD. A PROGRAM THAT WRITES OVER FF78-FF7F MAKES THE NEXT RESET A COLD ONE.
A COLD START CLEARS THE RESET COUNTERS AND ERROR COUNTERS, SETS THE ACE SPEED TO ITS DEFAULT, CHOOSES THE CONSOLE FROM THE BOARDS FOUND, POINTS THE USER INTERRUPT HOOK AT A RET, AND SETS THE SAVED PC TO 8000 AND THE SAVED SP TO FAFC. A WARM START KEEPS ALL OF THOSE.
```

### Reset causes {CAUSES}

<!-- ops: aFF80 aFF81 aFF82 aFF83 aFF84 aFF85 aFF86 aFF87 -->

The start-up code keeps the cause in `RC_TYPE` (FF80) and counts each
type in FF81-FF87 (ASM 559-576, 7266-7273). It tests them in this order
(ASM 626-668):

| RC_TYPE | Display | Cause | Test |
|---|---|---|---|
| 0 | `COLd 00` | power on, or the signature was overwritten | signature wrong |
| 1 | `SoFt nn` | F and E held on the keypad | flag FF DF = FE |
| 2 | `StEP nn` | one single step done | flag = D1 |
| 3 | `^C nn` | Ctrl-C on the BIT port | flag = CC |
| 4 | `HALt nn` | a HALT instruction | flag = 76 |
| 5 | `F-0 nn` | the F and 0 keys, the hardware reset | F or 0 still down |
| 6 | `RSt0 nn` | an RST 0 instruction | the byte before the saved PC is C7 |
| 7 | `Hard nn` | the reset line, or a jump to 0000 | none of the above |

(MAN p.12.) `nn` is the count for that cause. The flag is
`SOFT_RST_FLAG` at FFDF, which the interrupt handler sets before it
jumps to 0000; start-up clears it each time (ASM 4273-4283, 664-665,
677-679, 7352). The source's comment calls HALT's flag F6, but the code
uses 76 (ASM 4274, 4001, 642).

For causes 5 and 7 the saved PC is only the word that happened to be on
top of the stack (MAN p.12).

FF81-FF87 count the resets of each type (ASM 559-576, 7266-7273). The
step count is at FF82 (ASM 7268). A cold start clears them (ASM
589-624).

```panel
RC_TYPE AT FF80 HOLDS THE CAUSE OF THE LAST RESET AS A NUMBER FROM 0 TO 7. THE DISPLAY SHOWS THE CAUSE WITH A COUNT OF HOW OFTEN IT HAS HAPPENED, SUCH AS COLD 00.
FF81-FF87 COUNT THE RESETS OF EACH TYPE, ONE BYTE EACH. THE STEP COUNT IS AT FF82. A COLD START CLEARS THEM.
THE CAUSES ARE TESTED IN THE ORDER OF THEIR NUMBERS. RST 0, CAUSE 6, IS FOUND BY THE BYTE BEFORE THE SAVED PC BEING C7. HARD, CAUSE 7, MEANS ONLY THAT NO OTHER TEST FITTED: IT IS THE RESET LINE OR A JUMP TO 0000.
FOR CAUSES 5 AND 7 THE SAVED PC IS ONLY THE WORD THAT HAPPENED TO BE ON TOP OF THE STACK.
```

#### Codes {CODES}

`RC_TYPE` at FF80 holds a number from 0 to 7 for the cause of the last
reset, and the display shows the cause with its count (ASM 559-576,
626-668; MAN p.12).

```panel
0 COLD, POWER ON
1 SOFT, F AND E
2 STEP
3 CTRL-C
4 HALT
5 F AND 0 KEYS
6 RST 0
7 HARD
```

#### Flag {FLAG}

<!-- ops: aFFDF -->

`SOFT_RST_FLAG` at FFDF tells the start-up code why the interrupt
handler jumped to 0000: FE for F and E, D1 for a single step, CC for
Ctrl-C, 76 for a HALT. The handler sets it and start-up clears it each
time (ASM 4273-4283, 664-665, 677-679, 7352).

```panel
SOFT_RST_FLAG AT FFDF TELLS THE START-UP CODE WHY THE INTERRUPT HANDLER JUMPED TO 0000. THE HANDLER SETS IT BEFORE THE JUMP, AND START-UP CLEARS IT EACH TIME.
FE F AND E
D1 SINGLE STEP
CC CTRL-C
76 HALT
```

### Auto boot {AUTO}

After a cold start or a hard reset (cause 0 or 7) the firmware prints
"Press M for Monitor" and a row of 30 dots. M goes to the monitor.
Otherwise, when the dots run out: with no boards at all it starts
BASIC; with the SIO board it loads and runs `Z80MC_GO.HEX` from the SD
card, which is the CP/M loader; with the front panel alone it goes
straight to the monitor without waiting (ASM 842-875; MAN p.20).

```panel
AFTER A COLD START OR A HARD RESET, CAUSE 0 OR 7, THE FIRMWARE PRINTS PRESS M FOR MONITOR AND A ROW OF 30 DOTS. PRESSING M GOES TO THE MONITOR.
WHEN THE DOTS RUN OUT, WHAT HAPPENS DEPENDS ON THE BOARDS. WITH NO BOARDS AT ALL IT STARTS BASIC. WITH THE SIO BOARD IT LOADS AND RUNS THE HEX FILE Z80MC_GO FROM THE SD CARD, WHICH IS THE CP/M LOADER.
WITH THE FRONT PANEL ALONE IT GOES STRAIGHT TO THE MONITOR, WITH NO DOTS AND NO WAIT.
```

### Breaking in {STOPS}

Ways back to the monitor from a running program (MAN p.11):

| Way | Needs | Registers |
|---|---|---|
| hold F, press E | front panel, run mode | all saved |
| Ctrl-C on the terminal | BIT port, run mode, front panel, not after an SD load | all saved |
| HALT | front panel, run mode, not after an SD load | all saved |
| RST 0 | — | all saved, PC right |
| F and 0 together | front panel | PC lost |
| JP 0000 | — | PC lost |
| the reset line | — | PC lost |

F-E, Ctrl-C and HALT are noticed by the timer interrupt, so a program
that runs with interrupts off can only be stopped with F-0 (MAN p.4,
p.11). All three work only in run mode, which G, the 4 key and the SD
loader turn on (ASM 4273-4277, 4002, 1548-1549, 5058). Ctrl-C is looked
for in the BIT port's receive buffer, so Ctrl-C typed on the ACE port
is not seen; it must be the latest byte received for ten keypad sweeps
in a row (ASM 4285-4294). The SD loader turns off the HALT test and the
Ctrl-C check, so that CP/M programs may halt and use Ctrl-C (ASM
3993-3995, 5052-5053, 5061).

For F-E, Ctrl-C and HALT, "all saved" leaves out AF' and HL', which
the interrupt handler has used by then (ASM 390-392, 3937-3958).

A program can stop itself with `RST 0` (one byte, C7) and come back to
the monitor with every register saved (ASM 359-362, 428-458, 656-662). G
then carries on after it, though it writes 0000 over the word on top of
the stack (see Go).

```panel
TO STOP A RUNNING PROGRAM, HOLD F AND PRESS E ON THE KEYPAD, TYPE CTRL-C ON THE TERMINAL, OR HAVE THE PROGRAM RUN A HALT. ALL THREE ARE NOTICED BY THE TIMER INTERRUPT, SO THEY NEED THE FRONT PANEL, RUN MODE, AND INTERRUPTS ON. THEY SAVE EVERY REGISTER BUT AF' AND HL', WHICH THE HANDLER HAS USED.
RUN MODE IS TURNED ON BY G, BY THE 4 KEY AND BY THE SD LOADER. THE SD LOADER ALSO TURNS OFF THE HALT TEST AND THE CTRL-C CHECK, SO THAT CP/M PROGRAMS CAN HALT AND USE CTRL-C.
CTRL-C IS LOOKED FOR ONLY IN THE BIT PORT'S RECEIVE BUFFER, SO ONE TYPED ON THE ACE PORT IS NOT SEEN. IT MUST BE THE LATEST BYTE RECEIVED FOR TEN KEYPAD SWEEPS IN A ROW.
RST 0, THE ONE BYTE C7, LETS A PROGRAM STOP ITSELF WITH EVERY REGISTER SAVED AND THE PC RIGHT. G THEN GOES ON AFTER IT, BUT WRITES 0000 OVER THE WORD ON TOP OF THE STACK.
F AND 0 TOGETHER, A JP 0000, AND THE RESET LINE ALSO GET BACK TO THE MONITOR, BUT THE PC IS LOST. A PROGRAM RUNNING WITH INTERRUPTS OFF CAN ONLY BE STOPPED WITH F AND 0, WHICH NEEDS THE FRONT PANEL.
```

## Terminal monitor {SERIAL}

<!-- ops: a0042 -->

The terminal monitor talks to a terminal at 9600 baud, 8 data bits, no
parity, one stop bit, on whichever ports the console uses (MAN p.13).
It prompts "Main Menu >" and takes one-letter commands, upper or lower
case (ASM 940-1004). Enter or any unknown key prints the help.

```panel
THE TERMINAL MONITOR USES A TERMINAL AT 9600 BAUD, 8 DATA BITS, NO PARITY AND ONE STOP BIT, ON WHICHEVER PORTS THE CONSOLE USES. IT PROMPTS MAIN MENU AND TAKES ONE-LETTER COMMANDS IN EITHER CASE. ENTER, OR ANY KEY IT DOES NOT KNOW, PRINTS THE HELP.
MAIN_MENU AT 0042, THE FIRST ENTRY IN THE TABLE OF ENTRY POINTS, IS THE WAY IN TO THIS MONITOR.
```

### Commands {LIST}

| Key | Command |
|---|---|
| D xxxx yyyy | dump memory, a page at a time |
| C xxxx yyyy | dump without pausing |
| E xxxx | edit memory, a byte at a time |
| M xxxx yy yy ... | put bytes into memory |
| G [xxxx] | go: run at xxxx, or at the saved PC |
| W | single step one instruction |
| I xx | read port xx |
| O xx yy | write yy to port xx |
| R [rr [=xxxx]] | show or set registers |
| L | loop-back test: echo keys to the terminal and display |
| T xx yy | RAM test of pages xx to yy |
| V | version and boards |
| H | load an Intel HEX file sent as text |
| X U xxxx | XMODEM upload into memory at xxxx |
| X D xxxx cccc | XMODEM download of cccc 128-byte blocks from xxxx |
| P | ACE speed |
| 1, 2, 3 | console on BIT, ACE or both |
| Y | which port am I on |
| U | read ROM or a RAM bank at 0000-7FFF |
| S | SD card menu |
| B | BASIC |

(ASM 957-1027; MAN p.13.)

Every number is hex. An address may be typed with any number of digits;
only the last four count, so a mistake is fixed by typing on (MAN p.14).
Esc leaves most commands.

```panel
EACH COMMAND IS ONE LETTER, IN EITHER CASE, FOLLOWED BY ITS NUMBERS. ENTER OR AN UNKNOWN KEY PRINTS THE HELP, AND ESC LEAVES MOST COMMANDS.
EVERY NUMBER IS HEX. AN ADDRESS MAY BE TYPED WITH ANY NUMBER OF DIGITS, AND ONLY THE LAST FOUR COUNT, SO A MISTAKE IS FIXED BY TYPING ON.
```

#### Memory and running {RUN}

The commands that show and change memory and registers, and run a
program (ASM 957-1027; MAN p.13).

```panel
D DUMP BY PAGES
C DUMP, NO PAUSE
E EDIT BYTES
M PUT BYTES
G GO
W SINGLE STEP
R REGISTERS
T RAM TEST
```

#### Ports and loading {IO}

The commands for ports, for loading a program, and for the rest of the
firmware (ASM 957-1027; MAN p.13).

```panel
I READ A PORT
O WRITE A PORT
H LOAD HEX TEXT
X XMODEM
S SD CARD MENU
B BASIC
L LOOP-BACK TEST
V VERSION, BOARDS
```

#### Console {CONSOL}

The commands that choose and report the console's port, the ACE speed,
and what is read at 0000-7FFF (ASM 957-962, 1062-1149; MAN p.17-18).

```panel
1 CONSOLE ON BIT
2 CONSOLE ON ACE
3 CONSOLE ON BOTH
Y WHICH PORT
P ACE SPEED
U ROM OR RAM BANK
```

### Dump and enter {D C E}

D shows sixteen bytes a line with their characters, aligned to sixteen,
and pauses at each page; C does the same without pausing (MAN p.14).
Each line of the dump begins with M, so a captured dump sent back to
the terminal as text re-enters itself through the M command, which
skips a semicolon and what follows it (MAN p.14).

E shows each byte, takes a new one, writes it and reads it back; Esc
ends it (MAN p.14).

Reads of 0000-7FFF show the ROM or RAM bank chosen with U; writes go to
the RAM bank (MAN p.18).

```panel
D AND TWO ADDRESSES DUMPS MEMORY FROM THE FIRST TO THE SECOND, SIXTEEN BYTES TO A LINE WITH THEIR CHARACTERS, AND PAUSES AT EACH PAGE. C DOES THE SAME WITH NO PAUSE.
M, AN ADDRESS AND SOME BYTES PUTS THE BYTES INTO MEMORY. EACH LINE OF A DUMP BEGINS WITH M, SO A DUMP THAT WAS CAPTURED AND IS SENT BACK AS TEXT ENTERS ITSELF AGAIN. M SKIPS A SEMICOLON AND WHAT FOLLOWS IT.
E AND AN ADDRESS EDITS MEMORY A BYTE AT A TIME. IT SHOWS EACH BYTE, TAKES A NEW ONE, WRITES IT AND READS IT BACK. ESC ENDS IT.
READS OF 0000-7FFF SHOW THE ROM OR THE RAM BANK CHOSEN WITH U. WRITES THERE GO TO THE RAM BANK.
```

### Go {GO}

G with an address sets the saved PC to it; G alone uses the saved PC
(ASM 1521-1533). Before starting, G checks for RAM just under the saved
SP: it writes AA and then 55 to the byte two below it and reads each
back, and if one does not match it refuses with "STACK NOT IN RAM" and
`SP ERR` on the display (ASM 1535-1545, 1606-1610). Then it turns on
run mode (the run annunciator, register access to the live registers,
the Ctrl-C check), loads every register from FF96-FFAF, pushes 0000 on
the program's stack as a return address, enables interrupts and jumps
to the saved PC through a `JP` it writes at FB53 (ASM 1547-1600; LST
9449).

G puts that 0000 where the saved SP points: it sets SP two bytes above
the saved SP and pushes, so the program starts with SP at the saved SP
and 0000 on top (ASM 1586-1590). For a program started fresh, that word
is its return address. For one going on after a stop, it is the word on
top of the program's stack, and it is lost: whatever the program pushed
last, such as a subroutine's return address, is now 0000 (ASM 428-432,
1586-1590).

A program started with G can end with `RET`, which goes to 0000. The
start-up code then takes the next word up the stack as the PC, which
means nothing, and saves an SP four bytes above where the program
began, so each `RET` and G moves the stack up by four (ASM 428-432; MAN
p.11). Such an ending is normally reported as a hard reset, and after a
hard reset the firmware offers its auto boot: BASIC when no boards are
found, the SD card's `Z80MC_GO.HEX` when the SIO board is, unless M is
pressed during the dots (ASM 842-875). The creep adds up: from the
cold-start SP, FAFC, one such ending puts the saved SP at FB00, in the
firmware's interrupt stack, and after twelve the next G writes over the
interrupt code at FB2A (ASM 621-622, 1535-1545, 1586-1590; LST
9435-9444). `RST 0` is the better ending (see Breaking in).

G does not change the low 32K: it stays as the ROM unless something
else selected RAM.

```panel
G AND AN ADDRESS RUNS A PROGRAM THERE. G ALONE RUNS AT THE SAVED PC. IT TURNS ON RUN MODE, LOADS EVERY REGISTER FROM FF96-FFAF, ENABLES INTERRUPTS, AND JUMPS THROUGH A JP IT WRITES AT FB53. THE LOW 32K STAYS AS IT WAS, WHICH IS THE ROM UNLESS SOMETHING ELSE SELECTED RAM.
G FIRST CHECKS FOR RAM UNDER THE SAVED SP, BY WRITING AA AND THEN 55 TO THE BYTE TWO BELOW IT AND READING EACH BACK. IF ONE DOES NOT MATCH IT REFUSES WITH STACK NOT IN RAM, AND SP ERR ON THE DISPLAY.
G WRITES 0000 WHERE THE SAVED SP POINTS, AS A RETURN ADDRESS. FOR A PROGRAM STARTED FRESH THAT DOES NO HARM. FOR ONE GOING ON AFTER A STOP, THE WORD ON TOP OF ITS STACK, SUCH AS A SUBROUTINE'S RETURN ADDRESS, IS LOST.
A PROGRAM STARTED WITH G CAN END WITH RET, WHICH GOES TO 0000. THAT IS NORMALLY REPORTED AS A HARD RESET, SO THE AUTO BOOT IS OFFERED. RST 0 IS THE BETTER ENDING.
EACH ENDING BY RET LEAVES THE SAVED SP FOUR BYTES HIGHER. FROM THE COLD-START SP, FAFC, ONE ENDING PUTS IT AT FB00, IN THE INTERRUPT STACK, AND AFTER TWELVE THE NEXT G WRITES OVER THE INTERRUPT CODE AT FB2A.
```

### Step {STEP}

W runs one instruction at the saved PC and comes back showing the
registers and `Step nn` (MAN p.15). It is done with the timer: the
handler returns to the program so late in the tic that only one
instruction runs before the next interrupt, so it works on code in ROM
as well as RAM, but it needs the front panel (ASM 4593-4669; MAN p.11).
It starts the instruction through G's loader, so like G it writes 0000
over the word on top of the stack (ASM 4659, 1586-1590), and the
interrupt that ends it leaves HL' holding 1A98 (ASM 390-393, 4662-4663;
LST 4817); Debugging hooks says what that does.

```panel
W RUNS ONE INSTRUCTION AT THE SAVED PC AND COMES BACK SHOWING THE REGISTERS AND THE STEP COUNT. IT IS DONE WITH THE TIMER, SO IT NEEDS THE FRONT PANEL, AND IT STEPS CODE IN ROM AS WELL AS IN RAM.
W STARTS THE INSTRUCTION THROUGH G'S LOADER, SO LIKE G IT WRITES 0000 OVER THE WORD ON TOP OF THE STACK. THE INTERRUPT THAT ENDS THE STEP LEAVES HL' HOLDING 1A98. DEBUGGING HOOKS SAYS WHAT THAT DOES.
```

### Registers {REGS}

R alone shows all registers. R and a name shows one; R name=value sets
it, for example `R BC'=1234` (MAN p.15). Type the name straight after
the R: the monitor prints the space itself, and a typed space gets `?`
(ASM 1196-1197, 1237-1239). Names are AF BC DE HL AF' BC' DE' HL' IX IY
IR PC SP. The manual asks for capitals, but the code makes both letters
upper case, so either works (MAN p.15; ASM 1237-1245). In monitor mode
these are the copies in FF96-FFAF that G loads; in run mode they are
the program's live registers (MAN p.9-10).

```panel
R ALONE SHOWS ALL THE REGISTERS. R AND A NAME SHOWS ONE. R, A NAME, = AND A VALUE SETS IT, AS IN R BC'=1234.
TYPE THE NAME STRAIGHT AFTER THE R. THE MONITOR PRINTS THE SPACE ITSELF, AND A TYPED SPACE GETS A QUESTION MARK. THE NAMES ARE AF BC DE HL AF' BC' DE' HL' IX IY IR PC AND SP, IN EITHER CASE.
IN MONITOR MODE THESE ARE THE COPIES AT FF96-FFAF THAT G LOADS. IN RUN MODE THEY ARE THE PROGRAM'S LIVE REGISTERS.
```

### Ports {PORTS}

`I xx` reads port xx and shows the value; `O xx yy` writes yy to port xx
(ASM 1615-1626). Keep away from 40-5F, which is the front panel (MAN
p.15).

```panel
I AND A PORT NUMBER READS THAT PORT AND SHOWS THE VALUE. O, A PORT NUMBER AND A BYTE WRITES THE BYTE TO THE PORT. KEEP AWAY FROM PORTS 40-5F, WHICH ARE THE FRONT PANEL.
```

### Loading {LOAD}

A program can be sent from the terminal as an Intel HEX file in text,
or by XMODEM (MAN p.16-17).

```panel
A PROGRAM CAN BE SENT FROM THE TERMINAL AS AN INTEL HEX FILE IN TEXT, WITH H, OR BY XMODEM, WITH X.
```

#### HEX load {H LOAD}

H waits for an Intel HEX file sent as text from the terminal. It checks
the digits and every line's checksum, stops at the end record, at Esc,
or when no character comes for 117 counts of `TIMED_GETCHAR`, about 20
seconds on the ACE and 25 on the BIT port, and reports the number of
lines (ASM 2194-2198; MAN p.16-17). The manual says ten seconds. Records for 0000-7FFF go into the RAM bank, even with ROM
selected (MAN p.18-19).

```panel
H WAITS FOR AN INTEL HEX FILE SENT AS TEXT FROM THE TERMINAL. IT CHECKS THE DIGITS AND EVERY LINE'S CHECKSUM, AND AT THE END REPORTS THE NUMBER OF LINES.
THE LOAD STOPS AT THE END RECORD, AT ESC, OR WHEN NO CHARACTER COMES FOR ABOUT 20 SECONDS ON THE ACE OR 25 ON THE BIT PORT. THE MANUAL SAYS TEN SECONDS.
RECORDS FOR 0000-7FFF GO INTO THE RAM BANK, EVEN WITH THE ROM SELECTED.
```

#### XMODEM {TRANSF}

`X U xxxx` receives a file by XMODEM into memory from xxxx; `X D xxxx
cccc` sends cccc blocks of 128 bytes from xxxx. It works out checksum or
CRC from the other end; 1K blocks are not supported (MAN p.16). Ctrl-X a
few times cancels, or it gives up after two minutes. Keep it out of
FA00-FFFF, which the firmware is using (MAN p.16; ASM 7123-7382).

```panel
X U AND AN ADDRESS RECEIVES A FILE BY XMODEM INTO MEMORY FROM THAT ADDRESS. X D, AN ADDRESS AND A COUNT SENDS THAT MANY BLOCKS OF 128 BYTES FROM THE ADDRESS.
CHECKSUM OR CRC IS CHOSEN TO SUIT THE OTHER END. BLOCKS OF 1K ARE NOT SUPPORTED. CTRL-X A FEW TIMES CANCELS, AND THE TRANSFER GIVES UP AFTER TWO MINUTES.
KEEP THE TRANSFER OUT OF FA00-FFFF, WHICH THE FIRMWARE IS USING.
```

### Tests {TESTS}

`T xx yy` tests the RAM pages xx to yy with several march and sequence
tests; pages FA-FF cannot be tested because the firmware is using them
(MAN p.16). L echoes whatever is typed back to the terminal and to the
display until Esc (MAN p.15).

```panel
T AND TWO PAGE NUMBERS TESTS THE RAM PAGES FROM THE FIRST TO THE SECOND WITH SEVERAL MARCH AND SEQUENCE TESTS. PAGES FA-FF CANNOT BE TESTED, BECAUSE THE FIRMWARE IS USING THEM.
L ECHOES WHATEVER IS TYPED BACK TO THE TERMINAL AND TO THE DISPLAY, UNTIL ESC.
```

### Ports and banks {SETUP}

1, 2 and 3 put the console on the BIT port, the ACE, or both; Y says
which port you are typing on; P shows the ACE's speed divisor and takes
a new one; U shows whether 0000-7FFF reads ROM or a RAM bank and takes
0-F or R (ASM 957-962, 1062-1149; MAN p.17-18). See The machine ›
Serial and The machine › Memory map.

```panel
1, 2 AND 3 PUT THE CONSOLE ON THE BIT PORT, ON THE ACE, OR ON BOTH. Y SAYS WHICH PORT YOU ARE TYPING ON.
P SHOWS THE ACE'S SPEED DIVISOR AND TAKES A NEW ONE. U SHOWS WHETHER 0000-7FFF READS THE ROM OR A RAM BANK, AND TAKES 0-F OR R.
```

### SD menu {SDCARD}

S starts the SD card and reads its partition, printing what it finds,
then offers L to list the root directory and load a HEX file, and W to
turn on a "witness" mode that shows the file as it loads and asks before
running it; W only sets it, it does not turn it off (ASM 5040-5127,
5382-5394; MAN p.19). The file is loaded, then the
low 32K is switched to RAM and the program runs at the address of the
file's first data record (ASM 5376-5580; MAN p.19). To start somewhere
else, put a one-byte record for the start address first in the file
(MAN p.20). The start address is taken only from the first file loaded
after S: S clears the flag that says it is set, and loading sets it
(ASM 5079-5080, 5535-5541). A second file picked from the list, after
the first returned to it, runs at the first file's address; press Esc
and S again before loading another.

S also copies the interrupt entry at 0038 into the RAM under the ROM,
turns off the HALT test and the Ctrl-C check, and turns on run mode,
ready for CP/M (ASM 5045-5069).

```panel
S STARTS THE SD CARD AND READS ITS PARTITION, PRINTING WHAT IT FINDS. THEN L LISTS THE ROOT DIRECTORY AND LOADS A HEX FILE, AND W TURNS ON A WITNESS MODE THAT SHOWS THE FILE AS IT LOADS AND ASKS BEFORE RUNNING IT. W ONLY TURNS IT ON, NEVER OFF.
AFTER THE FILE IS LOADED THE LOW 32K IS SWITCHED TO RAM AND THE PROGRAM RUNS AT THE ADDRESS OF THE FILE'S FIRST DATA RECORD. TO START SOMEWHERE ELSE, PUT A ONE-BYTE RECORD FOR THE START ADDRESS FIRST IN THE FILE.
THE START ADDRESS IS TAKEN ONLY FROM THE FIRST FILE LOADED AFTER S. A SECOND FILE CHOSEN FROM THE LIST, AFTER THE FIRST RETURNED TO IT, RUNS AT THE FIRST FILE'S ADDRESS. PRESS ESC AND S AGAIN BEFORE LOADING ANOTHER.
S ALSO COPIES THE INTERRUPT ENTRY AT 0038 INTO THE RAM UNDER THE ROM, TURNS OFF THE HALT TEST AND THE CTRL-C CHECK, AND TURNS ON RUN MODE, READY FOR CP/M.
```

## Keypad monitor {PAD}

The keypad monitor is part of the timer interrupt, so it runs whether
the CPU is in the monitor or running your program (MAN p.7). A key
starts a command; most then want hex digits, and every key must follow
the last within about three seconds or the command lapses. A key held
two seconds repeats (MAN p.7).

```panel
THE KEYPAD MONITOR IS PART OF THE TIMER INTERRUPT, SO IT RUNS WHETHER THE CPU IS IN THE MONITOR OR RUNNING YOUR PROGRAM.
A KEY STARTS A COMMAND, AND MOST COMMANDS THEN TAKE HEX DIGITS. EACH KEY MUST FOLLOW THE LAST WITHIN ABOUT THREE SECONDS OR THE COMMAND LAPSES. A KEY HELD FOR TWO SECONDS REPEATS.
```

### Keys {LIST}

| Key | Command |
|---|---|
| 0 | show a register: then 1-D picks which |
| 4 | go: run at the saved PC |
| 5 | read an input port: then two digits |
| 6 | write an output port: two digits of port, two of data |
| 7 | single step |
| 9 | choose ROM or a RAM bank for reading 0000-7FFF |
| A | next: memory, register or port |
| B | back: memory, register or port |
| D | alter what is shown |
| E | show memory: then four digits |
| F and E | break into a running program |
| F and 0 | reset the Z80 |

(ASM 4333-4364; MAN p.8-11.)

```panel
A GOES TO THE NEXT ADDRESS, REGISTER OR PORT, AND B GOES BACK TO THE ONE BEFORE. D ALTERS WHAT IS SHOWN.
F WITH E BREAKS INTO A RUNNING PROGRAM. F WITH 0 RESETS THE Z80.
```

#### Command keys {0-E}

The keys that start a command (ASM 4333-4364; MAN p.8-11).

```panel
0 SHOW A REGISTER
4 GO AT SAVED PC
5 READ A PORT
6 WRITE A PORT
7 SINGLE STEP
9 ROM OR RAM BANK
E SHOW MEMORY
D ALTER
```

### Memory {ADDR}

E, then four digits, shows the address on d1-d4 and its contents on
d6-d7, updated as it changes. A steps forward and B back. D, then two
digits, writes a byte and steps on, so a run of bytes can be typed in
one go; let it lapse to stop (MAN p.9).

```panel
E AND FOUR DIGITS SHOWS THAT ADDRESS ON D1-D4 AND THE BYTE THERE ON D6-D7, AND GOES ON SHOWING THE BYTE AS IT CHANGES. A STEPS TO THE NEXT ADDRESS AND B TO THE ONE BEFORE.
D AND TWO DIGITS WRITES A BYTE AND STEPS ON, SO A RUN OF BYTES CAN BE TYPED IN ONE GO. LET IT LAPSE TO STOP.
```

### Registers {REGS}

0, then a key, shows a register (MAN p.9; ASM 1680-1692, 4729-4736):

| Key | Register | | Key | Register |
|---|---|---|---|---|
| 1 | SP | | 8 | IY |
| 2 | AF | | 9 | IR |
| 3 | BC | | A | AF' |
| 4 | DE | | B | BC' |
| 5 | HL | | C | DE' |
| 6 | PC | | D | HL' |
| 7 | IX | | | |

D, then four digits, changes it. In monitor mode this changes the saved
copy that 4 loads. In run mode it changes the live register, except SP;
changing PC makes the program carry on from the new address (MAN p.9-10).

```panel
0 AND THEN A KEY FROM 1 TO D SHOWS A REGISTER. D AND FOUR DIGITS THEN CHANGES IT.
IN MONITOR MODE THIS CHANGES THE SAVED COPY THAT THE 4 KEY LOADS. IN RUN MODE IT CHANGES THE LIVE REGISTER, BUT NOT SP. CHANGING PC MAKES THE PROGRAM GO ON FROM THE NEW ADDRESS.
```

#### SP to IY {1-8}

0, then 1 to 8, shows SP, AF, BC, DE, HL, PC, IX or IY (MAN p.9; ASM
1680-1692, 4729-4736).

```panel
1 SP
2 AF
3 BC
4 DE
5 HL
6 PC
7 IX
8 IY
```

#### IR and the alternates {9-D}

0, then 9 to D, shows IR or one of the alternate pairs (MAN p.9; ASM
1680-1692, 4729-4736).

```panel
9 IR
A AF'
B BC'
C DE'
D HL'
```

### Ports {PORTS}

5, then two digits, shows `inPP xx` and keeps reading the port. 6, then
two digits for the port and two for the data, writes it and shows
`ouPP xx`; more data can be typed before it lapses (MAN p.11).

```panel
5 AND TWO DIGITS SHOWS IN, THE PORT AND ITS VALUE, AND GOES ON READING THE PORT.
6, TWO DIGITS FOR THE PORT AND TWO FOR THE DATA WRITES THE BYTE AND SHOWS OU, THE PORT AND THE VALUE. MORE DATA CAN BE TYPED BEFORE IT LAPSES.
```

### Run {RUN}

Set PC with 0 6 D, then press 4. The monitor annunciator goes out and
the run one lights, and the program runs with the saved registers, as
the terminal's G does (MAN p.11; ASM 4337). F and E bring it back.

```panel
TO RUN A PROGRAM, SET THE PC WITH 0, 6, D AND FOUR DIGITS, THEN PRESS 4. THE MONITOR ANNUNCIATOR GOES OUT, THE RUN ONE LIGHTS, AND THE PROGRAM RUNS WITH THE SAVED REGISTERS, AS THE TERMINAL'S G DOES. F WITH E BRINGS IT BACK.
```

### Bank key {SELECT}

9 shows `rom` or `ram n`. Pressing 9 again within the time-out steps
from ROM to bank 0, through bank F, and back to ROM, writing the bank to
port CC each time (ASM 4550-4588; MAN p.18). F with A does the same
(ASM 4359). It changes what the monitor reads at 0000-7FFF.

```panel
9 SHOWS ROM, OR RAM AND THE BANK NUMBER. PRESSING 9 AGAIN BEFORE IT LAPSES STEPS FROM ROM TO BANK 0, ON THROUGH BANK F, AND BACK TO ROM, WRITING THE BANK TO PORT CC EACH TIME. F WITH A DOES THE SAME.
THE CHOICE CHANGES WHAT THE MONITOR READS AT 0000-7FFF.
```

### Display {SCREEN}

What the digits can be showing (MAN p.7):

- the reset cause, such as `COLd 00`;
- an address and the byte there, such as `FFF1 xx`;
- a register and its value, such as `HL xxxx`;
- an input port and its value, `inPP xx`;
- an output port and the value sent, `ouPP xx`;
- the ROM or RAM bank chosen.

The annunciators show the mode and what the monitor is waiting for; see
The machine › Front panel › Annunciators.

```panel
THE DIGITS SHOW ONE OF THESE AT A TIME. THE ANNUNCIATORS SHOW THE MODE AND WHAT THE MONITOR IS WAITING FOR.
COLD 00 RESET CAUSE
AAAA DD MEMORY
HL DDDD REGISTER
INPP DD INPUT PORT
OUPP DD OUTPUT PORT
ROM OR RAM N BANK
```

## Entry points {ENTRY}

From 0042 to 00F4 the EPROM holds a table of jumps to firmware routines,
three bytes each, so that programs can call them at fixed addresses
(ASM 7392-7459; LST 9683-9749). The table is broken at 0066, where the
Z80's NMI enters.

```panel
FROM 0042 TO 00F4 THE EPROM HOLDS A TABLE OF JUMPS TO FIRMWARE ROUTINES, THREE BYTES EACH, SO THAT PROGRAMS CAN CALL THEM AT FIXED ADDRESSES. THE TABLE IS BROKEN AT 0066, WHERE THE Z80'S NMI ENTERS.
```

### Rules {RULES}

- Call with `CALL 00nn` from code in 8000-FFFF, with the stack there
  too, and the EPROM selected at 0000-7FFF. Code running in the low
  RAM, such as a CP/M program, has to switch to the EPROM around the
  call, and its strings must be copied above 8000 first; CP/M's BIOS on
  this card does this (GO 956-989; cpm/src/test/cpm-test.asmx 5-8, 38-55).
- Unless the table below says a register is kept, assume it is changed.
  A, F and HL are the ones most often changed.
- Carry or zero returns a status; each routine says which.
- The console routines work on whatever port `SET_IO` chose.
- The SD routines expect the card and its FAT to have been set up
  already, which the S command and the auto boot do (ASM 5040-5075).
  The set-up routines are not in the table.

```panel
CALL AN ENTRY POINT FROM CODE IN 8000-FFFF, WITH THE STACK THERE TOO AND THE EPROM SELECTED AT 0000-7FFF. CODE IN THE LOW RAM, SUCH AS A CP/M PROGRAM, MUST SWITCH TO THE EPROM AROUND THE CALL AND COPY ITS STRINGS ABOVE 8000 FIRST. CP/M'S BIOS ON THIS CARD DOES THAT.
UNLESS A ROUTINE'S PAGE SAYS A REGISTER IS KEPT, ASSUME IT IS CHANGED. A, F AND HL ARE THE ONES MOST OFTEN CHANGED. CARRY OR ZERO RETURNS A STATUS, AND EACH ROUTINE SAYS WHICH.
THE CONSOLE ROUTINES USE WHATEVER PORT SET_IO CHOSE. THE SD ROUTINES NEED THE CARD AND ITS FAT SET UP ALREADY, WHICH THE S COMMAND AND THE AUTO BOOT DO. THE SET-UP ROUTINES ARE NOT IN THE TABLE.
```

### Console {CONSOL}

<!-- ops: a0048 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 0045 | PUT_CHAR | A = character | all registers kept (ASM 3259-3272) |
| 0048 | GET_POS | | A = column of the console's cursor (ASM 3227-3233) |
| 004B | GET_CHAR | | waits; A = character; echoes it if echo is on and it is 20-9F: the test is `CP ' '` then `RET M`, so control codes and A0-FF are not echoed (ASM 3247-3254) |
| 004E | RX_COUNT | | A = bytes waiting in the BIT port's buffer; from the ACE, only 1 if a byte is ready; HL kept (ASM 3286-3300, 3458-3463, 3506-3512) |
| 0051 | IN_CHAR | | C = 0, A = character; C = 1, none waiting; does not wait (ASM 3307-3311) |
| 0054 | TIMED_GETCHAR | A = counts to wait, each 15 × 256 polls: about 0.16 s on the ACE, 0.2 s on the BIT port, 0.28 s on both, though the comment says half a second (ASM 3306, 3355-3363) | C = 0, A = character; C = 1, timed out (ASM 3352-3367) |
| 005D | SET_ECHO | A = 0 off, else on | (ASM 6921-6922) |
| 00B6 | SET_IO | C = 1 BIT, 2 ACE, 3 both | C flag = 1 if that board is missing; 3 with one board takes that one. C = 4, meant for the display and keypad, always fails: the code has cleared C before it tests for 4 (ASM 3174-3223) |

(Addresses LST 9683-9749.)

```panel
THE CONSOLE ROUTINES SEND AND RECEIVE CHARACTERS ON WHATEVER PORT SET_IO CHOSE.
GET_POS AT 0048 RETURNS IN A THE COLUMN OF THE CONSOLE'S CURSOR.
```

#### PUT_CHAR {PUT}

<!-- ops: a0045 -->

`PUT_CHAR` at 0045 sends the character in A to the console. All
registers are kept (ASM 3259-3272).

```panel
PUT_CHAR AT 0045 SENDS THE CHARACTER IN A TO THE CONSOLE, ON WHATEVER PORT SET_IO CHOSE. ALL REGISTERS ARE KEPT.
```

#### GET_CHAR {GET}

<!-- ops: a004B -->

`GET_CHAR` at 004B waits for a character and returns it in A. It echoes
the character if echo is on and it is 20-9F (ASM 3247-3254).

```panel
GET_CHAR AT 004B WAITS FOR A CHARACTER FROM THE CONSOLE AND RETURNS IT IN A.
IF ECHO IS ON, IT ECHOES A CHARACTER FROM 20 TO 9F. CONTROL CODES AND A0-FF ARE NOT ECHOED. SET_ECHO TURNS THE ECHO ON AND OFF.
```

#### RX_COUNT {RXCNT}

<!-- ops: a004E -->

`RX_COUNT` at 004E returns in A the bytes waiting in the BIT port's
buffer; from the ACE, only 1 if a byte is ready. HL is kept (ASM
3286-3300, 3458-3463, 3506-3512).

```panel
RX_COUNT AT 004E RETURNS IN A THE NUMBER OF BYTES WAITING IN THE BIT PORT'S RECEIVE BUFFER. FROM THE ACE IT RETURNS ONLY 1 IF A BYTE IS READY. HL IS KEPT.
```

#### IN_CHAR {IN}

<!-- ops: a0051 -->

`IN_CHAR` at 0051 does not wait: carry clear, A is the character; carry
set, none was waiting (ASM 3307-3311).

```panel
IN_CHAR AT 0051 READS A CHARACTER FROM THE CONSOLE BUT DOES NOT WAIT FOR ONE. CARRY CLEAR MEANS A HOLDS THE CHARACTER. CARRY SET MEANS NONE WAS WAITING.
```

#### TIMED_GETCHAR {TIMED}

<!-- ops: a0054 -->

`TIMED_GETCHAR` at 0054 waits for a character for A counts, each about
0.16 s on the ACE, 0.2 s on the BIT port and 0.28 s on both. Carry
clear, A is the character; carry set, it timed out (ASM 3352-3367).

```panel
TIMED_GETCHAR AT 0054 WAITS FOR A CHARACTER FOR THE NUMBER OF COUNTS IN A. CARRY CLEAR MEANS A HOLDS THE CHARACTER. CARRY SET MEANS IT TIMED OUT.
ONE COUNT IS ABOUT 160 MS ON THE ACE, 200 MS ON THE BIT PORT AND 280 MS ON BOTH, THOUGH THE SOURCE'S COMMENT SAYS HALF A SECOND.
```

#### SET_ECHO {ECHO}

<!-- ops: a005D aFFF2 -->

`SET_ECHO` at 005D turns `GET_CHAR`'s echo off with A = 0 and on with
any other value (ASM 6921-6922). The state is kept in `ECHO_STATE` at
FFF2 (ASM 7206-7381).

```panel
SET_ECHO AT 005D TURNS GET_CHAR'S ECHO OFF WHEN A IS 0, AND ON FOR ANY OTHER VALUE. THE STATE IS HELD IN ECHO_STATE AT FFF2.
```

#### SET_IO {SET_IO}

<!-- ops: a00B6 aFF94 -->

`SET_IO` at 00B6 chooses the console from register C: 1 the BIT port,
2 the ACE, 3 both. It returns carry set if that board is missing; 3
with one board takes that one. C = 4 always fails (ASM 3174-3223). The
choice is kept in `HW_SETIO` at FF94.

```panel
SET_IO AT 00B6 CHOOSES THE CONSOLE FROM THE VALUE IN REGISTER C, AND RETURNS CARRY SET IF THAT BOARD IS MISSING. THE CHOICE IS HELD IN HW_SETIO AT FF94.
WITH C=3 AND ONLY ONE BOARD FITTED, IT TAKES THAT ONE. C=4, MEANT FOR THE DISPLAY AND KEYPAD, ALWAYS FAILS.
C=1 BIT PORT
C=2 ACE
C=3 BOTH
```

### Printing {PRINT}

<!-- ops: a006B a006E a0074 a0077 a007A a007D a0080 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 0057 | PRINT | HL = string ending in 00 | AF kept; HL just past the 00 (ASM 1990-1998) |
| 006B | PUT_VERSION | | prints the version and boards (ASM 1165-1189) |
| 006E | PUT_HEX | A, low four bits | one hex digit (ASM 2075-2076) |
| 0071 | PUT_BYTE | A | two hex digits; AF kept (ASM 2058-2070) |
| 0074 | PUT_BC | BC | four hex digits (ASM 2020-2024) |
| 0077 | PUT_DE | DE | four hex digits (ASM 2029-2033) |
| 007A | PUT_HL | HL | four hex digits (ASM 2038-2042) |
| 007D | PUT_SPACE | | a space (ASM 2095-2097) |
| 0080 | PUT_NEW_LINE | | CR, LF (ASM 2105-2107) |

```panel
PUT_BC AT 0074, PUT_DE AT 0077 AND PUT_HL AT 007A EACH PRINT THAT REGISTER PAIR ON THE CONSOLE AS FOUR HEX DIGITS.
PUT_HEX AT 006E PRINTS THE LOW FOUR BITS OF A AS ONE HEX DIGIT.
PUT_SPACE AT 007D PRINTS A SPACE, AND PUT_NEW_LINE AT 0080 PRINTS CR AND LF.
PUT_VERSION AT 006B PRINTS THE VERSION AND THE BOARDS.
```

#### PRINT {STRING}

<!-- ops: a0057 -->

`PRINT` at 0057 prints the string at HL, which ends in 00. AF is kept
and HL is left just past the 00 (ASM 1990-1998).

```panel
PRINT AT 0057 PRINTS ON THE CONSOLE THE STRING THAT HL POINTS AT, WHICH ENDS IN A 00 BYTE. AF IS KEPT, AND HL IS LEFT JUST PAST THE 00.
```

#### PUT_BYTE {BYTE}

<!-- ops: a0071 -->

`PUT_BYTE` at 0071 prints A as two hex digits and keeps AF (ASM
2058-2070).

```panel
PUT_BYTE AT 0071 PRINTS A ON THE CONSOLE AS TWO HEX DIGITS. AF IS KEPT.
```

### Input {INPUT}

| Addr | Name | In | Out |
|---|---|---|---|
| 0083 | GET_BYTE | | skips spaces, then returns as soon as two hex digits are typed: C = 0, A = the byte; one digit then a space also gives C = 0; C = 1: A = the other key that ended it, and a lone digit before it is lost (ASM 1884-1921) |
| 0086 | GET_WORD | | C = 1: DE = the word typed, A = the key that ended it; C = 0: no digits, A = the key (ASM 1929-1953) |
| 0089 | GET_HEX | | C = 0: A = the value of one hex key; C = 1: A = the key (ASM 1957-1966) |

GET_WORD's carry means the opposite of GET_BYTE's: carry set means a
word was typed (ASM 1938-1942, 1521-1522).

```panel
THESE READ HEX TYPED AT THE CONSOLE. THE CARRY FLAG SAYS WHETHER A NUMBER WAS TYPED, BUT NOT THE SAME WAY ROUND IN EACH. GET_WORD SETS CARRY WHEN A WORD WAS TYPED, WHILE GET_BYTE AND GET_HEX CLEAR IT.
```

#### GET_BYTE {BYTE}

<!-- ops: a0083 -->

`GET_BYTE` at 0083 skips spaces, then returns as soon as two hex digits
are typed: carry clear, A is the byte. Carry set: A is the other key
that ended it, and a lone digit before it is lost (ASM 1884-1921).

```panel
GET_BYTE AT 0083 SKIPS SPACES, THEN RETURNS AS SOON AS TWO HEX DIGITS ARE TYPED, WITH CARRY CLEAR AND THE BYTE IN A. ONE DIGIT AND THEN A SPACE ALSO GIVES CARRY CLEAR.
CARRY SET MEANS ANOTHER KEY ENDED IT, AND A HOLDS THAT KEY. A LONE DIGIT TYPED BEFORE THAT KEY IS LOST.
```

#### GET_WORD {WORD}

<!-- ops: a0086 -->

`GET_WORD` at 0086 returns carry set when a word was typed: DE is the
word and A the key that ended it. Carry clear: no digits, A is the key
(ASM 1929-1953). Its carry is the opposite of `GET_BYTE`'s.

```panel
GET_WORD AT 0086 READS A HEX WORD FROM THE CONSOLE. CARRY SET MEANS A WORD WAS TYPED: DE HOLDS IT, AND A HOLDS THE KEY THAT ENDED IT. CARRY CLEAR MEANS NO DIGITS WERE TYPED, AND A HOLDS THE KEY.
CARRY HERE MEANS THE OPPOSITE OF GET_BYTE'S CARRY.
```

#### GET_HEX {HEX}

<!-- ops: a0089 -->

`GET_HEX` at 0089 takes one key: carry clear, A is the value of the
hex key; carry set, A is the key (ASM 1957-1966).

```panel
GET_HEX AT 0089 TAKES ONE KEY FROM THE CONSOLE. CARRY CLEAR MEANS IT WAS A HEX KEY, AND A HOLDS ITS VALUE. CARRY SET MEANS IT WAS NOT, AND A HOLDS THE KEY.
```

### Time {DELAY}

<!-- ops: aFFF0 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 0060 | DELAY_C | C = count | waits about C × 110 ms by instruction count, more with interrupts on; C = 0 is 256; BC kept (ASM 2117-2127) |
| 0063 | DELAY_A | A = milliseconds, 0-255 | waits for the tic counter; needs the front panel's timer (ASM 2134-2140) |
| 005A | BEEP | A = length | sounds the beeper for A keypad sweeps, about 29 ms each (ASM 6918-6919, 4253-4262) |

The source says DELAY_C waits 100 ms per count. Its inner loop runs
256 + 255 + ... + 1 times at 13 T each, about 107 ms at 4 MHz before
interrupts (ASM 2117-2125).

The 16-bit tic counter at FFF0 counts milliseconds and can be read
directly (ASM 3971-3974, 7375).

```panel
THESE ROUTINES WAIT FOR A TIME OR SOUND THE BEEPER.
THE TIC COUNTER AT FFF0 IS 16 BITS AND COUNTS MILLISECONDS. A PROGRAM CAN READ IT DIRECTLY.
```

#### DELAY_C {DELAYC}

<!-- ops: a0060 -->

`DELAY_C` at 0060 waits about C × 110 ms by instruction count, more
with interrupts on. C = 0 is 256. BC is kept (ASM 2117-2127).

```panel
DELAY_C AT 0060 WAITS ABOUT 110 MS FOR EACH COUNT IN C. C=0 COUNTS AS 256. BC IS KEPT.
IT TIMES BY COUNTING INSTRUCTIONS, SO IT WAITS LONGER WITH INTERRUPTS ON. THE SOURCE SAYS 100 MS A COUNT, BUT THE LOOP TAKES ABOUT 107 MS BEFORE INTERRUPTS.
```

#### DELAY_A {DELAYA}

<!-- ops: a0063 -->

`DELAY_A` at 0063 waits A milliseconds, 0-255, by the tic counter, so
it needs the front panel's timer (ASM 2134-2140).

```panel
DELAY_A AT 0063 WAITS THE NUMBER OF MILLISECONDS IN A, FROM 0 TO 255. IT WAITS ON THE TIC COUNTER, SO IT NEEDS THE FRONT PANEL'S TIMER.
```

#### BEEP {BEEP}

<!-- ops: a005A aFFB2 -->

`BEEP` at 005A sounds the beeper for A keypad sweeps, about 29 ms each
(ASM 6918-6919, 4253-4262). The count is kept in `BEEP_TO` at FFB2.

```panel
BEEP AT 005A SOUNDS THE BEEPER FOR THE NUMBER OF KEYPAD SWEEPS IN A, ABOUT 29 MS EACH. THE COUNT IS HELD IN BEEP_TO AT FFB2.
```

### Data {DATA}

Routines that convert characters, work on memory, and do 32-bit
arithmetic (ASM 6744-6916).

```panel
THESE ROUTINES CONVERT CHARACTERS, FILL AND READ MEMORY, AND DO 32 BIT ARITHMETIC.
```

#### Conversion {ASCII}

<!-- ops: a00B0 a00B3 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 00AA | ASC2BIN | HL = two hex characters, DE = where to put the byte | C = 0: (DE) = the byte, HL + 2; C = 1: not hex (ASM 6888-6916) |
| 00AD | ASC2HEX | A = a character | C = 0: A = its value 0-F; C = 1: not hex (ASM 1968-1984) |
| 00B0 | HEX2ASC | A, low four bits | A = '0'-'9' or 'A'-'F' (ASM 2081-2086) |
| 00B3 | TO_UPPER | A | a-z become A-Z, other values kept (ASM 6873-6878) |

```panel
HEX2ASC AT 00B0 TURNS THE LOW FOUR BITS OF A INTO THE CHARACTER FOR THAT HEX DIGIT, 0-9 OR A-F, IN A.
TO_UPPER AT 00B3 TURNS A SMALL LETTER IN A INTO ITS CAPITAL, AND KEEPS ANY OTHER VALUE.
```

#### ASC2BIN {2BIN}

<!-- ops: a00AA -->

`ASC2BIN` at 00AA turns the two hex characters at HL into a byte
stored at DE. Carry clear: done, HL + 2; carry set: not hex (ASM
6888-6916).

```panel
ASC2BIN AT 00AA TURNS THE TWO HEX CHARACTERS AT HL INTO A BYTE AND STORES IT AT DE. CARRY CLEAR MEANS THE BYTE WAS STORED AND HL HAS MOVED ON BY 2. CARRY SET MEANS THE CHARACTERS WERE NOT HEX.
```

#### ASC2HEX {2HEX}

<!-- ops: a00AD -->

`ASC2HEX` at 00AD turns the character in A into its value: carry
clear, A is 0-F; carry set, not hex (ASM 1968-1984).

```panel
ASC2HEX AT 00AD TURNS THE CHARACTER IN A INTO ITS VALUE. CARRY CLEAR MEANS A HOLDS THE VALUE, 0-F. CARRY SET MEANS THE CHARACTER WAS NOT HEX.
```

#### Memory {ADDR}

<!-- ops: a0092 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 008C | CLEAR_BLOCK | HL = start, B = count (0 is 256) | that many bytes set to 00; HL past them (ASM 1637-1640) |
| 008F | LD_HL_HL | HL = address | HL = the word stored there; A changed (ASM 2151-2155) |
| 0092 | ADD_HL_A | HL, A | HL = HL + A, unsigned (ASM 2144-2148) |

```panel
ADD_HL_A AT 0092 ADDS A, AS AN UNSIGNED BYTE, TO HL AND LEAVES THE SUM IN HL.
```

#### CLEAR_BLOCK {CLEAR}

<!-- ops: a008C -->

`CLEAR_BLOCK` at 008C sets B bytes from HL to 00; B = 0 is 256. HL is
left past them (ASM 1637-1640).

```panel
CLEAR_BLOCK AT 008C SETS B BYTES TO 00, STARTING AT HL. B=0 COUNTS AS 256. HL IS LEFT JUST PAST THEM.
```

#### LD_HL_HL {LD HL}

<!-- ops: a008F -->

`LD_HL_HL` at 008F loads HL with the word stored at the address in HL.
A is changed (ASM 2151-2155).

```panel
LD_HL_HL AT 008F LOADS HL WITH THE WORD STORED AT THE ADDRESS IN HL. A IS CHANGED.
```

#### 32-bit {32 BIT}

<!-- ops: a0095 a0098 a00A1 a00A4 a00A7 -->

These work on a 32-bit number in BCDE, B the high byte and E the low,
against four bytes in memory at HL, low byte first (ASM 6744-6835):

| Addr | Name | Does |
|---|---|---|
| 0095 | MOV_32_HL | BCDE = (HL); HL kept |
| 0098 | MOV_HL_32 | (HL) = BCDE; HL kept |
| 009B | ADD_32_HL | BCDE = BCDE + (HL); HL left past the four bytes; carry out |
| 009E | CMP_HL_32 | compare BCDE with (HL), high byte first; Z set when equal |
| 00A1 | INC_32 | BCDE + 1 |
| 00A4 | DEC_32 | BCDE − 1 |
| 00A7 | TSTZ_32 | Z set when BCDE is 0 |

All but the two moves change A (ASM 6745-6768).

The moves, `INC_32`, `DEC_32` and `TSTZ_32` (ASM 6744-6835).
`MOV_32_HL` loads BCDE from (HL) and `MOV_HL_32` stores it there, both
keeping HL; `TSTZ_32` sets Z when BCDE is 0.

```panel
THE 32 BIT ROUTINES USE A NUMBER IN BCDE, WITH B THE HIGH BYTE AND E THE LOW, AND FOUR BYTES IN MEMORY AT HL, LOW BYTE FIRST. ALL BUT THE TWO MOVES CHANGE A.
MOV_32_HL AT 0095 LOADS BCDE FROM THE FOUR BYTES AT HL, AND MOV_HL_32 AT 0098 STORES BCDE THERE. BOTH KEEP HL.
INC_32 AT 00A1 ADDS 1 TO BCDE, AND DEC_32 AT 00A4 TAKES 1 FROM IT.
TSTZ_32 AT 00A7 SETS Z WHEN BCDE IS 0.
```

#### ADD_32_HL {ADD 32}

<!-- ops: a009B -->

`ADD_32_HL` at 009B adds the four bytes at HL to BCDE, leaves HL past
the four bytes, and returns the carry out. A is changed (ASM
6744-6835).

```panel
ADD_32_HL AT 009B ADDS THE FOUR BYTES AT HL TO BCDE AND RETURNS THE CARRY OUT IN THE CARRY FLAG. HL IS LEFT PAST THE FOUR BYTES, AND A IS CHANGED.
```

#### CMP_HL_32 {CP 32}

<!-- ops: a009E -->

`CMP_HL_32` at 009E compares BCDE with the four bytes at HL, high byte
first; Z is set when they are equal. A is changed (ASM 6744-6835).

```panel
CMP_HL_32 AT 009E COMPARES BCDE WITH THE FOUR BYTES AT HL, HIGH BYTE FIRST. Z IS SET WHEN THEY ARE EQUAL. A IS CHANGED.
```

### Display and keys {LED}

<!-- ops: aFFE0 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 00BC | LED_UPDATE | A = time-out, 0 for none | takes the display and keys from the keypad monitor (ASM 6924-6929) |
| 00B9 | IC_KEY | | Z = 1: no key; Z = 0: A = key code 80-9E (ASM 3439-3451) |
| 00C5 | LED_HOME | | cursor to d1 (ASM 3393-3397) |
| 00C8 | LED_PUT_CHAR | C = character | shows it at the cursor and moves on; 0C clears, 0D returns to d1; changes A, B, HL (ASM 3408-3437) |
| 00CB | LED_PRINT | HL = string ending in 00 | AF, BC kept (ASM 4964-4980) |
| 00CE | LED_PUT_BYTE | A | two hex digits at the cursor (ASM 4949-4954) |
| 00D1 | LED_PUT_HEX | A, low four bits | one hex digit at the cursor (ASM 4956-4961) |
| 00D4 | LED_CLEAR | C = 0C | meant to blank all eight bytes, the annunciators too, and put the cursor at d1; but it puts 0C in A, and LED_PUT_CHAR reads C, so it acts on whatever C holds; load C with 0C first (ASM 3399-3405, 3409-3410, 3422-3430) |
| 00BF | LED_GET_POS | | A = cursor, 0-7 (ASM 6931-6933) |
| 00C2 | LED_SET_POS | A = 0-7 | (ASM 6935-6938) |
| 00D7 | LED_RIGHT | | moves d1-d6 right one place, blanks d1, cursor to d1 (ASM 6940-6953) |
| 00DA | LED_LEFT | | broken; do not call (ASM 6955-6968) |

LED_UPDATE stores A in the keypad monitor's time-out and points the
display and key handling at plain routines: the display is left as
your program writes it, and keys go to `IC_KEY` (ASM 6924-6929, 4313-4314,
3445-3451). With A = 0 there is no time-out and the program keeps the
panel. With A non-zero the keypad monitor takes the panel back when the
count runs out (ASM 4223-4240). While the program has the keys, F and E
come to it as 9E and do not break in (ASM 4363, 4203-4204).

The cursor runs over the eight bytes FFE0-FFE7, so an eighth character
lands in the annunciator byte; then it wraps to d1 (ASM 3419, 3435).

`LED_LEFT` sends its loop back to `LED_RIGHT`'s, so instead of moving
the digits left it scrambles d6 and d7 and writes over FFE7-FFEA, the
annunciators and the keypad's state (ASM 6955-6965). Both v1.5 and
v1.5.1 have this (JR 6985-6995).

```panel
THESE ROUTINES WRITE ON THE DISPLAY AT A CURSOR AND READ THE KEYPAD. LED_UPDATE TAKES THE DISPLAY AND KEYS FROM THE KEYPAD MONITOR, SO THAT THE DISPLAY IS LEFT AS YOUR PROGRAM WRITES IT.
THE CURSOR RUNS FROM 0 TO 7 OVER THE EIGHT BYTES FFE0-FFE7. AN EIGHTH CHARACTER LANDS IN THE ANNUNCIATOR BYTE, AND THEN THE CURSOR GOES BACK TO D1.
```

#### LED_UPDATE {UPDATE}

<!-- ops: a00BC -->

`LED_UPDATE` at 00BC takes the display and keys from the keypad
monitor. A is the time-out: with 0 the program keeps the panel, and
otherwise the keypad monitor takes it back when the count runs out.
Keys then go to `IC_KEY`, and F and E come as 9E and do not break in
(ASM 6924-6929, 4223-4240, 4363).

```panel
LED_UPDATE AT 00BC TAKES THE DISPLAY AND KEYS FROM THE KEYPAD MONITOR. THE DISPLAY IS THEN LEFT AS YOUR PROGRAM WRITES IT, AND KEYS GO TO IC_KEY.
A IS THE TIME-OUT. WITH A=0 THERE IS NONE, AND THE PROGRAM KEEPS THE PANEL. OTHERWISE THE KEYPAD MONITOR TAKES THE PANEL BACK WHEN THE COUNT RUNS OUT.
WHILE THE PROGRAM HAS THE KEYS, F WITH E COMES TO IT AS 9E AND DOES NOT BREAK IN.
```

#### IC_KEY {IC_KEY}

<!-- ops: a00B9 aFFEF -->

`IC_KEY` at 00B9 returns Z set when no key is waiting; with Z clear, A
is the key code, 80-9E (ASM 3439-3451). The key is held in
`KEY_PRESSED` at FFEF.

```panel
IC_KEY AT 00B9 RETURNS Z SET WHEN NO KEY IS WAITING. WITH Z CLEAR, A HOLDS THE KEY CODE, FROM 80 TO 9E. THE KEY IS HELD IN KEY_PRESSED AT FFEF.
```

#### LED_PUT_CHAR {CHAR}

<!-- ops: a00C8 -->

`LED_PUT_CHAR` at 00C8 shows the character in C at the cursor and moves
on; 0C clears and 0D returns to d1. It changes A, B and HL (ASM
3408-3437).

```panel
LED_PUT_CHAR AT 00C8 SHOWS THE CHARACTER IN C AT THE CURSOR AND MOVES THE CURSOR ON. THE CODE 0C CLEARS THE DISPLAY, AND 0D PUTS THE CURSOR BACK AT D1. A, B AND HL ARE CHANGED.
```

#### LED_PRINT {STRING}

<!-- ops: a00CB -->

`LED_PRINT` at 00CB shows the string at HL, which ends in 00. AF and BC
are kept (ASM 4964-4980).

```panel
LED_PRINT AT 00CB SHOWS ON THE DISPLAY THE STRING THAT HL POINTS AT, WHICH ENDS IN A 00 BYTE. AF AND BC ARE KEPT.
```

#### LED_PUT_BYTE and LED_PUT_HEX {DIGITS}

<!-- ops: a00CE a00D1 -->

`LED_PUT_BYTE` at 00CE shows A as two hex digits at the cursor, and
`LED_PUT_HEX` at 00D1 shows the low four bits of A as one (ASM
4949-4961).

```panel
LED_PUT_BYTE AT 00CE SHOWS A AS TWO HEX DIGITS AT THE CURSOR.
LED_PUT_HEX AT 00D1 SHOWS THE LOW FOUR BITS OF A AS ONE HEX DIGIT AT THE CURSOR.
```

#### LED_CLEAR {CLEAR}

<!-- ops: a00D4 -->

`LED_CLEAR` at 00D4 is meant to blank all eight bytes, the
annunciators too, and put the cursor at d1; but it puts 0C in A, and
`LED_PUT_CHAR` reads C, so it acts on whatever C holds. Load C with 0C
first (ASM 3399-3405, 3409-3410, 3422-3430).

```panel
LED_CLEAR AT 00D4 HAS A FAULT: LOAD C WITH 0C BEFORE CALLING IT. IT IS MEANT TO BLANK ALL EIGHT BYTES, THE ANNUNCIATORS TOO, AND PUT THE CURSOR AT D1.
THE FAULT IS THAT IT PUTS 0C IN A, BUT LED_PUT_CHAR READS C, SO IT ACTS ON WHATEVER C HOLDS.
```

#### Cursor {CURSOR}

<!-- ops: a00C5 a00BF a00C2 a00D7 -->

`LED_HOME` at 00C5 puts the cursor at d1; `LED_GET_POS` at 00BF returns
the cursor, 0-7, in A, and `LED_SET_POS` at 00C2 sets it from A;
`LED_RIGHT` at 00D7 moves d1-d6 right one place, blanks d1 and puts
the cursor at d1 (ASM 3393-3397, 6931-6953).

```panel
LED_HOME AT 00C5 PUTS THE CURSOR AT D1.
LED_GET_POS AT 00BF RETURNS THE CURSOR, 0-7, IN A, AND LED_SET_POS AT 00C2 SETS IT FROM A.
LED_RIGHT AT 00D7 MOVES D1-D6 RIGHT ONE PLACE, BLANKS D1 AND PUTS THE CURSOR AT D1.
```

#### LED_LEFT {LEFT}

<!-- ops: a00DA -->

`LED_LEFT` at 00DA is broken; do not call it. Instead of moving the
digits left it scrambles d6 and d7 and writes over FFE7-FFEA (ASM
6955-6968).

```panel
LED_LEFT AT 00DA IS BROKEN. DO NOT CALL IT. INSTEAD OF MOVING THE DIGITS LEFT IT SCRAMBLES D6 AND D7 AND WRITES OVER FFE7-FFEA, THE ANNUNCIATORS AND THE KEYPAD'S STATE. BOTH V15 AND V151 HAVE THE FAULT.
```

### SD files {FILES}

<!-- ops: aFF08 -->

| Addr | Name | In | Out |
|---|---|---|---|
| 00E9 | PRINT_DIR | | lists the root directory; changes A, BC, DE, HL, IX (ASM 5136-5166, 5632-5666) |
| 00E0 | INPUT_FNAME | | reads an 8.3 name from the console into FILENAME (FF43); C = 1 if Esc (ASM 5698-5716) |
| 00DD | PRINT_FNAME | HL = 11-byte name | prints it as 8.3; changes A (ASM 5669-5695) |
| 00E6 | SD_OPEN_FILENAME | FILENAME set, FCB_PTR (FF08) = a file block | opens it; Z = 1 if not found (ASM 5169-5180) |
| 00E3 | SD_OPEN | FCB_PTR = a file block with its name filled in | opens it; Z = 1 if not found (ASM 5181-5266) |
| 00F2 | LINE_INPUT | FCB_PTR = an open file | Z = 1, HL = FA00: the next line, ending in 00; Z = 0: end of file. The source's comment has Z the other way round. Changes A, BC, DE, IX (ASM 5269-5350, 5409-5413) |
| 00EC | DISK_READ | FCB_PTR, LOGICAL_SEC (FF0D) = sector of the file, from 0 | reads it to FC00; HL = FC00; changes A, BC, DE, HL, IX (ASM 5787-5814, 6077-6080) |
| 00EF | SD_READ_SEC | BCDE = sector on the card | reads it to FC00, writing back a changed buffer first (ASM 6336-6406) |

To change a file, read its sector with DISK_READ, change the buffer at
FC00, and set `DIRTY_DATA` (FF0F) to a non-zero value; the sector is
written back when another is read (ASM 6336-6360, 7223). See The machine
› SD card › Write-back.

The file blocks are described in The machine › SD card › Files.

```panel
THE SD ROUTINES LIST, OPEN AND READ FILES ON THE CARD. THE CARD AND ITS FAT MUST BE SET UP FIRST, WHICH THE S COMMAND AND THE AUTO BOOT DO.
FCB_PTR AT FF08 POINTS AT THE FILE BLOCK IN USE. A SECTOR IS READ INTO THE BUFFER AT FC00, AND A LINE INTO THE BUFFER AT FA00.
```

#### PRINT_DIR {DIR}

<!-- ops: a00E9 -->

`PRINT_DIR` at 00E9 lists the root directory. It changes A, BC, DE, HL
and IX (ASM 5136-5166, 5632-5666).

```panel
PRINT_DIR AT 00E9 LISTS THE CARD'S ROOT DIRECTORY. A, BC, DE, HL AND IX ARE CHANGED.
```

#### INPUT_FNAME {INPUT}

<!-- ops: a00E0 aFF43 -->

`INPUT_FNAME` at 00E0 reads an 8.3 name from the console into
`FILENAME` at FF43, eleven bytes. Carry is set if Esc was pressed (ASM
5698-5716).

```panel
INPUT_FNAME AT 00E0 READS A FILE NAME OF 8 AND 3 CHARACTERS FROM THE CONSOLE INTO FILENAME AT FF43, WHICH IS ELEVEN BYTES. CARRY SET MEANS ESC WAS PRESSED.
```

#### PRINT_FNAME {PRINT}

<!-- ops: a00DD -->

`PRINT_FNAME` at 00DD prints the 11-byte name at HL as 8.3. It changes
A (ASM 5669-5695).

```panel
PRINT_FNAME AT 00DD PRINTS THE ELEVEN-BYTE NAME AT HL AS A FILE NAME OF 8 AND 3 CHARACTERS. A IS CHANGED.
```

#### SD_OPEN_FILENAME {OPENFN}

<!-- ops: a00E6 -->

`SD_OPEN_FILENAME` at 00E6 opens the file named in `FILENAME`, with
`FCB_PTR` (FF08) pointing at a file block. Z is set if it is not found
(ASM 5169-5180).

```panel
SD_OPEN_FILENAME AT 00E6 OPENS THE FILE NAMED IN FILENAME AT FF43. FCB_PTR AT FF08 MUST POINT AT A FILE BLOCK. Z SET MEANS THE FILE WAS NOT FOUND.
```

#### SD_OPEN {OPEN}

<!-- ops: a00E3 -->

`SD_OPEN` at 00E3 opens the file whose name is filled in in the file
block that `FCB_PTR` points at. Z is set if it is not found (ASM
5181-5266).

```panel
SD_OPEN AT 00E3 OPENS THE FILE WHOSE NAME IS ALREADY FILLED IN IN THE FILE BLOCK THAT FCB_PTR AT FF08 POINTS AT. Z SET MEANS THE FILE WAS NOT FOUND.
```

#### LINE_INPUT {LINE}

<!-- ops: a00F2 -->

`LINE_INPUT` at 00F2 reads the next line of the open file that
`FCB_PTR` points at. Z set: HL = FA00, the line, ending in 00; Z clear:
end of file. It changes A, BC, DE and IX (ASM 5269-5350, 5409-5413).

```panel
LINE_INPUT AT 00F2 READS THE NEXT LINE OF THE OPEN FILE THAT FCB_PTR POINTS AT. Z SET MEANS A LINE WAS READ: HL IS FA00, WHERE THE LINE IS, ENDING IN 00. Z CLEAR MEANS THE END OF THE FILE.
THE SOURCE'S COMMENT HAS Z THE OTHER WAY ROUND. A, BC, DE AND IX ARE CHANGED.
```

#### DISK_READ {READ}

<!-- ops: a00EC aFF0D -->

`DISK_READ` at 00EC reads a sector of the file that `FCB_PTR` points
at to FC00 and returns HL = FC00. `LOGICAL_SEC` (FF0D) is the sector
of the file, from 0. It changes A, BC, DE, HL and IX (ASM 5787-5814,
6077-6080).

```panel
DISK_READ AT 00EC READS ONE SECTOR OF THE FILE THAT FCB_PTR POINTS AT INTO THE BUFFER AT FC00, AND RETURNS HL AS FC00. FIRST SET LOGICAL_SEC AT FF0D TO THE SECTOR OF THE FILE, COUNTING FROM 0. A, BC, DE, HL AND IX ARE CHANGED.
```

#### SD_READ_SEC {SECTOR}

<!-- ops: a00EF -->

`SD_READ_SEC` at 00EF reads the card's sector BCDE to FC00, writing
back a changed buffer first (ASM 6336-6406).

```panel
SD_READ_SEC AT 00EF READS THE SECTOR OF THE CARD WHOSE NUMBER IS IN BCDE INTO THE BUFFER AT FC00. IF THE BUFFER HAS BEEN CHANGED, IT IS WRITTEN BACK TO THE CARD FIRST.
```

#### Changing a file {CHANGE}

<!-- ops: aFF0F -->

To change a file, read its sector with `DISK_READ`, change the buffer
at FC00, and set `DIRTY_DATA` (FF0F) to a non-zero value; the sector is
written back when another is read (ASM 6336-6360, 7223).

```panel
TO CHANGE A FILE, READ ITS SECTOR WITH DISK_READ, CHANGE THE BUFFER AT FC00, AND SET DIRTY_DATA AT FF0F TO ANY VALUE BUT 0. THE SECTOR IS WRITTEN BACK WHEN ANOTHER IS READ.
```

### Full list {TABLE}

| Addr | Name | Routine at |
|---|---|---|
| 0042 | MAIN_MENU | 03E2 |
| 0045 | PUT_CHAR | 13E8 |
| 0048 | GET_POS | 13C9 |
| 004B | GET_CHAR | 13DC |
| 004E | RX_COUNT | 1404 |
| 0051 | IN_CHAR | 141D |
| 0054 | TIMED_GETCHAR | 1447 |
| 0057 | PRINT | 0DBD |
| 005A | BEEP | 27CC |
| 005D | SET_ECHO | 27D0 |
| 0060 | DELAY_C | 0E2C |
| 0063 | DELAY_A | 0E3A |
| 006B | PUT_VERSION | 089B |
| 006E | PUT_HEX | 0E09 |
| 0071 | PUT_BYTE | 0DF6 |
| 0074 | PUT_BC | 0DD8 |
| 0077 | PUT_DE | 0DE1 |
| 007A | PUT_HL | 0DEA |
| 007D | PUT_SPACE | 0E19 |
| 0080 | PUT_NEW_LINE | 0E1F |
| 0083 | GET_BYTE | 0D4C |
| 0086 | GET_WORD | 0D79 |
| 0089 | GET_HEX | 0D95 |
| 008C | CLEAR_BLOCK | 0C10 |
| 008F | LD_HL_HL | 0E4A |
| 0092 | ADD_HL_A | 0E45 |
| 0095 | MOV_32_HL | 2739 |
| 0098 | MOV_HL_32 | 2744 |
| 009B | ADD_32_HL | 274F |
| 009E | CMP_HL_32 | 2773 |
| 00A1 | INC_32 | 2760 |
| 00A4 | DEC_32 | 2766 |
| 00A7 | TSTZ_32 | 276E |
| 00AA | ASC2BIN | 27BD |
| 00AD | ASC2HEX | 0D98 |
| 00B0 | HEX2ASC | 0E0F |
| 00B3 | TO_UPPER | 27AD |
| 00B6 | SET_IO | 1382 |
| 00B9 | IC_KEY | 14B6 |
| 00BC | LED_UPDATE | 27D4 |
| 00BF | LED_GET_POS | 27E4 |
| 00C2 | LED_SET_POS | 27EA |
| 00C5 | LED_HOME | 1473 |
| 00C8 | LED_PUT_CHAR | 1486 |
| 00CB | LED_PRINT | 1C74 |
| 00CE | LED_PUT_BYTE | 1C5C |
| 00D1 | LED_PUT_HEX | 1C68 |
| 00D4 | LED_CLEAR | 147C |
| 00D7 | LED_RIGHT | 27F2 |
| 00DA | LED_LEFT | 2807 |
| 00DD | PRINT_FNAME | 2100 |
| 00E0 | INPUT_FNAME | 2125 |
| 00E3 | SD_OPEN | 1DB1 |
| 00E6 | SD_OPEN_FILENAME | 1DA4 |
| 00E9 | PRINT_DIR | 1D5A |
| 00EC | DISK_READ | 2183 |
| 00EF | SD_READ_SEC | 2491 |
| 00F2 | LINE_INPUT | 1E23 |

(ASM 7392-7459; LST 9683-9749.) The routine addresses are those of the
v1.5 EPROM; call through the table, not these.

```panel
THE FULL TABLE, IN ADDRESS ORDER, HAS 58 ENTRIES OF THREE BYTES EACH. CALL THROUGH THE TABLE, NOT THE ROUTINES BEHIND IT, WHICH ARE AT OTHER ADDRESSES IN V151.
```

#### 0042 to 0057 {0042}

The table's entries from 0042 to 0057 (ASM 7392-7459; LST 9683-9749).

```panel
0042 MAIN_MENU
0045 PUT_CHAR
0048 GET_POS
004B GET_CHAR
004E RX_COUNT
0051 IN_CHAR
0054 TIMED_GETCHAR
0057 PRINT
```

#### 005A to 0074 {005A}

The table's entries from 005A to 0074 (ASM 7392-7459; LST 9683-9749).

```panel
005A BEEP
005D SET_ECHO
0060 DELAY_C
0063 DELAY_A
006B PUT_VERSION
006E PUT_HEX
0071 PUT_BYTE
0074 PUT_BC
```

#### 0077 to 008C {0077}

The table's entries from 0077 to 008C (ASM 7392-7459; LST 9683-9749).

```panel
0077 PUT_DE
007A PUT_HL
007D PUT_SPACE
0080 PUT_NEW_LINE
0083 GET_BYTE
0086 GET_WORD
0089 GET_HEX
008C CLEAR_BLOCK
```

#### 008F to 00A4 {008F}

The table's entries from 008F to 00A4 (ASM 7392-7459; LST 9683-9749).

```panel
008F LD_HL_HL
0092 ADD_HL_A
0095 MOV_32_HL
0098 MOV_HL_32
009B ADD_32_HL
009E CMP_HL_32
00A1 INC_32
00A4 DEC_32
```

#### 00A7 to 00BC {00A7}

The table's entries from 00A7 to 00BC (ASM 7392-7459; LST 9683-9749).

```panel
00A7 TSTZ_32
00AA ASC2BIN
00AD ASC2HEX
00B0 HEX2ASC
00B3 TO_UPPER
00B6 SET_IO
00B9 IC_KEY
00BC LED_UPDATE
```

#### 00BF to 00D4 {00BF}

The table's entries from 00BF to 00D4 (ASM 7392-7459; LST 9683-9749).

```panel
00BF LED_GET_POS
00C2 LED_SET_POS
00C5 LED_HOME
00C8 LED_PUT_CHAR
00CB LED_PRINT
00CE LED_PUT_BYTE
00D1 LED_PUT_HEX
00D4 LED_CLEAR
```

#### 00D7 to 00E3 {00D7}

The table's entries from 00D7 to 00E3 (ASM 7392-7459; LST 9683-9749).

```panel
00D7 LED_RIGHT
00DA LED_LEFT
00DD PRINT_FNAME
00E0 INPUT_FNAME
00E3 SD_OPEN
```

#### 00E6 to 00F2 {00E6}

The table's entries from 00E6 to 00F2 (ASM 7392-7459; LST 9683-9749).

```panel
00E6 SD_OPEN_FILENAME
00E9 PRINT_DIR
00EC DISK_READ
00EF SD_READ_SEC
00F2 LINE_INPUT
```

## Interrupts {INTS}

The Z80 runs in interrupt mode 1, so every interrupt is an RST 38 (ASM
425). The firmware's handler serves the timer and the BIT port's start
bit, and keeps working while your program runs, as long as interrupts
are enabled.

```panel
THE Z80 RUNS IN INTERRUPT MODE 1, SO EVERY INTERRUPT IS AN RST 38. THE FIRMWARE'S HANDLER SERVES THE TIMER AND THE BIT PORT'S START BIT, AND GOES ON RUNNING WHILE YOUR PROGRAM RUNS, AS LONG AS INTERRUPTS ARE ENABLED.
```

### The path {PATH}

<!-- ops: a0038 aFB2A aFB3B aFFD9 -->

At 0038: `EX AF,AF'`, `EXX`, `LD HL,(FFCE)`, `JP (HL)` (ASM 382-393).
`INT_VEC` at FFCE normally holds FB2A, the dispatch code copied to RAM,
which selects the EPROM, reads port 40, and goes to the receive code or
the timer code (ASM 6979-6997, 7331). On the way out the code at FB3B
puts back the RAM/ROM selection kept in `RRSTATE` (FFD9), swaps the
registers back, enables interrupts and returns with `RETI` (ASM
6999-7005, 7345).

Because the entry at 0038 is the same in RAM, an interrupt works with
either selected, as long as RAM at 0038 holds the same code; the SD
loader puts it there (ASM 5045-5048).

```panel
THE INTERRUPT ENTRY AT 0038 IS EX AF,AF', EXX, LD HL,(FFCE), JP (HL). INT_VEC AT FFCE NORMALLY HOLDS FB2A.
THE DISPATCH CODE AT FB2A, COPIED TO RAM AT START-UP, SELECTS THE EPROM, READS PORT 40, AND GOES TO THE RECEIVE CODE OR THE TIMER CODE.
THE EXIT CODE AT FB3B PUTS BACK THE RAM OR ROM SELECTION HELD IN RRSTATE AT FFD9, SWAPS THE REGISTERS BACK, ENABLES INTERRUPTS AND RETURNS WITH RETI.
AN INTERRUPT ALSO WORKS WITH RAM SELECTED AT 0000-7FFF, AS LONG AS THE RAM AT 0038 HOLDS THE SAME CODE AS THE EPROM. THE SD LOADER PUTS IT THERE.
```

### Alternate registers {ALT}

The entry at 0038 swaps in the other register set, and the exit swaps
it back (ASM 389-393, 6999-7005). The code that runs before the timer
handler swaps back to the program's set, and all of the receive path,
uses only A, the flags and HL of the swapped set (ASM 3836-3958). So
while interrupts are on, AF and HL of the set the program is not using
can change at any moment; B, C, D and E of that set are left alone. The
comments claim the whole alternate set (ASM 3784), but the code takes
only AF' and HL'.

A program running with interrupts on must not keep anything in AF' or
HL'. By v1.5's code it could keep values in BC' and DE', but since the
comments claim the whole set, another version might use them; with
interrupts off, all four are yours.

```panel
WHILE INTERRUPTS ARE ON, KEEP NOTHING IN AF' OR HL'. THE ENTRY AT 0038 SWAPS IN THE OTHER REGISTER SET, AND THE INTERRUPT CODE USES ITS A, FLAGS AND HL, SO THOSE CAN CHANGE AT ANY MOMENT.
BC' AND DE' ARE LEFT ALONE BY THE V15 CODE. THE SOURCE'S COMMENTS CLAIM THE WHOLE ALTERNATE SET, THOUGH, SO ANOTHER VERSION MIGHT USE THEM. WITH INTERRUPTS OFF, ALL FOUR PAIRS ARE YOURS.
```

### Stack {SP}

<!-- ops: aFB28 -->

An interrupt pushes its return address on your program's stack. The
timer code moves to a stack of its own at FB00-FB27 before it pushes
anything more; the receive code stays on your stack and may call one
routine, and a single step pushes two words there (ASM 3937-3950,
3908-3911, 4662-4666, 7145-7147). So an interrupt takes at most six
bytes of your stack, though the dispatch code's comments allow up to
seven words (ASM 6992-6994). The stack must be in 8000-FFFF.

```panel
AN INTERRUPT TAKES AT MOST SIX BYTES OF YOUR PROGRAM'S STACK, WHICH MUST BE IN 8000-FFFF. THE SOURCE'S COMMENTS ALLOW UP TO SEVEN WORDS.
THE RETURN ADDRESS IS PUSHED ON YOUR STACK. THE TIMER CODE THEN MOVES TO ITS OWN STACK AT FB00-FB27 BEFORE IT PUSHES ANYTHING MORE, WITH YOUR SP HELD AT FB28. THE RECEIVE CODE STAYS ON YOUR STACK AND MAY CALL ONE ROUTINE, AND A SINGLE STEP PUSHES TWO WORDS THERE.
```

### User hook {USER}

<!-- ops: aFFB0 -->

`UiVec` at FFB0 holds the address of a routine that the timer handler
calls once each time it has done a step of the keypad scan, eight times
per sweep of about 29 ms (ASM 4041, 4265-4271, 7309). A cold start
sets it to a bare `RET` (ASM 612-613). Point it at your own routine to
run something in the background.

The routine is called with interrupts enabled, on the handler's own
40-byte stack, with the EPROM selected at 0000-7FFF, and with the
program's own registers in place, AF and HL already saved (ASM 3773,
3949-3958, 7145). So it must be in 8000-FFFF, keep BC, DE, IX and IY,
use little stack, not use the alternate registers, and return quickly.
Set FFB0-FFB1 with interrupts off, so the handler never sees half an
address.

```panel
UIVEC AT FFB0 HOLDS THE ADDRESS OF A ROUTINE THAT THE TIMER HANDLER CALLS EIGHT TIMES IN EACH KEYPAD SWEEP OF ABOUT 29 MS. POINT IT AT YOUR OWN ROUTINE TO RUN SOMETHING IN THE BACKGROUND. A COLD START SETS IT TO A BARE RET.
THE ROUTINE IS CALLED WITH INTERRUPTS ON, ON THE HANDLER'S OWN 40-BYTE STACK, WITH THE EPROM SELECTED AT 0000-7FFF AND THE PROGRAM'S OWN REGISTERS IN PLACE. AF AND HL ARE ALREADY SAVED.
YOUR ROUTINE MUST BE IN 8000-FFFF, KEEP BC, DE, IX AND IY, USE LITTLE STACK, LEAVE THE ALTERNATE REGISTERS ALONE, AND RETURN QUICKLY.
SET FFB0-FFB1 WITH INTERRUPTS OFF, SO THAT THE HANDLER NEVER SEES HALF AN ADDRESS.
```

### NMI {0066}

<!-- ops: a0066 aFFDC -->

The NMI enters at 0066: `PUSH HL`, `LD HL,(FFDC)`, `JP (HL)` (ASM
406-409). FFDC is marked "not used" and is cleared to 0000 at every
start, so an NMI restarts the firmware (ASM 7338-7339, 7349). None of
the sources says what, if anything, drives the Z80's NMI pin on these
boards. To use it, store a handler's address at
FFDC after start-up; the handler finds HL on the stack above the return
address, and ends with `POP HL`, `RETN`.

```panel
THE NMI ENTRY AT 0066 IS PUSH HL, LD HL,(FFDC), JP (HL). FFDC IS CLEARED TO 0000 AT EVERY START, SO AN NMI RESTARTS THE FIRMWARE UNLESS A HANDLER HAS BEEN SET.
TO USE THE NMI, STORE A HANDLER'S ADDRESS AT FFDC AFTER START-UP. THE HANDLER FINDS THE PROGRAM'S HL ON TOP OF THE STACK, WITH THE RETURN ADDRESS UNDER IT, AND ENDS WITH POP HL AND RETN.
NONE OF THE SOURCES SAYS WHAT, IF ANYTHING, DRIVES THE Z80'S NMI PIN ON THESE BOARDS.
```

### RST {RST}

| RST | Address | Does |
|---|---|---|
| RST 0 | 0000 | restart the firmware; the cause is shown as `RSt0` with all registers saved (ASM 659-662) |
| RST 08 to RST 30 | 0008-0030 | `RET`: nothing (ASM 364-380) |
| RST 38 | 0038 | the interrupt entry; do not call it (ASM 382-393) |

Under CP/M the low RAM replaces these; CP/M itself uses 0000 and 0005,
and the loader puts the interrupt code at 0038 (GO 490-540; ASM
5045-5048).

```panel
RST 0 RESTARTS THE FIRMWARE. THE CAUSE IS SHOWN AS RST0, WITH ALL REGISTERS SAVED.
RST 08 TO RST 30 EACH GO TO A BARE RET IN THE EPROM, SO THEY DO NOTHING. RST 38 IS THE INTERRUPT ENTRY. DO NOT CALL IT.
UNDER CP/M THE LOW RAM REPLACES ALL OF THESE. CP/M ITSELF USES 0000 AND 0005, AND THE LOADER PUTS THE INTERRUPT CODE AT 0038.
```

## Debugging hooks {DEBUG}

What a debugger, such as one in the front panel app, can build on: the
single step, a way to make breakpoints, the vectors in RAM, and which RAM
is the firmware's.

```panel
THE FIRMWARE GIVES A DEBUGGER A SINGLE STEP DONE WITH THE TIMER AND, IN RST 0, A WAY TO MAKE BREAKPOINTS. IT JUMPS THROUGH VECTORS IN RAM THAT A PROGRAM CAN CHANGE. A DEBUGGER AND THE PROGRAM IT TESTS BELONG IN 8000-F9FF.
```

### Single step {STEP}

The firmware steps with the timer, not by patching code (MAN p.11). The
keypad's 7 and the terminal's W both end at `GS_OK` (ASM 998,
4596-4616):

1. `GS_OK` stores `ISINGLE` in `INT_VEC` (FFCE) and executes `HALT`, so
   that it starts exactly on a timer interrupt (ASM 4614-4616).
2. That interrupt goes through 0038 and `INT_VEC` to `ISINGLE` instead of
   the normal dispatch. `ISINGLE` writes port 40 to clear the request,
   puts the display scan back in step, and stores `ISINGLE_DONE` in
   `INT_VEC` (ASM 4627-4643).
3. It then wastes 3387 T in a counted loop and jumps into the G
   command's register loader, which loads every register from FF96-FFAF
   and jumps to the saved PC with interrupts on (ASM 4645-4660,
   1547-1600). The loader takes 507 T; its comments say 515, counting
   `LD HL,(nn)` as 20 T where it takes 16 (LST 1678, 1705). So the
   program's instruction starts 4092 T after the tic that ended the
   `HALT`, plus up to 4 T for the CPU to notice it. The next timer
   request, 4096 T after the last (MAN p.11), comes while that
   instruction runs, so the CPU takes it as soon as the one instruction
   is done (ASM 4648-4654). It cannot be taken sooner: after `EI` the
   Z80 waits one instruction, the `JP` to FB53, and the `JP` there runs
   before the request arrives.
4. That interrupt goes to `ISINGLE_DONE`, which swaps the registers
   back, saves SP, sets the flag to D1 and jumps to 0000 the way F-E
   does (ASM 4662-4669, 4273-4283). The start-up code saves the
   registers again, with PC now at the next instruction, and reports
   cause 2, `StEP nn` (ASM 428-458, 631-668).

So each step is a whole restart: the registers are saved to FF96-FFAF,
the step count at FF82 goes up, FFD4-FFFF are cleared and RAM bank 0 is
selected again (ASM 440, 668, 677-679, 743, 7268, 7338-7339). Of the
cells it rewrites, only the display mode is put back as it was before
the step (ASM 681-682, 819-824). The step works on code in ROM as well
as RAM, because nothing is written into the program.

HL' does not survive a step. The entry at 0038 loads it with the address
in `INT_VEC` while the registers are swapped, so after every step it
holds 1A98, the address of `ISINGLE_DONE` (ASM 390-393, 4662-4663; LST
4817). The others, R aside, come back as the instruction left them.

The loader is G's, so a step also writes 0000 over the word at the
saved SP, the top of the program's stack, before the instruction runs:
G sets SP two bytes above the saved SP and pushes 0000 there (ASM
1586-1590). A stepped `POP`, `RET` or `EX (SP),HL` therefore reads
0000, not the program's word, and whatever a stepped `CALL` or `PUSH`
puts on the stack is 0000 after the next step; a subroutine entered by
stepping its `CALL` returns to 0000. A debugger that must keep the
stack has to load the registers and start the program with its own
code, and step with its own handler through `INT_VEC`, in place of G and
`ISINGLE`. HL' it cannot keep that way, since 0038 in the EPROM loads it
before any handler runs.

It needs the front panel's timer. The terminal's W refuses without the
panel, and the keypad's 7 works only in monitor mode, not while a
program runs (ASM 4596-4612).

```panel
THE FIRMWARE STEPS WITH THE TIMER, NOT BY PATCHING CODE, SO IT STEPS CODE IN ROM AS WELL AS IN RAM. THE KEYPAD'S 7 AND THE TERMINAL'S W BOTH USE IT.
A STEP NEEDS THE FRONT PANEL'S TIMER. W REFUSES WITHOUT THE PANEL, AND THE 7 KEY WORKS ONLY IN MONITOR MODE, NOT WHILE A PROGRAM RUNS.
EACH STEP IS A WHOLE RESTART OF THE FIRMWARE, AND IT DOES NOT LEAVE THE PROGRAM UNTOUCHED. HL' COMES BACK HOLDING 1A98, AND THE WORD ON TOP OF THE PROGRAM'S STACK BECOMES 0000.
```

#### Sequence {SEQ}

`GS_OK` stores `ISINGLE` in `INT_VEC` and halts until a timer interrupt.
`ISINGLE` wastes 3387 T and jumps into G's register loader, which takes
507 T, so that the next timer request, 4096 T after the last, comes
while the program's one instruction runs. That interrupt goes to
`ISINGLE_DONE`, which sets the flag to D1 and jumps to 0000 (ASM
4614-4669).

```panel
A STEP STARTS AT GS_OK, WHICH STORES THE ADDRESS OF ISINGLE IN INT_VEC AT FFCE AND RUNS A HALT, SO THAT IT STARTS EXACTLY ON A TIMER INTERRUPT.
THAT INTERRUPT GOES THROUGH 0038 AND INT_VEC TO ISINGLE, NOT TO THE NORMAL DISPATCH. ISINGLE WRITES PORT 40 TO CLEAR THE REQUEST, PUTS THE DISPLAY SCAN BACK IN STEP, AND STORES THE ADDRESS OF ISINGLE_DONE IN INT_VEC.
ISINGLE THEN WASTES 3387T IN A COUNTED LOOP AND JUMPS INTO G'S REGISTER LOADER, WHICH TAKES 507T TO LOAD EVERY REGISTER FROM FF96-FFAF AND JUMP TO THE SAVED PC WITH INTERRUPTS ON.
THE TIMING IS THE WHOLE TRICK. THE PROGRAM'S INSTRUCTION STARTS 4092T AFTER THE TIC THAT ENDED THE HALT, AND THE NEXT TIMER REQUEST COMES AT 4096T, WHILE THAT INSTRUCTION RUNS. THE CPU TAKES THE INTERRUPT AS SOON AS THE ONE INSTRUCTION IS DONE.
THE SECOND INTERRUPT GOES TO ISINGLE_DONE, WHICH SWAPS THE REGISTERS BACK, SAVES SP, SETS THE FLAG AT FFDF TO D1 AND JUMPS TO 0000. START-UP SAVES THE REGISTERS AGAIN, WITH PC NOW AT THE NEXT INSTRUCTION, AND REPORTS CAUSE 2, STEP.
```

#### What a step changes {AFTER}

Each step is a whole restart: it reports cause 2, the registers are
saved to FF96-FFAF, the step count at FF82 goes up, FFD4-FFFF are
cleared and RAM bank 0 is selected again. HL' holds 1A98 afterwards,
and the word at the saved SP is 0000 (ASM 390-393, 440, 668, 677-679,
743, 1586-1590).

```panel
EACH STEP IS A WHOLE RESTART, REPORTED AS CAUSE 2. THE REGISTERS ARE SAVED TO FF96-FFAF, THE STEP COUNT AT FF82 GOES UP, FFD4-FFFF ARE CLEARED AND RAM BANK 0 IS SELECTED AGAIN. OF THE CELLS IT REWRITES, ONLY THE DISPLAY MODE IS PUT BACK AS IT WAS.
HL' DOES NOT SURVIVE A STEP. THE ENTRY AT 0038 LOADS IT FROM INT_VEC WHILE THE REGISTERS ARE SWAPPED, SO AFTER EVERY STEP IT HOLDS 1A98, THE ADDRESS OF ISINGLE_DONE. A DEBUGGER CANNOT PREVENT THAT, BECAUSE 0038 IN THE EPROM LOADS HL' BEFORE ANY HANDLER RUNS.
THE WORD AT THE SAVED SP IS 0000 AFTER A STEP. THE OTHER REGISTERS, R ASIDE, COME BACK AS THE INSTRUCTION LEFT THEM.
```

#### The stack {SP}

A step writes 0000 over the word at the saved SP before the
instruction runs, so a stepped `POP` or `RET` reads 0000, and whatever
a stepped `CALL` or `PUSH` puts on the stack is 0000 after the next
step. A debugger that must keep the stack has to load the registers
with its own code (ASM 1586-1590).

```panel
A STEP WRITES 0000 OVER THE WORD AT THE SAVED SP, THE TOP OF THE PROGRAM'S STACK, BEFORE THE INSTRUCTION RUNS.
THE REASON IS THAT A STEP USES G'S LOADER. G GIVES A PROGRAM A RETURN ADDRESS OF 0000, SO THAT IT CAN END WITH RET: IT SETS SP TWO BYTES ABOVE THE SAVED SP AND PUSHES 0000 THERE. WHEN A PROGRAM IS GOING ON, NOT STARTING, THAT PUSH LANDS ON ITS TOP WORD.
A STEPPED POP, RET OR EX (SP),HL THEREFORE READS 0000, NOT THE PROGRAM'S WORD. WHATEVER A STEPPED CALL OR PUSH PUTS ON THE STACK IS 0000 AFTER THE NEXT STEP, SO A SUBROUTINE ENTERED BY STEPPING ITS CALL RETURNS TO 0000.
A DEBUGGER THAT MUST KEEP THE STACK HAS TO LOAD THE REGISTERS AND START THE PROGRAM WITH ITS OWN CODE, AND STEP WITH ITS OWN HANDLER THROUGH INT_VEC, IN PLACE OF G AND ISINGLE.
```

### Step limits {SNAGS}

<!-- ops: aFB53 -->

These follow from how the step works, rather than from anything the
source says:

- A step of `DI` does not stop after it: the timer request waits with
  interrupts off, and the program runs on until it enables them again,
  stopping one instruction after its `EI`.
- A step of `EI` runs two instructions, because the Z80 takes no
  interrupt until the instruction after `EI` is done.
- A step of `LDIR`, `CPIR`, `INIR`, `OTIR` or their downward forms does
  one pass: the Z80 takes interrupts between passes, and PC stays on the
  instruction until BC or B runs out, or `CPIR` or `CPDR` finds its
  byte.
- A start bit arriving on the BIT port during a step raises the same
  interrupt, which now goes to `ISINGLE_DONE`, so the step ends early
  and the byte is not received. If the request is already waiting when
  the loader enables interrupts, the CPU takes it after the `JP` to
  FB53, before the instruction, and the saved PC is FB53; set it back
  before going on, or the `JP` that G writes at FB53 jumps to itself.
- A step writes port 40 and runs the firmware's whole restart, so a
  program that times itself, or drives port 40, sees the delay.

```panel
A STEP OF DI DOES NOT STOP AFTER IT. THE TIMER REQUEST WAITS WITH INTERRUPTS OFF, AND THE PROGRAM RUNS ON UNTIL ONE INSTRUCTION AFTER ITS NEXT EI. A STEP OF EI RUNS TWO INSTRUCTIONS, BECAUSE THE Z80 TAKES NO INTERRUPT UNTIL THE INSTRUCTION AFTER EI IS DONE.
A STEP OF LDIR, CPIR, INIR, OTIR OR THEIR DOWNWARD FORMS DOES ONE PASS. PC STAYS ON THE INSTRUCTION UNTIL BC OR B RUNS OUT, OR CPIR OR CPDR FINDS ITS BYTE.
A START BIT ARRIVING ON THE BIT PORT DURING A STEP RAISES THE SAME INTERRUPT, SO THE STEP ENDS EARLY AND THE BYTE IS NOT RECEIVED.
FB53 AS THE SAVED PC AFTER A STEP MEANS THE INTERRUPT WAS ALREADY WAITING AND WAS TAKEN BEFORE THE INSTRUCTION, AFTER THE LOADER'S JP TO FB53. SET THE PC BACK BEFORE GOING ON, OR THE JP THAT G WRITES AT FB53 JUMPS TO ITSELF.
A STEP WRITES PORT 40 AND RUNS THE FIRMWARE'S WHOLE RESTART, SO A PROGRAM THAT TIMES ITSELF, OR DRIVES PORT 40, SEES THE DELAY.
```

### Breakpoints {RST 0}

The firmware has no breakpoints, but RST 0 makes one. `RST 0` (C7)
pushes the address after it and goes to 0000; the start-up code pops
that address as the saved PC, saves SP as it was before the RST, saves
every other register, and reports cause 6, `RSt0 nn`, when the byte
before the saved PC is C7 (ASM 359-362, 428-458, 656-662).

So to stop at an address in RAM: keep the byte there, write C7 in its
place, and run. After the stop, the breakpoint is at saved PC − 1: put
the byte back, set the saved PC (FFA0) to that address, and go or step
on. The flag test reads memory at saved PC − 1 with whatever is selected
at 0000-7FFF (ASM 659-661).

Going on with G has the catch described under Single step: the word on
top of the program's stack becomes 0000 (ASM 1586-1590). At a
breakpoint in code that has pushed nothing, and not moved SP, since G
started it, that word is G's own 0000 and nothing is lost; otherwise it
is whatever the program pushed last, such as a return address. A
breakpoint assembled into the program can bring its own spare word:
`DEC SP`, `DEC SP`, `RST 0`, `INC SP`, `INC SP`. With SP at S, the RST
pushes its return address at S−4; the start-up code pops it and saves
S−2 as SP. G writes its 0000 at S−2, the spare word, and starts the
first `INC SP` with SP at S−2, and the two `INC SP` bring SP back to S
with the word there untouched. A 16-bit `INC` or `DEC` changes no flag,
and RST 0 saves every register, so the program goes on as before. Go on
with G, not W: a step of the first `INC SP` leaves SP at S−1, and the
next step's 0000 lands on the low byte of the word at S.

Whatever the breakpoint, a stop does not keep everything: G always
enables interrupts, and the restart resets the ACE, selects RAM bank 0
and empties the BIT receive buffer (ASM 440, 673-675, 743, 1599). A
program that is to go on after a stop also needs its stack outside
FA00-FAFF, which the monitor's own stack reuses at every stop (see Safe
RAM).

A program that ends with `RET` after the G command returns to 0000 too,
through the 0000 that G pushed (ASM 1589-1590). The start-up code then
pops the next word up as the PC, which means nothing, and saves an SP
four bytes above where the program began (ASM 428-432; MAN p.11). It is
normally cause 7, a hard reset, and after a cold or hard reset the
firmware offers its auto boot: BASIC when no boards are found, the SD
card's `Z80MC_GO.HEX` when the SIO board is, unless M is pressed (ASM
842-875). End a program under test with RST 0 instead.

The other RSTs, 08 to 30, are a bare `RET` in the EPROM, so they cannot
be breakpoints unless RAM is mapped at 0000 (ASM 364-380).

```panel
THE FIRMWARE HAS NO BREAKPOINTS, BUT RST 0, THE BYTE C7, MAKES ONE. IT PUSHES THE ADDRESS AFTER IT AND GOES TO 0000. START-UP POPS THAT ADDRESS AS THE SAVED PC, SAVES SP AS IT WAS BEFORE THE RST, SAVES EVERY OTHER REGISTER, AND REPORTS CAUSE 6.
TO STOP AT AN ADDRESS IN RAM, KEEP THE BYTE THERE, WRITE C7 IN ITS PLACE, AND RUN. AFTER THE STOP THE BREAKPOINT IS AT THE SAVED PC LESS 1.
CAUSE 6 IS REPORTED WHEN THE BYTE BEFORE THE SAVED PC IS C7. THAT TEST READS MEMORY WITH WHATEVER IS SELECTED AT 0000-7FFF.
THE OTHER RSTS, 08 TO 30, ARE A BARE RET IN THE EPROM, SO THEY CANNOT BE BREAKPOINTS UNLESS RAM IS SELECTED AT 0000.
```

#### Going on {GO ON}

After the stop, put the byte back, set the saved PC (FFA0) to the
breakpoint's address, saved PC − 1, and go or step on. G writes 0000
over the word on top of the program's stack and always enables
interrupts, and the restart has reset the ACE, selected RAM bank 0 and
emptied the BIT receive buffer (ASM 440, 673-675, 743, 1586-1590,
1599).

```panel
TO GO ON AFTER A BREAKPOINT, PUT THE BYTE BACK, SET THE SAVED PC AT FFA0 TO THE BREAKPOINT'S ADDRESS, WHICH IS THE SAVED PC LESS 1, AND GO ON WITH G OR STEP WITH W.
G WRITES 0000 OVER THE WORD ON TOP OF THE PROGRAM'S STACK. IF THE CODE HAS PUSHED NOTHING AND NOT MOVED SP SINCE G STARTED IT, THAT WORD IS G'S OWN 0000 AND NOTHING IS LOST. OTHERWISE IT IS WHATEVER THE PROGRAM PUSHED LAST, SUCH AS A RETURN ADDRESS.
A STOP DOES NOT KEEP EVERYTHING. G ALWAYS ENABLES INTERRUPTS, AND THE RESTART HAS RESET THE ACE, SELECTED RAM BANK 0 AND EMPTIED THE BIT RECEIVE BUFFER.
THE PROGRAM'S STACK MUST BE OUTSIDE FA00-FAFF, WHICH THE MONITOR'S OWN STACK USES AGAIN AT EVERY STOP.
```

#### Spare word {SPARE}

A breakpoint assembled into the program can bring its own spare word
for G's 0000: `DEC SP`, `DEC SP`, `RST 0`, `INC SP`, `INC SP`. Go on
with G, not W (ASM 1586-1590).

```panel
A BREAKPOINT ASSEMBLED INTO THE PROGRAM CAN BRING A SPARE WORD FOR G'S 0000 TO LAND ON: DEC SP, DEC SP, RST 0, INC SP, INC SP. THE PROGRAM THEN GOES ON WITH ITS STACK AS IT WAS.
WITH SP AT S, THE RST PUSHES ITS RETURN ADDRESS AT S-4. START-UP POPS IT AND SAVES S-2 AS SP. G WRITES ITS 0000 AT S-2, THE SPARE WORD, AND THE TWO INC SP BRING SP BACK TO S WITH THE WORD THERE UNTOUCHED.
A 16 BIT INC OR DEC CHANGES NO FLAG, AND RST 0 SAVES EVERY REGISTER, SO THE PROGRAM GOES ON AS BEFORE.
GO ON WITH G, NOT W. A STEP OF THE FIRST INC SP LEAVES SP AT S-1, AND THE NEXT STEP'S 0000 LANDS ON THE LOW BYTE OF THE WORD AT S.
```

#### Ending with RET {RET}

A program that ends with `RET` after G returns to 0000. It is normally
cause 7, a hard reset, the saved SP is four bytes above where the
program began, and the firmware offers its auto boot. End a program
under test with RST 0 instead (ASM 428-432, 842-875, 1589-1590).

```panel
A PROGRAM THAT ENDS WITH RET AFTER G RETURNS TO 0000, THROUGH THE 0000 THAT G PUSHED. IT IS NORMALLY REPORTED AS CAUSE 7, A HARD RESET, SO THE FIRMWARE OFFERS ITS AUTO BOOT: BASIC WITH NO BOARDS, OR THE CP/M LOADER FROM THE SD CARD WITH THE SIO BOARD, UNLESS M IS PRESSED.
START-UP POPS THE NEXT WORD UP THE STACK AS THE PC, WHICH MEANS NOTHING, AND SAVES AN SP FOUR BYTES ABOVE WHERE THE PROGRAM BEGAN.
END A PROGRAM UNDER TEST WITH RST 0 INSTEAD.
```

### Vectors {CELLS}

The firmware jumps through these words in RAM, so a program can redirect
them (ASM 7309-7352):

| Addr | Name | Used for | Set at each start to |
|---|---|---|---|
| FFB0 | UiVec | user hook, called from the timer handler | kept; a cold start sets `RET` (ASM 612-613) |
| FFB4 | GET_REG | how the keypad reads a register | the monitor-mode reader (ASM 689) |
| FFB6 | PUT_REG | how the keypad writes a register | the monitor-mode writer (ASM 690) |
| FFB8 | CTRL_C_CHK | the Ctrl-C test | off; G turns it on (ASM 691, 1554-1555) |
| FFBC | DISPMODE | what the display shows | `IDISP_RET`, no display routine; after a step, the one in use before it (ASM 681-682, 693, 819-824) |
| FFBE | KEY_EVENT | what a key does | the command dispatcher (ASM 694) |
| FFCE | INT_VEC | where 0038 jumps | FB2A, the dispatch (ASM 704) |
| FFD2 | HALT_TEST | the HALT test | on; the SD loader turns it off (ASM 706, 5052-5053) |
| FFDC | NMI_VEC | where 0066 jumps | cleared to 0000 (ASM 677-679) |

And two flags:

| Addr | Name | Holds |
|---|---|---|
| FFDF | SOFT_RST_FLAG | FE, D1, CC or 76: why the handler jumped to 0000 (ASM 4001-4002, 4273-4274, 4293, 4668, 7352) |
| FFB3 | ANBAR_DEF | the mode: bit 1 run, bit 2 monitor (ASM 688, 1548-1549, 4275-4277) |

FFB2-FFD3 are rewritten and FFD4-FFFF cleared at every start, warm or
cold, so anything a debugger puts there must be put back after each stop
(ASM 673-706). UiVec is the exception: a warm start keeps it, so a hook
still points at the program's code after a crash (ASM 589-613).

A program that takes over `INT_VEC` takes on all the dispatch's work: it
is entered on the alternate registers, must clear the timer request by
writing port 40, and must leave through `ISR_RET` at FB3B or do what it
does (ASM 6985-7005).

```panel
VECTORS ARE WORDS IN RAM THAT THE FIRMWARE JUMPS THROUGH, SO A PROGRAM OR A DEBUGGER CAN REDIRECT THEM.
FFB2-FFD3 ARE REWRITTEN AND FFD4-FFFF CLEARED AT EVERY START, WARM OR COLD, SO ANYTHING A DEBUGGER PUTS THERE MUST BE PUT BACK AFTER EACH STOP. UIVEC AT FFB0 IS THE EXCEPTION: A WARM START KEEPS IT, SO A HOOK STILL POINTS AT THE PROGRAM'S CODE AFTER A CRASH.
```

#### Keypad vectors {PAD}

<!-- ops: aFFB4 aFFB6 aFFB8 aFFBC aFFBE -->

The keypad monitor's vectors: how it reads and writes a register, the
Ctrl-C test, what the display shows and what a key does. The Ctrl-C
test is off at each start, and G turns it on (ASM 689-694, 1554-1555).

```panel
THE KEYPAD MONITOR JUMPS THROUGH FIVE VECTORS, AND EACH START SETS THEM AGAIN. GET_REG AND PUT_REG ARE HOW IT READS AND WRITES A REGISTER, AND ARE SET TO THE MONITOR-MODE ROUTINES. KEY_EVENT IS WHAT A KEY DOES, AND IS SET TO THE COMMAND DISPATCHER.
CTRL_C_CHK IS THE CTRL-C TEST. IT IS OFF AT EACH START, AND G TURNS IT ON.
DISPMODE IS WHAT THE DISPLAY SHOWS. IT IS SET TO NO DISPLAY ROUTINE, OR AFTER A STEP TO THE ONE IN USE BEFORE THE STEP.
FFB4 GET_REG
FFB6 PUT_REG
FFB8 CTRL_C_CHK
FFBC DISPMODE
FFBE KEY_EVENT
```

#### INT_VEC {INT}

<!-- ops: aFFCE -->

`INT_VEC` at FFCE is where 0038 jumps. Each start sets it to FB2A, the
dispatch (ASM 704); a single step points it at `ISINGLE`. A program
that takes it over is entered on the alternate registers, must clear
the timer request by writing port 40, and must leave through `ISR_RET`
at FB3B (ASM 6985-7005).

```panel
INT_VEC AT FFCE IS WHERE THE INTERRUPT ENTRY AT 0038 JUMPS. EACH START SETS IT TO FB2A, THE DISPATCH CODE. A SINGLE STEP POINTS IT AT ISINGLE.
A PROGRAM THAT TAKES OVER INT_VEC TAKES ON ALL THE DISPATCH'S WORK. IT IS ENTERED ON THE ALTERNATE REGISTERS, MUST CLEAR THE TIMER REQUEST BY WRITING PORT 40, AND MUST LEAVE THROUGH ISR_RET AT FB3B OR DO WHAT IT DOES.
```

#### HALT_TEST {HALT}

<!-- ops: aFFD2 -->

`HALT_TEST` at FFD2 is the vector of the HALT test. Each start turns
the test on, and the SD loader turns it off (ASM 706, 5052-5053).

```panel
HALT_TEST AT FFD2 IS THE VECTOR OF THE HALT TEST. EACH START TURNS THE TEST ON, AND THE SD LOADER TURNS IT OFF.
```

#### ANBAR_DEF {ANBAR}

<!-- ops: aFFB3 -->

`ANBAR_DEF` at FFB3 holds the mode: bit 1 is run and bit 2 monitor
(ASM 688, 1548-1549, 4275-4277). G turns on run mode.

```panel
ANBAR_DEF AT FFB3 HOLDS THE MODE. BIT 1 IS RUN MODE AND BIT 2 IS MONITOR MODE. G TURNS ON RUN MODE.
```

### Page zero {PAGE 0}

<!-- ops: a0008 a0010 a0018 a0020 a0028 a0030 -->

What each restart address and the NMI do in this EPROM:

| Address | Does |
|---|---|
| 0000 | `DI`, `JP 0100`: save the registers and restart the monitor; RST 0 is a breakpoint (ASM 359-362) |
| 0008 | RST 08: `RET` (ASM 364-365) |
| 0010 | RST 10: `RET` |
| 0018 | RST 18: `RET` |
| 0020 | RST 20: `RET` |
| 0028 | RST 28: `RET` |
| 0030 | RST 30: `RET` (ASM 379-380) |
| 0038 | RST 38 and the interrupt: `EX AF,AF'`, `EXX`, then jump through INT_VEC (ASM 382-393) |
| 0066 | NMI: `PUSH HL`, then jump through NMI_VEC, which is 0000 unless set (ASM 406-409) |

An NMI handler finds the program's HL on top of the stack, with the
return address under it, and ends with `POP HL`, `RETN`. None of the
sources says what, if anything, drives the Z80's NMI pin on these
boards.

```panel
0000 HOLDS DI AND JP 0100, WHICH SAVE THE REGISTERS AND RESTART THE MONITOR, SO RST 0 IS A BREAKPOINT.
0008, 0010, 0018, 0020, 0028 AND 0030, WHERE RST 08 TO RST 30 GO, EACH HOLD A BARE RET.
0038 IS RST 38 AND THE INTERRUPT ENTRY: EX AF,AF', EXX, THEN A JUMP THROUGH INT_VEC AT FFCE.
0066 IS THE NMI ENTRY: PUSH HL, THEN A JUMP THROUGH NMI_VEC AT FFDC, WHICH IS 0000 UNLESS SET. AN NMI HANDLER FINDS THE PROGRAM'S HL ON TOP OF THE STACK, WITH THE RETURN ADDRESS UNDER IT, AND ENDS WITH POP HL AND RETN.
```

### Safe RAM {SAFE}

| Range | Owner | Touched by a restart |
|---|---|---|
| 0000-7FFF | ROM, or a RAM bank | no, but bank 0 is selected again (ASM 440, 743) |
| 8000-F9FF | your program | no, except as below |
| FA00-FAFF | firmware: line buffer and stack | yes |
| FB00-FB7F | firmware: interrupt stack and code copied from ROM | yes, recopied (ASM 745) |
| FB80-FDFF | firmware: SD file blocks and sector buffer | when the SD card is used |
| FE00-FEFF | firmware: BIT receive buffer | cleared (ASM 673-675) |
| FF00-FF77 | firmware: bit table, SD and FAT variables | FF00-FF07 refilled (ASM 480-485); the rest when the SD card is used |
| FF78-FFAF | firmware: signature, counters, saved registers | rewritten |
| FFB0-FFFF | firmware: vectors, display, keypad | rewritten or cleared |

The exceptions in 8000-F9FF: a cold start or a hard reset with the SIO
board fitted runs the auto boot, and loading `Z80MC_GO.HEX` writes the
CP/M BIOS over EE00-F142 and its loader over F400-F65A, the ranges its
HEX file's records cover (ASM 842-875; GO 21, 364). With no board
fitted the auto boot runs BASIC instead, which keeps its buffers and
variables from 8000 up (ASM 866-870; LST 7353). Press M during the dots
to stop either. The RAM test, T, writes the pages it tests.

A debugger's own code and data belong in 8000-F9FF, and its stack there
too; a program under test should not use the space the debugger takes.
The program needs its own stack there as well. After a cold start the
saved SP is FAFC, inside the firmware's page, and the monitor's stack
starts at FAFE at every restart, so a program left on that stack finds
what it pushed overwritten after any stop (ASM 461, 621-622, 940; LST
9435).

```panel
8000-F9FF IS YOURS. A DEBUGGER'S CODE, DATA AND STACK BELONG THERE, AND THE PROGRAM UNDER TEST NEEDS ITS OWN STACK THERE TOO. FA00-FFFF IS THE FIRMWARE'S, AND A RESTART REWRITES MUCH OF IT.
AFTER A COLD START THE SAVED SP IS FAFC, INSIDE THE FIRMWARE'S PAGE, AND THE MONITOR'S STACK STARTS AT FAFE AT EVERY RESTART. A PROGRAM LEFT ON THAT STACK FINDS WHAT IT PUSHED WRITTEN OVER AFTER ANY STOP.
THE AUTO BOOT CAN WRITE IN 8000-F9FF AFTER A COLD START OR A HARD RESET. WITH THE SIO BOARD IT LOADS THE CP/M BIOS OVER EE00-F142 AND ITS LOADER OVER F400-F65A. WITH NO BOARD IT RUNS BASIC, WHICH KEEPS ITS BUFFERS AND VARIABLES FROM 8000 UP. PRESS M DURING THE DOTS TO STOP EITHER.
A RESTART DOES NOT CHANGE 0000-7FFF, BUT IT SELECTS RAM BANK 0 AGAIN. THE RAM TEST, T, WRITES THE PAGES IT TESTS.
```

## Firmware RAM {DATA}

The firmware uses FA00-FFFF. Programs should stay below FA00 and leave
these alone except where this section says otherwise.

```panel
THE FIRMWARE USES FA00-FFFF. PROGRAMS SHOULD STAY BELOW FA00 AND LEAVE THESE CELLS ALONE, EXCEPT WHERE A PAGE SAYS OTHERWISE.
```

### Areas {AREAS}

| Range | Use |
|---|---|
| FA00-FA7F | line buffer: the line `LINE_INPUT` returns (ASM 7124) |
| FA80-FA8B | line-input and HEX-load counters (ASM 7125-7132) |
| FA8C-FAFF | the firmware's stack, from FAFE down (ASM 7142-7143) |
| FB00-FB27 | the interrupt handler's stack (ASM 7145-7146) |
| FB28-FB29 | the interrupted program's SP (ASM 7147) |
| FB2A-FB52 | interrupt dispatch and memory-read code, copied from ROM (ASM 7150-7154) |
| FB53-FB5A | the "run in RAM" stub (ASM 7157; LST) |
| FB80-FBFF | four SD file blocks (ASM 7167-7183) |
| FC00-FDFF | SD sector buffer (ASM 7198) |
| FE00-FEFF | BIT port receive buffer (ASM 7200) |
| FF00-FF77 | SD card and FAT variables (ASM 7206-7257) |
| FF78-FF7F | RAM signature (ASM 7264) |
| FF80-FFB1 | reset counts, console, boards, saved registers, user hook; a warm start keeps the counts, console and hook (ASM 7263-7309) |
| FFB2-FFD3 | the monitor's and the keypad's vectors and timers, set again at every start (ASM 7312-7334, 684-706) |
| FFD4-FFFF | display, keypad and serial state, cleared at each start (ASM 7338-7381) |

```panel
FF80-FFB1 HOLD THE RESET COUNTS, CONSOLE, BOARDS, SAVED REGISTERS AND USER HOOK. A WARM START KEEPS THE COUNTS, CONSOLE AND HOOK.
FFB2-FFD3 ARE THE VECTORS AND TIMERS OF THE MONITOR AND THE KEYPAD, SET AGAIN AT EVERY START. FFD4-FFFF ARE THE DISPLAY, KEYPAD AND SERIAL STATE, CLEARED AT EACH START.
```

#### FA00 to FB5A {FA00}

<!-- ops: aFA00 -->

The line buffer, the firmware's two stacks and the code it copies from
ROM (ASM 7124-7157).

```panel
FA00-FA7F LINE BUFFER
FA80-FA8B COUNTERS
FA8C-FAFF STACK, FROM FAFE
FB00-FB27 INTERRUPT STACK
FB28-FB29 PROGRAM'S SP
FB2A-FB52 INTERRUPT CODE
FB53-FB5A RUN STUB
```

#### FB80 to FFFF {FB80}

<!-- ops: aFB80 aFC00 aFE00 -->

The SD card's file blocks, buffers and variables, and the firmware's
own variables (ASM 7167-7381).

```panel
FB80-FBFF 4 FILE BLOCKS
FC00-FDFF SD SECTOR
FE00-FEFF BIT RECEIVE
FF00-FF77 SD AND FAT
FF78-FF7F SIGNATURE
FF80-FFB1 COUNTS, REGISTERS
FFB2-FFD3 VECTORS, TIMERS
FFD4-FFFF DISPLAY, KEYS
```

### Useful cells {CELLS}

| Addr | Size | Name | Holds |
|---|---|---|---|
| FF08 | 2 | FCB_PTR | the file block in use |
| FF0D | 2 | LOGICAL_SEC | sector of the file for DISK_READ |
| FF0F | 1 | DIRTY_DATA | non-zero: the sector buffer must be written back |
| FF10 | 1 | SD_CARD_TYPE | 1, 2 or 3 |
| FF3D | 4 | SEC_PTR | the card sector now in the buffer |
| FF43 | 11 | FILENAME | name for SD_OPEN_FILENAME, 8 + 3, space-padded |
| FF80 | 1 | RC_TYPE | last reset cause; bit 7 set by the auto boot |
| FF8F | 1 | ACE_BAUD | ACE speed divisor |
| FF94 | 1 | HW_SETIO | console: 1 BIT, 2 ACE, 3 both |
| FF95 | 1 | HW_LIST | boards: bit 0 panel, bit 1 SIO |
| FFB0 | 2 | UiVec | user hook |
| FFB2 | 1 | BEEP_TO | beep count |
| FFC1 | 1 | KEYBFMODE | 90 F is shift, 8F F is a hex key |
| FFCE | 2 | INT_VEC | interrupt dispatch address |
| FFD9 | 1 | RRSTATE | RAM/ROM selection to restore after an interrupt |
| FFDB | 1 | READ_RAMROM | bank and RAM/ROM the monitor reads |
| FFDC | 2 | NMI_VEC | NMI handler |
| FFE0 | 8 | LED_DISPLAY | d1-d7 and the annunciators |
| FFEF | 1 | KEY_PRESSED | key for IC_KEY |
| FFF0 | 2 | TicCounter | milliseconds |
| FFF2 | 1 | ECHO_STATE | echo for GET_CHAR |

(ASM 7206-7381; LST symbol table; CONST 36, 61, 126, 138.)

```panel
THESE ARE THE FIRMWARE'S CELLS THAT A PROGRAM IS MOST LIKELY TO READ OR SET, WITH THEIR NAMES IN THE SOURCE.
```

#### SD card {SD}

<!-- ops: aFF10 aFF3D -->

The cells of the SD card and its files (ASM 7206-7257).

```panel
SD_CARD_TYPE AT FF10 HOLDS 1, 2 OR 3. SEC_PTR AT FF3D IS FOUR BYTES AND HOLDS THE NUMBER OF THE CARD SECTOR NOW IN THE BUFFER.
FF08 FCB_PTR
FF0D LOGICAL_SEC
FF0F DIRTY_DATA
FF10 SD_CARD_TYPE
FF3D SEC_PTR
FF43 FILENAME
```

#### Start-up and console {STATE}

<!-- ops: aFF8F -->

The reset cause, the ACE speed, the console and the boards (ASM
7263-7309).

```panel
ACE_BAUD AT FF8F HOLDS THE ACE'S SPEED DIVISOR. RC_TYPE AT FF80 HOLDS THE LAST RESET CAUSE, AND THE AUTO BOOT SETS ITS BIT 7.
FF80 RC_TYPE
FF8F ACE_BAUD
FF94 HW_SETIO
FF95 HW_LIST
FFB0 UIVEC
FFB2 BEEP_TO
```

#### HW_LIST {BOARDS}

<!-- ops: aFF95 -->

`HW_LIST` at FF95 holds the boards the start-up code found: bit 0 the
front panel, bit 1 the SIO board (ASM 488-539).

```panel
HW_LIST AT FF95 HOLDS THE BOARDS THAT THE START-UP CODE FOUND. BIT 0 IS THE FRONT PANEL AND BIT 1 IS THE SIO BOARD.
```

#### Interrupts and banks {ISR}

<!-- ops: aFFDB -->

The interrupt and NMI vectors, and the two cells that hold a RAM/ROM
selection (ASM 7331-7349).

```panel
READ_RAMROM AT FFDB HOLDS THE BANK, AND WHETHER RAM OR ROM, THAT THE MONITOR READS. RRSTATE AT FFD9 HOLDS THE RAM OR ROM SELECTION TO PUT BACK AFTER AN INTERRUPT.
FFCE INT_VEC
FFD9 RRSTATE
FFDB READ_RAMROM
FFDC NMI_VEC
```

#### Display and keys {PANEL}

<!-- ops: aFFC1 -->

The display, the keypad, the tic counter and the echo state (ASM
7338-7381).

```panel
KEYBFMODE AT FFC1 SAYS WHAT THE F KEY IS. WITH 90 IN IT, F IS A SHIFT KEY. WITH 8F, F IS A HEX KEY.
FFC1 KEYBFMODE
FFE0 LED_DISPLAY
FFEF KEY_PRESSED
FFF0 TICCOUNTER
FFF2 ECHO_STATE
```

### Saved registers {REGS}

The monitor keeps a program's registers at FF96-FFAF, two bytes each,
low byte first: SP, AF, BC, DE, HL, PC, IX, IY, IR, AF', BC', DE', HL'
(ASM 7295-7307). The start-up code fills them at every reset; G and the
4 key load them (ASM 422-462, 1561-1597). In IR, I is the high byte and
R the low (ASM 1571-1575).

| Addr | Reg | | Addr | Reg |
|---|---|---|---|---|
| FF96 | SP | | FFA4 | IY |
| FF98 | AF | | FFA6 | IR |
| FF9A | BC | | FFA8 | AF' |
| FF9C | DE | | FFAA | BC' |
| FF9E | HL | | FFAC | DE' |
| FFA0 | PC | | FFAE | HL' |
| FFA2 | IX | | | |

```panel
THE MONITOR KEEPS A PROGRAM'S REGISTERS AT FF96-FFAF, TWO BYTES EACH, LOW BYTE FIRST. START-UP FILLS THEM AT EVERY RESET, AND G AND THE 4 KEY LOAD THEM. IN IR, I IS THE HIGH BYTE AND R THE LOW.
```

#### SP to IY {FF96}

<!-- ops: aFF96 aFF98 aFF9A aFF9C aFF9E aFFA0 aFFA2 aFFA4 -->

The saved SP, AF, BC, DE, HL, PC, IX and IY (ASM 7295-7307).

```panel
FF96 SP
FF98 AF
FF9A BC
FF9C DE
FF9E HL
FFA0 PC
FFA2 IX
FFA4 IY
```

#### IR and the alternates {FFA6}

<!-- ops: aFFA6 aFFA8 aFFAA aFFAC aFFAE -->

The saved IR and the alternate pairs (ASM 7295-7307).

```panel
FFA6 IR
FFA8 AF'
FFAA BC'
FFAC DE'
FFAE HL'
```

## Versions {BUILDS}

```panel
V15 IS THE EPROM AS SHIPPED. V151 IS BUILT IN THIS REPOSITORY, AND IS V15 WITH TWO CHANGES.
```

### v1.5 {1.5}

The EPROM as shipped: "Z80 MEMBERSHIP CARD MICRO-SD, v1.5beta July
23, 2017" (ASM 5; MAN p.13). Its source and listing are in
`resources/roms/v15/`, and everything in this handbook is checked
against them.

```panel
V15 IS THE EPROM AS SHIPPED, DATED JULY 23, 2017. ITS SOURCE AND LISTING ARE IN RESOURCES/ROMS/V15, AND EVERYTHING IN THIS HANDBOOK IS CHECKED AGAINST THEM.
```

### v1.5.1 {1.5.1}

v1.5.1, built in this repository from `roms/src/v15jr/`, adds three
things (JR 1-9, 66-74; LAYOUT):

- the FAT set-up also takes partition type 0E, which is how Windows
  formats a card (JR 68-69, 6156-6157);
- a build switch, `FWBANK`, makes a copy that runs from a RAM bank of
  the SIO board in place of the EPROM, for trying a change without
  burning an EPROM. There the bank stays selected, so a write to
  0000-7FFF lands in the running firmware (JR 7-9, 70-72). CP/M does
  not boot from that build: the SD loader's BIOS calls the EPROM's
  routines, and the bank firmware's interrupt return selects RAM under
  them (LAYOUT);
- the C key of the keypad monitor, which did nothing in v1.5, boots the
  SD card as S does at the terminal, and runs `Z80MC_GO.HEX` if the card
  has it (JR 73-74, 7148-7151).

It keeps the entry table and every RAM address. Its shorter version
message and the 0E test move the routines behind the table by a few
bytes, so call through the table (JR 11-17, 6156-6157).

```panel
V151 IS BUILT IN THIS REPOSITORY AND ADDS THREE THINGS TO V15. IT KEEPS THE ENTRY TABLE AND EVERY RAM ADDRESS, BUT THE ROUTINES BEHIND THE TABLE HAVE MOVED BY A FEW BYTES, SO CALL THROUGH THE TABLE.
THE FAT SET-UP ALSO TAKES PARTITION TYPE 0E, WHICH IS HOW WINDOWS FORMATS A CARD.
FWBANK IS A BUILD SWITCH THAT MAKES A COPY TO RUN FROM A RAM BANK OF THE SIO BOARD IN PLACE OF THE EPROM, FOR TRYING A CHANGE WITHOUT BURNING AN EPROM. THE BANK STAYS SELECTED, SO A WRITE TO 0000-7FFF LANDS IN THE RUNNING FIRMWARE. CP/M DOES NOT BOOT FROM THAT BUILD.
THE C KEY OF THE KEYPAD MONITOR, WHICH DID NOTHING IN V15, BOOTS THE SD CARD AS S DOES AT THE TERMINAL. IT RUNS THE HEX FILE Z80MC_GO IF THE CARD HAS IT.
```
