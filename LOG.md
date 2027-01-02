# Log

Times are Mountain Time. The jam opened December 31, 2026 at 11:00 PM (January 1, 12:00 AM Central).

## 2027-01-01
- Done: repo created after the jam opened, with its first files. No game work.
- Written before the start: the working rules in `CLAUDE.md` (December 31, 2026), with one line changed today.
- AI used: Claude Code set up the repo and wrote these files.
- Tested by merlin: nothing to test yet.

### Later the same day: 0.1.0
- merlin handed the game over to Claude Code: story, design and building.
- Done: a new story and design (`DESIGN.md`), and night 1 playable in plain shapes: three customers, ten items,
  the morning paper. Automatic tests, a Windows build, pictures in `media/2027-01-01/`.
- About the December 31 brief: the session that wrote this design and code did not open it. The game's title
  does come from December 31.
- Found afterwards in the jam's FAQ: ask the organizers before building on an idea with earlier detailed plans.
  Game work is paused until they answer.
- Tested by merlin: not yet.

### Later still
- Done: text for seven nights (36 customers, 34 items, three endings) and made-up sounds. Not wired in yet.
- merlin: the story and detailed plans were made a few hours before the jam opened. The organizers will be asked;
  game work is paused until they answer.

### The ruling
- merlin reports the organizers' answer: the early plans count as brainstorming, and work may proceed.
  The whole course of events is in `RULING.md`. merlin will add a screenshot.

### After the ruling: 0.2.0
- Done: the whole game runs from title to ending. Seven nights, 36 customers, 34 items, 315 written answers, three
  endings. Consequences carry over; items handed over are gone, then lost again two nights later. Blackout, cursed
  stock, liars in false moustaches. Tips buy upgrades. Saving, settings, pause, controller support.
- Look and sound: stone and wood shader, built customers with faces, Nilbog's hands, grumbled voices, two tunes.
- Checked by machine: a full run for each ending. Not checked: play by a person, feel, length, a real controller.
- Pictures in `media/2027-01-01/`.

### 0.3.0: a tower defence after all
- merlin: the game has to be a tower defence, as in the early plans. Claude Code had not read those plans and had built
  something else. It read them after the ruling, and the desk game was taken out.
- Done: night 1. The hall, the hoard with Henrietta, Nilbog with pan and dash, fighters who lose their pants, three
  traps that chain, ants that haul scrap, slow time while placing, winning and losing.
- Kept from 0.2: menus, settings, sound, surface shader, shape builder, test method. New: a browser build, and Murphy, a bot for playtesting,
  a bot who plays by herself.
- Checked by machine: night 1 without traps (lost), with chained traps, with the pan only, and by Murphy (all won).
- Not checked: play by a person, feel, balance, a real controller.

### 0.4.0: all nine nights
- Done: seven kinds of hero, six traps with improvements, Sprouts, four rooms, twelve skills, nine things to wear, taunt
  and Chicken Toss, the king in three stages, the ending, saving between nights, carrying on poorer after a loss.
- Murphy plays the whole game. Her nine nights take about 36 minutes of preparing and raiding.
- Code review by Claude Code: five faults found and fixed, each with a test that fails without the fix. Among them: the
  king could leave unbeaten and the player still won, and closing the game on the victory card lost the night.
- Nights 7 and 8 made easier: the bot got through night 8 in only 2 of 7 tries. Afterwards 5 of 5.
- Checked by machine: the rules one by one, nine nights by the bot, the browser build in a browser.
- Not checked: play by a person, feel, balance, a real controller, the Windows build on Windows.

### After 0.4.0: one room in a new direction (branch `rpg`)
- merlin played 0.4.0 and decided: darker, more brutal, more of an RPG, in the mood of the old isometric classics. The
  attack and the traps were clunky, and the house had to be dirt, rock and torches. It stays a tower defence.
- Done, as a trial in one room: cave of dirt and rock, sculpted and animated figures (free CC0 bodies, see CREDITS.md),
  a three-blow combo with stagger and blood, blows from fighters that can be seen coming, killing blows, traps held in
  hand and laid in a row, a small trap menu that does not stop the game, a closer slanted camera.
