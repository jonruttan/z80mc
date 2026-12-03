# rail

A railway on the front panel's seven digits: an engine and three cars
that couple and uncouple, hills, corners, and a shunting puzzle. The
segments are the track, and a segment's brightness says how much of it
a vehicle covers. Run at 8000 from the v1.5 monitor.

The keys at a glance are on [the card](../../../docs/rail-card.md).

## Build

    x -l asm -- -C Z80 -o rail.hex rail.asm

`rail.asm` is the header and a list of `INCLUDE`s: the program is in
pieces (`scan.asm`, `keys.asm`, `move.asm`, `meet.asm`, `draw.asm`,
`data.asm`, `vars.asm`), because x-asm holds the whole of a file's
reading in memory at once. In pieces it needs about 600 MB; in one
file it needed 1.3 GB, and more with each layout.

## Run

Send `rail.hex` with the monitor's `H`, then `G8000`; or put it on the SD
card as `RAIL.HEX` and run it from there. F+E goes back to the monitor.

## The track

```
 ─ ─ ─ ─ ─ ─ ─     the top row: the summit
│             │    the uprights of digits 1 and 7: the hills
 ─ ─ ─   ─ ─ ─     the middle row: two sidings, a buffer at digit 4
│             │
 ─ ─ ─ ─ ─ ─ ─     the bottom row: the valley
```

The top and bottom rows and the outer uprights are the main loop. Ahead
is clockwise. A train running ahead goes straight past both sets of
points; it backs into a siding.

To put cars in a siding:

1. Run ahead until the whole train is past the siding's points: on the
   bottom row for the right siding, on the top row for the left.
2. Stop, and throw the points: 3 for the right, 1 for the left. The
   siding lights up.
3. Run astern. The last car goes in first, to the buffer.
4. 8 leaves the car at the buffer end. Again, the next.
5. Run ahead to pull the rest out.

## Keys

| Keys | |
|---|---|
| 4, 6 | the throttle, less and more: eight notches ahead, eight astern. Hold to keep going |
| 0 | coast: the throttle shut, no brake |
| 2 | the brake, while held; it shuts the throttle too |
| 1, 3 | throw the left points, the right points |
| 8 | uncouple the car farthest from the engine |
| C | the next view; it says which |
| A | invert: the track bright and the stock dark, saying `InuErt`; again goes back, saying `PLAIn` |
| B | the level dealt again, with a new draw of the cars; the clock starts again |
| D | the time since the deal, counting on while it shows, then the level's best |
| 5 | the fuel since the deal, counting on while it shows, then the level's least |
| 7, 9 | the level before, the next; it says which |
| F | held: the throttle and speed in figures |
| F+E | back to the monitor |

With F held, `Ah 5 21` is ahead, notch 5, 2.1 segments a second. `bA` is
astern, `St` stopped, `br` the brake.

## Lamps

Left to right:

| Lamp | |
|---|---|
| 1 | the left points are set for the siding |
| 2 | the throttle, brighter with each notch |
| 3 | astern: asked for, or rolling back |
| 4 | the brake |
| 5 | the speed, brighter as it rises; as bright as lamp 2 when the train has the speed the throttle asks for |
| 6 | the right points are set for the siding |
| 7 | the beeper |

## Views

| Name | Shows |
|---|---|
| `trAin` | the stock: the engine at full, the cars at three quarters, a half and a quarter |
| `GoAL` | each siding as it should end up |
| `HiLLS` | the track by its height, the higher the brighter |
| `routE` | the way ahead as the points are set, bright as far as the train would roll with the throttle shut, to the next buffer or vehicle |
| `coUPLE` | the engine's own cars bright, loose stock dim |

The engine shows at full in all of them. Empty track glows at the
lowest level: the loop always, a siding while its points are set for it.

A inverts the display in any view: each lit segment's level 1-15 is
shown as 15-1, so empty track is at full, the engine at the lowest, a
light car brighter than a heavy one. What is dark stays dark, so a
siding still lights only while its points are set for it. It lasts
through deals and levels until A again.

## Levels

| Name | |
|---|---|
| `Sort` | The cars start behind the engine; the goal is drawn at random |
| `SHunt` | The cars start in the sidings and are to be rearranged |
| `StEEP` | A weak engine at the foot of the hills: it cannot take all three cars up at once |
| `diP` | The sidings slope down to their buffers: a car let go in one rolls in, and has to be hauled out |
| `GLASS` | As `SHunt`, but knock a car and it says `LoSt` and deals again |
| `tunnEL` | The mountain: the right-hand side is a tunnel. The goal is drawn at random |
| `turn` | The cross: no sidings, the middle row one line from the left points to the right. Turn the train round |
| `FAn` | The fan: a headshunt and three sidings. Turn the cars end for end in the middle siding |
| `SHort` | As `FAn`, but the headshunt holds the engine and only two cars |
| `SLoPE` | The fan with its sidings sloping down to their buffers. A car in each; gather them in the middle |
| `SHuFFLE` | The fan with a goal drawn over all three sidings, new with each deal |
| `round` | The loop: the cars in the left spur, the engine in the right. Put the cars in the right spur: the engine must run round them |
| `LooP` | The loop with a goal drawn over its two spurs, new with each deal |

