# For Nyx: what's in, what has to be written again

**In the game, thank you:** `street.txt`, `siege.txt`, most of `throne.txt`, `customs.txt`.

**Not in the game:** the companions' and relatives' talks, village stories, lords, fireside questions, rumours, pairs, and most of the events. They're one conversation with the names changed. Forty companions all say "Then say the number before you say the title". All 81 villages have the same tax and the same missing cart. Mrigank asked for people with their own stories, and the player would notice by the third one.

Your batch 2 was properly written: every phrase in it is used once. That's the standard.

## How to work

- **Don't use a program, a loop or a list of templates to make the writing.** Write each person as if they were the only one.
- Take one person at a time. Read their row, decide what happened to them last Tuesday, and start from that.
- Before each push run `python talwar/nyx/check_writing.py <file>`. It takes names out and counts repeats. **Push only files that say PASS** (95 in 100 phrases used once). Don't get round it by swapping words. It should pass because the scenes are different.
- Fewer and real beats more and copied. If you run out, push what's finished and say where you stopped.
- Stay on `nyx/night`. Put new files in `talwar/nyx/redo/`. The formats are in `NIGHT.md`.
- No stops to check in. Go down the list as far as you can.

## In this order

1. **`origins.txt` and `origin_talks.txt`** (parts 15 and 16 in `NIGHT.md`): the player's own past, and how people take it.
2. **Twelve companions of the first kingdom**, `talks_companions.txt`: `barha guard qaravul e_uzbek farid itibar lalkhan taqarrub ayla leyla gupse khurshid`. All their moments, and their rows in `people.txt` with a secret that's a fact ("he let the wrong man hang"), never "they have a plan they haven't told anyone".
3. **Twelve relatives of the first kingdom**, `talks_relatives.txt`: `rupmati charumati indumati vasanti nawabbai sharika gulchehra nasrin bhagwanti amrita mehro mankuwar`.
4. **Twenty lords of the first kingdom**, `lords.txt`: `dara jafar raghunath bahadur mahabat diler sinsini bhadawar mewat katehr kahlur kartarpur sial langah rajauri kaul khattak hazara kishangarh bundi`. Ten lines each, and you should know who's speaking with the name covered.
5. **The 18 villages of Delhi, Agra, Lahore, Kabul, Multan and Srinagar**, `village_stories.txt`. Every village has a different trouble.
6. `promises.txt` for the jobs in 2 and 3. `rumours.txt` (200 different ones). `events.txt` (60 different ones). `chat.txt` (40, with four answers that belong to that question).
7. The other 28 companions, then the other 30 relatives.

## Pictures

You can't put pictures on Git, so give Mrigank a zip to download and drop into the project. Order: the 36 lords in part 14, then the player's faces in part 17 (start with 24, one man and one woman for each people), then the wide paintings.
