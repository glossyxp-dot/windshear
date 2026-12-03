# WindShear — movement mechanics research

**research snapshot:** 2026-11-22
**status:** canonical reference for WindShear's movement design
**scope:** Half-Life/Source, Quake 1/2/3 and QuakeWorld, challenge promode Arena, Doom (1993), Doom 3, Doom (2016), roblox GRACE, and ULTRAKILL

this document records what the source material actually does, what is only
reported by the community, and which parts are appropriate for WindShear.
it is not a claim that every engine in this family behaves identically.

the governing design rule remains:

> **a movement technique may be an intended mechanic or an accidental
> consequence. an accidental consequence is characterized, bounded if
> necessary, and never deliberately reproduced as a hidden speed button.**

WindShear's locked values live in [`TECH_SPEC.md`](../TECH_SPEC.md) and
[`ws_tuning.gd`](../addons/windshear/core/ws_tuning.gd). this document explains
their provenance and boundaries.

---

## 1. evidence policy

movement folklore is unusually good at turning a projection limit into a speed
limit, a per-tic impulse into a top speed, and a community measurement into
engine source. the labels below are part of the result, not decoration.

| label | meaning | example |
| --- | --- | --- |
| **[s] source-verified** | read directly from released engine or game source at the pinned revision linked below | Quake's 30-unit projection cap |
| **[O] official** | stated by an official product page, executable/cvar dump, or developer patch note | ULTRAKILL's *Fraud Hotfix #2* notes |
| **[c] community / secondary** | community wiki, guide, measurement, or reverse-engineering report; useful but not authoritative source | GRACE wall-kick counts |
| **[D] unofficial decompilation** | a decompiled binary snapshot; not original developer source | ULTRAKILL's `ssjMaxFrames` field |
| **[calc] computed here** | arithmetic derived from cited values; not a separately measured in-game result | a one-tick Source speed example |

"unverified" below means that no released source or official statement was found
for the claim. it does not mean the claim is false.

### 1.1 units are not interchangeable

- Quake, GoldSrc, and Source use **engine units**. a value such as `320 u/s`
  is not automatically `320 m/s` or a particular number of real-world metres.
- Doom uses **map units**, with a nominal 35 Hz simulation.
- ULTRAKILL uses **Unity units** (`u` and `u/s`).
- GRACE's community pages do not expose a stable movement-unit definition.
- WindShear uses **metres per second** (`m/s`).

no speed in this report is converted between those systems. the useful
comparison is structural: projection, impulse, friction, budget and timing.

### 1.2 a projection cap is not a total-speed cap

the Quake-family air rule is often summarized as "a 30 u/s air-speed cap."
that wording is wrong. the 30-unit value limits the **desired velocity
component along the player's input direction**. the player's existing total
velocity is not clamped to 30.

for a normalized wish direction `w` and velocity `v`:

```text
c          = dot(v, w)
cappedWish = min(wishSpeed, 30)
addSpeed   = cappedWish - c
accelSpeed = min(airAccel * wishSpeed * dt, addSpeed)   # if addSpeed > 0
v         += accelSpeed * w
```

two details are easy to miss:

1. the **30-unit cap applies to `cappedWish`**, the target used to calculate
   `addSpeed`.
2. the acceleration magnitude uses the **uncapped** `wishSpeed` in Quake,
   GoldSrc and Source.

so a player moving at 320 u/s can receive an air acceleration vector longer
than 30 u/s. the vector can be mostly perpendicular to the existing velocity,
so total speed can grow. this is the structural reason classic strafe-jumping
works. there is no separate "strafe-jump code."

---

## 2. cross-family summary

| game / family | verified movement shape | WindShear relevance |
| --- | --- | --- |
| Quake 1 | directional acceleration; 30-unit air projection cap; ground-only friction | borrow the shape of input-relative acceleration, not the speed gain |
| QuakeWorld | Quake-like air projection plus jump-before-friction ordering | a good example of one-frame ordering changing momentum |
| GoldSrc / Half-Life | executable defaults `270/10/10/4/100`; 30-unit projection cap; edge friction | borrow explicit limits; do not import "unlimited air speed" folklore |
| Source / Half-Life 2 | `320/10/10/4/100`; 30-unit projection cap; no air friction | Source verifies the projection rule most precisely |
| Quake II | strong air acceleration disabled by default; weak coefficient-1 steering remains | precedent for deliberately closing an exploit without deleting air control |
| Quake III | no 30-unit cap; weak acceleration toward the full wish speed | shows that "no cap" and "strong air control" are different claims |
| CPM | forward/back steering preserves speed; side steering uses a smaller target and stronger acceleration | direction-specific air control is more legible than a universal projection rule |
| Doom (1993) | ground-only forward and side impulses; per-tic friction; no air steering | honest diagonal speed comes from separate visible inputs |
| Doom 3 | weak wish-direction air acceleration, no air friction, collision projection | useful model for readable air control and slide collision response |
| Doom (2016) | a rune explicitly adds meaningful air control; base air control is described as insignificant | make strong air control an explicit upgrade or resource, not an invisible default |
| GRACE | sprint-gated, count-limited wall kicks; extensive speedrun techniques found around slides and corners | borrow the move budget; leave momentum conversion and clipping emergent |
| ULTRAKILL | stamina budget, friction-based slide, wall-jump count, short timing windows, temporary wind state | borrow legible budgets and frame windows; avoid copying hidden speed tech |
| WindShear | 14 m/s run; 40 m/s² air acceleration with a 3.2 m/s lifetime budget; explicit slide and wall-jump | a deliberately bounded platformer movement model |

### 2.1 constant snapshot

these values are a map of the family. they are **not** SI speeds and must not be
compared directly with WindShear's m/s values.

| game | max/wish speed | ground accel | air accel | ground friction | stop speed | air projection cap | air friction |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Quake 1 | `sv_maxspeed=320` | `sv_accelerate=10` | uses `sv_accelerate=10` | `sv_friction=4` | `sv_stopspeed=100` | `30` | none |
| QuakeWorld | `sv_maxspeed=320` | `sv_accelerate=10` | `sv_airaccelerate=0.7` declared; client movement passes `accelerate=10` | `sv_friction=4` | `sv_stopspeed=100` | `30` | none |
| GoldSrc executable | `sv_maxspeed=270` | `sv_accelerate=10` | `sv_airaccelerate=10` | `sv_friction=4` | `sv_stopspeed=100` | `30` | none |
| Source SDK 2013 | `sv_maxspeed=320` | `sv_accelerate=10` | `sv_airaccelerate=10` | `sv_friction=4` | `sv_stopspeed=100` | `30` | none |
| Quake II | `pm_maxspeed=300` | `pm_accelerate=10` | `pm_airaccelerate=0` default; weak coefficient `1` fallback | `pm_friction=6` | `pm_stopspeed=100` | `30` only in the optional Quake-style path | none |
| Quake III | `g_speed=320` | `pm_accelerate=10` | `pm_airaccelerate=1` | `pm_friction=6` | `pm_stopspeed=100` | none | none |
| Doom 3 | `pm_runspeed=220` | `PM_ACCELERATE=10` | `PM_AIRACCELERATE=1` | `PM_FRICTION=6` | `PM_STOPSPEED=100` | none | `PM_AIRFRICTION=0` |