A level is a record of data in `data.asm` (`LEVELS`): its
layout, where the stock starts, the goal, what each vehicle weighs, how hard the
engine pulls, how hard the hills do, the land, and whether a knock
loses. A new level is a record and a name; its comment there gives the
layout. The cars in a record are placeholders, and each deal draws
which real car stands for each, so one record gives six puzzles.

The four vehicles' masses must come to 5 or less.

A land gives each segment a slope: level, gentle or steep, down one
way or the other. Each land is made for one layout.

## Tunnels

In `tunnEL` the two uprights of digit 7 are a tunnel through a
mountain. They stand for six segments of track, not two, sloping
gently, with the right siding's points inside. What is in the tunnel is
not shown: the uprights glow dimly while it is empty and brighter while
anything is in it. Where in the tunnel it is, you judge by its speed
and the time it has been in.

To back into the right siding, run ahead until the whole train is out
of the tunnel on the bottom row, throw the right points, and run astern
up into the tunnel.

## Turning the train

In `turn` the middle row is one line, joining the left points to the
right, with a tunnel under digit 4. There are no sidings. The goal is
the train turned round: the engine and all three cars coupled, stopped,
wholly on the loop, the engine facing anticlockwise, the way it does
not face at the start. Then `donE`, and the time.

Back the train round the top with the left points set (1), and it
goes along the middle line and out down the right-hand side onto the
bottom row, turned. Or run ahead onto the bottom row, set the right
points (3), and back up through the middle line onto the top row. Once
turned, ahead is anticlockwise. Take the corners gently: there are four
on the way. `GoAL` has no sidings to show here, so it shows
the track alone.

## The fan

In `FAn` the track is a yard, not a loop:

```
     ┌─ ─ ─ ─ ─      the top siding: points 1, lamp 1
 ─ ─ ─ ─ ─ ─ ─       the middle siding, straight on
│      └─ ─ ─ ─      the bottom siding: points 3, lamp 6
 ─ ─                 the headshunt, from its buffer under digit 2
```

The headshunt runs from its buffer along the bottom of digits 2 and 1,
up digit 1's lower left and along the middle to the first points, at
the left of digit 3. Set (1), they turn up to the top row; straight on,
the middle row runs to the second points, at the left of digit 4. Set
(3), they turn down to the bottom row; straight on is the middle
siding. Ahead runs out of the headshunt towards the sidings. The yard
is level.

The cars start in the middle siding, the engine at the headshunt's
buffer. The goal is the same three cars in the middle siding turned end
for end. The headshunt holds the engine and all three cars.

Cars left touching are one cut to the engine: run gently onto the
nearest and it couples them all, and 8 then leaves them one at a time,
the farthest first. So the cut can be drawn out whole, a car left in
each siding on the way, and taken back in the other order.

Three more levels use the fan:

- `SHort`: the headshunt is only digit 1's lower left and the middle of
  digits 1 and 2. Backed to its buffer, it holds the engine and two
  cars, so the cut of three cannot be drawn out whole: couple on, leave
  the farthest car where it stands with 8, and take the other two.
- `SLoPE`: the sidings slope gently down to their buffers. A car let go
  in one rolls down to the buffer or to the car already there, and
  leans on it, so cars let go in a siding end up as one cut. Pull them
  out gently: they are uphill.
- `SHuFFLE`: the cars start in the middle as in `FAn`, and each deal
  draws a goal over the three sidings: which cars, how many in each,
  in what order. It is never all three back in the middle.

## The loop

In `round` and `LooP` the middle row is a passing loop:

```
   ┌─ ─ ─ ─ ─┐        the loop's top track
 ─ ─ ─ ─ ─ ─ ─        its bottom track, between points 1 and 3
│             │
 ─ ─ ─   ─ ─ ─        the two spurs, buffers either side of digit 4
```

The bottom track is the middle of digits 2 to 6; the top track goes up
digit 2's upper left, along the top and down digit 6's upper right. The
left spur runs from the loop along the middle of digit 1, down its
lower left and along the bottom to a buffer under digit 3; the right
spur the same way round on the right, to a buffer under digit 5.

The left points (1) face out of the left spur: set, a train leaving it
takes the top track. The right points (3) face out of the right spur
the same way. A train coming the other way passes them as it finds
them. Either track holds the engine and all three cars clear of both
sets of points.

A coupled train cannot change ends on the loop: the engine stays at
the same end of its cars whichever track it takes. To push cars that
it has pulled, it runs round them: leave them on one track, take the
other to their far end, and couple on there.

In `round` the cars stand in the left spur and the engine in the
right. The cars are to go into the right spur, which the engine can
only do pushing them:

1. Run ahead into the left spur and couple on gently: the cut of three
   comes together.
