# Design: Nilbog's Lost & Found: No Returns

A story-first tower defence with home-invasion slapstick. Written January 1, 2027 from merlin's own plans of
December 31, which the organizers cleared (RULING.md). It replaces the desk game of 0.1 and 0.2.

## Who
- **Nilbog**, goblin hoarder, proud enough to be a goblin twice. Frying pan, dash, heart boxers. Knocked out, he gets up.
- **Henrietta**, a calm know-it-all chicken on a nest on the hoard. Lays golden eggs, guides, and is the real prize.
- **King Osbert the Nearly Solvent**, broke, sells fake treasure maps, wants Henrietta. Under the royal pants: matching boxers.

## A night
Story card, 60 seconds to prepare, raid. Parties come in single file on a timer, or sooner once the last is cleared;
then the featured hero. Heroes are beaten when health or nerve runs out: they drop their pants and flee. The night is
lost when all the loot is out of the door, or Henrietta is. Won: dig a room, then spend level points. Lost: try
again, or carry on with half the scrap and no new room. What stands in the hall stays for the next night.

## Traps (0.20.0)
On the grid, never blocking the way, made of household junk. One trap for every kind of damage, and a few that only hold, shove or fool.
Different traps in quick succession chain for more damage and scrap.

| Trap | From night | Does |
|---|---|---|
| Fork drawer | 1 | pierces |
| Old porridge | 1 | slows |
| Pillow on a string | 1 | scares, far more if he is stuck |
| Bag of marbles | 2 | sends him back over the other traps |
| Angry goose | 2 | blunt; scares everyone near |
| Saw blade slingshot (wall) | 2 | slashes |
| Loose floorboard | 3 | one hero stands in a hole |
| Frozen puddle | 3 | ice |
| Bad mushrooms | 4 | poison: a cloud |
| Chili barrel | 4 | fire; sets off every poison cloud |
| False hoard | 4 | looks like the hoard |
| Bath full of eels | 5 | lightning |
| Bone shooter (wall, paid in bones) | 6 | evil |
| Pickle vat | 6 | acid |
| The church's bell | 7 | good |
| Mimic | 7 | a false hoard with teeth |

Nobody improves a trap by hand. The workshop and his magic make all of them better, and one sees it on every trap: iron corners, better
metal, studs, then signs that glow. Magic 2: overlooked half the time. 6: counts twice in a chain. 8: sets itself again.
Up to three different ones share a square. Known pairs and triples hurt more, have a name, and give experience the first time (`data/recipes.json`).
A wall trap needs a wall with floor in front. A rogue who walks past may unhook it.

## Heroes
| Hero | Trick | Answer |
|---|---|---|
| Fighter | fights Nilbog | any chain |
| Rogue | disarms traps, carries two | walk over the trap to set it again; hidden traps (Magic 2); a mender |
| Wizard | throws bolts; from adventurer up, breaks a trap | dash aside; mend it before the next raid |
| Cleric | puts each fallen hero back up once | beat the cleric first |
| Knight | sturdy; takes Henrietta, slowly | beat him before the door |
| Volunteer | many and weak | area traps |
| King Osbert | loses crown, robe, pants in turn | everything |

## House and helpers (0.20.0)
Kitchen (health), mushroom farm (mushrooms, healing), workshop (scrap, better traps), nursery (ants, later spiders). Ants haul dropped scrap.
Cousins are fighters. With a workshop and mending lessons some may be menders, who set traps again; with a farm and nursing lessons some may be
healers. Whoever falls is carried home and comes back after a while.
Spider hatchery, a corner of the nursery: one every 25 seconds, up to four, in three sizes the longer they live.
Levels give points for three paths, Pan, Rock and Magic (`data/paths.json`; in the code the third is `hex`).
Four more rooms are won, not dug: the library (wizards and the like), the healing room (clerics, druids), the armory (fighters, knights) and the alchemy room (bombers, druids, sorcerers). Nilbog learns them by
beating enough of those heroes. From its third level on a room is a home: more things stand in it, and somebody clearly lives there. The first four rooms always stay; a house has two spare places for the won ones, and one that is swapped out waits with its level. The alchemy room gives his rocks a bomb now and then, and the powder keg as a trap.
Heroes who look into a room get something from it: soup, bandages, a better helmet, or a book they should not have opened.
What beaten heroes leave behind goes into Henrietta's book (`data/book.json`): found, never returned.

