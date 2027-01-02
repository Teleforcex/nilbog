# Balance: what was measured, and what it says

Measured on January 2, 2027, by bots that play whole games from night 1 (`tests/campaign.gd`), and by a yard where each trap stands alone (`tests/yard.gd`).
A bot is not a person: it does not learn, does not get bored, and never has a clever idea. One game for each row is a hint, not a proof.
A game stops after 60 minutes of play or two tries at night 9. A lost night followed by a higher number: the player chose "Carry on, poorer". "L" is a lost night.

## The three paths, in the same three houses
Good player, numbers of 0.20.1.

| House | Magic | Pan | Rock |
|---|---|---|---|
| 2908: 3 skulls, 20 steps | no loss | no loss | no loss |
| 2902: 4 skulls, 20 steps, two ways | no loss | 4 lost, night 9 not won | 5 lost, night 9 not won |
| 2916: 5 skulls, 20 steps, three ways | 11 lost, got to night 7 | 7 lost, all nine won | 16 lost, got to night 8 |

An earlier comparison on this page was wrong: each path had played houses of its own, and Rock had drawn the short ones.

## Help for whoever loses
The same house, the same player. Before: 8% weaker heroes for each loss, 32% at most. After: 10%, and 50% at most.

| Player | House | Before | After |
|---|---|---|---|
| clumsy, Pan | 2930: 4 skulls | 2 nights won | 5 nights won |
| clumsy, Rock | 2931: 3 skulls | 3 | 6 |
| clumsy, Magic | 2932: 3 skulls | 1 | 8 |
| average, Rock | 2920: 3 skulls | 7, up to night 7 | all nine |
| average, Magic | 2916: 5 skulls | 6, up to night 6 | 8, up to night 8 |
| average, Pan | 2934: 4 skulls | 8, up to night 8 | 8, up to night 8 |
| clumsy, Pan, Rock, Magic | 2921: 2 skulls | not played | 8, 7, 8 |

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
5. Rocks gain 20% harm a point, no longer 10%, and traps reset 6.5% sooner a point, no longer 5%.
6. Each loss leaves the next heroes 10% weaker, at most 50%, until he wins. Before 0.20.2, "Carry on, poorer" cured them, and one player lost 14 nights in a row.
Tried and not kept: a smaller trap bonus for Magic (3.5% a point), a weaker curse (1.2). Neither changed anything that could be told from luck.

## What it says
1. **The house matters more than the path**, and the skulls are right about it: 2 skulls are easy for everybody, 5 are hard for everybody.
2. No path is best everywhere. Magic does best with 3 and 4 skulls, Pan with 5. Rock comes last in both hard houses.
3. A good player with Magic or Pan hardly ever loses in a 3 skull house; with Rock a few nights. Whoever wants it harder draws a harder house; since 0.20.3 the page says Easy, Normal, Hard or Brutal.
4. Won nights mostly end with nearly the whole hoard: a night is won outright or lost outright, with little between.
5. Late in the game there is more scrap than there is to buy.
6. No person has played it from start to end. That counts for more than all of this.
