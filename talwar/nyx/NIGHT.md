# The big one for Nyx: everything else the world needs, in one go

**Do all of this in one run (seventeen parts now: 15 to 17 were added at 03:00 on 31 December). Don't stop between parts, and don't wait for Claude or Mrigank to check anything.** Push after each part so nothing's lost, then carry straight on. If something's unclear, choose, note it in `notes.txt`, and keep going. When all seventeen parts are done, go round again from the "If there's time left" list.

- Work on branch `nyx/night`, started from `claude/project-thread-10qd5t`. Put everything in `talwar/nyx/night/`. Don't change other files.
- Read first: `talwar/data/companions.txt`, `kin.txt`, `lords.txt`, `cities.txt`, `villages.txt`, `realms.txt`, `samaj.txt`, `goods.txt`, `events.txt`, `talks.txt`, `people.txt`, `promises.txt`, `talk.txt`. The first line of each says what its columns are.
- UTF-8. Never use `|` inside a sentence. Keep every id exactly as it is.
- Dara's kingdom (Delhi, Agra, Lahore, Kabul, Multan, Srinagar) comes first inside every part. Then everyone else.

## How it should read

- Plain, dry, short, and funny where it can be. One or two sentences a line, under 200 characters.
- **Everyone must sound different.** In batch 2 too many people answered with a wise line that corrects the player. Let some ramble, brag, sulk, change the subject, get it wrong, or say four words. Cover the names: you should still know who's speaking.
- **Everyday detail**: food, feet, weather, money, mothers, animals, bad roads.
- **In love talks, show it by what they do.** Fewer speeches about choice and freedom. No two romances should have the same shape.
- Everyone's an adult, 18 or over in anything romantic. They say yes in their own words, and can say no and mean it. Night scenes stop at the tent flap. No woman exists only to be courted.
- Caste is shown honestly: who has power, who pays for it, who pushes back. Nobody's nature comes from their birth. The joke is never on a faith or a community.
- Real people keep to what's known of them before March 1658. If you aren't sure of a fact, write `unsure` in `notes.txt`.

## Scales

`like` starts at 30 and `love` at 0, both up to 100. Good answers give 3 to 9, bad ones take 2 to 8. Use `needs love 10` for `love1`, 24 for `love2`, 42 for `love3`, 50 for `camp`, and `needs like 40` for `secret`.

Effects, used in several parts, are a comma list: `money N`, `renown N`, `morale N`, `food N`, `men N`, `samaj ID N`, `goods NAME N`, `wait DAYS`, `deed KIND N` where KIND is battle, honour, learning, trade, justice, peace, fame, cruelty or lies. N can be negative.

---

## Part 1. `people.txt`: the other 40 companions and all 42 relatives

`id|traits|past|want|fear|secret|family|ends if|wed`, exactly as in `nyx/BATCH-2.md`. Ten companions are already done, in `talwar/data/people.txt`.
At least a quarter are `no` for `wed`, with the reason in `past`.

## Part 2. `talks_companions.txt`: the other 40 companions

The format in `nyx/BATCH-2.md`. Each needs `stranger`, `road1`, `road2`, `trouble`, `secret`, `quarrel` and `parting`. If `wed` isn't `no`, add `love1`, `love2`, `love3` and `camp`.
- `quarrel` is about the person in their `clashes with` column.
- `parting` only happens to somebody who's been with you five months and doesn't like you much. Write it cooler.

## Part 3. `talks_relatives.txt`: all 42 relatives

