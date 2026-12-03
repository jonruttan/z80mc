# The railway on one card

The keys at a glance. [The README](../mon/src/rail/README.md) has the
rest.

An engine and three cars on the seven digits. The segments are the
track; brightness is how much of a segment a vehicle covers. Start it
with `RAIL.HEX` at the SD menu, or `G8000` after loading; F+E leaves.

## The keys

```
 7 level -      8 uncouple     9 level +      A invert
 4 throttle -   5 fuel         6 throttle +   B deal again
 1 left points  2 brake        3 right points C next view
 0 coast        F figures      E (F+E: leave) D time
```

| Keys | |
|---|---|
| 4 / 6 | A notch less / more: eight ahead, eight astern. Hold to keep going |
| 0 | Shut the throttle and coast |
| 2 | Brake while held |
| 1 / 3 | Throw the left / right points |
| 8 | Uncouple the car farthest from the engine |
| C | The next view; it says which |
| A | Invert: track bright, stock dark (`InuErt`); again for `PLAIn` |
| B | The level dealt again, a new draw; the clock starts again |
| D | The time since the deal, counting on; then the level's best |
| 5 | The fuel since the deal, counting on; then the level's least |
| 7 / 9 | The level before / the next; it says which |
| F held | `Ah 5 21`: ahead, notch 5, 2.1 segments a second. `bA` astern, `St` stopped, `br` the brake |

## The track

```
 ─ ─ ─ ─ ─ ─ ─     top row: the summit
│             │    hills
 ─ ─ ─   ─ ─ ─     two sidings, a buffer at digit 4
│             │
 ─ ─ ─ ─ ─ ─ ─     bottom row: the valley
```

Ahead is clockwise. Ahead, a train runs straight past both sidings.

## Backing into a siding

| | Right siding | Left siding |
|---|---|---|
| Run ahead until the whole train is on | the bottom row | the top row |
| Stop, and throw the points | 3 | 1 |
| Run astern | the last car goes in first | the same |
| Leave the car at the buffer | 8 | 8 |

## The lamps

1 left points set, 2 throttle, 3 astern, 4 brake, 5 speed, 6 right
points set, 7 the beeper. Lamp 5 as bright as lamp 2: the train has the
speed asked for.

## The views

```
trAin  GoAL  HiLLS  routE  coUPLE
```

| | |
|---|---|
| `trAin` | The stock: engine full, cars three quarters, a half, a quarter |
| `GoAL` | Each siding as it should end up |
| `HiLLS` | The track by height |
| `routE` | The way ahead; bright as far as the train would coast |
| `coUPLE` | The engine's own cars bright, loose stock dim |

A turns any view over: empty track full, the engine dimmest, the cars
between. It stays until A again.

## The levels

```
Sort  SHunt  StEEP  diP  GLASS  tunnEL  turn  FAn  SHort  SLoPE  SHuFFLE
round  LooP
```

| | |
|---|---|
| `Sort` | Cars behind the engine; a goal drawn at random |
| `SHunt` | Cars already in the sidings, to be rearranged |
| `StEEP` | A weak engine: split the train to get it up the hill |
| `diP` | Sidings that slope down to their buffers |
| `GLASS` | As `SHunt`, but a knock is `LoSt` |
| `tunnEL` | Digit 7's uprights are a long tunnel: they glow while something is in it. The right points are inside |
| `turn` | The middle row joins the two sets of points. Turn the train: back round through it, the whole train, and stop facing anticlockwise |
| `FAn` | A headshunt and three sidings. Turn the three cars end for end in the middle one |
| `SHort` | As `FAn`, but the headshunt holds only two cars: split the cut where it stands |
| `SLoPE` | The sidings slope to their buffers: a car let go rolls down. Gather the three in the middle |
| `SHuFFLE` | A goal drawn over all three sidings, new with each deal (B) |
| `round` | A passing loop. Take the cars from the left spur to the right: the engine must run round them |
| `LooP` | The loop, a goal drawn over its two spurs, new with each deal (B) |

## The puzzle

Put the cars in the sidings as `GoAL` shows, in its order from each
buffer. Take the engine away and stop: `donE`.

Then the time from the deal: `b  3 25` is 3 minutes 25 seconds and the
level's best yet; `t  5 00` is not, and the best follows it. Then
the fuel: `bF  142` the least yet, ` F  187` not, and the least
follows. 7 or 9 says a level's best and least after its name, D the
time so far and 5 the fuel so far. They last until F+E.

Fuel is burnt only while the engine pulls: shut the throttle early and
coast in, rather than braking, to use less.

## What it does

| | |
|---|---|
| Blinks | Knocked by a hard bump, or off the rails at a corner |
| Stops dead at a corner | Too fast: notch 8 is too fast for any corner |
| Rolls on its own | It is on a hill; hold the brake |
| Will not couple | Just uncoupled: open a gap first |
| Couples | Met gently, below about notch 4 |
| Couples a whole cut | Cars standing touching: the engine takes them all |

## The fan

```
     ┌─ ─ ─ ─ ─      top siding: 1, lamp 1
 ─ ─ ─ ─ ─ ─ ─       middle siding, straight on
│      └─ ─ ─ ─      bottom siding: 3, lamp 6
 ─ ─                 headshunt, from its buffer at digit 2
```

Ahead runs out of the headshunt to the sidings. The headshunt holds the
engine and three cars. 1 sets the first points for the top siding, 3
the second for the bottom; neither, straight on to the middle.

## The loop

```
   ┌─ ─ ─ ─ ─┐        top track
 ─ ─ ─ ─ ─ ─ ─        bottom track, points 1 left, 3 right
│             │
 ─ ─ ─   ─ ─ ─        two spurs, buffers either side of digit 4
```

Running round: leave the cars on one track, throw the points at the
far end, take the engine back by the other track, and couple on at the
cars' other end.
