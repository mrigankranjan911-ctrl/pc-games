# Takht ya Tabut (Throne or Coffin): design doc

The working title is the old saying of Mughal princes: *takht ya tabut*, the throne or the coffin.
This is the one design doc. It is updated after every agreed change.

## The game in one paragraph
June 1522. You're eighteen, and you own nothing. You knock on the gate of one of five courts, do what the king wants every season,
and climb from the back of the hall to the seal of a diwan. You put your friends in charge of his provinces. When he dies, or before,
you take his throne and fight his heir for the rest of it. Then you spend the rest of your life, and perhaps your children's, trying
to become a Samrat Chakravartin. Every province you win has to be given to somebody, and every man you make powerful enough
to hold it is powerful enough to kill you. When you die, you play on as your heir.

**Like:** Crusader Kings 2, and Takht (our phone game). **Sitting:** about an hour, save at any time.
**Feel:** an all-conquering badass who might die tonight.

## What the owner asked for
- India and the surrounding areas; rich maps and portrait borders; an hour a sitting; reuse what we can from Takht.
- "The engine and the events, is where we win or lose": economy, politics, technology, laws with benefits and costs.
- "Events which make life lessons dreary" is read as *events that make life less dreary*: surprise, comedy, scandal and
  danger, not lectures. **Correct this if it is wrong.**
- 30 December 2026, after the first prototype ("Brilliant, so far"): build it much deeper. Start landless; a diwan's role by 22; fight
  the war and be emperor by 25 or 26; grind painfully towards Samrat Chakravartin. Give religion, caste and culture a flavour. More
  types of event. Make emperorship feel real. Take cues from Civ, CK2, Tropico and other strategy games.
- Windows only for now.
- Free hand on everything else ("I trust you"). What was chosen is marked **(chosen)** below.

## The core loop: conquest makes the danger
1. **Take land.** Wars are won on the map and in short, tense battles with visible odds.
2. **Land must be held.** You can hold only a few provinces yourself. The rest go to nobles, who raise men for you and get rich.
3. **Rich nobles have wants.** Met, they bleed for you. Ignored, they talk to each other.
4. **Talk becomes plots.** Poison, a knife, a hunting accident, a revolt. You catch it, buy it off, or don't.
5. **Laws shift the ground.** Each law pleases some of the nine factions and angers others.

Stages change what you do: **Service** (a servant, then a diwan, with no land), **War for the throne**, then **Rise** (one to four provinces: a vassal with his own sword), **Climb** (five to eleven: a king
whose problem is other kings), **Rule** (twelve or more: an emperor whose problem is his own court).

## The climb (version 0.2)
- **Eight origins**, from a Timurid prince to a shepherd, each with its own skills, birth, community and four faces to pick from. **Five
  courts:** Kabul, Agra, Chittor, Gaur, Hampi. Delhi's Sultan falls at Panipat in April 1526 whatever you do.
- **Each season** the king wants one thing. Doing it earns double credit. Credit brings rank: hopeful, captain of ten, captain of a hundred,
  master of the household, diwan. Trust makes credit come faster.
- **As diwan** you win provinces over one at a time. It makes people whisper. At 70 the king hears it.
- **When the king dies** take the throne, rule through his heir, or leave with one province. With three provinces and a third of them all behind you,
  you can strike first. What backs you is yours; the rest fights you. Win, and you're crowned.
- Measured in simulated lives: diwan at 20 to 24, crowned mostly at 23 to 30. A few never make it.

## Being emperor (version 0.2)
- **Right to rule** (0 to 100): birth, coronation, years, marriages, wonders, your word. It moves unrest everywhere. All reasons are shown.
- **Seven jewels**, from the Buddhist and Jain idea of the wheel-turning king: Wheel (48 provinces under you, all four quarters), Elephant, Horse, Gem,
  Queen, Treasurer, Adviser. Winning all seven makes you Samrat Chakravartin. Heirs keep the jewels. A plain computer player managed it in
  about 1 life in 20, at about fifty.
- **The royal horse** (the old digvijaya): it walks for a year, and each king it reaches lets it pass and pays tribute, or ties it up and fights.
- **Storms:** every few years something comes for a big empire, sized to match it: a league, an invasion through the passes, a governors'
  war, the old king's house, or vassals throwing you off. A letter always comes five months ahead, and you can pay, prepare or strike first.