- Not yet: the other heroes, clothes on the new Nilbog, the dug rooms, and balance. The new attack makes the nine nights
  too short, about 20 minutes for the bot; levels and loot come first, then balance.
- merlin tried the room: attacks still felt off. Now the pan swings by itself when a hero is close (can be switched off),
  he keeps walking while he swings, hits no longer stop his feet, and the left button throws rocks.
- Traps, hoard and Henrietta sculpted by Claude Code in Blender, all by script (`tools/props.py`), nothing from others.
- merlin: attack better, traps smoother; both pan and rocks should be automatic, the clicks are for traps. Done, and the hero
  under the mouse goes first.
- Levels instead of a skill each night: three paths, Pan, Rock and Hex, with ten powers. Basic blows weaker and heroes
  tougher, so that traps matter again. The bot's nine nights take about 36 minutes, tested in four parts.
- merlin's picks for Nilbog: shorter, goofier, white boxers with red hearts, and a look that follows his levels. New body and
  clothes by script from the CC0 goblin (tools/nilbog_body.py): big head, odd eyes, buck teeth, belly, big feet, scars.
  Pan gives apron, pot and spikes; Rock bag, pack, hood and goggles; Hex potions, skull, cape and antlers; the king's crown last.
- Traps can be picked up and moved for nothing, and taking one away gives all its scrap back.
- merlin: keep him small, even eyes, whole suits of armour but closer fitting and with more detail, and make the chicken a Sapphire
  Gem olive egger with a fluffy head. Armour is now cut out of his own skin, so it fits: kitchen iron, studded leather, bone, and
  the king's gold, each complete at 8 points. Henrietta is slate blue with a crest and a beard, and has one olive egg by the golden one.
- merlin: the pan must not fall through the floor, make it a greataxe for him; make the heroes, and their gear for Nilbog to wear.
  The pan is now on a pole as long as he is, with an axe edge, carried over the shoulder; a test follows its rim through every move.
  Seven heroes of their own out of the CC0 pack (tools/people.py), each undressing down to different underwear. They drop 15 pieces
  of gear (by class, by chance), Nilbog walks over them and puts them on, and the wardrobe with a mirror changes them.

### 0.5.0: nine nights in the new look
- merlin: start on the nine nights, I will playtest. Kitchen, fungus farm, workshop and nursery are really dug into the earth
  now, with furniture that grows with the level (tools/house.py). Ants wear thimbles, Sprouts carry spanners; scrap and stolen sacks
  are models. The king has a bar across the screen and his own light. Parchment, iron frames, old typefaces, a title scene.
- merlin: a trap of poison mushrooms with a cloud that lasts a few seconds. "Bad mushrooms", from night 4: everyone who walks
  through the cloud in those five seconds is poisoned. Best on top of porridge.
- merlin: screenshots since the start of the tower defence, and a timeline. TIMELINE.md, made by tools/progress.py. Pictures of
  older versions were taken today from the saved commits. tests/all.sh fails when a worked day or a version has none.
- Found by the new tests: digging a different room of the same size did not redraw the earth. Fixed.
- merlin: do all five traps. Loose floorboard (night 3, holds one hero in a hole), chili barrel and boot with teeth (6), chest with opinions
  (7, everybody stops to look, then it bites), swinging log (8, clears a row). Fire sets off every poison cloud it touches, his own
  stink cloud too. Twelve traps: keys 1 to 0, - and =, G for a Sprout, or the mouse wheel.
- merlin: nothing personal and nothing about other projects in this repo; Murphy is this game's playtest bot and described as such.
- merlin: hit points, stats, Nilbog as the toughest trap, golden eggs to pay for boosts and workers. A bar with his hit points; Beef,
  Nimble, Nasty and Thick hide; the sack (X); Henrietta's Helpers, with cousins who fight in the hall.
