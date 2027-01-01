# Handoff notes (keep short; replace old entries)

## Now
Branch `rpg`: the dark RPG look merlin asked for, built in one trial room (`--room`, or `?room` in the browser).
Status: room, Nilbog, seven heroes, traps, levels and gear done; merlin plays it. Nine nights still pass with the bot.

## Next
1. merlin plays the room: fighting, traps, levels, gear.
2. The nine nights in the new look: halls, dug rooms, ants, Sprouts, king's fight, story cards. Then merge `rpg` to main (0.5).
3. merlin plays all nine nights against the clock: 30 minutes or more. Check speed on a real graphics card.
4. Sound: music for the raid and the king, heroes' voices, heavier blows.
5. Loot rarities, things heroes drop to use at once, a use for the scrap that piles up.
6. Trailer, itch.io page, entry (RULES.md). merlin: screenshot of the ruling as `media/2027-01-01/ruling.png`.

## Done
- January 1: repo, ruling, desk game (0.1, 0.2, dropped), tower defence night 1 (0.3), all nine nights (0.4), browser build, Murphy.

## Problems and decisions
- The design is merlin's (DESIGN.md). Claude Code owns story, design and code from there; merlin plays and decides.
- Numbers and words live in `data/`. Tests: `bash tests/all.sh`. Pictures: `tests/shots.gd`.
- Nothing a hero does may block the way: traps and Sprouts never stand in it as walls.
- A save has a `format` number (main.gd). Raise it when an older save no longer fits.
- Meshes and materials from `Shapes.part` are shared. Never change one; take a new one.
- Murphy's campaign is tested in four parts side by side. A part that starts later gets typical skills, rooms and scrap.
