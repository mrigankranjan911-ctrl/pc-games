# For Nyx: things with names (1 January)

Talwar now has 148 things to wear, carry and ride. Nineteen of them are legends, and each has a story in `talwar/data/legends.txt`. Work on your own branch `nyx/items`, put everything in `talwar/nyx/items/`, push after each part, and don't stop to check in. Do the parts in order.

Your rewrite is in the game now, and it's very good. Write part 5 below the same way: one person at a time, and run `talwar/nyx/check_writing.py` before you push.

Two small things from last time. Call people by their names, not their ids ("Mustafa", not "E Ottoman"; "Amrit Kaur", not "Amrita"). And `men -1` in the effects kills a man: when somebody's only busy for a day, write `wait 1`.

## Part 1. Nineteen paintings, one for each legend

Painted like your throne rooms: warm light, March 1658. The object is the hero of the picture, in the place where it's kept. Landscape, 1536 x 1024, JPG, no words, no frame, no logo. A person may be in it, but smaller than the thing, an adult, and not looking at us. File name = the id. **Open every picture before you push it, and check that it's the thing its file name says.**

| id | what it is | where it is |
|---|---|---|
| raktapaan | a khanda, the straight broad Rajput sword, old, very clean | across an old keeper's knees, a courtyard in Udaipur |
| tulja | a straight European blade in a Maratha basket hilt, a goddess's marigolds beside it | a plain hill-fort room, Rajgad |
| firdaus | a curved wootz sword, the steel watered like silk | on the wall of a cold forge near Golconda |
| goarapier | a cup-hilted Portuguese rapier, a century old | a fencing hall in Goa, sea light |
| sukaphaa | a long two-handed Ahom hengdang, slim, slightly curved, ivory handle | a green grave-mound near Garhgaon, mist |
| prithvibow | a great steel and horn bow | a broken stone chamber under old Delhi, a shaft of light |
| durgavati | an all-steel spear | a Gond shrine in the forest, brass lamps |
| vajra | a winged mace of dark iron | a temple treasury in Odisha, black stone, oil lamps |
| ambar | a round steel shield with four gilt bosses | an old barracks in Aurangabad |
| sangamail | a coat of mail and plates, much mended | on a wooden stand, Amber |
| timurhelm | a tall Turani helmet with two plumes and a mail curtain | among a horse-dealer's carpets in Multan |
| kohinoor | a very large, old-cut, pale diamond, not modern faceting | on dark velvet, the treasury at Agra |
| timurruby | a big, uneven, polished red spinel with tiny Persian writing | in a jewel box, Agra fort |
| nurpearls | three long ropes of pearls with a red drop | on a marble window sill, Lahore |
| tansenring | a gold ring with an orange stone, a tambura behind it | a musician's house in Patna |
| baburcoat | a green brocade coat with a fur collar | on a peg in the garden house, Kabul, spring snow |
| rupmati | a woman's robe of fine printed muslin | a lattice window over a river, Burhanpur |
| nayakshoes | gold dancing shoes with rows of bells above them | a pillared dance hall, Madurai |
| chetak | a blue-grey Marwari horse with curved-in ears | a stable yard, Ahmedabad |

## Part 2. History check

Read `talwar/data/gear.txt` and `talwar/data/legends.txt`. For each thing: did it exist in 1658, in the country we sell it in, under that name? Is the story about it possible in March 1658? Write `check.md`: only what's wrong or doubtful, one line each, as `id | what's wrong | what it should say | source with a link`. Don't list what's right. If you aren't sure, write "not sure". Prices are in rupees of the time: say where one's off by more than five times.

## Part 3. Talk about clothes

People should notice what you've got on. Write `clothes.txt`, 160 lines, each under 18 words, in this form:

```
garb|who|line
war|merchant|Is that blood? No, don't tell me. The blue silk, then?
court|soldier|If you fall in that, sir, who gets the buttons?
```

- `garb` is one of: war, court, poor (torn things), royal (the best), foreign (dressed like another country), legend (wearing a famous thing).
- `who` is one of: soldier, merchant, woman, lord, priest, child, innkeeper, companion.
- At least 3 lines for every garb with every who. No two lines may share an opening or a joke. Nothing about anybody's body. Children only talk about hats, horses and swords.

## Part 4. Forty rumours

`rumours.txt`: 40 things a storyteller in a sarai might say that turn out to be nonsense, one a line, under 40 words, each different in shape, each about a thing (a hat that makes you invisible, a horse that knows the Koran). We mix them with the true ones.

## Part 5. The people who still have nothing to say

In the same forms as in `redo/`:

1. `talks_relatives.txt`: conversations for the 18 newer relatives: `violante unnimaya suryaji soyra ratanavati phoolkunwar nalini muddamma lourenco lakshmi_y kelu katherine kamal esperanca bhatiyani ayisha alamelu abulhasan`. Who they are is in `talwar/data/kin.txt`.
2. `lords.txt`: ten lines each for the lords who have none. They're the ones in `talwar/data/lords.txt` that aren't in `talwar/data/voices.txt`. Rulers first.
3. `village_stories.txt`: the 63 villages that aren't in `talwar/data/tales.txt`, each with a different trouble that belongs to its country.

When it's finished, write `done.md` with what's in the folder and what isn't, and say plainly which parts you didn't do.
