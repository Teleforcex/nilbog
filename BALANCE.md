# Balance: what was measured, and what it says

Measured on January 2, 2027, by bots that play whole games from night 1 (`tests/campaign.gd`), and by a yard where each trap stands alone (`tests/yard.gd`).
A bot is not a person: it does not learn, does not get bored, and never has a clever idea. One game for each row is a hint, not a proof.

## Whole games
Each game on its own path, the same night again after a loss. "L" is a lost night. A game stops after 60 minutes of play or two tries at night 9, so a row that ends on a loss might still have been won.

| Player | Path | Nights |
|---|---|---|
| good | Magic | 1 2 3 4 5 6 7 8 9 |
| good | Pan | 1 2 3 4 5 6 7 8L 8 9 |
| good | Rock | 1 2 3 4L 4 5 6L 6 7 8 9L 9L |
| average | Magic | 1L 1 2L 2 3L 3 4L 4L 4 5 6 7 8L 8 9 |
| average | Pan | 1 2 3 4L 4L 4 5L 5 6 7 8 9 |
| average | Rock | 1 2 3 4 5 6L 6 7 8L 8L 8L 8 9L 9L |
| good, nights get harder faster (0.24) | Magic | 1 2 3 4 5 6 7 8 9 |
| good, 0.24 | Pan | 1 2 3 4L 4 5 6L 6 7 8 9 |
| good, 0.24 | Rock | 1 2 3 4L 4L 4 5L 5 6 7 8L 8 9L |

Then the same again with a stronger Rock (number 6 below) and a weaker Magic (number 7):

| Player | Path | Nights |
|---|---|---|
| good | Magic | 1 2 3 4 5 6 7 8 9 |
| good | Magic | 1 2 3 4 5 6 7 8 9 |
| good | Pan | 1 2 3 4 5 6 7 8 9L 9 |
| good | Rock | 1 2 3 4 5 6 7 8 9 |
| good | Rock | 1 2 3 4L 4 5L 5 6L 6L 6 7 8 9 |
| good | Rock | 1 2 3 4 5 6L 6 7L 7L 7L 7 8 9L |
| average | Magic | 1 2L 2 3L 3 4L 4L 4L 4 5L 5L 5L 5 6L 6L 6 7L 7L 7L |
| average | Rock | 1 2 3 4 5 6 7L 7L 7 8 9 |
| average | Rock | 1 2 3 4L 4L 4 5L 5L 5 6L 6L 6 7L 7L 7L |

## Each trap alone
Harm for every 100 scrap, four minutes of heroes, nobody else helping.

| Trap | Harm | Trap | Harm |
|---|---|---|---|
| icicles | 0.95 | feathers | 0.50 |
| spikes | 0.81 | eels | 0.48 |
| goose | 0.77 | bell | 0.45 |
| boneshooter | 0.72 | saw | 0.36 |
| keg | 0.70 | marbles | 0.15 |
| shrooms | 0.64 | mimic | 0.14 |
| pickle | 0.60 | glue | 0.11 |
| chili | 0.55 | floor | 0.07 |
| | | falsehoard | 0.01 |

The last five hold, trip or fool heroes; harm is not their job. The saw looks weak here because heroes come one by one; in whole games it does about a quarter of all harm.

## What was changed
1. Nights get harder faster (`tougher_faster` 0.18), and later nights hurry (`quicker_each_night`, `closer_each_night` 0.05).
2. The saw loses some edge with each hero it passes. It did 42 to 45% of all harm for Rock and Magic.
3. Icicles, eels, the bell and the mimic do more, or cost less.
4. The pan bruises: for six seconds traps bite harder where it hit. A curse makes harm 1.5 times as big, no longer twice.
5. Each loss in a row leaves the next heroes 8% weaker, at most 32%.
6. Rocks gain 20% harm a point, no longer 10%, and traps reset 6.5% sooner a point, no longer 5%. Before, Rock won night 9 in none of three games; after, in three of the four that reached it.
7. Magic's trap bonus was tried at 3.5% a point and **put back to 5%**. Good players still lost nothing, and the average one lost 13 nights instead of 6 and did not finish. The stronger Rock was measured beside the weaker Magic, but neither changes the other's numbers.

## What is still wrong
1. **Magic is the strongest path for a good player**: four games, no night lost, even at 0.24. Cutting its traps did not help; the next thing to look at is the cloud with Dread and the curse.
2. Magic is the hardest path early on for an average player: several losses in the first four nights.
3. Results swing a lot. With the stronger Rock one average game finished, and another was still at night 7 when time ran out.
4. Night 4 is the first wall for most players; nights 6 to 9 each stop somebody.
5. Won nights mostly end with the whole hoard untouched: a night is won outright or lost outright, with little between.
6. Late in the game there is more scrap than there is to buy.
7. No person has played it from start to end. That counts for more than all of this.
