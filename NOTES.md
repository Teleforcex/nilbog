# Handoff notes (keep short; replace old entries)

## Now
0.10.0 on `main`: real swings (`scripts/limbs.gd`, `data/attacks.json`), night pages read aloud (`tools/narrate.py`, `voices/`), healing only with the farm, trap menders, spear gun and dart pipe, a guide page (`tools/guide.py`, `guide/index.html`); a paper doll with rarities and sets (`scripts/items.gd`, `scripts/bag.gd`, `data/gear.json`, `rarity.json`, `sets.json`), six kinds of undead and bone armour (`data/undead.json`), nineteen traps; the player draws the house (`scripts/plan.gd`, `scripts/mapper.gd`, `data/maps.json`), the pan has six ranks (`data/pans.json`), seventeen traps (five on walls or throwing), open rooms, wandering heroes, bone minions, a growing hoard, the beard.
merlin playtests the Windows build; no person has played it to the end yet.
Before each commit of a worked day: `python3 tools/progress.py "Title" "What changed."` (pictures and timeline).
merlin said yes to the plan, in this order: resources with coffee and a new screen; seven rooms won from heroes, then bombs; trap upgrades by kind, and the inventory. Bone minions will wait for a stolen spell book and the Library. New features stop around January 14.

Icons of gear: `tests/icons.gd -- textures/gear` (with xvfb-run), again after any change to a model.
Voices: Henrietta = bf_emma, King = bm_george; Nilbog = 8C (bm_lewis, treated in `tools/narrate.py`).

## Next
What merlin asked for and is not built yet, in the order planned (2027-01-01):
1. 0.11: damage types (plain, poison, fire, ice, spirit) with a colour and a small icon each, and who resists what.
   Ghosts need this, so it comes first. Then new intruders: bomb tossers, elves with bows, dwarves with axes (they drop the red beard),
   sorcerers, wizards and druids who summon, wolves, bears, ghosts; wandering creatures that belong to nobody. Different skins of the old ones.
   Spider minions. An animated goose. Music: heavier, metal and techno.
2. 0.12: the player makes his own Nilbog (ears, colour, eyes, scars, nose). He has no beard; the red one is a thing to wear.
   An army party of somebody lower than a goblin, sent out for loot between nights (who: merlin chooses).
3. Resources with one job each, coffee as raid energy, a clearer raid screen with icons.
4. Rooms won from heroes, three levels each; bombs; undead only after a stolen spell book and a library.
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