- merlin: traps on top of one another open a combine menu. Any two go together, ten pairs are recipes with a name.
- merlin: zoom. Mouse wheel, Page Up and Down, or Z; it is remembered. The wheel no longer picks traps: keys or Tab do.
- merlin: ranged and wall traps, because space is short. Five of them, with their own side of the bar (R), three new recipes.
- merlin: review the trap upgrades. Found: the second one cost 40 scrap and gave back 20 when sold; fixed. The rest is a proposal.
- merlin: the hoard room grows, golden eggs pile up, bones make bone minions.
- merlin: heroes must not be predictable; open the rooms. They wander, look into rooms, steal from them, and traps can go in there.
- merlin: rooms say their level: "Kitchen lvl 2".
- merlin: a knotted, braided, red dwarf's beard with Henrietta's feathers.
- Ten voice samples made on our own computer with Kokoro (Apache 2.0), for merlin to choose from. Not in the game yet.
- The rules now run in three parts side by side. That showed a fault: a rogue could hardly ever unhook a wall trap. Fixed.
- Later nights are tougher: the bot won every night with the whole hoard.

### Draw your own house: 0.8.0
- merlin: the player draws the house before the first night: the path, the layout, and where later rooms lie.
  `scripts/plan.gd` holds the rules, `scripts/mapper.gd` the table. Left button digs, right button fills in, rooms and
  the hoard are dragged. Three ready-made houses, and "Dig it for me". Six more squares after every night.
- A house needs 20 to 62 steps from the door to the hoard, and a way to every room. Two really different ways in: heroes use both.
- The house, its walls, torches, rooms and the growing hoard are now built from the map. Traps on filled-in squares are paid back.
- merlin: the pan gets better the more it is used. Six ranks, from Rusty Great Panaxe to Mythical Panaxe (2400 blows, 40% harder).
- merlin: a bigger start: 100 scrap instead of 70, 3 mushrooms and a golden egg.
- The bot now plays its nights in different houses, some of them dug by chance.

### The paper doll: 0.9.0
- merlin: an inventory like a paper doll, with slots, rarity colours and set bonuses. Only the panaxe and the throwing rock stay fixed.
  Eight places, 30 things to wear, six rarities, six sets with bonuses at 2 and 3 pieces. The bag shows what gets better or worse
  before he changes. Spare things melt for scrap between nights. Key I, also in the middle of a raid.
- merlin: bone armour, earned by raising 5 of every kind of undead. Minions now have six kinds, after whoever the bones belonged to.
  Five pieces; worn together, minions hit harder, cost fewer bones, and two more may stand.
- merlin: bone spikes and a bone shooter. They cost scrap and bones. Nineteen traps, fifteen recipes.
- Cheaper upgrades pay back only what was paid for them, so nobody gets rich by swapping gloves.
- merlin chose the voices of Henrietta (bf_emma) and the King (bm_george). Nilbog should be rougher, like a dwarf, and foolish:
  five new samples, Kokoro with a growl and a wobble added by our own script.
- Two whole games by the bot showed that the Mythical Panaxe (2400 blows) could not be reached: now 900. The bone armour came in
  the last night: a fallen minion can now be raised again. Later nights are tougher, because good gear made them easy.
- Volunteers come from night 6 on instead of only in the last, so that the bone armour can be had before the King.
- merlin likes Nilbog voice 8 (bm_lewis, with the growl); three smoother versions, 8A to 8C. Chosen: 8C.

### Real blows, and a voice: 0.10.0
- merlin: enemy attacks too slow, and every swing should be a proper sequence. New: each blow is drawn back, lands and ends, with hips,
  back and both hands following the weapon. Every kind of hero has his own sequence; they step into it, and miss whoever steps away.
  Light taps no longer stop a blow that is on its way; the heavy one does. Heroes now really swing at minions and cousins.
- merlin: Nilbog's arms were wrong. True: one of the pan blows swung his empty hand, and standing still the pan floated. Fixed.
- merlin: wall traps did not work. True: the mouse only found a wall when it pointed at one height. Now it follows the line from the
  camera to the earth. Tested with real clicks, which the old tests did not do.
- merlin: the night pages read aloud. 27 pages, eight voices, made on our own computer with Kokoro.
- merlin: no healing by itself. Nilbog heals only once the fungus farm is dug: slowly while nobody is near, fast beside healing spores.
- merlin: long reach. A spear gun that goes through everybody in a row, and a dart pipe with poison.
- merlin: trap menders. Hired with golden eggs; they repair by themselves.
- merlin: no beard. The red one is now a thing to find and wear.
- merlin: cousins may not have the panaxe, have health, and can die. A club, a fork and a hammer; beside the spores they get up again.
- merlin: the version on the title, and remarks when nobody presses anything.
- merlin: a guide with everything in it. `guide/index.html`, made from the game's own data. Writing it turned up several wrong texts.

