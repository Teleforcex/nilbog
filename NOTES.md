# Handoff notes (keep short; replace old entries)

## Now
0.9.0 on `main`: a paper doll with rarities and sets (`scripts/items.gd`, `scripts/bag.gd`, `data/gear.json`, `rarity.json`, `sets.json`), six kinds of undead and bone armour (`data/undead.json`), nineteen traps; the player draws the house (`scripts/plan.gd`, `scripts/mapper.gd`, `data/maps.json`), the pan has six ranks (`data/pans.json`), seventeen traps (five on walls or throwing), open rooms, wandering heroes, bone minions, a growing hoard, the beard.
merlin playtests the Windows build; no person has played it to the end yet.
Before each commit of a worked day: `python3 tools/progress.py "Title" "What changed."` (pictures and timeline).
merlin said yes to the plan, in this order: resources with coffee and a new screen; seven rooms won from heroes, then bombs; trap upgrades by kind, and the inventory. Bone minions will wait for a stolen spell book and the Library. New features stop around January 14.

Icons of gear: `tests/icons.gd -- textures/gear` (with xvfb-run), again after any change to a model.
Voices: Henrietta = bf_emma, King = bm_george; Nilbog 5 to 9 wait for merlin.

## Next
1. Difficulty: the bot wins every night with the whole hoard. Wait for what merlin finds.
2. merlin plays all nine nights against the clock: 30 minutes or more. Check speed on a real graphics card.
3. Sound: music for the raid and the king, heroes' voices, heavier blows.
4. Loot rarities, things heroes drop to use at once, a use for the scrap that piles up.
5. Trailer, itch.io page, entry (RULES.md). merlin: screenshot of the ruling as `media/2027-01-01/ruling.png`.

## Done
- January 1: repo, ruling, desk game (0.1, 0.2, dropped), tower defence night 1 (0.3), all nine nights (0.4), browser build, Murphy.

## Problems and decisions
- The design is merlin's (DESIGN.md). Claude Code owns story, design and code from there; merlin plays and decides.
- Numbers and words live in `data/`. Tests: `bash tests/all.sh`. Pictures: `tests/shots.gd`.
- Nothing a hero does may block the way: traps and Sprouts never stand in it as walls.
- A save has a `format` number (main.gd). Raise it when an older save no longer fits.
- Meshes and materials from `Shapes.part` are shared. Never change one; take a new one.
- Murphy's campaign is tested in four parts side by side. A part that starts later gets typical skills, rooms and scrap.
