# the arsenal

what Lancer and Ilsa can carry, what it does, and where it comes from.

the numbers in here are canon and they live in `data/arsenal.json`.
`tests/test_canon.gd` reads that file, checks the availability rules against
the acts, and checks that every weapon, item and character in it is named in
`GAME_DESIGN.md`. if the document and the data stop agreeing, the build fails.

---

## why there are guns at all

movement first, guns second. a weapon solves a problem the movement
vocabulary cannot. the Warp Synth has 200 HP and is immune to bullets. the
Concord Ram is nearly invincible to gunfire and locks onto the player. those
two are not going to be outrun. everything else, Lancer can do with a wall.

so the guns are deliberately small. there are seven, they are all real weapons
from the war or from the Concord, and none of them is a machine gun that
solves a room by itself. the V-9 "Vigil" is loud enough to be a liability.
the M98 "Longhorn" is a rifle that wants a sightline, which is the opposite of
a speedrunner's route.

seven weapons took a long time to land and I do not expect an eighth. the
arcade is already two full rooms of noise, and a corridor where the answer is
a rocket is a corridor where the answer is a route.

## who carries what

| | Ilsa Renn (prequel) | Lancer Ivanov (present day) |
| --- | --- | --- |
| P-20 "Courier" | ✓ | ✓ |
| V-9 "Vigil" | ✓ | ✓ |
| M98 "Longhorn" | ✓ | ✓ |
| M-44 "Seam-Splitter" | ✓ | — |
| K-12 "Key" | — | ✓ |
| AT-7 "Goliath" | — | ✓ |
| L-01 "Arc-Lance" | — | ✓, from Act III |

the M-44 is a prequel weapon because the modern Concord grew past demolition
charges. by the present day its own body is the obstacle, and you break it
with speed instead.

---

## the weapons

### P-20 "Courier" — service pistol, 9mm

the standard-issue 20XX dispatch runner sidearm. lightweight, accurate, and
the gun every runner carries and every runner forgets about until it is not
there.

it works on Dartbugs, switches, valves and anything unarmoured. it does not
work on chitin. nine millimetre ammunition is shared with the V-9, so the two
guns never compete for the same belt, which matters when you are carrying
both.

### V-9 "Vigil" — 9mm containment SMG

named after the Concord's Vigilance Protocols, which is the sort of thing a
bureaucracy does with a gun. compact, chambered in 9mm, and built for exactly
the fight the Concord expects: four troopers in a corridor.

it is the loudest common weapon in the game, and the Concord logs noise.
firing a V-9 is a decision about the next two minutes as much as about the
next two seconds.

### M98 "Longhorn" — designated marksman carbine, 7.62mm

semi-automatic, developed by the pre-war defence contractor attached to the
Longhorn Biological Facility. the name is the facility's, which is either a
coincidence or the most expensive joke in the story.

it is for long sightlines: a Napalm Mortar crew on a roof, an Overwatch
marksman on a gantry, and the rear pressure core of a Concord Jammer that is
looking the other way. it hits the Jammer core because the sphere is the
problem and the core is the only part you can actually shoot.

### M-44 "Seam-Splitter" — breaching charge, prequel only

a magnetic 20XX demolition brick. it opens collapsed concrete, opens welded
airlocks, and drops a weakened floor out from under a charging Concord Ram,
which is the prequel's answer to a problem the present day answers with a
hundred metres a second.

Ilsa carries these. Lancer cannot: the Concord's grown shell does not take the
charge.

### K-12 "Key" — 12-gauge flechette shotgun, present day

a sawed-off pump-action breach shotgun loaded with hardened steel flechettes.
it shreds chitin armour and Concord Divers at point-blank range, under eight
metres. outside eight metres it is a very loud stick, and the name is because
it opens things: a lock, a door, a shell of a chitin plate.

### AT-7 "Goliath" — anti-tank rocket launcher, present day

a heavy 20XX rocket launcher. the only thing in the ordinary arsenal that
cracks a 200 HP Warp Synth or a reinforced barricade.

it is also the loudest thing Lancer can carry, and the Concord logs the noise.
the Warp Synth does not care about the noise; the rest of the level does.

### L-01 "Arc-Lance" — rail emitter, second half only

a prototype electromagnetic tungsten-slug accelerator, salvaged from the
Concord Monolith and assembled by Henrik Solberg out of regulator parts. it
pierces a Jammer's static-air sphere and damages a Warp Synth, and it is the
reason the second half of the campaign sounds different.

it arrives late on purpose. the first half of the present day is a courier
story with a gun in it; the second half is a siege, and the Arc-Lance is the
sound of a siege.

---

## the usable items

**Field Ration / Trauma Kit** restores 25 HP, capped at the 100 HP base. it
will not push you over the base into overheal. that is what the momentum and
the Ram kills are for. a Trauma kit is the same thing by hand, and a Concord
Med-Dispenser drops one.

the **Adrenaline Stim-Pen** is main game only. it clears movement slow
effects, the most common of them being the Concord Stifler's coolant drag,
and triggers 25 points of decaying overheal for 10 seconds. a pen is 10
seconds of being above the cap and a Stifler pool is 5 HP a second of not
sliding.

the **EMP / Signal Scrambler Flare** is main game only, and it is thrown rather
than aimed. it blinds sensor pylons, scrambles Warp Synth lock-on charges for
3 seconds, and delays Quarantine Bulkhead timers. three seconds is enough to
cross a sensor arc and not enough to fight in it.

the **Thermal-Foil Cloak** works in both halves. a courier poncho that masks
body heat from automated scanners while you are crouched or moving below
8 m/s. it breaks the instant Lancer sprints, slides or fires. eight metres a
second is the line and the cloak does not care why you crossed it.

the **Pneumatic Grapple Spool** is prequel only. a heavy 20XX military rescue
line, from before the Filament tether existed. it gets Ilsa up the Spire and
down it again, and it is why the prequel climbs feel different from the present
day: the spool is slow, heavy and committed, where the Filament is fast, light
and precise.

---

## the map utilities

these are built into the level, not carried. they are the Concord's own
infrastructure, repurposed.

**Pneumatic Parcel Chutes** are rusted vacuum tubes built into alleys and
stations. Lancer deposits smuggled drives and relays mid-run. a parcel in a
chute is a parcel in another block, and the chute decides how fast.

the **Concord Med-Dispenser** is a wall-mounted stainless-steel unit that
dispenses a field Ration worth 25 HP. it was unlocked in 20XX. in the present
day it has to be cracked open with a cipher key or with gunfire, and gunfire
sets off a local patrol chime, so the medication costs you a patrol.

**Pressure Valves** are heavy industrial wheel-valves on wind Regulators and
Ventworks pipes. they vent scalding steam onto patrols, or open a
high-velocity thermal. a valve is a weapon that nobody thinks to shoot back.

**Coolant & Fuel Barrels** are pressurised steel drums that detonate when
shot or kicked into a hazard, damaging Warp Synths or collapsing walkways
under Concord Rams. the barrel under the thing you cannot kill is the barrel
that matters.

**Hardline Terminals** are exposed junction boxes wired into Quarantine
Bulkheads and Interdiction nodes. keyed, they override the local area denial
for 15 seconds. fifteen seconds of the Concord not enforcing its own rules,
and then it does again.
