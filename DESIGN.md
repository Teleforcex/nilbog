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

## Traps
On the grid, never blocking the way, made of household junk. Different traps in quick succession chain for more damage
and scrap. Two improvements each, of four (self-resetting, brutal, hidden, chaining).

| Trap | From night | Does |
|---|---|---|
| Fork drawer, old porridge, pillow on a string | 1 | hurts; slows; scares, far more if he is stuck |
| Bag of marbles | 2 | sends him back over the other traps |
| Angry goose | 3 | scares everyone near |
| Bad mushrooms | 4 | a poison cloud for five seconds: everybody who walks through is poisoned |
| Sunday soup | 5 | hurts and shoves everyone near |
| Loose floorboard | 3 | one hero stands in a hole for three seconds |
| Chili barrel | 6 | fire for four seconds; sets off every poison cloud |
| Boot with teeth | 6 | one hero, much harm, more to knights and the king |
| Chest with opinions | 7 | everybody near stops to look, then it bites |
| Swinging log | 8 | knocks a whole row back down the hall |

## Heroes
| Hero | Trick | Answer |
|---|---|---|
| Fighter | fights Nilbog | any chain |
| Rogue | disarms traps, carries two | walk over the trap to set it again; the hidden improvement; Sprouts |
| Wizard | throws bolts; from adventurer up, breaks a trap | dash aside; mend it before the next raid |
| Cleric | puts each fallen hero back up once | beat the cleric first |
| Knight | sturdy; takes Henrietta, slowly | beat him before the door |
| Volunteer | many and weak | area traps |
| King Osbert | loses crown, robe, pants in turn | everything |

## House and helpers
Kitchen (health), mushroom farm (mushrooms for Sprouts), workshop (scrap), nursery (ants). Ants haul dropped scrap.
A Sprout sets disarmed traps again and hides from heroes. Fifteen things to wear, dropped by heroes or won at
night's end, changed in the wardrobe. Levels give points for three paths, Pan, Rock and Hex (`data/paths.json`).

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
each point gives a little less than the one before. They come on top of Pan, Rock and Hex.
| Stat | Better at |
|---|---|
| Beef | pan, push, ambush |
| Nimble | rocks, walking |
| Nasty | traps, hexes, ambush |
| Thick hide | hit points, mending |

## Nilbog himself is the toughest trap
X: he hides in a sack and heroes take him for loot. Whoever comes close sets him off: 24 harm around him, stunned and thrown back.
He counts as a link in a chain. Moving gets him out; so does being hit. Again after nine seconds.

## Golden eggs
One for every night won, one more if the whole hoard is still there, one for every ten heroes beaten, or 120 scrap for one.
They stay: a cousin with a small pan (4, at most 3), an ant (1), a cook (3), a smith (4).
For one night: big breakfast (1), goose grease (2), a false rumour (1).

## Traps on the walls, and throwers
R changes the bar between what they step on and what reaches out for them. Wall traps need a wall with floor in front.
| Trap | Night | What it does |
|---|---|---|
| Fork thrower (wall) | 2 | a fork every few seconds at whoever it sees |
| Porridge pipe (wall) | 4 | slows a small crowd |
| Glove on a spring (wall) | 5 | punches them back |
| Big spoon (floor) | 6 | lobs soup over walls, not at its own feet |
| Wasps (wall) | 7 | follow one hero and keep stinging |
A rogue who walks past a wall trap may unhook it.

## Where heroes go
Nobody takes the same way twice: each wanders a little, and nearly half of them look into a dug room first. They eat in the kitchen
(and heal), pocket a mushroom, scrap or a golden egg elsewhere. Beat the thief and it comes back. Rooms have floor for traps.

## Bones
Two from every hero struck down for good. B raises a bone minion for six; at most four; they fall apart by morning.

## The hoard
Nights won, things worn, helpers and eggs make it grow: three times he digs deeper behind it. Every egg lies in a pile.

## Two traps on one square
A trap on top of another opens a menu. Any two different ones go off together; what holds comes first, what throws comes last.
Ten pairs are recipes: they hurt more, have a name, and give experience the first time (data/recipes.json).

## Left out so far
Wood and stone, rats, beetles, spiders, survival mode, the necromancer hat.

## Order of work
January 1-3 hallway, fighter, three chaining traps, ants (done January 1). 4-10 all heroes, traps and core minions.
11-17 all nine nights (first version of all of it: January 1). 18-22 visuals, playtests, 30 minutes confirmed. 23-26 trailer and upload. 27-28 fixes only.
Cut first if time runs short: survival mode, necromancer hat, beetles and spiders, extra gear, nights 5 and 7.

## The house is the player's (0.8.0)
- Before night 1 the player digs the path on a map of 26 by 18 squares, and says where the hoard and the later rooms lie.
- Rooms open to the south, so that the camera looks into them. A wall of one square always stays around them.
- Limits keep every map playable: 124 squares (6 more each night), 20 to 62 steps, every room within reach.
- A second way in counts only if it is really different and not much longer. Heroes then split up between the two.

## The pan
Every hero it lands on counts: Rusty (0), Iron (40), Steel (110), Runed (250), Legendary (500), Mythical (900: a whole game with the pan comes to about 1100). Damage +0 to +40%.

## What he wears (0.9.0)
Head, face, neck, body, back, hands, ring, feet. The panaxe and the rock cannot be changed; they get better with use and levels.
- Rarity: junk, common, uncommon, rare, epic, legendary. Each makes the main bonus bigger; from uncommon on there are 1 to 3 more by chance.
  Legendary things also have the power of their set. Later nights and luck bring rarer things. Every hero drops his own kind.
- Sets (2 pieces / 3 pieces): Knight health / knock back; Rogue speed / cheaper upgrades; Wizard hexes / bigger cloud;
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
None without the fungus farm. With it: slowly when no hero is within 6 metres, five times as fast beside healing spores, whoever is there.
One ring before the farm, a second by the hoard from farm level 2. Cousins use them too.

## Kinds of damage (0.11.0)
Plain, poison, fire, ice, spirit. Poison lasts, fire sets off whatever stinks, ice slows, spirit goes through armour.
Everybody takes a share of each between none and double and a bit; the guide lists it. The number on a hit has the kind's colour and icon.

## Creatures (0.11.0)
They ignore the hoard, wander until they see Nilbog, and go home after a while. Whatever was called up vanishes with its caller and is worth nothing.

## The first mission: "Finders Keepers" (laid out 2027-01-01, waits for merlin's yes)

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
