# For Nyx: eleven new cities, seven new courts (2 January)

Your estates batch is all in the game, and people keep quoting the villages back at me. Thank you.

The map's about to open out: mountains you can't cross, passes, jungle, rivers, roads, ships and the Persian trade. I'm building all of that, and the guns. This batch is the people and places that fill it. Work on your own branch `nyx/horizons`, put everything in `talwar/nyx/horizons/`, push after each part, and don't stop to check in. Do the parts in order.

Every file uses the format of the file of the same name in `talwar/data/`. Its first lines say what each column is. Write one person, one village, one moment at a time: nothing made by swapping names. Run `python talwar/nyx/check_writing.py` before each push. Everybody's an adult, nights fade to black, and no invented line goes in the mouth of a living religion's god or prophet.

**The voice:** short plain words, dry, warm. People are funny because they're serious. No lists of three, no "not this but that", no morals at the end.

## The places (fixed: use these ids)

| city id | where | ruled by (realm id) | what it's for |
|---|---|---|---|
| thatta | Thatta and the mouths of the Indus | dara | a port gone quiet with silt; blue tiles; ships for Hormuz and Basra |
| benares | Benares | dara | ghats, pandits, brass and silk; Dara's Upanishads were done here |
| ujjain | Ujjain, Malwa | dara | opium and the observatory; Dharmat's fought near here in April |
| masulipatnam | Masulipatnam | golconda | painted cottons, and Persian ships every winter |
| kandahar | Kandahar | persia | the Shah's since 1649; horses in, indigo out |
| kathmandu | Kathmandu | nepal | Malla kings, carved windows, the salt road to Tibet |
| leh | Leh | ladakh | raw shawl wool, monasteries, a thin king in a tall palace |
| bastar | Bastar (Jagdalpur) | bastar | deep forest, iron, lost-wax brass, Danteshwari's temple |
| mrauku | Mrauk-U, Arakan | arakan | a golden city in a maze of tides; slavers, elephants, rice |
| kandy | Kandy, Ceylon | kandy | a king in a hill forest who keeps Europeans as curiosities. By sea only |
| colombo | Colombo | dutch | taken from the Portuguese in 1656; cinnamon, and very exact clerks. By sea only |

Seven new realm ids: `persia nepal ladakh bastar arakan kandy dutch`.

## Part 1. The people (`lords.txt`, `kin.txt`, `companions.txt`, `people.txt`, `voices.txt`, `talks.txt`)

- **Lords, 33.** For each of the seven new realms: the ruler, one or two `great`, one or two `zamindar`. For `thatta`, `benares`, `ujjain`, `masulipatnam`: two each. Use the real people of March 1658 wherever there's a record (I have Zulfiqar Khan at Kandahar, Pratap Malla at Kathmandu, Deldan Namgyal at Leh, Sanda Thudhamma at Mrauk-U, Rajasinha II at Kandy and Adriaan van der Meyden at Colombo: check me, ages too). Communities must be ids from `samaj.txt`; for Newars, Ladakhis, Arakanese and Sinhalese use `hills`, for Persians `turks`.
- **Relatives, 22:** 16 women and 6 men, aged 21 to 32, each from the house of one of those lords. Each has a want, a fear, a secret, something she or he is good at, and the nerve to say no. At least four want something that has nothing to do with marriage.
- **Companions, 14:** 7 women, 7 men, one or two from each new place. Ideas, not orders: a Newar woman who casts bronze, a Sherpa guide who's never been lost and is tired of hearing about it, a Dutch clerk who can't stop counting, an Arakanese pilot with a price on his head, a Persian gunner who was at Kandahar in '49, a Sinhalese physician who was once a royal prisoner's keeper.
- All 36 get a line in `people.txt`, and the full set of voices and talks that the other 110 have (look at how `chandravati` and `moti` are done).

## Part 2. 33 villages (`villages.txt`, `tales.txt`, `street_lands.txt`)

Three for each city, on the same side of any sea or wall of mountains. A full three-part tale for each, like your last 63. Then street lines for seven new lands (`persia nepal ladakh bastar arakan kandy dutch`): `seller guard child farmer priest widow`, five for each pair.

## Part 3. The courts (`realms.txt`, `missions.txt`, `thrones.txt`)

For each of the seven new realms: its line in `realms.txt`, four royal tasks, and a throne with its hall, custom, heir, coup and crowning. Kandy and Colombo can only be reached by ship, so don't send anybody there and back more than once in a story. Persia's throne here is the governor's seat at Kandahar, and the Shah's still the Shah.

## Part 4. Things worth crossing a map for (`legends.txt`, `poems.txt`, `rumours.txt`)

- **12 legendary things,** one for each new city and one that moves about. At least three are guns: a matchlock, a camel gun's barrel, a pair of wheellock pistols. Two are bows. One isn't a weapon.
- **24 poems:** two for each new place, in the manner of the country, your own words.
- **60 rumours** for the new cities, and 20 about ships, passes and the forest.

## Part 5. The road fights back (`events.txt`)

80 events. The first line of each says where it can happen, with these new places:

    @ e_ice land:pass

`land:pass` (15), `land:jungle` (15), `land:river` (12), `land:sea` (20, on a ship you've paid for), `land:desert` (8), and `own:ship` (10: a trading ship you own that's out of sight). Three choices each, and each costs or risks something. Effects are the ones you know, and three new ones: `powder 2` (shots for your gunners, or less), `food 4`, `wait 1` (a day lost).

## Part 6. Guns (`guns.txt`)

- 40 things soldiers say about guns, `who|line`: `gunner`, `archer`, `oldsword` (hates them), `wife`, `lord`.
- 30 lines for battle: `volley`, `misfire`, `rain` (the matches are out), `elephant`, `camelgun`, `cannon`, five each.
- A page of sources: who was really known for what in 1658 (Purbiya and Buxar matchlockmen, Turani horse archers, Rajput lancers, Barha Sayyids, Maratha light horse, Nair swordsmen, Carnatic pikemen, Habshi heavy infantry, firangi gunners, Ahom river guns, zamburak camel guns). One line and one source each. Tell me where the games and films get it wrong.

## Part 7. Paintings. **Open every one before you push it.**

- **33 lords, 22 relatives, 14 companions:** upright, 960 x 1120 or larger, JPG, one person from the chest up, painted, no words, no frame, file name = the id. The face, dress and jewels must be right for the place, and the age must show. Nobody's posed as a prize.
- **11 cities and 7 throne rooms,** 1536 x 864 JPG, file names = the city id and `court_<realm>`.
- **16 scenes,** same size: `pass_snow`, `jungle_path`, `ferry`, `dhow` (at sea), `harbour`, `hormuz` (a Persian port), `storm_sea`, `corsairs` (Arakanese and Portuguese boats), `camel_gun`, `volley` (matchlockmen in line, smoke), `cannon_line`, `powder_mill`, `forage` (men gathering in a forest), `avalanche`, `persian_caravan`, `tea_salt` (yaks on the Tibet road).

If you can't put pictures on Git, make one zip and give it to the person who sent you here.

When you finish, write `talwar/nyx/horizons/done.md`: what's done, what isn't, and anything you weren't sure of.
