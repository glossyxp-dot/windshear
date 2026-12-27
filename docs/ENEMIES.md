# The Enemy Roster

It is evident that everything the Concord puts between Lancer and the sky matters. The roster is data, in `data/enemies.json`. `tests/test_canon.gd` checks the availability rules against the acts — it checks that the main-game threat never turns up in a Fracture Year chapter. The short version is in `GAME_DESIGN.md` §10.

## The Roster

Area denial, not a shooting gallery. The Concord does not fight Lancer. It denies the ground, one room at a time. The level closes. The route changes. The run turns into a question of where you were going to be in two seconds.

There are numerous reasons why every enemy below is built to be readable before you commit to it — its patrol, its charge, its arc and its wind-up are all visible before they hurt you. The Concord's whole design assumption is that a threat arrives slowly enough to be avoided. The trick of the game is that you arrive faster.

Eleven of them, and each one costs a room to build properly. A roster of twenty would have gone in the same time — it would have taught the player less. Since every silhouette means one thing and only one thing. That is the point.

## The Fracture Year

Concord military infantry, artillery and synths do not exist in the prequel. The Concord is still arriving in those chapters. What it has brought with it is biology, not soldiers.

### Concord Dartbug — chaser / swarm

Fast, early-generation bio-construct that rushes in packs and stabs for 10 HP. Easily killed with the 9mm pistol or the V-9 "Vigil". No drop. They come in numbers — a pack is an aim check and a momentum check at the same time.

### Concord Ram — chokepoint anchor / juggernaut

A slow, four-legged chitin-armoured bio-construct branched from the original organism. It locks exclusively onto the player and is nearly invincible to bullets. Almost everything about it is a problem — except the one thing that is not. It is heavy. It commits to a line. It cannot turn quickly.

Avoid it completely. Lure it into pits or craters. Collapse floors under it with an M-44 "Seam-Splitter" as Ilsa, or shatter it head-on at 100 m/s as Lancer. It drops chitin shards or an overcharge spark. Shattering it at 100 m/s grants Lancer 25 points of decaying overheal.

### Concord Stifler — toxic / hazard

A bloated containment construct grown out of a ruptured Grown Seam. It is slow, and it is obvious, and the fight is not the problem.

The problem is what it leaves behind: a caustic coolant pool — 5 HP a second on the floor and the walls. It kills slide friction. The section after the Stifler is slower and more precise. That means it — not the one before it.

## The Present Day, First Half

The Concord has had twenty years to hire, to manufacture, and to take notes on scientists.

### Concord Trooper — tactical baseline / infantry

Standard enforcement soldiers patrolling checkpoints and alleys in squads. They carry V-9 "Vigil" SMGs and timed fragmentation grenades.

They drop 9mm magazines, fragmentation grenades, and the occasional field Ration worth 15 HP. Expect them, flank them, and do not let a grenade pin the route.

### Napalm Mortar — area denier

Arcing incendiary artillery crews locking down high ground, rooftops and cover lanes with lingering fire. The mortar is not the target — the crew is.

A killed crew drops an incendiary fuel canister. It can be thrown or shot back as a fire-bomb.

### Concord Overwatch — sniper / roof watcher

A high-perch marksman with an M98 "Longhorn" carbine and a visible cyan targeting laser. Forty-five HP a hit — that is most of a health bar. The laser is the warning. It is always visible.

It drops 7.62mm marksman clips and EMP / Signal Scrambler Flares.

### Concord Diver — chaser / rusher

Pneumatic-legged bio-constructs that fire compressed air from their leg vents. They vault gaps. They chase Lancer onto rooftops. Twenty HP a strike. It arrives from above — that breaks the habit of watching the floor.

A pressurised pneumatic cell drops from one. It restores 15 points of decaying overheal.

### Concord Jammer — disruptor

A heavy spider-legged tripod projecting a static-air sphere. It cancels thermals. The sphere is the problem. The core is the target. The M98 handles it from range. The L-01 from close.

It drops a regulator capacitor core, which recharges the L-01 or triggers a brief updraft.

### Warp Synth — sniper / armoured anchor

A durable 200 HP post-Concord synth that relocates slowly. It digs itself into the ground to anchor. It charges a readable lock-on and fires hyper-fast projectiles. Immune to bullets.

It takes explosives: the RPG or the L-01 "Arc-Lance", or a route it is not watching, which is cheaper.

It drops a high-energy core that fully restores 100 HP and 150 max overheal, and RPG rockets.

## The Present Day, Second Half

Acts III to VI. The Concord stops policing blocks and starts defending the machine.

### Concord Special Defense Operations Trooper — elite guard / strike coordinator

Heavy elite containment troops. They are stationed in high-security zones like the Concord Monolith. Lancer has planetary significance by then. They coordinate squad tactics and direct air support — so the squad is the target.

They drop a heavy armour med-injector worth 35 HP. They drop 7.62mm marksman clips. They drop strike targeter beacons used to jam or redirect air strikes.

### Concord C-01 "Scatter" — air-to-ground area denier

A low-altitude defence gunship, directed by an SDO Trooper. It saturates ground lanes, streets and rooftops with cluster napalm that forces Lancer off the floor and onto the walls — wall-jumps.

It drops nothing. You drive it off by eliminating the directing SDO Trooper, or by hitting it with the RPG or the L-01 "Arc-Lance".

## Drops

| enemy | drops |
| --- | --- |
| Concord Dartbug | nothing |
| Concord Ram | chitin shards, overcharge spark |
| Concord Stifler | caustic coolant pool |
| Concord Trooper | 9mm magazines, fragmentation grenades, occasional field Ration (+15 HP) |
| Napalm Mortar | incendiary fuel canister |
| Concord Overwatch | 7.62mm marksman clips, EMP flares |
| Concord Diver | pressurised pneumatic cell (+15 overheal) |
| Concord Jammer | Regulator capacitor core |
| Warp Synth | high-energy core (full HP and full overheal), RPG rockets |
| Concord SDO Trooper | heavy armour med-injector (+35 HP), 7.62mm clips, strike targeter beacons |
| Concord C-01 "Scatter" | nothing |

## Not an Enemy

The Concord's area denial is not on this list, because it is not a creature. It is a **scheduled gate**. It is a **Quarantine Bulkhead**. It is a **Purge and Sterilization Protocol**. It is an **Interdiction node**. Those are in `GAME_DESIGN.md` §10 and in `docs/CONCORD.md`, and they are the actual antagonist. The creatures are the Concord's hands.
