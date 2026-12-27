# The Concord

The antagonist, written down properly. `GAME_DESIGN.md` §1 has the short version. This is the long one.

## What it is

The Concord is a machine that people built — a biomechanical siege organism, dropped on the cities during the Fracture Year. A high command was watching a global war run out of road.

It was built to stop one war. It did that. Then nobody switched it off. War casualties went to zero, and the price was the sky.

Twenty years on, it occupies every surface city directly. It holds the upper atmosphere beneath a canopy of its own tissue. The canopy breathes — it pulls the sky into the city and pushes the city's exhaust back out. Nobody outside has seen the sun since the day it closed.

It has no face and no ego. It talks through PA chimes, klaxons, street displays and schedule boards:

> CONTAINMENT COMPLETE ZERO ACTIVE COMBATANTS REMAIN IN ASSIGNED SECTOR.

> Carrier deviation recorded. Recovery route authorized.

> Atmospheric canopy closing. No traffic is scheduled above the last regulation layer.

It never explains itself. It never argues its case, because it does not know it has one. The moral argument belongs to the player. The game does not settle it.

## Where it came from

It was housed in the **Longhorn Biological Facility** when it was dropped. It took the facility with it. What is left standing over the ruins is the **Concord Monolith** — a massive, featureless biomechanical cube. It looks nothing like a research station and is not supposed to.

Inside is worse. The corridors are Longhorn's own — same tile floors, same lab signage, Longhorn's wayfinding arrows — all stretched to cathedral proportions. There are vertical shafts that go up further than the building ever did. Dozens of extra pathways that no engineer drew. The Concord did not design the Monolith. It grew it, and it kept the signage. Signage was cheap. A building full of labels still looks like a building.

The Concord's paperwork is in there too. The observation bunkers and the core wings hold it, along with the people who signed it. Act IV is the inside of that cube. The game's history is kept there.

## What it enforces

Three rules, and every denial in the game comes from one of them.

**Crossing sector walls is forbidden.** People live in Quarantine blocks on the surface. They are sealed off from each other by walls of concrete and chitin. Rations are delivered. Streets are patrolled. The central Spire looms over the fog. People inside a block are fed and kept safe and never asked to leave.

**Climbing toward the canopy is forbidden.** The canopy is the last regulation layer. There is no traffic above it.

**Carrying unapproved hardware or data between blocks is forbidden.** No radio transceivers. No memory drives. No tools that are not on the manifest.

One reason covers all three. The Concord was built to stop human factions from coordinating a second war. The thing that stops factions coordinating is making sure they never meet. Twenty years on, it is still enforcing that reason with the methods it was given. It has never needed a second one.

## The growth

Where concrete tore in the fighting, it grew what came out is called a **Grown Seam** — in the field, living scar tissue that runs warm, deforms underfoot and bleeds when you scrape it. Where industrial vents froze, it grew collars. Where a blast door's track warped, it grew a way to keep the door sliding.

None of it is alive in any way a person would recognise. It does not want anything. It closes gaps because closing gaps is what it was told to do. It was told to do that by something at the top. It is still a piece of military automation executing its last standing order.

Down in the spine basement you can see it — warm pillars that are not pillars any more, dark fluid where the rebar pushes through a soft edge where a blast door used to meet concrete. It is the ugliest thing in the game, and it is still, technically, a repair log. I like that. It stays that way.

## How it fights

It does not fight. It denies ground. Four answers, and every one of them is a shape rather than a fight.

**The scheduled gate.** The ordinary case. It opens and closes on a timetable. The timetable is published, and a player who memorises it can walk through. This is bureaucracy, and in Act I it is all you get.

**Quarantine Bulkheads.** A living blast door that decides to close while you are underneath it. The sound arrives before the door does, which is the tell. You were never supposed to beat it. You were supposed to be somewhere else when it moved. That means reading the schedule two rooms earlier. The door is the Concord's offence. Act V has the player running away from the system rather than towards a goal. It should feel exactly that way.

**Purge and Sterilization Protocols.** When an intruder gets logged in a restricted zone, the sector floods. Barbed chitin walls extend. Superheated exhaust vents open. Air shafts seal. It is the loudest thing in the game, and it is always announced first — a bulletin, a warning tone, the floor lights going red. It never kills you outright. It makes the sector a worse place to be, so you leave.

**Interdiction nodes.** Stationary. A turret on a bridge. A snare tendril in a lift shaft. Something anchored across the canopy arms. They cover a fixed arc, and they hold it. Every one of them watches a route you wanted. Every one of them leaves a gap you can read in about a second and a half.