## The nine nights
| Night | New | Minutes, played by the bot |
|---|---|---|
| 1 | Fighter with a map; placing traps | 1.7 |
| 2 | Rogue, royal seal, marbles | 2.1 |
| 3 | Wizard, goose | 2.8 |
| 4 | Cleric admits the crown sold her the map | 3.2 |
| 5 | Cheated customers team up; soup | 4.0 |
| 6 | Royal knights | 4.1 |
| 7 | Royal banners, veterans | 6.0 |
| 8 | Siege | 7.0 |
| 9 | The king | 5.4 |

Together about 36 minutes of preparing and raiding, without cards and menus. The bot is quick and never hesitates.

## Hit points and stats
Nilbog has 40 hit points and a bar. At 0 he has a lie-down for four seconds, then goes on. Two points with every level, in four stats;
each point gives a little less than the one before. They come on top of Pan, Rock and Magic. At 4 and at 8 points each stat has a power of its own.
The first power of a path is free, the next ask for 1, 3, 5 and 7 points of its stat. Traps never ask for a stat.

| Stat | Better at | Path | At 4 | At 8 |
|---|---|---|---|---|
| Beefy | pan, push | Pan | Bristles | Hungry pan |
| Nimble | rocks, walking | Rock | Greased heels | Lucky thumb |
| Nasty | traps, magic | Magic | Long memory | Bad breath |
| Thick hide | hit points, mending | | Two skins | Not today |

## Golden eggs
One for every night won, one more if the whole hoard is still there, one for every ten heroes beaten, or 120 scrap for one.
They pay for helpers, lessons and the small comforts of a night. What there is and what it costs: `data/market.json`.

## Where heroes go
Nobody takes the same way twice: each wanders a little, and nearly half of them look into a dug room first. They eat in the kitchen
(and heal), pocket a mushroom, scrap or a golden egg elsewhere. Beat the thief and it comes back. Rooms have floor for traps.

## Bones
Two from every hero struck down for good. B raises a bone minion for six; at most four; they fall apart by morning.
From Magic 5 on each has one kind of magic by chance, more health and harder hits with every level, and now and then it is a bone golem instead.

## The hoard
Nights won, things worn, helpers and eggs make it grow: three times he digs deeper behind it. Every egg lies in a pile.

## The house is the player's (0.8.0)
- Before night 1 the player digs the path on a map of 26 by 18 squares, and says where the hoard and the later rooms lie.
- Rooms open to the south, so that the camera looks into them. A wall of one square always stays around them.
- Limits keep every map playable: 124 squares (6 more each night), 20 to 62 steps, every room within reach.
- A second way in counts only if it is really different and not much longer. Heroes then split up between the two.

## The pan
Every hero it lands on counts: Rusty (0), Iron (40), Steel (110), Runed (250), Legendary (500), Mythical (900: a whole game with the pan comes to about 1100). Damage +0 to +40%.
With points in Pan it bruises: for six seconds traps bite harder on whoever it hit. So the pan wants traps beside it, too.

## What he wears (0.9.0)
Head, face, neck, body, back, hands, ring, feet. The panaxe and the rock cannot be changed; they get better with use and levels.
- Rarity: junk, common, uncommon, rare, epic, legendary. Each makes the main bonus bigger; from uncommon on there are 1 to 3 more by chance.
  Legendary things also have the power of their set. Later nights and luck bring rarer things. Every hero drops his own kind.
- Sets (2 pieces / 3 pieces): Knight health / knock back; Rogue speed / cheaper traps; Wizard magic / bigger cloud;
  Cleric healing / up again once a night; Volunteer scrap / trap damage.
- Bone armour: raise 5 each of volunteers, fighters, rogues, wizards, clerics and knights. 2 pieces: minions hit 50% harder;
  3: two bones cheaper; 5: two more at once.

## The undead
Bones remember whose they were. Rogues are quick, knights tough, wizards frighten, clerics mend Nilbog when he stands near.
He raises the kind he still needs most. A minion that falls, or lies down in the morning, leaves his bones to be raised again.

## Blows (0.10.0)
`data/attacks.json` has the moves (three poses each) and every hero's sequence: move, seconds until it lands, rest, strength, reach.
Fighter slash, backhand, chop; rogue two stabs and a slash; knight sweep and cleave; cleric chop and slash; volunteer two thrusts;
king chop, backhand, slash; wizard raises the staff before the bolt. Better heroes are quicker.

## Healing (0.10.0)
None without the mushroom farm. With it: slowly when no hero is within 6 metres, five times as fast beside healing spores, whoever is there.
One ring before the farm, a second by the hoard from farm level 2. Cousins use them too.