sources for each row are given in the corresponding section and in
[§20, sources](#20-sources).

---

## 3. Quake 1 (1996)

### 3.1 verified facts — [s]

Quake's released server movement defines:

```c
cvar_t sv_maxspeed   = {"sv_maxspeed", "320", false, true};
cvar_t sv_accelerate = {"sv_accelerate", "10"};
```

([Quake source, `sv_user.c` L167-L168](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_user.c#L167-L168)).
the shared physics cvars give `sv_friction=4` and `sv_stopspeed=100`
([`sv_phys.c` L42-L43](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_phys.c#L42-L43)),
and the player movement file sets `edgefriction=2`
([`sv_user.c` L26-L28](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_user.c#L26-L28)).

**ground friction** is speed-dependent:

```text
control  = speed < sv_stopspeed ? sv_stopspeed : speed
newspeed = speed - dt * control * sv_friction
```

the velocity is then scaled to `newspeed`. below the stop speed the
deceleration is effectively constant. above it, it is proportional to speed.
near a drop-off, `edgefriction=2` multiplies the friction ([source
L122-L160](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_user.c#L122-L160)).

**ground acceleration** is directional:

```text
c          = dot(v, wishdir)
addSpeed   = wishSpeed - c
accelSpeed = min(sv_accelerate * dt * wishSpeed, addSpeed)
v         += accelSpeed * wishdir
```

if the velocity component along the requested direction is already at least the
wish speed, there is no acceleration in that direction ([source
L190-L205](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_user.c#L190-L205)).

**air acceleration** keeps the directional projection but caps the projected
wish speed at 30. Quake 1 has no separate `sv_airaccelerate` cvar in this path.
it uses `sv_accelerate` for the acceleration coefficient ([source
L207-L226](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_user.c#L207-L226)).
friction is invoked only on the ground branch, so there is no ordinary air
friction ([source L357-L369](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/WinQuake/sv_user.c#L357-L369)).

### 3.2 what this means

the famous speed gain is an emergent consequence of the general acceleration
rule. it is not a separate "bunny-hop multiplier." WindShear borrows the rule
that acceleration follows the requested direction without copying the low
projection target that makes total speed grow.

### 3.3 not established

- Quake 1 does not expose a reliable fixed simulation rate in the movement file
  alone. the historical server tick is commonly 10 Hz for movement, but this
  report does not use that as a tuning input.
- a frequently repeated "Quake max speed is 320 m/s" is a unit error. `320` is
  an engine-unit wish-speed value.

---

## 4. QuakeWorld

### 4.1 verified facts — [s]

the QuakeWorld branch in the same released source tree defines:

```c
sv_maxvelocity     = 2000
sv_stopspeed       = 100
sv_maxspeed        = 320
sv_accelerate      = 10
sv_airaccelerate   = 0.7
sv_friction        = 4
```

([QuakeWorld `sv_phys.c` L42-L52](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/server/sv_phys.c#L42-L52)).

its client movement retains the 30-unit air projection cap and the
uncapped-wish-speed acceleration magnitude ([QuakeWorld `pmove.c`
L390-L434](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/client/pmove.c#L390-L434)).

two source-level details are unusually instructive:

1. **`sv_airaccelerate` is not passed to the client air function.** the client
   calls `PM_AirAccelerate(..., movevars.accelerate)`, not
   `movevars.airaccelerate` ([source L539-L554](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/client/pmove.c#L539-L554)).
   in this code path the declared `0.7` is therefore not the coefficient used.
2. **jump is processed before friction.** `JumpButton()` clears the on-ground
   state and adds the jump impulse. only then does `PlayerMove()` call
   `PM_Friction()` ([jump logic L645-L684](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/client/pmove.c#L645-L684),
   [ordering L862-L900](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/client/pmove.c#L862-L900)).
   the first launch frame consequently skips the ground friction that would
   otherwise apply.

### 4.2 WindShear lesson

small ordering decisions are movement design. WindShear's fixed 60 Hz,
explicit timer order and frame tests exist for the same reason: a one-frame
ordering change must not silently alter a recorded route.

---

## 5. GoldSrc / Half-Life (1998)

### 5.1 executable defaults — [O]

the archived Valve developer community cvar dump was captured from a Half-Life
executable and records these defaults:

| cvar | default |
| --- | ---: |
| `sv_maxspeed` | `270` |
| `sv_accelerate` | `10` |
| `sv_airaccelerate` | `10` |
| `sv_friction` | `4` |
| `sv_stopspeed` | `100` |
| `edgefriction` | `2` |
| `sv_maxvelocity` | `2000` |

see the [archived VDC cvar list, revision 431607](https://web.archive.org/web/20251220074152id_/https://developer.valvesoftware.com/wiki/List_of_Half-Life_console_commands_and_variables)
and its [permanent wiki revision](https://developer.valvesoftware.com/w/index.php?title=List_of_Half-Life_console_commands_and_variables&oldid=431607).

the commonly repeated `sv_maxspeed=320` is **not** the default recorded by that
executable list. later game-specific configurations and modern Source defaults
are different cases.

### 5.2 published movement code — [s]

the published Half-Life SDK movement code keeps the 30-unit air projection cap
and uses the uncapped wish speed for acceleration magnitude
([`PM_AirAccelerate`, L1279-L1313](https://github.com/ValveSoftware/halflife/blob/b1b5cf5892918535619b2937bb927e46cb097ba1/pm_shared/pm_shared.c#L1279-L1313)).
it also retains the edge-friction multiplier near a drop-off
([L1225-L1257](https://github.com/ValveSoftware/halflife/blob/b1b5cf5892918535619b2937bb927e46cb097ba1/pm_shared/pm_shared.c#L1225-L1257)).

the SDK additionally contains `PM_PreventMegaBunnyJumping()`: above
`1.7 × maxspeed`, it scales the full velocity vector by
`(maxscaledspeed / speed) * 0.65` ([L2435-L2467](https://github.com/ValveSoftware/halflife/blob/b1b5cf5892918535619b2937bb927e46cb097ba1/pm_shared/pm_shared.c#L2435-L2467)).
this is source evidence for an explicit historical clamp in the SDK code. it is
not evidence that every GoldSrc derivative behaved identically.

### 5.3 WindShear lesson

GoldSrc is the clearest precedent for making a movement limit explicit. its
defaults and edge-friction multiplier are legible numbers, while its
projected-air rule still permits speed growth. WindShear uses the opposite
choice where necessary: preserve the useful steering, but bound total airborne
contribution.

---

## 6. Source / Half-Life 2

### 6.1 verified constants and formula — [s]

Source SDK 2013 defines:

```text
sv_maxspeed      = 320
sv_accelerate    = 10
sv_airaccelerate = 10
sv_friction      = 4
sv_stopspeed     = 100
sv_maxvelocity   = 3500  # per axis, for ballistically moving objects
```

([`movevars_shared.cpp` L37-L102](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/shared/movevars_shared.cpp#L37-L102)).

the base game movement class returns `30.f` from `GetAirSpeedCap()`
([`gamemovement.h` L101-L105](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/shared/gamemovement.h#L101-L105)).
`AirAccelerate()` then implements the projection rule exactly as described in
[§1.2](#12-a-projection-cap-is-not-a-total-speed-cap): the cap controls
`wishspd`, while the acceleration magnitude uses the original `wishspeed`
([`gamemovement.cpp` L1705-L1746](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/shared/gamemovement.cpp#L1705-L1746)).

`Friction()` applies ordinary friction only when a ground entity is present.
there is no ordinary air-friction term ([`gamemovement.cpp`
L1620-L1677](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/shared/gamemovement.cpp#L1620-L1677)).

Half-Life 2's gameplay speed cvars are separate movement-state values:
`hl2_walkspeed=150`, `hl2_normspeed=190`, and `hl2_sprintspeed=320`
([`hl2_player.cpp` L84-L92](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/server/hl2/hl2_player.cpp#L84-L92)).
they should not be confused with the air projection target.

### 6.2 corrected worked example — [calc]

assume:

- current velocity: `320 u/s` along X
- wish direction: +Y, exactly perpendicular
- wish speed: `320 u/s`
- air acceleration coefficient: `10`
- tick: `0.008 s`

then:

```text
c          = 0
cappedWish = min(320, 30) = 30
addSpeed   = 30
accelSpeed = min(10 * 320 * 0.008, 30)
           = min(25.6, 30) = 25.6
newSpeed   = sqrt(320² + 25.6²) ≈ 321.02237 u/s
```

the acceleration vector is 25.6 u/s long even though the **projected target**
is only 30 u/s. the total velocity is not clamped to 30 or 320.

this is a computed example from the source formula, not a measured route.

### 6.3 unsupported folklore — [unverified]

the claim that a later Source engine has an air speed of "about 60 u/s" was not
supported by the released Source SDK 2013 code or by the sources reviewed here.
it is not used in WindShear's design and is not repeated as fact.

---

## 7. Quake II (1997)

### 7.1 verified constants — [s]

Quake II's shared movement code defines:

```text
pm_stopspeed     = 100
pm_maxspeed      = 300
pm_accelerate    = 10
pm_airaccelerate = 0
pm_friction      = 6
```

([`qcommon/pmove.c` L53-L59](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/qcommon/pmove.c#L53-L59)).

its optional `PM_AirAccelerate()` is Quake-like and retains the 30-unit
projection cap ([L397-L430](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/qcommon/pmove.c#L397-L430)).
the important selection logic is in `PM_AirMove()`:

```c
if (pm_airaccelerate)
    PM_AirAccelerate(wishdir, wishspeed, pm_accelerate);
else
    PM_Accelerate(wishdir, wishspeed, 1);
```

([L635-L660](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/qcommon/pmove.c#L635-L660)).

in deathmatch, the server forwards `sv_airaccelerate` to the shared value. in
single-player it explicitly forces the shared value to zero
([`server/sv_init.c` L190-L205](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/server/sv_init.c#L190-L205)).
the server cvar itself defaults to zero
([`server/sv_main.c` L968-L978](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/server/sv_main.c#L968-L978)).

### 7.2 correction: "no air control" is too strong

with the default value, Quake II does **not** call the Quake-style 30-unit
projection function. it retains a weak coefficient-1 `PM_Accelerate()` call.
that call can still provide a small amount of directional steering. the
accurate description is:

> **strong, speed-accumulating air acceleration is disabled by default;
> weak wish-direction steering remains.**

the optional nonzero path is also unusual: when selected, it passes
`pm_accelerate`, not `pm_airaccelerate`, as the coefficient to the 30-unit
Quake-style function.

### 7.3 WindShear lesson

a useful precedent for closing a movement exploit without pretending that "air
control" is one binary switch. WindShear keeps useful steering and bounds the
amount it can contribute.

---

## 8. Quake III Arena (1999)

### 8.1 verified constants and formula — [s]

Quake III defines:

```text
pm_stopspeed     = 100
pm_accelerate    = 10
pm_airaccelerate = 1
pm_friction      = 6
g_speed          = 320
```

([`bg_pmove.c` L34-L44](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/bg_pmove.c#L34-L44),
[`g_main.c` L136-L146](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/g_main.c#L136-L146)).

`PM_Accelerate()` has no 30-unit projection cap:

```text
c          = dot(v, wishdir)
addSpeed   = wishSpeed - c
accelSpeed = min(pm_airaccelerate * dt * wishSpeed, addSpeed)
v         += accelSpeed * wishdir
```

([`bg_pmove.c` L240-L258](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/bg_pmove.c#L240-L258)).
air movement calls it with `pm_airaccelerate=1`
([L600-L638](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/bg_pmove.c#L600-L638)).
there is no ordinary air friction. `CmdScale()` normalizes diagonal command
input so that it does not receive a `sqrt(2)` speed penalty
([L281-L311](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/bg_pmove.c#L281-L311)).

### 8.2 corrected worked example — [calc]

at `320 u/s`, perpendicular input, an `8 ms` tick, and
`pm_airaccelerate=1`:

```text
accelSpeed = 1 * 320 * 0.008 = 2.56 u/s
newSpeed   = sqrt(320² + 2.56²) ≈ 320.01024 u/s
```

it is **not** `322.56 u/s`. `2.56` is the length of the perpendicular
acceleration vector, not a `2.56 u/s` increase in total speed.

### 8.3 design meaning

Quake III shows that "there is no 30 cap" and "there is strong air
acceleration" are separate claims. VQ3-style movement gains are possible, but
the air coefficient is weak and the input geometry matters.

### 8.4 unverified

exact behavior under every combination of client prediction, packet timing and
server correction is not reconstructed here. no measured VQ3 speed record is
used as a WindShear design input.

---

## 9. challenge promode Arena (CPM)

### 9.1 source-availability caveat

the original challenge promode Arena source was not publicly available for
this research. the code examined is
[GPP-1-1](https://github.com/ZdrytchX/GPP-1-1), a CPM-derived reimplementation
with additional game-specific features. its constants are therefore **GPP
constants**, not proven historical CPMA constants.

### 9.2 GPP constants — [s] for GPP; [c] for historical CPM attribution

GPP initializes `cpm_pm_aircontrol=165`, then its CPM setup changes it to
`150`. the same setup uses `cpm_pm_wishspeed=30`,
`cpm_pm_strafeaccelerate=70`, `cpm_pm_airstopaccelerate=2.5`,
`pm_accelerate=15`, and `pm_friction=8` ([`bg_promode.c`
L195-L209](https://github.com/ZdrytchX/GPP-1-1/blob/6bde6e8278f270c147b182d8c0c0cf137cedf814/src/game/bg_promode.c#L195-L209)
and [L291-L328](https://github.com/ZdrytchX/GPP-1-1/blob/6bde6e8278f270c147b182d8c0c0cf137cedf814/src/game/bg_promode.c#L291-L328)).
the mismatch between the initial `165` and setup-time `150` is why these
numbers should not be quoted as original CPMA values.

### 9.3 verified GPP movement shape

GPP's air path does three materially different things:

1. a normal weak `PM_Accelerate()` call.
2. for pure side input, a second acceleration call with a **30-unit wish
   target** and the much larger `cpm_pm_strafeaccelerate=70` coefficient.
3. a dedicated `CPM_PM_Aircontrol()` path for forward/back input. it removes
   vertical velocity, computes an angle-sensitive steering amount, rotates the
   horizontal velocity, and restores its original magnitude.

the dedicated steering function preserves speed by normalizing the horizontal
velocity, changing its direction, and multiplying by the saved magnitude
([`bg_promode.c` L330-L371](https://github.com/ZdrytchX/GPP-1-1/blob/6bde6e8278f270c147b182d8c0c0cf137cedf814/src/game/bg_promode.c#L330-L371)).
the side-specific target and acceleration are selected in
[`bg_pmove.c` L1194-L1249](https://github.com/ZdrytchX/GPP-1-1/blob/6bde6e8278f270c147b182d8c0c0cf137cedf814/src/game/bg_pmove.c#L1194-L1249).

in practical terms:

- forward/back air steering preserves horizontal speed while changing direction
- a/D uses a smaller target and stronger acceleration
- diagonal input remains closer to the VQ3-style path

GPP also contains explicit bunny-hop acceleration and a class-scaled
bunny-hop speed cap of `1200` in its CPM setup
([`bg_promode.c` L238-L264](https://github.com/ZdrytchX/GPP-1-1/blob/6bde6e8278f270c147b182d8c0c0cf137cedf814/src/game/bg_promode.c#L238-L264)
and [L306-L313](https://github.com/ZdrytchX/GPP-1-1/blob/6bde6e8278f270c147b182d8c0c0cf137cedf814/src/game/bg_promode.c#L306-L313)).
that is evidence about GPP, not proof of CPMA's historical cap.

### 9.4 WindShear lesson

CPM's most transferable idea is not a magic constant. it is that **different
air inputs can have different, legible jobs**. WindShear has a full 3D route,
so it does not need CPM's three-way input split, but it can still make the
air-control budget an explicit player-facing rule.

---

## 10. Doom (1993)

### 10.1 verified constants and impulse model — [s]

original Doom runs at `TICRATE=35`
([`doomdef.h` L121-L123](https://github.com/id-Software/DOOM/blob/a77dfb96cb91780ca334d0d4cfd86957558007e0/linuxdoom-1.10/doomdef.h#L121-L123)).
normal running uses forward input `0x32` (50). normal strafing uses side input
`0x28` (40) ([`g_game.c` L171-L177](https://github.com/id-Software/DOOM/blob/a77dfb96cb91780ca334d0d4cfd86957558007e0/linuxdoom-1.10/g_game.c#L171-L177)).

`P_MovePlayer()` applies forward and side thrusts only when the player is on
the ground:

```c
if (cmd->forwardmove && onground)
    P_Thrust(player, angle, cmd->forwardmove * 2048);
if (cmd->sidemove && onground)
    P_Thrust(player, angle - ANG90, cmd->sidemove * 2048);
```

([`p_user.c` L148-L170](https://github.com/id-Software/DOOM/blob/a77dfb96cb91780ca334d0d4cfd86957558007e0/linuxdoom-1.10/p_user.c#L148-L170)).
there is no ordinary air steering because there is no player jump and no
mid-air input acceleration.

the straight-run thrust is:

```text
T = 50 × 2048 / 65536 = 1.5625 map units/tic
```

the side component at input 40 is `1.25 map units/tic`. these are separate
vectors, so holding forward and side produces faster diagonal movement.

### 10.2 friction and ordering — [s]

ground friction is a per-tic multiplier:

```text
STOPSPEED = 0x1000
FRICTION  = 0xe800
f         = 0xe800 / 0x10000 = 0.90625
```

([`p_mobj.c` L109-L113](https://github.com/id-Software/DOOM/blob/a77dfb96cb91780ca334d0d4cfd86957558007e0/linuxdoom-1.10/p_mobj.c#L109-L113)
and [L114-L240](https://github.com/id-Software/DOOM/blob/a77dfb96cb91780ca334d0d4cfd86957558007e0/linuxdoom-1.10/p_mobj.c#L114-L240)).
the player is moved using the current momentum first and is then multiplied by
the friction factor. the equivalent steady-state model is:

```text
u[n+1] = f × (u[n] + T)
```

where `u` is Doom's stored displacement-per-tic momentum.

### 10.3 correct unit interpretation

the number `54.6875` is **not** Doom's straight-run top speed:

- `1.5625 map units/tic` is the straight-run thrust increment in Doom's native
  velocity state.
- multiplying that one-tic increment by `35 tic/s` expresses the velocity
  change after one tic in SI-style map-units-per-second notation:
  `1.5625 × 35 = 54.6875 map units/s`.
- it is neither a speed cap nor the equilibrium run speed.
- strict acceleration, converting Doom's `map units/tic²` to
  `map units/s²`, is `1.5625 × 35² = 1,914.0625 map units/s²`.

at steady state, the per-tic **displacement** in the forward component is:

```text
T / (1 - f) = 1.5625 / 0.09375 = 16.6667 map units/tic
```

or about `16.67 × 35 = 583.33 map units/s` of straight-run travel.

without new input, the retained fraction after one second is `0.90625^35 ≈
3.19%`.

### 10.4 established speed table — [s] plus [c]

the Doom wiki's player-data table records the familiar theoretical speeds:

| movement | map units/tic | map units/s |
| --- | ---: | ---: |
| straight run | `16.67` | `583.33` |
| SR40 (run 50 + strafe 40) | `21.34` | `747.03` |
| SR50 (run 50 + strafe 50) | `23.57` | `824.94` |

see [Doom wiki: player, "player data (original)"](https://doomwiki.org/wiki/Player).
the source-level thrust/friction model above explains why diagonal SR40/SR50
exceed straight running: Doom adds two visible ground impulses and friction
acts independently on each component.

### 10.5 honest implication

Doom's diagonal speed is not a hidden exploit. the player holds two visible
movement inputs and the game applies two ordinary impulses. WindShear does not
need a diagonal bonus. its equivalent design principle is that legitimate speed
changes should have an honest input and a predictable bound.

### 10.6 collision folklore

Doom's wall-running, corner boosts and elastic wall collisions are known
source-analysis phenomena, but they are not useful canonical movement
mechanics. they depend on collision geometry, fixed-point rounding and
specific source behavior. WindShear treats any analogous result as an accident
to characterize, not as a feature to reproduce.

---

## 11. Doom 3 (2004)

### 11.1 verified constants — [s]

Doom 3's physics player defines:

```text
PM_STOPSPEED      = 100
PM_ACCELERATE     = 10
PM_AIRACCELERATE  = 1
PM_FRICTION       = 6
PM_AIRFRICTION    = 0
OVERCLIP          = 1.001
```

([`Physics_Player.cpp` L37-L55](https://github.com/id-Software/DOOM-3/blob/a9c49da5afb18201d31e3f0a429a037e56ce2b9a/neo/game/physics/Physics_Player.cpp#L37-L55)).

its movement cvars default to:

```text
pm_walkspeed   = 140
pm_runspeed    = 220
pm_crouchspeed = 80
```

([`SysCvar.cpp` L229-L243](https://github.com/id-Software/DOOM-3/blob/a9c49da5afb18201d31e3f0a429a037e56ce2b9a/neo/game/gamesys/SysCvar.cpp#L229-L243)).

### 11.2 air movement and collision

`PM_Accelerate()` uses the Quake II-style full-wish target and no 30-unit
projection cap ([`Physics_Player.cpp` L118-L157](https://github.com/id-Software/DOOM-3/blob/a9c49da5afb18201d31e3f0a429a037e56ce2b9a/neo/game/physics/Physics_Player.cpp#L118-L157)).
air movement calls it with `PM_AIRACCELERATE=1`. ground friction is applied
through the separate `Friction()` path and `PM_AIRFRICTION=0` means there is no
ordinary air drag ([air path L600-L639](https://github.com/id-Software/DOOM-3/blob/a9c49da5afb18201d31e3f0a429a037e56ce2b9a/neo/game/physics/Physics_Player.cpp#L600-L639)).

collision removes velocity entering a plane and retains the tangential part.
the projection uses `OVERCLIP=1.001` to avoid numerical gaps
([collision path L320-L404](https://github.com/id-Software/DOOM-3/blob/a9c49da5afb18201d31e3f0a429a037e56ce2b9a/neo/game/physics/Physics_Player.cpp#L320-L404)).

`CmdScale()` normalizes diagonal command input, so diagonal movement does not
suffer a `sqrt(2)` penalty
([L72-L114](https://github.com/id-Software/DOOM-3/blob/a9c49da5afb18201d31e3f0a429a037e56ce2b9a/neo/game/physics/Physics_Player.cpp#L72-L114)).

### 11.3 WindShear lesson

Doom 3 provides weak, readable air steering and explicit collision
projection. WindShear adopts the readability, but strengthens the player's
ability to correct a line while retaining a hard **total** 3.2 m/s airborne
contribution budget.

---

## 12. Doom (2016)

### 12.1 evidence limitation

no public id Software source for Doom (2016)'s player movement was located.
the following are secondary descriptions, not exact engine constants. no
fabricated acceleration, friction, collision or speed values are given here.

### 12.2 verified-by-secondary-documentation facts — [c]

- the delta V jump-boots enable a second, thruster-based mid-air jump
  ([Doom wiki: delta V jump-boots](https://doomwiki.org/wiki/Delta_V_jump-boots)).
- the In-Flight Mobility rune provides a "significant increase in control over
  in-air movement after a double-jump." its mastered ability applies air
  control to a single jump
  ([Doom wiki: rune (Doom 2016)](https://doomwiki.org/wiki/Rune_(Doom_2016))).
- the In-Flight Mobility trial passage explicitly tells the player that they
  "lack significant air control" during the trial
  ([Doom wiki: rune trial passage](https://doomwiki.org/wiki/Rune_trial_passage)).

together these descriptions are strong evidence that ordinary base movement
does not provide the sort of significant air control that the rune adds. the
careful conclusion is:

> **Doom (2016) makes meaningful air control an explicit upgrade. exact
> base and rune coefficients remain unverified.**

### 12.3 what is not established

- the exact base air-acceleration formula.
- the exact In-Flight Mobility multiplier or curve.
- exact ground-friction constants.
- exact collision-slide and momentum-conversion coefficients.
- whether every movement edge case in the shipping game matches the engine
  behavior observed through external tools.

### 12.4 WindShear lesson

making strong air control an explicit upgrade, resource or mode is a good
design pattern. WindShear does not need Doom (2016)'s rune economy, but the
principle applies: if a future assist raises air authority, it should be
named, bounded, visible in run configuration, and tested.

---

## 13. GRACE (roblox)

### 13.1 official product facts — [O]

the official roblox listing identifies:

- place ID: `138837502355157`
- universe ID: `6508759464`
- title: **Grace [GRACE BUT EVIL]**
- creator: **the Fartering few**
- description: "a rooms game with a focus on chaos, movement and speed."

see the [official roblox game page](https://www.roblox.com/games/138837502355157/Grace)
and [roblox games API response](https://games.roblox.com/v1/games?universeIds=6508759464).

this official evidence confirms the game's identity and its movement-and-speed
focus. it does **not** confirm individual movement constants.

### 13.2 community mechanics — [c]

the community [GRACE movement page](https://grace-rbx.fandom.com/wiki/Movement)
and [miraheze mechanics revision 27998](https://grace.miraheze.org/wiki/Mechanics?oldid=27998)
report the following:

| mechanic | community-reported behavior |
| --- | --- |
| sprint | holding sprint runs faster |
| slide | sprinting and crouching at sufficient speed starts a slide; stairs/slopes can build momentum |
| wall kick | jumping against a wall in the air; requires sprint |
| wall-kick limit | 2 base; 4 with 10-point crampons; 1 with propeller cap; unlimited in Zen/reprieve |
| wall-kick boost | a small boost in the player's movement direction |
| momentum conversion | vertical speed at a wall kick can become forward speed |
| chained slide jumping | continued jumping while sliding and not holding sprint reduces friction-related speed loss |
| trimping | sliding, releasing sprint, and jumping into an obstacle launches the player higher with more momentum |
| darting | uses wall-bounce vertical-to-horizontal conversion to gain and maintain speed |
| corner clipping | can produce immense speed, but is described as inconsistent and luck-dependent |

these pages are living community documentation. the details may describe
different GRACE versions.

### 13.3 unverified quantities

the current community pages do **not** expose a reliable numeric wall-kick
boost, air-control coefficient, wall-kick conversion ratio or "slide soft
cap." this report does not invent one. sprint-release/friction interactions are
described only qualitatively.

### 13.4 WindShear lesson

GRACE demonstrates that a wall move can be a learnable, count-limited technique
rather than an unlimited accelerator. WindShear borrows that legibility:

- a two-frame arming window
- a fixed `+0.8 m/s` boost
- a chain of three in the base game, five with the `wall_kiss_chain` Fracture
- an explicit horizontal ceiling of `16.4 m/s`, or `18.0 m/s` with the Fracture

WindShear deliberately does not borrow vertical-to-horizontal momentum
conversion, corner clipping, or a slide cap that disappears when sprint is
released.

---

## 14. ULTRAKILL

### 14.1 evidence tiers

ULTRAKILL has three different evidence classes in this report:

1. **official developer patch notes** [O].
2. **the community wiki** [c], pinned here to revision `35179` from
   `2026-11-17T04:20:38Z`.
3. **an unofficial binary-decompilation snapshot** [D], pinned to commit
   `3ac66af8ebf0ef3ff2b813243da15576c015dfc8`. this is not original developer
   source and may contain decompiler artifacts.

### 14.2 movement values — [c]

the pinned [ULTRAKILL movement wiki revision 35179](https://ultrakill.wiki.gg/wiki/Movement?oldid=35179)
gives:

| action | speed |
| --- | ---: |
| walking | `16.5 u/s` |
| sliding | `24 u/s` |
| dashing | `49.5 u/s` |
| slamming | `100 u/s` |
| whiplash reeling | `60 u/s` |
| rocket riding | `65 u/s` |

stamina has a maximum of 3. a dash costs 1 stamina and a dash jump costs 2.
regeneration is `1.4/s` on Harmless, `1.05/s` on Lenient, and `0.7/s` on
standard and higher. it pauses during a slide.

the wiki also reports:

- slideways adds a lateral `5 u/s` vector
- maximum slide speed is `72 u/s`, or `77 u/s` with slideways
- a player can make at most three wall jumps in the air before landing or
  enemy-stepping restores the count
- wall cling reaches a maximum fall speed of `100 u/s`
- wind state lasts `0.5 s` after a wall-slide jump, dash/dive enemy step, or
  dash extension, and `0.75 s` after a rocket jump

the exact revision content can be retrieved through the
[MediaWiki revision API](https://ultrakill.wiki.gg/api.php?action=query&prop=revisions&revids=35179&rvprop=ids%7Ctimestamp%7Ccontent&rvslots=main&format=json).

### 14.3 official patch history — [O]

the official steam news entry titled **Fraud Hotfix #2**, dated 2026-04-12,
says:

- wind state was added, triggered by a non-damaging rocket jump, a wall jump
  while diving, a dash extension, or dashing into an enemy step
- dash extension was restored
- the SSJ speedrun technique was made frame-rate independent and prioritized
  over dash jumps

see the [official ULTRAKILL steam news archive](https://store.steampowered.com/oldnews?appgroupname=ULTRAKILL&appids=1229490)
and the [announcement entry](https://steamcommunity.com/games/1229490/announcements/detail/498351387739950731).
community patch histories map this release to patch `17b3`. the official name
used here is **Fraud Hotfix #2**.

### 14.4 unofficial decompilation details — [D]

the 17d4 decompilation snapshot contains:

```text
ssjMaxFrames       = 4f
ONE_PHYSICS_FRAME  = 0.008f
```

([`NewMovement.cs` L298-L322](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L298-L322)).
`TrySSJ()` calculates an integer frame index and rejects indices of 0 or 4 or
greater, while the wall-jump SSJ path uses the four-frame boundary
([L1663-L1711](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1663-L1711)
and [L1755-L1775](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1755-L1775)).

the same snapshot shows:

- active wind state multiplying the air-acceleration term from `1×` to `4×`
  ([L1349-L1380](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1349-L1380))
- ground velocity interpolation by `0.25 × friction`
  ([L1296-L1329](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1296-L1329))
- dash storage set to one second and decremented by `Time.fixedDeltaTime`
  ([L1071](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1071),
  [L1486-L1492](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1486-L1492))
- a normal wall-jump force expression `2000f * wallJumpPower`
  ([L1768-L1775](https://github.com/SmolFlexan/ULTRAKILL/blob/3ac66af8ebf0ef3ff2b813243da15576c015dfc8/NewMovement.cs#L1768-L1775))

the snapshot does not serialize the relevant player/prefab values. therefore
`walkSpeed`, `jumpPower`, `airAcceleration`, `wallJumpPower` and related
prefab fields cannot be extracted authoritatively from this snapshot.

### 14.5 preserving the SSJ discrepancy

the community wiki says Super slide jump occurs "three frames or less [?]"
after a slide and lists first-, second- and third-frame boosts of `24.75`,
`12.375` and `6.1875 u/s`. the unofficial decompilation instead shows a
four-frame boundary (`4 × 0.008 = 0.032 s`) while accepting computed indices
1, 2 and 3.

these statements are close enough to be reconcilable as "three valid frame
indices inside a four-frame boundary", but the wiki explicitly marks its frame
count as uncertain and the decompilation is not developer source. this report
preserves both claims rather than replacing one with the other.

### 14.6 WindShear lesson

ULTRAKILL makes movement resources and timing windows visible:

- stamina limits dashes and dash jumps
- slide friction returns an over-speed player to a known state
- wall jumps have a count
- short state windows reward precise inputs
- wind state is temporary rather than permanent

WindShear does not need stamina or wind state now. its equivalent legibility
comes from a fixed-duration slide, a two-frame wall-jump window, a counted
chain, and a hard speed ceiling.

---

## 15. WindShear's current movement model

### 15.1 locked values — [s]

the authoritative values are in
[`ws_tuning.gd`](../addons/windshear/core/ws_tuning.gd) and checked against
[`TECH_SPEC.md`](../TECH_SPEC.md) by
[`test_tuning.gd`](../tests/test_tuning.gd):

| feature | WindShear value |
| --- | ---: |
| simulation | fixed 60 Hz |
| plane | X/z ground plane, Y for height |
| max run | `14.0 m/s` |
| ground acceleration | `90 m/s²` |
| ground deceleration | `60 m/s²` |
| air acceleration | `40 m/s²` |
| total air contribution per airborne stretch | `3.2 m/s` |
| gravity | `45 m/s²` |
| jump | `18 m/s`, variable height |
| full-hold jump apex | `18² / (2 × 45) ≈ 3.6 m` |
| coyote time | `8 frames` (`133.33 ms`) |
| jump buffer | `10 frames` (`166.67 ms`) |
| slide | `27 frames` (`0.45 s`) |
| slide friction | `6 m/s²` (`2.7 m/s` lost over a full slide) |
| wall-jump arming window | `2 frames` after slide start |
| wall-jump boost | `+0.8 m/s` |
| wall-jump chain, base game | maximum `3` |
| wall-jump chain, `wall_kiss_chain` Fracture | maximum `5` |
| chain expiry | `30 frames` without a wall-jump |
| wall-jump horizontal ceiling, base | `16.4 m/s` |
| wall-jump horizontal ceiling, Fracture | `18.0 m/s` |

### 15.2 how WindShear differs from Quake projection

WindShear's controller does **not** implement Quake's full projection rule. in
the air it:

1. turns the input into a world direction using the camera yaw
2. computes the current signed velocity along that direction
3. adds at most `40 × dt` in that direction
4. limits the total added amount across the airborne stretch to `3.2 m/s`
5. resets the budget on landing

it does not add air contribution while already moving at or above the 14 m/s
run speed in the requested direction. the explicit wall-jump ceiling is
16.4 m/s, or 18.0 m/s with the Fracture.

the discovery suite uses `20.2 m/s` as a **conservative overall probe
ceiling**:

```text
14.0 run + 2.2 maximum air contribution + 5 × 0.8 wall-jump boosts = 20.2
```

this is intentionally conservative. current air control does not add above
14 m/s in the same direction, and the wall-jump path itself is capped. the
`20.2` value is an envelope for finding unknowns, not a declared player speed.

### 15.3 wall-jump semantics

a slide opens a two-frame window. a wall contact inside that window arms the
jump, and the arming persists until the slide ends. jumping while armed adds
`+0.8 m/s` horizontally, and the jump frame skips ground acceleration so the
boost is not immediately eaten by the run-speed target. a chain is limited to
three wall-jumps in the base game, and expires after 30 frames without one.
the explicit horizontal ceiling is 16.4 m/s.

any wall arms it. the player can arrive from any direction, so a route-parallel
normal test would only forbid a legal move.

the shipped `wall_kiss_chain` Fracture raises the chain to five and the
ceiling to 18.0 m/s. its registry text says "stacks to ×5" and registry text
never changes once it has shipped.

this is fully specified and testable. it is not the GRACE wall-kick, and it
must not be implemented a second time by a Fracture module.

---

## 16. what WindShear should borrow — and what should stay accidental

### 16.1 borrow deliberately

| principle | provenance | WindShear form |
| --- | --- | --- |
| input-relative steering | Quake, Source, Doom 3 | air input changes direction without becoming a free speed source |
| no ordinary air friction | Quake, Source, Doom 3 | airborne momentum persists unless explicitly bounded |
| explicit air budget | design synthesis | `3.2 m/s` total per airborne stretch, reset on landing |
| strong but bounded wall move | GRACE, ULTRAKILL | two-frame arming window, counted chain |
| explicit slide state | ULTRAKILL | fixed 27-frame slide with fixed linear friction |
| Forgiveness windows | platformer practice, not a classic-engine constant | eight-frame coyote time and ten-frame jump buffer |
| fixed-step determinism | modern reproducibility requirement | 60 Hz physics and frame-exact tests |
| collision must not create energy | physics safety | remove the into-wall component, retain tangential speed |

### 16.2 leave emergent

these are legitimate movements in other games, but they are not WindShear
features:

| potential accident | why it must not be deliberately reproduced |
| --- | --- |
| Quake/Source strafe-jump speed growth | it invalidates the 14 m/s run economy and replaces route design with angle optimisation |
| bunny-hop momentum accumulation | it turns repeated landing inputs into the primary speed mechanic |
| repeated wall-jump farming | WindShear already has a three-jump cap and a 16.4 m/s ceiling |
| grace-style vertical-to-horizontal wall conversion | it rewards geometry and falling speed rather than a legible input |
| grace-style corner clipping | it is inconsistent and luck-dependent by community description |
| grace-style sprint-release slide-cap removal | it hides the governing limit from the player |
| doom-style collision rounding or wall-running | it depends on implementation accidents, not a stable contract |
| ultrakill-style SSJ/wind-state speed stacking | it is a separate resource and timing system WindShear does not have |
| collision projection that increases speed | it violates basic energy sanity and breaks level budgets |
| a Fracture module masking the core wall-jump | it makes the base verb depend on optional code and creates two owners for one mechanic |

if one of these appears accidentally, the correct response is to characterize
it, reproduce it deterministically in a test, and decide whether to cap it.
the answer is not to add a hidden code path that rewards the sequence.

### 16.3 Fractures remain a separate system

`GAME_DESIGN.md` defines Fractures as deliberate, optional, stable mastery
paths. the core wall-jump is already a named movement verb with locked
numbers. these are different categories, and the ownership is settled:

- the core controller always implements the normal wall-jump
- a Fracture never owns, gates, replaces or masks that core behaviour
- the shipped `wall_kiss_chain` Fracture adds the fourth and fifth wall-jump
  and the 18.0 m/s ceiling, through `enable_wall_kiss_chain_fracture()`
- the base game stays at three wall-jumps and 16.4 m/s

---

## 17. characterization and invariant tests

a movement accident needs two kinds of protection:

- a **hard invariant**, which fails the build if broken
- a **characterization probe**, which reports a change so humans can decide
  whether it matters

### 17.1 hard invariants

| test | assertion | why |
| --- | --- | --- |
| airborne contribution | `air_bonus <= 3.2 m/s` during one airborne stretch | no unlimited air accumulation |
| landing reset | `air_bonus == 0` on landing | one budget per jump, not one per frame |
| plane | the horizontal vector is X/z only | the ground plane is the gameplay plane |
| chain count | a chain never exceeds 3, or 5 with the Fracture | explicit move budget |
| chain ceiling | a wall-jump boost never takes horizontal speed above 16.4 m/s, or 18.0 m/s with the Fracture | a full designed chain is allowed, farming is not |
| collision energy | a wall contact cannot increase horizontal speed | no collision-created speed |
| determinism | the same input sequence and initial state produce the same state sequence | replay and ghost integrity |
| fixed step | gameplay advances in exactly 1/60 s ticks | frame-exact routes |

these invariants are covered across
[`test_movement.gd`](../tests/test_movement.gd),
[`test_movement_characterization.gd`](../tests/test_movement_characterization.gd)
and [`test_movement_discovery.gd`](../tests/test_movement_discovery.gd).

### 17.2 implemented characterization probes

the following probes are explicit tests rather than assumptions:

| probe | assertion | purpose |
| --- | --- | --- |
| two-frame arming boundary | contact and jump on each of frames 1, 2 and 3. only the first two arm | catch an off-by-one window |
| arming survives the end of the touch | the boost is still available after the contact stops | preserve the persistent arming |
| chain expiry boundary | the chain survives 29 wall-jump-free frames and expires on the 30th | preserve the documented chain lifetime |
| repeated landing/slide cycles | run 100 slide-and-land cycles and report peak speed and air budget | detect a hidden refill exploit |
| repeated wall-jump cycles | run a full chain and 20 expired chains. report peak speed and chain count | detect stale-count or ceiling farming |
| direction-change fuzz | run two seeded 5,000-tick legal input sequences. report peak speed, air budget and chain count | characterize combinations not covered by named techniques |
| collision normal sweep | test head-on, 45-degree, grazing and side-parallel unit normals | verify only the into-wall component is removed |
| replay hash | record the complete controller state for 600 frames and compare two runs and their hashes | detect hidden clocks, allocation-order effects or unseeded randomness |
| air-budget sign audit | opposite-direction steering consumes budget while reducing speed. same-direction input at 14 m/s consumes none | distinguish steering magnitude from speed creation |
| air-budget landing reset | consume one airborne budget, land, and verify it is zero before the next airborne stretch | prevent a per-frame or per-jump refill |

the bunny-hop promise, that peak speed stays within `0.5 m/s` of a plain run,
is a good characterization invariant and should remain
([current probe](../tests/test_movement_discovery.gd)).

### 17.3 remaining valuable probes

| probe | required setup | purpose |
| --- | --- | --- |
| corner/crease contacts | a live physics scene that can return multiple contact normals in one tick | detect geometry-dependent energy gain |
| fixed-step accumulator replay | an integration harness that runs the same input route at different render rates with a fixed accumulator | prove render-rate independence in the running game |
| core/Fracture isolation | a runnable Fracture runtime | prevent optional modules from masking base movement |

these are deliberately not represented by synthetic unit tests that would claim
more than the harness can prove. the corner probe needs real crease contacts,
the accumulator probe needs the engine's render/physics boundary, and Fracture
isolation cannot be meaningful until there is a Fracture runtime to isolate.

### 17.4 what "bounded" should mean

there are two distinct bounds in WindShear and they should not be conflated:

1. **mechanic ceiling:** 16.4 m/s for the base wall-jump chain, 18.0 m/s with
   the `wall_kiss_chain` Fracture.
2. **discovery envelope:** 20.2 m/s for the current test probes.

the larger envelope exists so an unexpected combination is visible instead of
silently clipped by the test. if a future probe exceeds the mechanic ceiling,
it must be reviewed: it may reveal a new legal interaction, an implementation
bug, or a missing global ceiling. the envelope should not be advertised as a
player speed.

---

## 18. claims that should not be repeated as fact

| claim | assessment |
| --- | --- |
| "Quake/Source air speed is capped at 30 u/s" | **false as stated.** it caps the input-direction projection, not total velocity |
| "later Source has about 60 u/s" | **unverified.** no supporting source was found, not used |
| "GoldSrc's default `sv_maxspeed` is 320" | **incorrect for the archived executable list.** it records 270; later configurations may differ |
| "Quake II has no air control" | **too strong.** strong air acceleration is off by default; weak coefficient-1 steering remains |
| "Quake III adds 2.56 u/s to total speed in one perpendicular tick at 320" | **incorrect.** magnitude becomes about 320.01024 u/s |
| "Doom's straight-run speed is 54.6875 u/s" | **incorrect.** that number is a one-tic velocity-increment shorthand; equilibrium travel is about 583.33 map units/s |
| "Doom's diagonal speed is a hidden exploit" | **misleading.** it follows directly from visible separate forward and side impulses |
| "GRACE has a known numeric slide soft cap" | **unverified.** current community pages expose qualitative behavior, not a reliable number |
| "Doom (2016) has zero air control" | **not established.** strong secondary evidence says ordinary significant air control is absent and a rune adds it |
| "the ULTRAKILL wiki is developer source" | **incorrect.** it is community documentation; the decompilation is separately unofficial |
| "CPM's exact historical constants are the GPP values" | **unverified.** original CPMA source was not available; GPP is a derivative implementation |
| "a speed exploit should become a Fracture because Fractures are bugs" | **wrong category.** Fractures are deliberate optional mechanics; core movement bugs are characterized and bounded as movement bugs |

---

## 19. recommended movement direction

WindShear should preserve the current model:

1. **bounded air steering.** a player can correct a line by up to 3.2 m/s of
   total airborne contribution. the amount is finite, visible in the tuning,
   and reset on landing.
2. **explicit slide.** a fixed 27-frame state with fixed friction is easier to
   learn than a context-sensitive momentum cap.
3. **explicit wall-jump.** the two-frame window, fixed boost, counted chain
   and hard ceiling make the move a timing skill with a known payoff.
4. **Forgiveness that is measured in frames.** coyote time and jump buffering
   improve execution without changing the underlying speed economy.
5. **a fixed simulation.** route state, replay and character testing depend on
   the 60 Hz contract.
6. **no deliberate speed-accumulation sequence.** if an angle, corner, frame
   order or collision produces a repeatable gain, characterize it. do not add
   it to the controller as a hidden mechanic.
7. **a separate Fracture namespace.** Fractures may add optional mastery
   around the core system, but they may not be required to make the core
   movement work.

this gives WindShear the best of the source material: Quake's readable
input-relative motion, Doom's honesty about visible impulses, GRACE's
learnable wall-move budget and ULTRAKILL's legible timing windows, without the
classic engines' unbounded momentum exploits.

---

## 20. sources

all source-code links below are pinned to the exact revisions examined.

### 20.1 Quake family

- [Quake 1 — `WinQuake/sv_user.c`, pinned revision](https://github.com/id-Software/Quake/tree/bf4ac424ce754894ac8f1dae6a3981954bc9852d)
- [QuakeWorld — `QW/client/pmove.c`, pinned revision](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/client/pmove.c)
- [QuakeWorld — `QW/server/sv_phys.c`, pinned revision](https://github.com/id-Software/Quake/blob/bf4ac424ce754894ac8f1dae6a3981954bc9852d/QW/server/sv_phys.c)
- [Quake II — `qcommon/pmove.c`, pinned revision](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/qcommon/pmove.c)
- [Quake II — `server/sv_init.c`, pinned revision](https://github.com/id-Software/Quake-2/blob/372afde46e7defc9dd2d719a1732b8ace1fa096e/server/sv_init.c)
- [Quake III — `code/game/bg_pmove.c`, pinned revision](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/bg_pmove.c)
- [Quake III — `code/game/g_main.c`, pinned revision](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/g_main.c)

### 20.2 GoldSrc and Source

- [Valve Half-Life SDK — published GoldSrc movement code, pinned revision](https://github.com/ValveSoftware/halflife/blob/b1b5cf5892918535619b2937bb927e46cb097ba1/pm_shared/pm_shared.c)
- [archived Valve developer community Half-Life executable cvar list](https://web.archive.org/web/20251220074152id_/https://developer.valvesoftware.com/wiki/List_of_Half-Life_console_commands_and_variables)
- [VDC cvar-list permanent revision 431607](https://developer.valvesoftware.com/w/index.php?title=List_of_Half-Life_console_commands_and_variables&oldid=431607)
- [Source SDK 2013 — movement cvars, pinned revision](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/shared/movevars_shared.cpp)
- [Source SDK 2013 — `CGameMovement`, pinned revision](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/shared/gamemovement.cpp)
- [Source SDK 2013 — Half-Life 2 player speeds, pinned revision](https://github.com/ValveSoftware/source-sdk-2013/blob/3e957b70b167929f120360115d359d1ecb4c1699/src/game/server/hl2/hl2_player.cpp)

### 20.3 CPM

- [GPP-1-1 CPM-derived reimplementation, pinned revision](https://github.com/ZdrytchX/GPP-1-1/tree/6bde6e8278f270c147b182d8c0c0cf137cedf814)

### 20.4 Doom

- [original Doom source, pinned revision](https://github.com/id-Software/DOOM/tree/a77dfb96cb91780ca334d0d4cfd86957558007e0)
- [Doom wiki — player data and established speed table](https://doomwiki.org/wiki/Player)
- [Doom 3 source, pinned revision](https://github.com/id-Software/DOOM-3/tree/a9c49da5afb18201d31e3f0a429a037e56ce2b9a)
- [Doom wiki — rune (Doom 2016)](https://doomwiki.org/wiki/Rune_(Doom_2016))
- [Doom wiki — rune trial passage](https://doomwiki.org/wiki/Rune_trial_passage)
- [Doom wiki — delta V jump-boots](https://doomwiki.org/wiki/Delta_V_jump-boots)

### 20.5 GRACE

- [official roblox listing — Grace](https://www.roblox.com/games/138837502355157/Grace)
- [official roblox games API — universe 6508759464](https://games.roblox.com/v1/games?universeIds=6508759464)
- [GRACE community wiki — movement](https://grace-rbx.fandom.com/wiki/Movement)
- [GRACE miraheze wiki — mechanics revision 27998](https://grace.miraheze.org/wiki/Mechanics?oldid=27998)

### 20.6 ULTRAKILL

- [official steam news archive](https://store.steampowered.com/oldnews?appgroupname=ULTRAKILL&appids=1229490)
- [official Fraud Hotfix #2 announcement entry](https://steamcommunity.com/games/1229490/announcements/detail/498351387739950731)
- [community movement wiki revision 35179](https://ultrakill.wiki.gg/wiki/Movement?oldid=35179)
- [movement wiki revision 35179 through the MediaWiki API](https://ultrakill.wiki.gg/api.php?action=query&prop=revisions&revids=35179&rvprop=ids%7Ctimestamp%7Ccontent&rvslots=main&format=json)
- [unofficial ULTRAKILL 17d4 decompilation, pinned revision](https://github.com/SmolFlexan/ULTRAKILL/tree/3ac66af8ebf0ef3ff2b813243da15576c015dfc8)