### Everybody else: 0.11.0
- merlin: damage in colours with small icons, and who resists what. Plain has none; poison, fire, ice and spirit do. Numbers on every hit, "no use" when it does nothing, and the icon on the trap's button.
- merlin: sorcerers, rangers with bows and crossbows, bombers, axe and knife throwers, summoners, necromancers, druids, golems, elementals, wolves, bears, ghosts. What is called up goes when its caller goes. Creatures do not want the hoard, they want Nilbog.
- A bomb hurts everybody in its ring, and a bomber set alight goes off among his friends.
- merlin: dwarves drop the red beard now. Spiders as helpers, in bobble hats. An icebox on the wall, because nothing did ice damage.
- merlin: an animated goose, and music that is heavier: a riff through a broken amplifier over a techno beat, still made from arithmetic.
- merlin chose kobolds for the looting party, and wants a grub that turns fallen heroes into bones, a forge, false hoards and mimics: next.

### Goblin industry: 0.12.0
- merlin: a forge that melts and makes armour, and three things of one rarity become one of the next. It also improves what he wears (three times) and the panaxe, for scrap and bones.
- merlin: a grub that drags fallen heroes to a nest, which turns them into bones.
- merlin: kobolds, lower than goblins, go out for loot while the raid is on. Four places to go, each with its own danger.
- merlin: false hoards (a painted plank; every hero falls for each one once) and mimics, in which a hired cousin hides and jumps out.
- merlin: make your own Nilbog: skin, eyes, look, ears, nose, scars, teeth. Cousins got faces of their own.
- merlin: a clean screen for levels and stats, on C. Henrietta's possession moved to V.
- merlin: ghosts leave things behind, and bombs really explode: flash, fire, smoke, stones and soot.
- merlin, for later: the whole story as a page that reads itself aloud; a camera that turns; wider halls and a doorway of three squares; a cleaner trap bar; fewer, clearer resources and metals beyond scrap; and a first mission that tells how Nilbog and Henrietta came to live here.
- merlin asked what was on his chin: his own teeth, half a head too low, and tusks on his neck. Put where a mouth is.
- Checked by machine only. Not yet played by a person.

### Room to swing a pan: 0.13.0
- merlin: a cleaner trap bar. Every trap he has is there as a picture, in five groups: Hold, Hurt, Shoot, Shove & scare, Brew. Keys 1 to 5 take a group, the same key again the next of its kind. Point at one and it says what it does.
- merlin: the camera turns. Q and E, the middle mouse button, or the right stick.
- merlin: wider halls and a doorway of three squares. The spade digs three wide, or one when asked. The three ready-made houses and the ones dug by chance are redrawn.
- merlin: no teeth. They are out of the model, and out of the puddle.
- Found on the way: in a wide hall the other side of the same hall counted as another way in. It no longer does.
- Decided with merlin for later: five resources with one job each, and three metals from the forge (iron, steel, moonsilver).
- Checked by machine only. Not yet played by a person.

### One job each: 0.14.0
- Agreed with merlin: every resource has an icon and one job. Scrap buys traps. Iron, steel and moonsilver make gear. Bones raise minions and make bone traps, which cost no scrap any more. Mushrooms are for healing spores and Sprouts. Golden eggs hire helpers.
- The forge melts scrap into iron, iron into steel (workshop level 2) and steel into moonsilver (level 3). Melted gear becomes metal, not scrap.
- merlin: panaxe and rocks must feel better with each rank. Five ranks each, by use or in the forge, and every one does something new: further, longer, dazing, healing, a wave of spirit; knocking back, going through, dazing, burning, bursting.
- merlin: healing spores he can lay himself, in the Brew group.
- merlin: harder, and losing has to hurt. Heroes are tougher, more so every night. A lost night costs scrap, half the eggs and the best thing in the bag, which comes back with the next win. Every piece of the hoard that leaves the house costs scrap too.
- merlin: rooms grow faster. Two digs after every night won, any room, and a third for two golden eggs.
- merlin: a small map that turns with the camera (M), a troll for hire, and Hex is now called Magic.
- merlin: pointing at a trap says what its kind of harm does. Soup is fire now, and the bone shooter is spirit.
- merlin: main menu on the pause screen and between nights, and Clear on the map table.
- Checked by machine only. Not yet played by a person.

