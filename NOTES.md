# Handoff notes (keep short; replace old entries)

## Now
Task: merlin plays 0.4.0 from night 1 and answers the questions
Status: all nine nights can be played to the ending; no person has played them yet
Files being edited: none

## Next
1. merlin: add the screenshot of the ruling as `media/2027-01-01/ruling.png` (crop out other people's names).
2. Fix what merlin finds. Time a whole game played by a person: it must be 30 minutes or more.
3. Looks and sound: title screen, rooms, music for the king. Then trailer and itch.io page (RULES.md).

## Done
- January 1: repo, ruling, desk game (0.1, 0.2, dropped), tower defence night 1 (0.3), all nine nights (0.4), browser build, Murphy.

## Problems and decisions
- The design is merlin's (DESIGN.md). Claude Code owns story, design and code from there; merlin plays and decides.
- Numbers and words live in `data/`. Tests: `bash tests/all.sh`. Pictures: `tests/shots.gd`.
- Nothing a hero does may block the way: traps and Sprouts never stand in it as walls.
- A save has a `format` number (main.gd). Raise it when an older save no longer fits.
- Meshes and materials from `Shapes.part` are shared. Never change one; take a new one.
- Murphy's campaign is tested in four parts side by side. A part that starts later gets typical skills, rooms and scrap.