## Kinds of damage (0.11.0)
Blunt, slash, pierce, fire, ice, lightning, acid, poison, good and evil (`data/damage.json`). Poison lasts, fire sets off whatever stinks, ice slows.
Everybody takes a share of each between none and double and a bit; the guide lists it. The number on a hit has the kind's colour and icon.

## Creatures (0.11.0)
They ignore the hoard, wander until they see Nilbog, and go home after a while. Whatever was called up vanishes with its caller and is worth nothing.

## Races (0.20.0)
Some heroes are dwarves, elves or halflings (`data/races.json`): from night 3 on in fixed pairs of race and trade, from night 5 on in any.
- Dwarf: short and wide. Porridge and shoves hardly move him. Runs when the hoard is near. Fire gets into his beard and costs him his nerve.
- Elf: tall and thin. Sees hidden traps, goes round porridge. The stink breaks his nerve.
- Halfling: tiny. Blades fly over his head. Must stop at the kitchen. Rolls far when shoved.

Before nights 2 to 9 one sees the party at its table in The Bent Copper (`data/tavern.json`), and so who is coming. The three regulars come too.
On Nilbog's side (`data/kin.json`): goblins, hobgoblins (every second fighter: big, slow, shoves) and gremlins (the menders: tiny and quick).

## How hard it gets (0.20.0)
Each night has tougher heroes than the last, and the step itself grows; later nights also send them quicker and closer together (`data/tuning.json`).
After a lost night the heroes feast, and come back with a headache: 10% weaker for each loss, at most 50%. Only a win ends it, not carrying on poorer.
There is no setting for it: the house is the choice. One or two skulls are Easy, three Normal, four Hard, five Brutal (`Plan.word()`).
The measurements are in `BALANCE.md`.

## The first mission: "Finders Keepers" (laid out 2027-01-01, built in 0.19.2)

merlin: Henrietta was lost, Nilbog found her, and he will not give her back. They are good friends all the same. That is the
Lost & Found in the title. His whole hoard is like that: a teapot with no lid, eleven left boots, the good spoon. All of it
lost by somebody, all of it found by him. "Finders keepers" is the only law he knows.

Played once before night 1, about four minutes, and can be skipped. It teaches the keys one by one.

1. **The road, after rain.** Nilbog with a sack, picking up what people lose. No house, no pan, no pants. *Walk*: a left boot, a spoon.
   The king's washing cart rattles by, hits a stone, and a basket falls off. Nobody looks round.
2. **The basket.** In it: heart boxers, one pair of the royal two, and a blue hen, asleep. She wakes. "You're not the cart." "You're not
   a boot." On her foot a label: IF FOUND, RETURN TO THE KING. He reads it slowly. He eats it. "What did it say?" "Finders keepers."
   She can read, and she saw it. She says nothing, and gets comfortable.
3. **The village.** "LOST: one hen" is already on every door. Two guards with a bell. *Roll* through the legs of the crowd; behind the inn
   somebody has lost a very big frying pan. *Hit*. "It's for eggs." "It's for FACES."
4. **Running.** Cabbages fly, he throws *rocks* back. They argue about the neighbourhood: too loud, too many pitchforks.
5. **The bridge.** The guards are faster. Her idea, his hands: the *first trap*, a bucket of porridge, then a pillow. Both trip, one over
   the other: the first chain. "Again?" says Nilbog. "Again," says Henrietta.
6. **The hole.** Rain. A hole in a hill. "It has potential." "It has a skeleton." "It has a skeleton AND potential." He puts up a board:
   LOST & FOUND. She adds, smaller: NO RETURNS. "You could go back, you know," he says, not looking. "They'll have missed you."
   "They missed the basket," says Henrietta, and lays the first golden egg.
   Last picture, the palace: the king in his one pair left, before an empty perch. "Draw me a map." Night 1 begins.

merlin: and he takes all the heroes' loot too. He sees no difference, and that is the running joke of the whole game: he trips them, they
lose their helmet, he finds it. "I didn't steal it. You LOST it. In my hall. I FOUND it." Henrietta keeps the book: "One pair of pants,
blue. Lost: just now. Found: also just now." The bag, the pants and the gear of beaten heroes are the shelves of the Lost & Found.
In the first mission the two guards at the bridge are the first to lose something there.

What it changes: until now he took the boxers off the palace line himself. Now they fell off the cart with her. The king comes on night 9 for
what is his by law, and in the end she is asked, for the first time by anybody, where she wants to be.

Needs: one long outdoor road in three pieces (road, village, bridge), a cart, a basket, two guards (the fighters we have), a few villagers.
About forty short lines, all spoken. Everything else is in the game already.