### Steel, Cloth and Hide: 0.15.0
- merlin asked for bots that test the balance. Three now play whole games: good, average and clumsy (`tools/balance.py`, `tests/balance.gd`). Plain script, no AI. The report says who loses where, what does the work, and which traps nobody needs.
- What they found: traps did only 6% of the harm for two of the three, and every chain paid scrap without end. Traps are stronger now, the pan weaker and slower to rank up, a chain pays three times per hero at most, and heroes get tougher faster the later it gets. With more than 14 traps standing the next one costs more, the second night has two guests fewer, and a won night pays a little more: a clumsy player hangs on, a good one is not bored.
- Agreed with merlin: everybody is made of Steel (ice cracks it), Cloth (poison soaks in) or Hide (burns). A badge beside the bar says which, and what hurts most. Two new ice traps: a frozen puddle and a snowman with a grudge.
- merlin: the map table has more room, a front door that goes into any side, three or five wide, and a wider spade.
- merlin: his things and his levels lie side by side, with what the gear adds to every number.
- merlin: his arms were wrong. He holds the panaxe with both hands now.
- merlin: Henrietta is alive: she looks about, tilts her head, pecks, settles on her eggs, watches intruders and flaps when they are close. And merlin found her too white: she is sapphire blue now.
- merlin: thirteen skins, nine eyes, five heads and five builds.
- merlin: false hoards have hit points, draw more heroes the more there are, and can be broken. Ants bring home the gear he leaves lying.
- merlin: a controls page on the title and the pause screen.
- Checked by machine only. Not yet played by a person.

### The four of whom there are songs: 0.16.0
- merlin: all four epic heroes, and nobody knows when. From the third night on one of them may turn up, and all four come before one comes again.
- The Holy Knight mends everybody near him. The Eldritch Knight blinks past a trap, then has to wait. The Spellthief cannot be seen until something hits her, and is after the golden eggs. The Beast Warden brings a bear called Bernard.
- Each leaves something legendary that nobody else has and the forge cannot make: a sun shield, rune gloves, the ring of nobody at all, antlers.
- merlin: a name over the bars of everybody who has one.
- merlin: one could not see where the front door is. Now there is a gate with lamps, moonlight, a sign and arrows on the floor.
- merlin: Henrietta gets off her nest and walks about the hoard room. When somebody comes near she runs back.
- merlin: his arms fold into his body. Measured: up to 11 cm deep, because the grip was further away than his arm is long. Now he holds the pan at his chest, the left hand slides to where it can reach, and elbows go round the belly. A check keeps it so.
- Checked by machine only. Not yet played by a person.

### His portrait, and a gate before every release: 0.16.1
- merlin: a portrait beside his health bar, in the style of the old role-playing games. His own face and what he wears, turned into brush strokes by a shader; it is painted anew when he changes. It reddens when he is hurt and goes grey when he is out cold.
- merlin: check the data and the code before every release. `tests/release.sh` runs the lot: every name in the data leads somewhere, no forgotten code, nothing private, the jam's limits, all rules, and nine nights played. Twelve faults were planted to prove that it finds them.
- Read through by Claude Code as well. Small find: a Spellthief with a mushroom in her pocket lost it when she took eggs; now it falls out and is yours again.
- A check of Henrietta's walk failed now and then. She was right to stay at home, somebody was in the house; the check now empties it first.
- Checked by machine only. Not yet played by a person.

