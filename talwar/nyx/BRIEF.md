# Brief for Nyx: Talwar

Talwar is a Mount & Blade style game set in Hindustan, starting on 1 March 1658. Shah Jahan is ill and his four sons are at war.
Claude writes the code and has written a starter world. You write words, research and pictures that replace or deepen it.

## Where things go

- Work on your own branch, `nyx/batch-1`, started from `claude/project-thread-10qd5t`.
- Put everything in `talwar/nyx/batch-1/`. Don't change other files. Claude checks each batch and moves it into the game.
- Read first: `talwar/data/companions.txt`, `lords.txt`, `kin.txt`, `cities.txt`, `villages.txt`, `samaj.txt`. The first line of each file explains its columns.
- Text files are UTF-8, one item per line, columns split by `|`. Never use `|` inside the text. Keep every id exactly as it is.

## Rules for the writing

- Plain, dry, short. One or two sentences, under 160 characters. The joke is never on someone's faith or community.
- Caste is shown honestly: who has power, who pays for it, and people who push back. Cruelty is shown as cruelty. Nobody's nature comes from their birth.
- Everyone's an adult. Every woman has a want of her own that isn't the player. Romance fades to black.
- Real people keep to what's known of them before March 1658. Invented people get names that fit their place and portrait.

## Batch 1, in this order

### 1. Pictures (Claude can't make these)

Same style as the Takht court portraits: painted, warm lamplight, dark hall behind, one man from the waist up, facing us.
Upright, 960 x 1120 or larger, JPG or PNG, no words in the picture. File name = the id below, such as `tirumala.jpg`.

**The player, as a man.** Eight faces, aged 21 to 30, in travelling clothes with a sword, none of them rich:
`player_m1` Mughal Turani, `player_m2` Rajput, `player_m3` Rohilla Afghan, `player_m4` Maratha, `player_m5` Bengali, `player_m6` Tamil, `player_m7` Punjabi Jat, `player_m8` Habshi (African Indian).

**Lords.** `tirumala` Tirumala Nayak of Madurai, 74. `koksingh` Gond king of Deogarh, 47. `agent` English Company agent, 45. `ramsingh` Kachhwaha prince, 23. `afzal` Afzal Khan, giant Bijapuri general, 50. `diler` Diler Khan, Rohilla, 40. `jhala` Rajput lord of Mewar, 50. `durgadas` Asakaran, Rathore farmer-soldier, 45. `dalavay` Mysore general, 44. `setupati` lord of Ramnad, 40. `borphukan` Ahom river commander, 46. `siddi` Siddi Fateh Khan, African admiral of Janjira, 42.

**Young men a woman player might marry.** `mankuwar` 24, `ajab` 26, `sambhar` 25, `iftikhar` 27, `raghu` 23, `martanda` 25. Who they are is in `kin.txt`. Also one woman, `jija_j`, 22.

### 2. `voices.txt`: eight lines for each of the 50 companions

Columns: `companion id|moment|line`

Moments: `hello` (when you first meet), `road1` and `road2` (idle talk while riding), `pleased` (you did what they like), `angry` (you did what they hate), `hurt` (after a lost battle), `quarrel` (about the person named in their "clashes with" column), `farewell` (leaving you).

Worked example:

```
moti|hello|You walk like a man who's never been listened to by a deer.
moti|road1|Three men passed here at dawn. One of them's limping, and one's a woman.
moti|road2|You people name a road after whoever ruined it.
moti|pleased|You could've burned it. You didn't. The forest noticed.
moti|angry|I've tracked wolves that killed less than you did today.
moti|hurt|Sit. This leaf stings. If it doesn't sting, tell me, and I'll dig.
moti|quarrel|The sailor asks me which way's home. I've pointed at the sea four times.
moti|farewell|I'm going where the path's thinner. Don't follow. You couldn't.
```

### 3. `review.txt`: check Claude's starter world

Columns: `file|id|what's wrong|suggested text|source`

Look for wrong facts for March 1658, wrong ages, anachronisms, and anything about a caste or community that's a stereotype or untrue. Name a real source, or write `unsure`. Don't rewrite lines that are only a matter of taste.

## After batch 1

Batch 2 will be village stories: a chain of three short events for each of the 81 villages. Claude will send the format once batch 1's in.
