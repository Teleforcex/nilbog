# Handoff notes (keep short; replace old entries)

## Now
0.16.1 on `main`: his portrait (`scripts/portrait.gd`, `shaders/painted.gdshader`) and `bash tests/release.sh`: nothing goes out unless it says MAY GO. 0.16.0: epic heroes (`"epic"` in `data/heroes.json`, `_invite()` and `_epics()` in main.gd, `unseen()` and `blink()` in hero.gd), their gear (`"epic"` in `data/gear.json`),
names (`Hero._name`), the gate (`House._gateway()`), Henrietta's walks (`House._stroll()`).
0.15.0 on `main`: balance bots (`tools/balance.py run`, skills in `scripts/murphy.gd`, ledger in `Hero.note()`), `data/made.json` (Steel, Cloth, Hide, Dead; `dressed()`), the front door
(`Plan.put_door()`, `House.way_out`), `scripts/him.gd` (left half of the two pages about him), `scripts/hen.gd`, false gold (`Trap.hp`, `Hero.smash()`, `_rumour()`), gear carried by ants.
0.14.0 on `main`: one price per thing (`price()`, `pay()`, `wealth()`), metals and ranks (`scripts/forge.gd`, `data/pans.json`, `data/rocks.json`, `rank_gives()`),
laid spores (`scripts/spore.gd`, `patches`), losing (`_robbed()`), digs (`digs_left()`), the small map (`scripts/chart.gd`), the troll (`tuning.troll`, `_add_helper()`).
In the code the third path is still called `hex`; only what the player reads says Magic.
0.13.0 on `main`: trap groups (`"group"` in `data/traps.json`, `bar()` and `pick_group()`, `Screen.tools()`, pictures by `tools/trap_icons.py`),
the camera (`turn_by()`, `Shapes.yaw` for whatever faces it), halls and door three wide (`Plan.DOORS`, `Plan.STEP`, `Mapper.wide`).
0.12.0 on `main`: the forge (`scripts/forge.gd`), kobolds and their trips (`scripts/kobold.gd`, `data/trips.json`, `party_back()`), the grub and
the nest (`scripts/grub.gd`), tricks (`"trick"` in `data/traps.json`, `_lure()` and `_tricked()`), his face (`data/face.json`, `Figure.face()`), the C screen (`scripts/sheet.gd`), `_blast()`.
0.11.0 on `main`: kinds of damage (`data/damage.json`, `resist` and `kind` in `data/heroes.json`), eighteen new intruders (`scripts/beast.gd`, `scripts/bomb.gd`, `tools/beasts.py`), cellar spiders, an icebox, a goose that moves, metal techno (`metal()` in `tools/sounds.py`). Before it, 0.10.0: real swings (`scripts/limbs.gd`, `data/attacks.json`), night pages read aloud (`tools/narrate.py`, `voices/`), healing only with the farm, trap menders, spear gun and dart pipe, a guide page (`tools/guide.py`, `guide/index.html`); a paper doll with rarities and sets (`scripts/items.gd`, `scripts/bag.gd`, `data/gear.json`, `rarity.json`, `sets.json`), six kinds of undead and bone armour (`data/undead.json`), nineteen traps; the player draws the house (`scripts/plan.gd`, `scripts/mapper.gd`, `data/maps.json`), the pan has six ranks (`data/pans.json`), seventeen traps (five on walls or throwing), open rooms, wandering heroes, bone minions, a growing hoard, the beard.
merlin playtests the Windows build; no person has played it to the end yet.
Before each commit of a worked day: `python3 tools/progress.py "Title" "What changed."` (pictures and timeline).
merlin said yes to the plan, in this order: resources with coffee and a new screen; seven rooms won from heroes, then bombs; trap upgrades by kind, and the inventory. Bone minions will wait for a stolen spell book and the Library. New features stop around January 14.

Icons of gear: `tests/icons.gd -- textures/gear` (with xvfb-run), again after any change to a model.
Voices: Henrietta = bf_emma, King = bm_george; Nilbog = 8C (bm_lewis, treated in `tools/narrate.py`).

## Next
What merlin asked for and is not built yet, in the order planned (2027-01-01):
1. 0.17, answered by merlin on 2027-01-01:
   - Nobody stands inside anybody else (ants may); they push each other aside slowly, so a full hall never locks.
   - The dash becomes a roll that goes through people. Walking squeezes through slowly. A magic item, Greased boxers, lets him pass freely.
   - A hero who sees a trap may step round it when there is room: rookies rarely, veterans often. Hidden traps are never seen.
   - Level screen: a minus beside every plus, for points spent since it was opened. The first time, it is explained.
   - What falling costs Nilbog: asked on the questions page. Now he gets up fully healed, which is wrong.
   - Epic heroes roll past one trap, once. The Eldritch Knight keeps his blink instead.
2. 0.18, answered the same day:
   - Spider hatchery, an upgrade of the nursery for golden eggs: one every 25 seconds, up to 4, three sizes as they live. Replaces buying spiders. Kobolds stay as they are.
   - Draw house: three clear parts, a rating in skulls, harder houses pay up to 30% more scrap.
   - Gifts: the Old House has a kitchen, the Long Way one cousin, the Ring cheaper traps and upgrades.
   - Bone fighters: one kind of magic each, at random; more health and harder hits too. Each level of Magic gives a small chance of a stronger one, a larger bone golem.
   - Cave: low fog, bones in the walls, rats that run from Nilbog, glowing gems instead of some torches.
   - Names: the player can name his own gear, and the characters and things that carry the story get better names. Agreed: King Osbert the Nearly Solvent (was Aldric the Radiant), the Royal Heartbreakers (the boxers), the Map of Certain Profit. Nilbog, Henrietta and the ranks of the panaxe stay. New names too for the heroes who lead a night. The night pages need to be read aloud again.
   - Heart boxers: a royal set of two. He took one pair off the palace washing line on his first raid, and Henrietta sat in the basket. So he got both, and that is why the King comes on night 9. Told in the first mission.
2. The first mission: Nilbog and Henrietta run through a village they have just robbed, arguing whether it is a good
   neighbourhood. Teaches walking, dashing, hitting and the first trap; ends at the hole that becomes their house.
3. The whole story as a page with voices, that first mission included.
4. Rooms won from heroes, three levels each; bombs as a trap; undead only after a stolen spell book and a library.
5. Trap upgrades by kind, three levels that can be seen.
6. From about January 14: no new things. Balance, all lines spoken, trailer, page on itch.io.

## Done
- January 1: repo, ruling, desk game (0.1, 0.2, dropped), tower defence night 1 (0.3), all nine nights (0.4), browser build, Murphy.

## Problems and decisions
- The design is merlin's (DESIGN.md). Claude Code owns story, design and code from there; merlin plays and decides.
- Numbers and words live in `data/`. Tests: `bash tests/all.sh`. Pictures: `tests/shots.gd`.
- Nothing a hero does may block the way: traps and Sprouts never stand in it as walls.
- A save has a `format` number (main.gd). Raise it when an older save no longer fits.
- Meshes and materials from `Shapes.part` are shared. Never change one; take a new one.
- Murphy's campaign is tested in four parts side by side. A part that starts later gets typical skills, rooms and scrap.