Moments: `stranger`, `court1`, `court2` (needs love 20), `family` (what their house wants from the match), `secret` (needs love 40), `answer` (needs love 55: yes, not yet, or no), `married` (needs love 60, a quiet talk after the wedding), `lover` (for someone living with you unmarried: what it's costing them at home).

## Part 4. `promises.txt`: a job for every `quest name` in parts 2 and 3

`name|kind|args|days|what the player promised|how it ends|like|effects`
Kinds: `pay N`, `goods NAME N`, `city`, `village`, `fight N quality` (4 to 14 men, quality 1.0 to 1.8). The 28 in `talwar/data/promises.txt` show how.

## Part 5. `lords.txt`: how all 80 rulers, nobles and zamindars talk

`id|moment|line`. Moments: `hello`, `friend` (likes you), `foe` (dislikes you), `boast`, `gossip` (about another lord, by name), `war` (his realm's at war), `beaten` (you've just beaten him), `mercy` (you let him go), `ransom` (you didn't), `emperor` (you've taken the throne).

## Part 6. `village_stories.txt`: three linked events for each of the 81 villages

Same shape as `events.txt`, but the first line is `@ villageid 1`, then `2` and `3`. Each part comes some weeks after the last, and what the player chose should matter, so end a choice's effects with `path a` or `path b`, and begin a later part with `@ villageid 2 a` or `@ villageid 2 b` where it differs.
Use the village's own people, headman, crop and trouble from `villages.txt`. Three choices each, never one obviously right.

## Part 7. `events.txt`: 120 new road and city events

The format in `talwar/data/events.txt`. Aim for 60 on the road (spread over plains, desert, hills, forest, delta, coast and mountain), 30 in cities (use the land `city`), and 30 in camp (use the land `camp`): quarrels, cooks, deserters, songs, births, illness, thieves, somebody's elephant.
A third should start with a warning of something worse that the player could still prevent.

## Part 8. `rumours.txt`: 200 things people say

`city id or any|line`. A mix of true, useful, false and very funny.

## Part 9. `street.txt`: people in the street

`kind|line`, 25 lines for each kind: `seller`, `porter`, `guard`, `beggar`, `child`, `widow`, `soldier`, `priest`, `mulla`, `singer`, `farmer`, `clerk`, `foreigner`, `drunk`. They're what you overhear as you walk past.

## Part 10. `chat.txt`: 60 more questions to be asked by the fire

The format in `talwar/data/talk.txt`. Four answers each, and each shows a different thing you care about.

## Part 11. `throne.txt`: the road to being emperor

The player starts as nobody. Write, in the `talks.txt` format, with a made-up id for each scene:
- How each of the four princes treats a rising warlord at three heights: useful, dangerous, equal. Twelve scenes.
- Shah Jahan, ill, in Agra fort: three scenes, and he isn't a fool in any of them.
- Jahanara and Roshanara: three scenes each, about politics.
- The coronation: the khutba, the coins, who comes, who doesn't, and what the player's oldest companion says.
- Ruling: 25 petitions brought to the emperor, in the `events.txt` format, each with a real cost whichever way you choose.
- Falling: ten warnings that a throne's slipping, and six ways it can end, one paragraph each.

## Part 12. `siege.txt`: words for sieges

`moment|line`, 12 each: `parley` (the commander on the wall), `insult`, `offer` (surrender terms), `hunger` (inside, after two weeks), `ram`, `breach`, `street`, `yield`, `sack` (what it's like afterwards, without gore), `mercy`.

## Part 13. `customs.txt`: research with sources

Add to batch 2, in the same columns: prices and wages in rupees and dams; how long journeys took between the main cities; arms and armour by region; how a siege was really run; what a village paid and to whom; how a zamindar rose or fell; how a court day went; food by region; festivals from March 1658 to 1661 with dates; what the war of the princes did month by month.
Name a real source for each, or write `unsure`.

## Part 14. Pictures

Same style as batch 1: painted, lamplight, dark hall behind, one person from the waist up, facing us, 960 x 1120 or larger, no words. File name = id.

These lords have none, so an empty shield is shown. The name, age, community and place are in `lords.txt`:
`sinsini mewat katehr bhadawar kahlur kartarpur sial langah rajauri kaul hazara bundela kishangarh bundi nagaur sirohi rohtaszam darbhanga kharagpur bhushana sylhet bishnupur mayurbhanj idar patan virji baglan chandrapur more ghorpade jadhav keladi kolathiri gingee koch manipur`

Then the player as a woman, aged 21 to 30, travelling clothes and a sword: `player_f1` Turani, `player_f2` Rajput, `player_f3` Afghan, `player_f4` Maratha, `player_f5` Bengali, `player_f6` Tamil, `player_f7` Punjabi, `player_f8` Habshi.

Then wide paintings, 1536 x 864, nobody facing us: `siege_ram`, `siege_wall`, `siege_street`, `coronation`, `wedding_hindu`, `wedding_muslim`, `wedding_church`, `camp_night`, `camp_snow`, `street_delhi`, `street_lahore`, `street_kabul`, `street_srinagar`, `village_plains`, `village_desert`, `village_hills`, `harem_garden`, `prison`, `funeral`, `throne_empty`.

If you can't make pictures in the same run, do them last and don't let them hold up the rest.

## Part 15. `origins.txt`: the player's life before the game

The player builds a past by picking one answer at each of eight steps. Every pick gives something and costs something, and people remember it.

`step|id|title|what happened, in two or three sentences to "you"|who can pick it|effects|tag`

Steps, in order, with how many to write:
1. `birth` (16): the house you were born in. Rich, poor, disgraced, runaway, foundling, temple, caravan, ship.
2. `child` (14): what you were like at ten, and who noticed.
3. `teacher` (14): who taught you, and what they wanted for it.
4. `youth` (16): what you did at seventeen that people still talk about.
5. `loss` (12): what was taken from you, and by whom.
6. `road` (12): why you left home, and what you took.
7. `flaw` (14): what's wrong with you. Temper, debt, drink, vanity, a bad leg, can't lie, can't stop lying.
8. `vow` (12): what you've sworn to do. The game will check on it.

- `who can pick it`: `any`, or a comma list of `faith H`, `faith M`, `faith S`, `faith J`, `faith X`, `samaj ID`, `sex m`, `sex f`, `home CITY`, or `after TAG` (only if an earlier pick gave that tag). Make at least a quarter depend on something. At least six at every step must be `any`.
- Effects: the ones listed at the top, and also `skill NAME N` (sword, command, trade, talk, charm, scout; 1 or 2, or -1), `lord ID N`, `realm ID N` (everybody in it), `comp ID N`, `kin ID N`, `give ITEM` (stick, talwar, shamshir, khanda, axe, mace, spear, bow, small, hide, dyed, padded, mail, tattu, marwari), `health N`, `wage N` (percent), `heal N` (percent).
- Fair weight: count a skill point as 3, 100 rupees as 1, 10 standing with a community as 1, a good horse as 4. The good side should come to 5 to 8 and the bad side to 2 to 4. A flaw is the other way round, 2 good and 5 bad.
- `tag` is one short word, such as `deserter`, `widowed`, `foundling`, `debtor`. Use each tag once. Nobody's tag says that their birth made them good or bad.
- `birth` is where caste shows honestly. The same talent should have an easier road from one door than from another, and the game should say so.

## Part 16. `origin_talks.txt`: how people take it

`tag|who|moment|line|what the player can answer / the reply / like / effects|a second answer, same shape`

- `who`: a companion, lord or relative id, `samaj ID`, `realm ID`, or `any`.
- `moment`: `meet` (first time), `later` (they've known you a while), `love` (somebody who loves you), `foe`.
- At least eight for every tag, from people who'd really care. At least two approve and two don't, and never for the reason you'd expect. Somebody should have known your father. Somebody should have the wrong story and like it better.
- For each `vow`, add three `moment` lines: `vow_far`, `vow_near`, `vow_kept`, and one `vow_broken`.

## Part 17. More faces for the player

Same style as part 14, 960 x 1120, plain clothes, no crown, aged 20 to 30, looking straight at us, head the same size and place in every one. Six men and six women who don't look alike for each of: Rajput and Jat; Turani and Irani; Afghan; Maratha and Deccani; Bengali; Tamil and Telugu; Punjabi and Sikh; Bhil and Gond; Habshi; Firangi. File names `face_m_PEOPLE_1.png` and so on, with PEOPLE one of `north turk afghan deccan bengal south punjab forest habshi firangi`. Give a third of them something to remember: a scar, a broken nose, grey at the temple, a gap in the teeth, a birthmark.
For each, add a line to `faces.txt`: `file|sex|people|age|what's memorable`.

---

## If there's time left

1. A second `trouble`, called `trouble2` (needs like 50), for every companion.
2. Pairs: 40 conversations between two companions that the player only overhears, in `pairs.txt`: `id1|id2|line|line|line|line`.
3. 60 more events, weighted to whatever land has fewest.
4. Read everything back once for sameness. Rewrite the 100 flattest lines.
