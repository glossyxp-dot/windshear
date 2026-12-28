# arsenal

The numbers are canon, and they live in `data/arsenal.json`. `tests/test_canon.gd` reads that file. It checks the availability rules against the acts, and it checks that every weapon, item and character in it is named in `GAME_DESIGN.md`. If the document and the data stop agreeing, the build fails.

## Why Guns

Movement comes first and guns come second. A weapon solves a problem the movement vocabulary cannot. The Warp Synth has 200 HP and is immune to bullets. The Concord Ram is nearly invincible to gunfire and locks onto the player.

There are seven guns, and every one of them is small. All seven are real weapons. None is a machine gun that solves a room by itself.

There is not an eighth.

## Who Carries What

| | Ilsa Renn (prequel) | Lancer Ivanov (present day) |
| --- | --- | --- |
| 9mm pistol | ✓ | ✓ |
| V-9 "Vigil" | ✓ | ✓ |
| M98 "Longhorn" | ✓ | ✓ |
| M-44 "Seam-Splitter" | ✓ | no |
| K-12 "Key" | no | ✓ |
| RPG | — | ✓ |
| L-01 "Arc-Lance" | — | ✓, from Act III |

The M-44 is a prequel weapon. The modern Concord grew past demolition charges. By the present day, its own body is the obstacle. You break it with speed instead.

## The Weapons

### 9mm pistol — service pistol, 9mm

The standard-issue 2004 dispatch sidearm. Lightweight and accurate. It is the gun every carrier carries.

It works on Dartbugs, switches, valves and anything unarmoured; it does not work on chitin. Nine millimetre ammunition is shared with the V-9, so the two guns never compete for the same belt.

### V-9 "Vigil" — 9mm containment SMG

Named after the Concord's Vigilance Protocols. Compact, chambered in 9mm, and built for exactly the fight the Concord expects: four troopers in a corridor.

It is the loudest common weapon in the game, and the Concord logs noise. Firing a V-9 is a decision about the next two minutes as well as the next two seconds.

### M98 "Longhorn" — designated marksman carbine, 7.62mm

Semi-automatic, developed by the pre-war defence contractor attached to the Longhorn Biological Facility. The name is the facility's.

It is for long sightlines: a Napalm Mortar crew on a roof, an Overwatch marksman on a gantry, the rear pressure core of a Concord Jammer that is looking the other way. It hits the Jammer core. The sphere is the problem, and the core is the only part you can actually shoot.

### M-44 "Seam-Splitter" — breaching charge, prequel only

A magnetic 2004 demolition brick. It opens collapsed concrete and welded airlocks, and it drops a weakened floor out from under a charging Concord Ram.

Ilsa carries these; Lancer cannot. The Concord's grown shell does not take the charge.

### K-12 "Key" — 12-gauge flechette shotgun, present day

A sawed-off pump-action breach shotgun loaded with hardened steel flechettes. It shreds chitin armour and Concord Divers at point-blank range, under eight metres. Outside eight metres it is a very loud stick. It opens things: a lock, a door, a shell of chitin plate.

### RPG — anti-tank rocket launcher, present day

A heavy 2033 rocket launcher. It is the only thing in the ordinary arsenal that cracks a 200 HP Warp Synth, and it also cracks a reinforced barricade.

It is also the loudest thing Lancer can carry, and the Concord logs the noise. The Warp Synth does not care about the noise. The rest of the level does.

### L-01 "Arc-Lance" — rail emitter, second half only

A prototype electromagnetic tungsten-slug accelerator salvaged from the Concord Monolith, assembled by Henrik Solberg out of regulator parts. It pierces a Jammer's static-air sphere and damages a Warp Synth. It is the reason the second half of the campaign sounds different.

It arrives late on purpose. The first half of the present day is a scientist story with a gun in it. The second half is a siege, and the Arc-Lance is the sound of a siege.

## The Usable Items

**medkit.** Restores 25 HP, capped at the 100 HP base. It will not push you over the base into overheal. The momentum Ram kills are what push you over. A trauma kit is the same thing by hand, and a concord standard medical device drops one.

**adrenaline pen.** Main game only. It clears movement slow effects, and the most common of them is the Concord Stifler's coolant drag. It triggers 25 points of decaying overheal for 10 seconds. A pen is 10 seconds of being above the cap. A Stifler pool is 5 HP a second of not sliding.

**EMP / Signal Scrambler Flare.** Main game only, and it is thrown rather than aimed. It blinds sensor pylons, scrambles Warp Synth lock-on charges for 3 seconds, and delays Quarantine Bulkhead timers. Three seconds is enough to cross a sensor arc. It is not enough to fight in one.

**Thermal-Foil Cloak.** Works in both halves. A cloak that masks body heat from automated scanners, working while you are crouched or moving below 8 m/s. It breaks the instant Lancer sprints, slides or fires. Eight metres a second is the line. The cloak does not care why you crossed it.

## The Map Utilities

These are built into the level, not carried. They are the Concord's own infrastructure, repurposed.

**mission supply container.** Rusted vacuum tubes built into alleys and stations. Lancer deposits drives and relays mid-run, and a container in a chute is a container in another block. The chute decides how fast.

**concord standard medical device.** A wall-mounted stainless-steel unit that dispenses a medkit worth 25 HP. It was unlocked in 2004; in the present day it has to be cracked open with a cipher key, or gunfire does it. Gunfire sets off a local patrol chime, so the medication costs you a patrol.

**Pressure Valves.** Heavy industrial wheel-valves on wind Regulators and Ventworks pipes. They vent scalding steam onto patrols, or open a high-velocity thermal. A valve is a weapon that nobody thinks to shoot back.

**Coolant & Fuel Barrels.** Pressurised steel drums that detonate when shot or kicked into a hazard. The blast damages Warp Synths or collapsing walkways. Under Concord Rams, the barrel under the thing you cannot kill is the barrel that matters. Grab and carry them to throw.

**area locker.** Exposed junction boxes wired into Quarantine Bulkheads and Interdiction nodes. Keyed, they override the local area denial for 15 seconds. Fifteen seconds of the Concord not enforcing its own rules, and then it does again.