### Everybody takes up room, and falling hurts: 0.17.0
- merlin: nobody stands inside anybody else. Heroes, cousins, minions, menders and kobolds push each other aside, slower than they walk, so a full hall never locks. Ants still go where they like.
- merlin: the dash is a roll now, knees to his nose, and goes right through a crowd. Walking through one is slow. Greased boxers, stolen from wizards, make him slippery.
- merlin: heroes look where they walk. Who sees a trap may step round it, if there is room: one rookie in eight, one veteran in two, and each thinks about each trap only once. Nobody sees a hidden one.
- merlin: epic heroes roll past one trap, once. The Eldritch Knight keeps his blink.
- merlin: falling has a price. The first time 5 seconds, each further time 3 more; he gets up with half his health; a tenth of his scrap falls out and is anybody's. From the third time on a hero takes a piece of what he wears. Beat that hero and it comes back. Until now falling healed him completely, which was simply wrong.
- merlin: why can he not die? Because Henrietta is near. Golden light goes from her nest to him. While somebody carries her off he lies there twice as long.
- merlin: a minus beside every plus on the level screen, until the next night starts, and Henrietta explains it the first time.
- merlin: a Sprout can be picked up and put down elsewhere for nothing, and a ring shows how far it reaches.
- Checked by machine only. Not yet played by a person.

### The polish round: 0.18.0
- merlin: polish what is there before building more. Nearly everything here answers a note from merlin's play test of 0.16.1.
- merlin: making a goblin no longer moves the screen: lists, fifty skins, markings, hair, eight goblins to start from. The frog-green one is the standard Nilbog.
- merlin: Draw Your House has three steps, and whatever one points at says what it is for. The ready-made houses are bigger: 35 steps or more to the hoard. Each comes with a gift, and a harder house pays better.
- merlin: the cave has low mist, old bones in the walls, glowing gems, and rats that run from Nilbog. Moonlight falls in at the front door, with shadows walking by outside.
- merlin: the pan changes with every point, and the next rank is made by the player, heavy or light. Rocks change with their points. Magic puts an aura round him.
- merlin: he carries the pan properly, and throws his whole body into a blow.
- merlin: C holds everything about him: levels and stats, a tree of skills, his things, his helpers. Stats and skills can be reset for free by day.
- merlin: the forge is one page: what goes in, an arrow, what comes out.
- merlin: small pictures with their keys along the left side. One volume slider for everything. Three raid songs: slow, middling, fast.
- merlin: wall traps go beside what hangs there already, and a click no longer opens the neighbour.
- merlin: hiding in the sack is gone. Rocks were always the better idea.
- merlin: the first nights are gentler: weaker heroes for three nights, 130 scrap instead of 100, half as long again before the first raid.
- merlin: the king does not knock. His night begins with a keg: the door flies in, the hall behind it gets wider, and every trap close to it is ruined.
- merlin: story pages say who speaks. New names: King Osbert the Nearly Solvent, the Royal Heartbreakers, the Map of Certain Profit, and others.
- merlin: snowmen and spoons turn to whom they throw at.
- Fixed: after the house had been redrawn, calling Henrietta's magic a second time stopped the game. Found by the release check; 0.17.0 has it too.
- merlin: a page for play tests (F10): any night, full pockets, whoever one wants to meet. It has a save of its own.
- Checked by machine only. Not yet played by a person.

### One place for everything: 0.18.1
- merlin: the pan moved by itself on the title. While he breathed, it snapped to and fro between two angles. It lies still now, and a test watches it.
- merlin: the title is a small film: five slow shots through the house that fade into each other. The menu is one column on the left.
- merlin: between two nights there is one page. Digging, Nilbog, the pan, helpers, the forge, the looting party and the map each have their own place, and the way on is always the big button at the bottom right.
- merlin: things with a name on them fall only from whoever they belong to. Brannick's helmet comes from Brannick.
- merlin: the fungus farm grows its healing spores only outside its own door. They never run out, and heal twice as fast as the ones he lays.
- Tested by merlin: play test of 0.18.0 found the faults mended in 0.18.2.

### More from the play test: 0.18.2
- merlin: one click on a wall hung trap after trap. Now one click is one thing on the wall. A test holds the button down and counts.
- merlin: Nilbog walked straight through heroes. Now they stand in his way: he gets round them, or through with a roll or greased boxers.
- merlin: the king's powder takes the door and the traps behind it, and leaves the walls alone.
- merlin: rogues who are veterans, or have a name, sometimes put a trap in their bag instead of unhooking it. Beat them and its worth falls out.
- merlin: light falls through the front door into a dusty room.
- merlin: on the title the camera also walks through the house, and Nilbog always shows his good side.
- merlin: story pages are tidier: names on the left, what the night brought in a row of its own.