- **Weight:** graft takes a growing share of revenue, garrisons cost more with size, a full treasury leaks, and good laws add up less and less.
- **Twelve edicts**, as in Tropico: short, strong and with a rest between. **Twelve wonders**, as in Civilization, each needing the right land.
- **The open court**, twice a year: three petitioners, three small judgements. **The council:** dilemmas where each option has an adviser's face on it.

## Faith, caste and culture (version 0.2)
- **Thirteen paths** (mosques and qazis, Sufi houses, Shia, Bhakti singers, Vishnu, Shiva, the goddess, Naths, Nanak's followers, Jains, the Sangha,
  the Cross, the forest shrines), each with its own provinces. Honour a few, leave the rest be, or press them and pay for it.
- **Twelve communities**, each with a standing, a charter to ask for and a rival who minds. Your own community expects things of you.
- **Thirteen court customs**, from the camp of the steppe to war on the rivers. Room for more as the realm grows.
- **The rule for writing it:** people first. No faith is the joke, no faith is the villain, and nobody's pain is. Caste cruelty is shown as cruelty, and
  doing something about it has a price, because it did.

## Love, and what it costs (version 0.3)
- **158 women**, all of Takht's, each an adult with a want, a fear and a secret of her own. They come from Kabul to Kandy, and from abroad. Takht's
  1600s princesses became fictional women of the 1520s. About half of the people who come to court are women.
- **Her story follows her want:** an army, land, gold, a post, learning, fame, peace or faith. There's a scene when she reaches for it, and
  months later a second one about what came of it. What she does with it can help the realm, scandalise it, or both.
- **She isn't waiting for you.** She can propose, compare notes with your other lover, be lured away by another king, be found out, or saddle her horse and go.
- Scenes fade to black. You can court from 18, the day a career starts. Every woman is 21 or over, and no more than 12 years apart from you. Women who arrive late in your life are nearer your age.
- All love together is at most a fifth of the event draw, so it never crowds out the realm.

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

**Events.** 255 so far, in ten or so kinds: service, court, realm, love, letters, petitions, council dilemmas, faith and caste, threats, story. Written as plain text (`data/events_*.txt`) so that adding one is cheap. Cast from living characters, so the same
event reads differently with a different traitor in it. Calm / Normal / Wild sets how often fate interferes.

## The world (chosen)
102 provinces from Samarkand to Ceylon and Persia to Burma, about 40 powers. Real rulers of 1526 at the start; everything after
that is invented by play. Distances and terrain are real. Prices, revenues and army sizes are scaled for play but keep their
proportions: a horseman costs about three times a foot soldier.

The quick starts skip the climb and begin in June 1526 with one province: **Sambhal** (a Turani beg under Babur), **Narwar** (a Rajput thakur under Rana Sanga), **Ghazipur** (an Afghan
amir under the Lohani sultans).

## Honest limits
- 102 provinces is many more than the 40 first proposed. The far lands (Persia, Burma, Tibet, Ceylon) get rulers and armies but
  few events of their own until a later slice. Depth goes to Hindustan first.
- Takht's art is dressed for the 1650s. On screen it reads as Mughal; a historian would notice.
- Portraits don't age. Battles are choices and odds, not 3D.
- Your own face stays the same from eighteen to eighty until the ageing portraits are made (on the ChatGPT list).
- Some scenes stand in for others: there's no picture of the melon at the gate, the royal horse, Panipat or most wonders yet.
- The balance was tuned against a computer player that's competent and dull. A clever human may break it, and that's useful to know.
- What only a human can judge: whether conquest feels great, whether betrayal hurts, and whether hour two is still fun.

## Fix limit and fallback
The first prototype was approved to build on. For the climb and the empire: three rounds of changes after the owner plays 0.2.
**Fallback:** if the climb is a chore, cut it to about ten cards; if the late game drags, cut the jewels from seven to five.

## Slices
1. Prototype: done. 2. The climb, the empire, faith and culture (this, 0.2). 3. The new art, ageing faces, more events for the Deccan, Bengal, Persia
and the coast. 4. Tutorial, music for each stage, controller support if wanted. 5. Release build.

## Technical
Godot 4.8, free. Minimum assumed: any 64-bit laptop from about 2015 with 4 GB of memory and OpenGL 3.3 graphics, at 1280x720 or more.
Mouse and keyboard. The simulation (`sim/`) has no screen code, so tests can play whole reigns without a window.
`tests/run_tests.gd` checks the rules and plays reigns, `tests/monkey.gd` presses random buttons on the real screens, and
`tests/shots.gd` takes pictures of every screen.
