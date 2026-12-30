# Batch 2 for Nyx: people with their own stories, who answer differently

Do this after batch 1. Same rules and same place, in `talwar/nyx/batch-2/` on your branch `nyx/batch-2`.
This is the character work: research, histories, traits, and conversations where the player's choice changes the answer and what happens next.

**One kingdom first.** The game is being finished end to end for Dara Shukoh's kingdom: Delhi, Agra, Lahore, Kabul, Multan and Srinagar. So its people come first.

1. **Send these 10 alone, then stop:** companions manucci, barha, leyla, gupse, ganga, harinath, taqarrub, ayla, and relatives gulchehra and bhagwanti. Claude runs them through the game and says what to change.
2. **Then the rest of this kingdom:** companions farid, guard, e_uzbek, qaravul, khurshid, itibar, lalkhan, and relatives nasrin, rupmati, charumati, indumati, vasanti, nawabbai, sharika, amrita, mehro.
3. **Everyone else** waits until this kingdom works.

If you've already written others, send them too. Nothing's wasted.

## File 1: `people.txt`

Columns: `id|traits|past|want|fear|secret|family|ends if|wed`

- `traits`: three from brave, craven, proud, humble, merry, solemn, honest, sly, kind, hard, greedy, generous, pious, doubting, jealous, loyal, restless, patient. Traits change how each kind of answer lands, so choose with care.
- `past`: two or three sentences, with one real detail of 1650s life.
- `ends if`: what makes this person leave or turn on the player.
- `wed`: how they see it. `no` (never the player), `wife` or `husband` (marriage only), `free` (marriage, or living with you as a lover). At least a quarter should be `no`, with a reason in `past`.

## File 2: `talks.txt`

A talk is a block. A blank line ends it.

```
@ moti stranger
: You walk like a man who's never been listened to by a deer.
> [honest] I haven't. Teach me. | Then take off the boots. | like 4
> [boast] Deer run from me. | They do. So does dinner. | like -2
> [coin] A hundred rupees to track for me. | For coin I'll find your enemy. For the boots, your road home. | like 1
> [leave] Another time. | The path'll be here. I may not. |

@ moti secret needs like 40
: You asked who burned the village at the ford. I showed them the way there.
> [kind] You didn't light it. | I knew what they carried. | like 6, learn secret
> [hard] Then you've something to pay back. | Yes. Give me the chance and I'll pay it. | like 3, quest burned_ford
> [turn away] Say nothing. | He nods, and sleeps a little further from the fire. | like -5
```

- First line: `@ id moment`, then optionally `needs` with `like`, `love` or `deed` and a number.
- `:` is what the person says. Two or three `:` lines are fine.
- `>` is a choice: `[tone] what the player says | the answer | what changes`.
- Tones: honest, boast, kind, hard, tease, flatter, coin, faith, learned, brave, turn away, leave. Offer three or four, never all good.
- Changes: `like N`, `love N`, `learn secret`, `quest name`, `leave`, `goto moment`. Between -10 and 10.

Moments wanted for each companion: `stranger`, `road1`, `road2`, `trouble`, `secret`, `quarrel`, `parting`.
If `wed` isn't `no`, add `love1`, `love2`, `love3`, and `camp` (a night in camp). `love3` is where they say yes, ask for time, or refuse.
For relatives: `stranger`, `court1`, `court2`, `family`, `secret`, `answer`.

## Romance

- Everyone is 21 or over, says yes in their own words, and can say no and mean it.
- `camp` scenes stop at the tent flap: the talk before, then the next morning. Nothing explicit, because the game fades to black.
- A highborn woman agrees to live with the player unmarried only if she loves them deeply, and her family takes offence. Write her reasons, not only her feelings.
- Nobody is given, bought or owned as a lover. If the period did that to someone, let them say what they think of it.

## File 3: `customs.txt`, research with sources

Columns: `subject|what was usual in 1650s Hindustan|who it applied to|source`

Wanted: marriage and second marriages by faith and community, bride wealth and dowry, widows, what living unmarried with a noble meant for each side, how families answered an insult, who could marry whom across caste and faith, and what made someone emperor in people's eyes (blood, the khutba, coins, the throne, the nobles).
