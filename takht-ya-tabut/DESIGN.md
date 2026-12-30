# Takht ya Tabut (Throne or Coffin): design doc

The working title is the old saying of Mughal princes: *takht ya tabut*, the throne or the coffin.
This is the one design doc. It is updated after every agreed change.

## The game in one paragraph
Hindustan, June 1526. Babur has just broken the Lodis at Panipat and every fort with a gate is its own kingdom.
You are a 24-year-old nobody with one province, two thousand men and a younger brother who thinks he'd do it better.
You conquer, make laws, love, marry, build and scheme your way up. Every province you win has to be given to
somebody, and every man you make powerful enough to hold it is powerful enough to kill you.
When you die, you play on as your heir, among the people who watched you die.

**Like:** Crusader Kings 2, and Takht (our phone game). **Sitting:** about an hour, save at any time.
**Feel:** an all-conquering badass who might die tonight.

## What the owner asked for
- India and the surrounding areas; rich maps and portrait borders; an hour a sitting; reuse what we can from Takht.
- "The engine and the events, is where we win or lose": economy, politics, technology, laws with benefits and costs.
- "Events which make life lessons dreary" is read as *events that make life less dreary*: surprise, comedy, scandal and
  danger, not lectures. **Correct this if it is wrong.**
- Free hand on everything else ("I trust you"). What was chosen is marked **(chosen)** below.

## The core loop: conquest makes the danger
1. **Take land.** Wars are won on the map and in short, tense battles with visible odds.
2. **Land must be held.** You can hold only a few provinces yourself. The rest go to nobles, who raise men for you and get rich.
3. **Rich nobles have wants.** Met, they bleed for you. Ignored, they talk to each other.
4. **Talk becomes plots.** Poison, a knife, a hunting accident, a revolt. You catch it, buy it off, or don't.
5. **Laws shift the ground.** Each law pleases some of the nine factions and angers others.

Stages change what you do: **Rise** (one to four provinces: a vassal with his own sword), **Climb** (five to eleven: a king
whose problem is other kings), **Rule** (twelve or more: an emperor whose problem is his own court).

## Fair death: the promise
- Every risk of death is shown as a percentage before you choose it. The arrow is always a number.
- No plot can kill you without at least **two clues** reaching you first. Better spies make clues sharper, not more frequent.
- The final attempt always gives you a choice, and the clues point at the right one. If your spies found the name, the card shows
  the true risk of each choice. If they didn't, it shows the risk of a blind guess, and the clue is how you beat it.
- When you die, the game shows the trail: who, why, and which clues you had.

## The engines
**Time (chosen):** months tick by in real time, with pause and three speeds. Events stop the clock.

**Economy.** Money is in lakhs of tankas. Land revenue comes twice a year, at the spring and autumn harvests; tolls come
monthly; armies are paid monthly. So you're always rich in April and nervous in September. The monsoon decides the
harvest, and the astrologers' warning comes before it. Each province has farmland, trade, prosperity, control, unrest, a fort and
buildings. Bankers lend, and bankers remember.

**Politics.** Nine factions: Turanis, Iranis, Afghans, Rajputs and Hindustanis among the nobles, then the ulama, the pandits, the
merchants and the peasants. Each has a mood and a share of power, and noble factions draw power from the land their men hold.
Every character has a want, a fear, a secret and a list of reasons for what they think of you, which you can read.

**Laws.** Nine subjects (revenue, land grants, faith, army, justice, trade, women of the house, succession, spies). Every option
shows what it gives, what it costs, and who will hate it. Changing one spends *Iqbal*, your majesty and luck.

**Technology.** Four roads (War, Land, Court, Learning), sixteen advances. Scholars, schools and hired foreigners speed them up.
Each has a price as well as a gift: matchlocks win battles and insult every horseman you have.

**War.** One royal host. Lead it yourself for glory and risk, or send a general and make him a hero. Battles are three rounds of
tactic against tactic, and you choose where you stand. Sieges can be starved, stormed, mined or bought.

**Being feared.** Fast conquest frightens the neighbours. Past a point they form a league and attack together. Land far from your
seat, or more of it than you can govern, slowly slips out of control.

**Romance.** Adult women (21 and over at the start, within twelve years of you) with ambitions of their own. Each wants
something that isn't you, can refuse you, can hold office, command troops or run your spies, and can turn on you. Fade to black.

**Events.** 118 so far. Written as plain text (`data/events_*.txt`) so that adding one is cheap. Cast from living characters, so the same
event reads differently with a different traitor in it. Calm / Normal / Wild sets how often fate interferes.

## The world (chosen)
102 provinces from Samarkand to Ceylon and Persia to Burma, about 40 powers. Real rulers of 1526 at the start; everything after
that is invented by play. Distances and terrain are real. Prices, revenues and army sizes are scaled for play but keep their
proportions: a horseman costs about three times a foot soldier.

Three starts: **Sambhal** (a Turani beg under Babur), **Narwar** (a Rajput thakur under Rana Sanga), **Ghazipur** (an Afghan
amir under the Lohani sultans).

## Honest limits
- 102 provinces is many more than the 40 first proposed. The far lands (Persia, Burma, Tibet, Ceylon) get rulers and armies but
  few events of their own until a later slice. Depth goes to Hindustan first.
- Takht's art is dressed for the 1650s. On screen it reads as Mughal; a historian would notice.
- Portraits don't age. Battles are choices and odds, not 3D.
- The prototype has no character creator yet, only a start, a name and one strength. That comes in slice 2.
- In simulated reigns a careful player's treasury piles up late on. The late game needs grander things to spend on.
- What only a human can judge: whether conquest feels great, whether betrayal hurts, and whether hour two is still fun.

## Prototype: what it must prove
**The question:** do the systems and events together make conquest feel great and death feel fair?
**Fix limit:** three rounds of changes after the owner plays it.
**Fallback if it still isn't fun:** drop the marching armies and the far lands. Keep the court, laws, plots and events, with
northern India only, and settle wars by council decisions. That is a smaller game built on the part most likely to work.

## Slices after approval
1. Prototype (this). 2. Depth: twice the events, Takht's best scenes and items, faction demands, family. 3. The wider world:
Deccan, Bengal, Persia and the firangis with their own events. 4. Art pass, music, tutorial. 5. Release build.

## Technical
Godot 4.8, free. Minimum assumed: any 64-bit laptop from about 2015 with 4 GB of memory and OpenGL 3.3 graphics, at 1280x720 or more.
Mouse and keyboard. The simulation (`sim/`) has no screen code, so tests can play whole reigns without a window.
`tests/run_tests.gd` checks the rules and plays reigns, `tests/monkey.gd` presses random buttons on the real screens, and
`tests/shots.gd` takes pictures of every screen.
