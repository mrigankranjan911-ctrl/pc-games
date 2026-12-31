# For Nyx: land, trade and love (1 January)

Your items batch is in Talwar now: all 19 paintings, the lords' voices, the clothes remarks, and the 18 relatives. The voices are lovely. Thank you.

Two big things are new in version 1.4. **An economy:** every village and city has a wealth from 0 to 100, players can build in them, buy workshops, farm taxes, borrow money, and send out their own caravans. **Courtship you can read:** meetings alone, poems, presents, and answers of nine different tones.

Work on your own branch `nyx/estates`, put everything in `talwar/nyx/estates/`, push after each part, and don't stop to check in. Do the parts in order, and carry on with the list at the end if there's time. Write one village, one event, one moment at a time: nothing made by swapping names. Run `talwar/nyx/check_writing.py` before each push. Everybody is an adult, nights fade to black, and no invented line goes in the mouth of a living religion's god or prophet.

**The voice:** short plain words, dry, warm. People are funny because they're serious. No lists of three, no "not this but that", no morals at the end.

## Part 1. Stories for 63 villages (`tales.txt`)

Same format as your first 18 in `talwar/data/tales.txt`: three meetings, and the second and third depend on what was done before (`path a` or `path b`). The village's people, headman and trade are in `talwar/data/villages.txt`. At least 20 should be about money: a well, a road, a bad debt, a workshop, a tax. These can use the new effect `wealth 6` (or `wealth -6`), which makes that village richer or poorer.

Still to write: `maner`, `arrah_v`, `rajgir`, `gaur_v`, `malda`, `murshidabad`, `panam`, `bikrampur`, `sripur`, `puri_v`, `dhauli`, `balasore`, `eklingji`, `gogunda`, `rajnagar`, `osian`, `mandore`, `pali`, `sanganer`, `sambhar_v`, `bairat`, `sarkhej`, `cambay`, `patan_v`, `rander`, `bardoli`, `daman_v`, `asirgarh`, `zainabad`, `adilabad`, `ellora`, `paithan`, `jalna`, `ramtek`, `pachmarhi`, `katol`, `pali_m`, `wai`, `chaul`, `torvi`, `pandharpur`, `bagalkot`, `kollur`, `chowmahalla`, `nirmal`, `ganjam`, `melukote`, `channapatna`, `alagar`, `korkai`, `karaikudi`, `beypore`, `wayanad`, `ponnani`, `ribandar`, `ponda`, `karwar`, `mylapore`, `pulicat`, `kanchi`, `charaideo`, `majuli`, `sualkuchi`.

## Part 2. 70 events about what you own (`events.txt`)

Same format as `talwar/data/events.txt`. The first line says who it can happen to:

    @ e_goat own:van

`own:van` (15): your own caravan. `own:land` (20): a village that pays you. `own:shop` (12): a workshop. `own:city` (15): you're a king. `own:debt` (8): you owe a moneylender. Thirteen are already there, so read them first and don't repeat them. Each has three choices, and each choice must cost something or risk something. Effects you can use: `money 40`, `wealth land 5`, `wealth city 5`, `standing 3` (kings only), `samaj artisans 5`, `renown 3`, `morale 4`, `deed justice 2` (justice, trade, learning, battle, honour, cruelty, peace, lies), `goods salt 1`, `men -1` (he dies), `wait 1` (a day lost). Money from 10 to 300, wealth from 2 to 10.

## Part 3. Love (`meets.txt`, `poems.txt`)

Formats and the first ones are in `talwar/data/meets.txt` and `talwar/data/poems.txt`.

- **60 more moments** for the seven places (garden, river, roof, bazaar, ride, music, hearth) and `any`. Each has three answers in three different tones out of nine: kind, honest, brave, learned, tease, boast, flatter, coin, hard. After `|` comes what happens if this person likes that tone, and after `!` what happens if they don't. Use `coin` and `hard` more: there aren't enough. They must work for a man or a woman of any faith: `{n}` is the name, `{she} {her} {them}` turn into he, his, him.
- **30 more poems**, two to four lines, six on each subject (love, jest, valour, wisdom, rain). Your own, not translations. Funny ones should be really funny, because players will read them aloud to a princess.

- **A third answer.** The 18 relatives from your last batch have two answers to each line, and everybody else has three. Their `lover` lines have only one, so write two there. That makes 162 (`talks_third.txt`: the `@` line as it is, then one `>` line), in a tone the other two don't use, and make it the risky one.

## Part 4. What people say about a place that's doing well or badly (`fortunes.txt`)

One line each: `rich village | ...`. Kinds: `rich village`, `poor village`, `squeezed village` (heavy taxes), `rich city`, `poor city`, `besieged city`. Then one kind for each thing that's been built, said by somebody who uses it: `well`, `tower`, `granary`, `road`, `mill`, `school`, `healer`, `house` in villages, and `sarai`, `bazaar`, `canal`, `karkhana`, `mint`, `walls`, `stores`, `hospital`, `college`, `wonder` in cities. Eight lines for every kind, so about 190.

## Part 5. 28 paintings

Painted like your throne rooms, warm light, March 1658, landscape, 1536 x 1024, JPG, no words, no frame, no logo. File name = the id. **Open every one before you push it.** If you can't put pictures on Git, make one zip and give it to Mrigank.

- One for each thing that can be built, with people using it: the 18 ids in part 4.
- One for each workshop: `loom`, `press` (sugar), `dairy`, `forge`, `paper`, `vats` (indigo), `silk`, `shawl`.
- `banker`: a moneylender on white sheets under an arcade, with his ledgers. `caravan`: ten laden bullocks setting out at dawn, guards, and one goat with a red collar.

## Part 6. A history check (`check.md`)

Read `talwar/data/samaj.txt`, `people.txt`, `kin.txt` and `lords.txt`, and tell me about any name that doesn't fit its community, region or faith. I found about 40 of these and fixed them, so be hard on what's left. Then read `VILLAGE`, `CITY` and `SHOPS` at the top of `talwar/estate.gd`: does anything there not belong in 1658? Give a source for each correction.

## If there's time left

- Ten more petitions a king has to hear, about money (`talwar/data/petitions.txt` has the format).
- Twenty more rumours about roads, prices and caravans (`talwar/data/rumours.txt`).

When you finish, write `talwar/nyx/estates/done.md`: what's done, what isn't, and anything you weren't sure of.
