# the enemy roster

everything the Concord puts between Lancer and the sky.

the roster is data, in `data/enemies.json`. `tests/test_canon.gd` checks the
availability rules against the acts and checks that the main-game threat never
turns up in a Fracture Year chapter. the short version is in
`GAME_DESIGN.md` §10.

---

## what the roster is for

area denial, not a shooting gallery. the Concord does not fight Lancer. it
denies the ground, one room at a time. the level closes, the route changes,
and the run turns into a question of where you were going to be in two
seconds.

every enemy below is built to be readable before you commit to it. its
patrol, its charge, its arc and its wind-up are all visible before they hurt
you. the Concord's whole design assumption is that a threat arrives slowly
enough to be avoided. the trick of the game is that you arrive faster.

eleven of them, and each one costs a room to build properly. a roster of
twenty would have gone in the same time and taught the player less, since the
point is that every silhouette means one thing and only one thing.

---

## the Fracture Year

**Concord military infantry, artillery and synths do not exist in the
prequel.** the Concord is still arriving in those chapters, and what it has
brought with it is biology, not soldiers.

### Concord Dartbug — chaser / swarm

fast, early-generation bio-construct that rushes in packs and stabs for 10 HP.
easily killed with the P-20 "Courier" or the V-9 "Vigil". no drop: they come
in numbers, and a pack is an aim check and a momentum check at the same time.

### Concord Ram — chokepoint anchor / juggernaut

a slow, four-legged chitin-armoured bio-construct branched from the original
organism. it locks exclusively onto the player and is nearly invincible to
bullets. almost everything about it is a problem except the one thing that is
not: it is heavy, it commits to a line, and it cannot turn quickly.

avoid it completely, lure it into pits or craters, collapse floors under it
with an M-44 "Seam-Splitter" as Ilsa, or shatter it head-on at 100 m/s as
Lancer. it drops chitin shards or an overcharge spark, and shattering it at
100 m/s grants Lancer 25 points of decaying overheal.

### Concord Stifler — toxic / hazard

a bloated containment construct grown out of a ruptured Grown Seam. it is slow
and it is obvious, and the fight is not the problem.

the problem is what it leaves behind: a caustic coolant pool, 5 HP a second,
on the floor and the walls. it kills slide friction, which means the section
after the Stifler is slower and more precise than the one before it.

---

## the present day, first half

the Concord has had twenty years to hire, to manufacture, and to take notes
on couriers.

### Concord Trooper — tactical baseline / infantry

standard enforcement soldiers patrolling checkpoints and alleys in squads,
with V-9 "Vigil" smgs and timed fragmentation grenades.

they drop 9mm magazines, fragmentation grenades, and the occasional field
Ration worth 15 HP. expect them, flank them, and do not let a grenade pin the
route.

### Napalm Mortar — area denier

arcing incendiary artillery crews locking down high ground, rooftops and
cover lanes with lingering fire. the mortar is not the target; the crew is.

a killed crew drops an incendiary fuel canister, which can be thrown or shot
back as a fire-bomb.

### Concord Overwatch — sniper / roof watcher

a high-perch marksman with an M98 "Longhorn" carbine and a visible cyan
targeting laser. forty-five HP a hit, which is most of a health bar, so the
laser is the warning and it is always visible.

it drops 7.62mm marksman clips and EMP / Signal Scrambler Flares.

### Concord Diver — chaser / rusher

pneumatic-legged bio-constructs that fire compressed air from their leg vents
to vault gaps and chase Lancer onto rooftops. twenty HP a strike, and it
arrives from above, which breaks the habit of watching the floor.

a pressurised pneumatic cell drops from one. it restores 15 points of decaying
overheal and resets the Filament cooldown.

### Concord Jammer — disruptor

a heavy spider-legged tripod projecting a static-air sphere that cancels
thermals and jams Filament lock-ons until its rear pressure core is
destroyed. the sphere is the problem, so the core is the target: the M98
handles it from range, the L-01 from close.

it drops a regulator capacitor core, which recharges the L-01 or triggers a
brief updraft.

### Warp Synth — sniper / armoured anchor

a durable 200 HP post-Concord synth that relocates slowly, digs itself into
the ground to anchor, charges a readable lock-on and fires hyper-fast
projectiles. **immune to bullets.**

it takes explosives: the AT-7 "Goliath" or the L-01 "Arc-Lance". or a route it
is not watching, which is cheaper.

it drops a high-energy core that fully restores 100 HP and 150 max overheal,
and AT-7 rockets.

---

## the present day, second half

acts III to VI. the Concord stops policing blocks and starts defending the
machine.

### Concord Special Defense Operations Trooper — elite guard / strike coordinator

heavy elite containment troops stationed in high-security zones like the
Concord Monolith, once Lancer has planetary significance. they coordinate
squad tactics and direct air support, so the squad is the target.

they drop a heavy armour med-injector worth 35 HP, 7.62mm marksman clips,
and strike targeter beacons used to jam or redirect air strikes.

### Concord C-01 "Scatter" — air-to-ground area denier

a low-altitude defence gunship, directed by an SDO Trooper. it saturates
ground lanes, streets and rooftops with cluster napalm, which forces Lancer
off the floor and onto the walls: wall-jumps and Filament tethers.

it drops nothing. you drive it off by eliminating the directing SDO Trooper,
or by hitting it with the AT-7 "Goliath" or the L-01 "Arc-Lance".

---

## the drops, in one table

| enemy | drops |
| --- | --- |
| Concord Dartbug | nothing |
| Concord Ram | chitin shards, overcharge spark |
| Concord Stifler | caustic coolant pool |
| Concord Trooper | 9mm magazines, fragmentation grenades, occasional field Ration (+15 HP) |
| Napalm Mortar | incendiary fuel canister |
| Concord Overwatch | 7.62mm marksman clips, EMP flares |
| Concord Diver | pressurised pneumatic cell (+15 overheal, Filament cooldown reset) |
| Concord Jammer | Regulator capacitor core |
| Warp Synth | high-energy core (full HP and full overheal), AT-7 rockets |
| Concord SDO Trooper | heavy armour med-injector (+35 HP), 7.62mm clips, strike targeter beacons |
| Concord C-01 "Scatter" | nothing |

---

## what is not an enemy

the Concord's area denial is not on this list, because it is not a creature.
it is a **scheduled gate**, a **Quarantine Bulkhead**, a **purge and
Sterilization Protocol** and an **Interdiction node**. those are in
`GAME_DESIGN.md` §10 and in `docs/CONCORD.md`, and they are the actual
antagonist. the creatures are the Concord's hands.