2. Run astern until the whole train is on the bottom track, and stop.
3. 8 three times: the cars stand alone.
4. Run astern into the right spur, past the right points.
5. Throw the right points (3) and run ahead: round the top track and
   down into the left spur, past the left points.
6. Run astern gently onto the cars, couple, and push them into the
   right spur. 8 three times.

`LooP` draws a goal over the two spurs with each deal: one or two cars
for the left, the rest for the right.

## The puzzle

`GoAL` shows which car is to stand in each siding, counted from its
buffer.
When they stand so, the engine has none coupled and nothing is moving,
the display says `donE`. Which cars and in what order is what counts;
where in the siding they stand does not.

## The time and the fuel

Each deal is timed, from the deal to `donE`. After `donE` the display
says the time in minutes and seconds:

| | |
|---|---|
| `b  3 25` | 3 minutes 25 seconds, the best yet on this level, and kept as its best |
| `t  5 00` | 5 minutes, not the best; the best follows it as `b  3 25` |

After the time comes the fuel the engine has burnt:

| | |
|---|---|
| `bF  142` | 142, the least yet on this level, and kept as its least |
| ` F  187` | 187, not the least; the least follows it as `bF  142` |

D says the time so far, `t  1 23`, and it counts on while it shows;
then the level's best, if it has one. Choosing a level with 7 or 9 says
its name and then its best time and least fuel. 5 says the fuel so far, ` F   42`, then the
least. The bests are kept until the game is left with F+E. 99 59 is the
most time it shows, 9999 the most fuel.

The fuel is the engine's work: each tic it pulls, it burns its pull
times its speed. Standing, coasting and braking burn none. A heavy
train or a hill keeps it pulling, and so burns more; the weak engine
in `StEEP` burns less a step. Running at speed and braking hard wastes
fuel, so does a run that need not have been made. A unit is one step,
an eighth of a segment, moved while the engine pulls at full strength.

The clock is the game's own: with interrupts off there is no other. A
tic counts as 9/256 of a second, which is what a tic takes on average
while playing. A tic with more work in it takes longer, so the time can
be a little off real time. Every run is timed the same way, though, so
two runs compare fairly.

The first deal after loading is always the same: the draw depends on
when keys are pressed, and none have been yet.

## How it handles

- A notch asks for a speed. The engine pulls towards it, harder on a
  short train, and never holds the train back: shut the throttle and it
  coasts.
- The uprights are hills. A car left on one rolls off.
- A consist bent round a corner drags. Into a corner faster than notch 7
  runs and it comes off: it stops dead, blinks, and its throttle shuts.
- Run gently into standing stock and it couples. Run in hard and it is
  knocked on, and blinks. Only the engine's consist couples: loose cars
  that meet push each other, so cars left touching stay as they were
  left.
- A car just uncoupled is pushed, not coupled, until a gap has opened.
  Uncouple on the move and it keeps its speed.
- Stock leaning down a slope on a car at a buffer never quite stops:
  it is nudged on a little every tic. Anything that slow counts as
  standing for `donE`.

## How it works

The header of `rail.asm` has the detail. In short:

- **The scan.** The firmware lights one column a millisecond, which is
  too slow to dim a segment without flicker. Here interrupts are off and
  the display is scanned in a tight loop, a column every 73 T states.
  Brightness is a number 0-15 kept as four bit planes, shown over
  fifteen rounds. `../dim/dim.asm` is the first test of the idea.
- **The work** is cut into eleven slices, one after each cycle of the
  scan with the display dark: the keys, the physics, then the next
  picture built into the planes not on show. Eleven slices are a tic,
  about 35 ms at 4 MHz: 32 standing still, up to 41 with the physics
  busy.
- **The track** is cut finer than the display: eight steps to a segment.
  A consist is the list of steps it stands on, so its tail follows where
  its head went whatever the points do afterwards.
- **The layout** is data (`T_OVAL` in `data.asm`): for each segment,
  where it is drawn, whether it is an upright, and where each of its
  ends leads, through points or to a buffer; and the sidings the
  puzzle uses, up to three. Up to 32 segments.
- **The keys** are read here too, since the firmware is not scanning.

## Testing

    python3 test/test_rail.py

runs `rail.hex` in a small Z80 written for the purpose (`test/z80.py`:
the instructions the game uses, and port 40's column counter and keys).
It drives the game through its keys, level by level, and checks the
bookkeeping after every tic: four vehicles, no two on one step, every consist unbroken,
and the occupancy map agreeing. It reads the variables' addresses from
`rail.asm` and the pieces it includes, so it follows the source.

It does not model brightness. Flicker and the beeper's sound are for
the card to show. `test/z80.py` also has a Z80 that counts T states
(`TZ80`), slower, which is how the length of a tic was measured.

x-z80mc is not used: with interrupts off and port 40 written in a tight
loop it ran past 1 GB within seconds.

## The mock

`mock.html` is the browser sketch the game was designed in. It is not
kept in step: the lamps and the track are the same, but the game has
moved on from it.