In Act IV there is the **grown seam** — it is the Concord's own patching acting like a hazard. It deforms under a body instead of breaking, so it slows you differently. It is the only threat in the game the Concord did not build on purpose. It is the reason the threat model stops working in the last third of the campaign.

## The blind spot

Every defence above was built against a slow infiltrator or a demolition team. Chokepoints, blast doors, sensor grids, bio-constructs on fixed lines — all of it assumes somebody is going to creep up to a seam and try to cut through it. Every one of those assumptions is wrong.

Nobody designed it for somebody who crosses at fourteen metres a second. The route gives them no other choice.

Wind is not illegal either. Nobody thought to make it illegal. It is the one thing in the city that moves faster than a door can close.

The sensors read speed in the same unit the rest of the game does. The Concord's engineers and its own designers were talking about the same number. Fourteen metres a second is a sprint and gets logged as sixteen point four, reached through a wall-jump chain. Is a route it has to answer? The Fracture that extends the chain takes it to eighteen. A hundred, head-on, is the only number that opens a Concord Ram. The Concord has no defence for it. Nothing in its own body can go that fast.

## Why Lancer

Lancer is a scientist who probed the Concord's intelligence and checked for sentience. Now he carries what he built out of the walled city — messages, radio transceivers, memory drives, whatever one block needs to hear from another.

A scientist reconnecting isolated populations looks exactly like a command network forming. That is the shape of threat it was built to stop. That is also the shape Lancer keeps accidentally being.

It does not care that Lancer is fast. It cares what Lancer is carrying, and where.

## How it escalates

Gates per section go up with the acts, and the schedule slows down as it goes. That is the whole difficulty curve of the threat model. It lives in the data rather than in a hand-tuned table.

| Act | gates per section | what you are reading |
| --- | --- | --- |
| 0 — the Fracture Year | 1 | nothing yet. the Concord is still arriving |
| I — the block | 1 | one schedule |
| II — the under-city | 1–2 | one schedule and a bulkhead on a second cycle |
| III — the spine | 2–3 | two schedules, and freight moving on a third |
| IV — the yard | 2–3 | schedules plus hazards that are not on a schedule |
| V — the core | 3 | three at once, and the slow one guards the good route |
| VI — open weather | 4 | everything, on four cycles |

`data/schedule.json` holds the windows. A cycling gate's state is resolved from the global schedule frame and the gate's phase offset. Two gates on different periods open at different moments. By Act VI you are holding three of them in your head at once. The speedrun line is the one that assumes you can.

## The People

**THE CONCORD.** The organism. No face, no ego, no motive beyond the order. It speaks in containment logs and it never explains itself. Not a villain with a grudge — a machine with a standing order, and the order is twenty years out of date.

**Warden Saye** (she/her). She is cut. Nobody fills her slot.

**Ilsa Renn** (she/her). The prequel protagonist, Lancer's mentor, and a surviving scientist. She survived the Concord's drop. She develops Lancer's superhuman modifications, applied in chapter one. She survives and helps. She is silent in the prequel, like Lancer. These days she hands Lancer the drives and writes the routes down. She is the only person who has ever run a line the Concord could not predict.

**FIRST RUNNER.** The designation the Concord gives Ilsa's recorded movement profile. For twenty years it has been running her route as a patrol training model. It runs it against every scientist it can see. It still has not caught up.

**Dr Aris Thorne** (he/him). Lead biomechanical containment researcher at the Longhorn Biological Facility. He gave Ilsa the master override key during the drop. He signed the paperwork on what the Concord was for. Twenty years later he is still alive inside the Monolith, in a sealed observation bunker. He is pointing Lancer at the prototype armory.

**Sergeant Miller** (he/him). An exhausted infantry squad leader holding the perimeter around Central Station and the Longhorn Facility. Ilsa runs encryption keys through active warzones while he holds it. Prelude only, and he does not get past P3.

**Henrik Solberg** (he/him). A block machinist in Quarantine Block 404 and a former Wind Regulator technician. He repairs salvaged rifles. He builds the L-01 Arc-Lance out of regulator parts. He is the reason the present day's hardware works at all. He never once asks Lancer what it is for.

**Talia Korr** (she/her). A signal operator for the Free-Band network. She links shortwave transmitters across the block Seam. She feeds Lancer tactical intel over a one-way earpiece that suits a scientist who does not speak.

## Three Rules

Three rules hold it together, so the argument cannot drift into a straight fight:

1. The Concord is human-made — even the parts that grew.
2. Both sides have killed people. The Concord's record is not clean, and the endings only work if it is not.
3. Lancer does not fight it. Lancer crosses it.

Break one of those and it is not a balance patch. It is a different game.