### Something new every two points: 0.18.3
- merlin: every two points in a skill bring something new, at 1, 3, 5, 7 and 9. New ones: a blow that goes on into the next hero, getting up again once a night, a harder first rock, and two rocks at once.
- merlin: bone minions come with 5 points in Magic.
- merlin: the panaxe looks half melted again, with a sharpened edge, in all six ranks.
- merlin: a better pan or rock hits much harder: the best does about four times what the first does, before it was about twice.
- merlin: the stink cloud bursts out of Nilbog where he stands. It grows with every point of Magic, and a black skull of smoke goes through it for each.
- merlin: Henrietta's golden light is softer.
- merlin: the portrait is bigger and sharper, in a beaten gold frame.

### More from the play test, second helping: 0.18.4
- merlin: up to five cousins instead of three, and they wander about the hall.
- merlin: N plays the next piece of music. In the settings: one after another, repeat this one, or shuffle.
- merlin: the forge says more plainly what to do, and how much metal is missing.
- merlin: the mist on the floor is smoother.
- The list of keys said that Henrietta possessed comes with Magic 8. It is 9, and a test now compares the two.

### The trap round: 0.19.0
- merlin: no more rock, paper, scissors. Ten kinds of damage instead: blunt, piercing, slashing, fire, frost, lightning, acid, poison, evil and good. Every hero has his own strong side (on the shield beside his bar) and weak side.
- merlin: every kind builds up. Each further hit of the same kind makes it likelier that it gets the better of him: frost freezes him solid, lightning jumps to two more, acid eats his armour, and so on.
- merlin: traps on two and four squares: the bread knife, a bath full of eels, a pickle vat, and the church's bell. R turns a long one.
- merlin: nights 1 to 6 are harder, and the first royal knight comes on night 4.
- merlin: the story reads on after Next. The settings can stop it with the page.
- merlin: "How it goes" is three small boxes with the keys drawn as keys.
- merlin: the settings can show the frame rate.
- merlin played it on a real machine: smooth, even with more than twenty knights' parties at once.
- 0.18.4 was not given out by itself: everything in it is in here.
### One point, one rank: 0.19.1
- merlin: a new level stops the game, Henrietta screams at him, and the skills open by themselves. Every point is a new pan, a new kind of rock or a new magic, in lists that scroll. Small icons choose heavy or quick.
- merlin: magic goes into the pan and into the rocks. Whoever reaches fire swings a burning pan.
- merlin: the stink is a heavy fog that stays inside the walls and lingers.
- merlin: one metal instead of three.
- merlin: Henrietta does not fly about and fight any more. At the last rank of magic she sits on her nest and looks, and whoever comes near wishes he had not.
- merlin: every room has one duty, and something new at every second level.
- merlin: hard hats for everybody who works: cousins, menders, kobolds, grubs, ants, Sprouts, spiders and the troll.
- merlin: his hands hold the pan. Before, the pole went through his wrist.
- merlin: Sprouts can learn to walk: boots, for golden eggs. Three kobolds or more bring something big home.
- merlin: a name over every head: red for simple ones, then orange, violet, and gold for the best.
- merlin: helpers can be hired at all times. Whoever is hired at night starts at once.
- merlin: the settings have screen shake: none, low, medium or high.
- merlin: points to spend are not to be missed: a golden star flashes beside the C.
- merlin: the first night was too hard. Nights 1 to 3 are easier, 4 to 6 step up, 7 to 9 are harder than before. Eight bots at a time played the whole game to find the numbers.
- merlin: no game pad any more.
- merlin: on the title he stands still, and nobody pushes him about.
- merlin: the page for play testing can take all help away, start the same night again without it, and end the test.
- A wave from the best pan that killed somebody did not put him into a rage. Now it does.

### Finders Keepers: 0.19.2
- merlin asked for the first mission, as laid out in `DESIGN.md`: Henrietta was lost, he found her, he will not give her back.
- Done: six places on one road, before night 1. He finds a boot, a spoon, a teapot, a hen, the boxers and the pan, and learns to walk,
  roll, hit, throw and lay traps on the way. Fifty spoken lines. Esc skips it, and the second time the game asks. New models by script:
  cart, basket, cottage, fence, tree, bridge, board and some lost things. At the end of the game she is asked where she wants to be.
