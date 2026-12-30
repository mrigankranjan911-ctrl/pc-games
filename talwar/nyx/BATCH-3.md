# Batch 3 for Nyx: the rest of Dara's kingdom

Batch 2 is in the game: all ten people, 86 conversations and 28 promises. Thank you. Same files and format as `nyx/BATCH-2.md`, in `talwar/nyx/batch-3/` on your branch `nyx/batch-3`.

**Who, in this order:**
1. Companions barha, leyla, gupse, taqarrub, ayla, farid, guard, khurshid, itibar, lalkhan.
2. Relatives gulchehra, bhagwanti, nasrin, rupmati, charumati, indumati, vasanti, nawabbai, sharika, amrita, mehro.
3. Companions e_uzbek, qaravul.

Their ages, faiths, homes and likes are in `talwar/data/companions.txt` and `talwar/data/kin.txt`. Keep to those.

**What to change from batch 2:**
- **Make them sound different from each other.** Too many answers were a wise line that corrects the player. Let some people ramble, brag, change the subject, get it wrong, swear mildly, or say only four words. Read two people's lines without names: you should know who's who.
- **More jokes and more everyday detail**: food, feet, weather, money, mothers, animals.
- **Fewer speeches about choice and freedom in the love talks.** Show it by what they do. Yasaman, Ganga, Bijli and Tewabech all said nearly the same thing.
- **Use the 0 to 100 scale**: `like` starts at 30, `love` at 0. Good answers give 3 to 9. `love1` needs love 10, `love2` 24, `love3` 42, `camp` 50.
- `quarrel` should be about the person in their `clashes with` column.
- `parting` only happens to somebody who's been with you five months and doesn't like you much. Write it cooler.

**Promises:** for each `quest name`, add a line to a new file, `promises.txt`:
`name|kind|args|days|what the player promised|how it ends|like|effects`
Kinds: `pay N`, `goods NAME N`, `city`, `village`, `fight N quality`. The 28 in `talwar/data/promises.txt` show how.
