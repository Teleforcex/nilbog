# Handoff notes (keep short; replace old entries)

## Now
0.20.0: one trap for each kind of damage, any three in one (`kinds()`, `can_join()`), dressed by workshop and magic (`Trap.dress()`, `look_after()`); cousins with jobs (`give_job()`), the hatchery (`_hatch()`, `_brood()`);
powers that need a stat (`Powers.needs()`, `tuning.power_stat`), bone fighters with one kind of magic each and the bone golem; races (`data/races.json`, `of_race()`) and the tavern (`scripts/tavern.gd`, `data/tavern.json`);
names for gear; Henrietta's book (`data/book.json`, `_write_down()`); four rooms won from heroes (`"won"` in `data/rooms.json`, `to_win()`, `is_won()`, `rebuild()`; they stand in `Plan.SPARES`, old saves get theirs in `_spare_places()`), bombs (`_bang()`) and the powder keg (`"room"` in `data/traps.json`);
a guard against nights without an end (`_enough()`); the floor (`Cave._tracks()`, `shaders/cave.gdshader`), the wall behind the big pages (`scripts/backdrop.gd`), coats of beasts (`Beast.COATS`).
How hard it gets: `tougher_each_night`, `tougher_faster`, `quicker_each_night`, `closer_each_night` in `data/tuning.json`. Measure with whole campaigns (`tests/campaign.gd`), never with a cold start in the middle; `BALANCE.md` has the last numbers.
0.20.1: `build/`, `media/` and `guide/` stay out of the export (`exclude_filter`, and a `.gdignore` in each, by hand in `build/`): a copy of the timeline page had added 415 MB. Murphy skips the first mission (`new_game()`).
merlin playtests the Windows build; no person has played it to the end yet.
Before each commit of a worked day: `python3 tools/progress.py "Title" "What changed."` (pictures and timeline).
New features stop around January 14.

Icons of gear: `tests/icons.gd -- textures/gear` (with xvfb-run), again after any change to a model.
Voices: Henrietta = bf_emma, King = bm_george; Nilbog = 8C (bm_lewis, treated in `tools/narrate.py`).

## Next
1. merlin plays 0.20.0 and answers the open questions: a choice of how hard it is, and whether bone minions wait for the Library.
2. Races for Nilbog's own side.
3. From about January 14: no new things. Balance, faults, trailer, page on itch.io (about January 21). Last day: January 28, 11:59 PM Central.

## How it grew (older versions, newest first)
0.19.3 on `main`: voices for every line (`spoken()` in `tools/narrate.py`, `Sound.said()`), gear as `"hat"` or `"as"`+`"dye"` in `data/gear.json`, outfits (`Figure.MORE`), Undo (`built()`, `build_back()`), one kobold per place (`send()`, `going()`).
0.19.2 on `main`: the first mission (`scripts/road.gd`, `scripts/passer.gd`, lines in `data/road.json`, test `tests/road.gd`), the box with all help text (`scripts/infobox.gd`), the first level (`scripts/bawk.gd`).
0.19.1, the polish round: the goblin maker (`scripts/puddle.gd`, `data/face.json`, `data/looks.json`, `shaders/markings.gdshader`), Draw Your House (`scripts/mapper.gd`, gifts and skulls in `scripts/plan.gd`, `hidden` maps are for tests and the title), the cave (`scripts/cave.gd`, `scripts/rat.gd`, `tools/den.py`), who speaks (`data/speakers.json`),
the pan by points and by hand (`open_pan()`, `run.pan_ways`, `rank_of()`), the aura (`Figure.aura()`), blows with his whole body (`"body"` in `data/attacks.json`, `Figure._weigh_in()`), four pages under C (`pages()`, `scripts/sheet.gd`, `scripts/bag.gd`), the forge on one page (`scripts/anvil.gd`; the rules stay in `forge.gd`), hotkeys on the left (`scripts/hotkeys.gd`),
the king's keg (`_light_keg()`, `_breach()`, `House.blow_door()`), three raid songs (`Sound.NIGHTS`), and the play test page (`scripts/tester.gd`, F10, the word is in the file, own save). The sack is gone.
0.17.0 on `main`: bodies (`scripts/crowd.gd`, `_jostle()` in main.gd), the roll (`Figure.tumble`, `Limbs.tuck`), heroes who look where they walk (`_look_out()`, `Hero.beware`, `House.path_round`), epic `"rolls"`, falling (`_fell()`, `_strip()`, `_scavenge()`, `_thread()`), taking points back (`bank()`, `take_back()`), Sprouts that move. The rules tests switch `tuning.wary` off, except where that is the question.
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

## Done
- January 1: repo, ruling, desk game (0.1, 0.2, dropped), tower defence night 1 (0.3), all nine nights (0.4), browser build, Murphy.

## Problems and decisions
- The design is merlin's (DESIGN.md). Claude Code owns story, design and code from there; merlin plays and decides.
- Numbers and words live in `data/`. Tests: `bash tests/all.sh`. Pictures: `tests/shots.gd`.
- Nothing may block the way of the heroes: traps never stand in it as walls.
- A save has a `format` number (main.gd). Raise it when an older save no longer fits.
- Meshes and materials from `Shapes.part` are shared. Never change one; take a new one.
- Murphy's campaign is tested in four parts side by side. A part that starts later gets typical skills, rooms and scrap.