- merlin: all help text stands in one dark box at the lower right, which can be moved.
- merlin: only the first level stops the game. Henrietta fills the screen, and every point has to be spent. Experience has a bar under his hit points.
- merlin: dust behind the pan, thicker stink, trap upgrades that say what they do in numbers, "Dirty dishes" for porridge and forks.
- Found by the new test: whoever laid both traps at once hung the story. Fixed.
- Twice the release check held this version back: one of the bot's games never came to an end. 84 more games on three machines and a whole new release check did not show it again, so the cause is not known. The bot now writes down where she is every minute, and a game that hangs is stopped and says in which line.
  runs as fast as 0.19.1; the limit was too short for three tries at a long night, and is now seven minutes.
- Checked by machine: the whole mission from the first boot to the king's map. Not checked: play by a person.

## 2027-01-02
### Everybody has a voice: 0.19.3
- merlin: more talk between Henrietta and Nilbog, and a voice for every line. 22 new chats. 589 different lines, recorded on our own machine (Kokoro, local), by
  `tools/narrate.py`; nobody's real voice was copied.
- merlin: more metal and slow songs: two more, made by `tools/sounds.py`.
- merlin: more designs for gear and enemies: fifteen things to wear, ten models of rocks, 26 more outfits for the heroes.
- merlin: undo for spent points, a pan that keeps its abilities, descriptions that say what a rank does. The left hand holds the rock, on the paper doll too. Beef is Beefy.
- merlin: kobolds can be sent one at a time, each to another place. Three together bring something big, six two of it.
- merlin asked what "! SAW IT !" means: it now says "WALKS ROUND THE TRAP", and Henrietta explains it once.
- Bone fighters get stronger with every point of Magic after the fifth.

### The Bent Copper, and everybody in it: 0.20.0
- merlin: races for both sides, and the heroes meet in a tavern first, as in a pen and paper campaign. Dwarves, elves and halflings, each with a body, a way of
  fighting and lines of their own; fixed pairs at first, any mix from night 5. On Nilbog's side: goblins, hobgoblins who fight, gremlins who mend.
- merlin: one trap for each kind of damage, no more long arrows, a saw blade instead; any two or three traps can become one. Workshop and magic make all traps better, and it shows.
- merlin: no more Sprouts. Cousins fight, mend or heal, and come back after a fall. A hatchery for spiders. Some powers ask for a stat.
- merlin: one kind of magic for each bone fighter, and with luck a bone golem.
- merlin: rooms from heroes: library (wizards), healing room (clerics), armory (knights), alchemy room with bombs and powder kegs (bombers and the like).
- merlin: he keeps what heroes lose, and Henrietta writes it in her book. Names for his own gear.
- merlin: more detail in everything: floors that remember, bones in the walls, cloth, coats for beasts, rings of runes, blood, boot prints, rooms that become homes, a house map in ink.
- merlin: a review of mechanics and balance: BALANCE.md. Bots played whole games on two computers of ours; every trap was measured on its own (`tests/yard.gd`).
  Later nights hurry; Rock got stronger; whoever robs him has a headache the next time.
- Two rounds of code review by Claude Code: seventeen faults found and fixed. The bots found more, such as bone fighters raised outside the world.

### A third of the size: 0.20.1
- 431 pictures of the timeline page had slipped into the game file since 0.19.1. They are out: the Windows build is 176 MB, no longer 591.
- Murphy, the playtest bot, skips the first mission when she is watched; before, she stood on the road forever.

### Help for whoever loses: 0.20.2
- Heroes who robbed him are 10% weaker for each loss, at most 50%, and stay so until he wins, also when he carries on poorer. A clumsy bot now wins 5 to 8 nights in houses where she won 1 to 3.
- A fair comparison of the three paths in the same houses. An earlier one was wrong, and BALANCE.md says so.
- Cousins go along a wall, not through its corner.

### The house is the choice: 0.20.3
- merlin: the player chooses how hard it is by choosing the house. A word stands beside the skulls (Easy, Normal, Hard, Brutal) and beside the three ready-made houses,
  and four buttons dig a fresh house that is just so hard.
- merlin: bone fighters stay at 5 points of Magic.
