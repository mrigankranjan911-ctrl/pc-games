# Talwar (working title): design

Mount & Blade: Warband, but richer, in the India of March 1658. Asked for by Mrigank on 30 Dec 2026. Free hand on design.

## Where it stands: 2.0.0

All 24 kingdoms, from first steps to their thrones. You can start in any of the 38 cities, and every city and village can be walked in.

- Agreed: sword fighting approved at 0.1.0. Straight through to 0.5 without stopping for approval. One kingdom end to end, then the rest.
- 1.0.0: Mrigank, 31 Dec 2026: "lets do all the other kingdoms, right now. We will iterate as the time goes."
  - Towns (`landmarks.gd`, `town.gd`): ten styles (Mughal, Rajput, Deccani, Maratha, forest, southern, Malabar, foreign, eastern, Ahom) with their own temples, mosques, churches, squares and palaces. Every other city outside the Mughal lands is built the other way round. Four ports have a foreign quarter. Seven kinds of village house. People dress by country (`town_scene.gd`, WEAR) and have their own street talk (`data/street_lands.txt`).
  - Royal tasks (`crowns.gd`, `crown_pages.gd`, `data/missions.txt`): four for each ruler. The third and fourth need an oath. Each ends in a choice that moves lords, communities, garrisons, wars and peaces. One is a duel in Madurai, another the duel at Wai.
  - Thrones (`data/thrones.txt`): three ways in. Heir: all four tasks, 70 with the ruler, 400 renown, and the whole kingdom comes with its wars. Coup: needs an oath, odds shown, 5 to 85 in 100, and it leaves you with low standing. Storm: any city, as before. Then each old throne asks for its own things before it crowns you (its city, a community's goodwill, money, a duel), and gives a custom with a good and a bad side for as long as you hold its capital.
  - 26 lords and 18 relatives more (106 and 60), and 34 events that belong to one kingdom each.
- 1.1.0: Mrigank's first real play of 1.0, on the company laptop. Seven points: hairstyles, rooms to go into, a crash, arrow trails, pace, jerky cities, and the art ("the cities look downright abysmal").
  - Art: cities, villages, clothes and furniture use photographed CC0 materials and models (`tools/build_materials.py`, `build_props.py`, `build_cloth.py`). Free art that needs credit is allowed since 31 Dec 2026; none was needed. Paid packs were looked at and none recommended: no Mughal set was found, and paid files can't go in a public repository.
  - Rooms (`room.gd`): a throne room and a sarai in every city, in every town style, with the people who are really there.
  - Crowd (`crowd.gd`): the graphics card moves street people from a baked picture of every movement. Processor time per picture in Delhi is 1.17 ms, 2.61 before.
  - Crash (`guard.gd`): the cause isn't known. Weak graphics now start with the older, simpler renderer; the game saves itself at every gate, battle and every 45 seconds of travel; after an unclean stop it says so and offers the log folder.
  - Pace: everything in a fight runs at 0.84 of the old speed on Normal (0.70 Slower, 1.0 Faster). Normal does 42% harm, and the first six battles of a campaign are gentler still, a little less each time. Over 72 duels with a Soldier the beginner's stand-in wins 65%, against 45% with the 0.9 numbers. The 70% written under 0.9.0 came from only 24 duels, and was too high.
  - Hair: seven styles for men, six for women. Long hair shows under a turban.
  - Arrows leave streaks (`trails.gd`): gold for yours, pale for your side's, red for theirs.
  - From Nyx: 44 portraits, 24 paintings, 300 street lines, and a fact check that changed eight lords.
- 1.2.0: Mrigank after playing 1.1 ("Bad. Fucking. Ass."). Six points: long loading, pictures of food and gear, a morale calculator, hairstyles that don't work, women as a weakness, and a camp to visit people in.
  - Hairstyles: only the first click redrew the face. Fixed, and `tests/camp_test.gd` now presses every button twice. A barber (`campaign.gd`) in every sarai and in camp changes hair, beard and colour mid-campaign, and you can go bareheaded outside fights.
  - Camp (`tents.gd`, `camp_scene.gd`): a place to walk round at dusk, with everyone who rides with you, your men, a cook, a barber and the horses. It grows with the warband.
  - Morale (`mood.gd`): a sum of named reasons, starting at 45. It moves a tenth of the way there each day. Eight men on rice alone settle at 36 (grumbling), on three kinds of food at 48 (steady), on six with salt, sugar and pepper at 65. Three goods more: lentils, dried meat, ghee. Under 18, men desert.
  - Weakness: "Women are your weakness" among the flaws in Your past (for women heroes, handsome men). Better charm, dearer company, worse jealousy, four events of its own, and an event that can give it to a campaign that's running.
  - Pictures (`icons.gd`): 55, photographed from the game's own models.
  - Loading (`depot.gd`, `pace.gd`, `warm.gd`): the town you're riding to is built a few milliseconds at a time, and the last three are kept. Models load behind the title.
  - Shields were built inside out, so their painted fronts never showed. Fixed.
- 1.3.0: Mrigank, 31 Dec 2026: more than 100 items with some legends, quality as in Warband, and a warrior's garb and a courtier's garb.
  - Things (`data/gear.txt`, `gear.gd`): 148, of which 19 are legends. 45 weapons, 10 shields, 27 coats and robes, 23 kinds of headgear, 7 for the hands, 8 shoes, 16 jewels and 12 horses (32 things before). Each belongs to the countries that made it, and soldiers now carry their own country's arms. Shapes are made in code (`tools/build_gear.py`).
  - Quality (`Gear.QUALITY`): each kind has its own words, from rusty or torn up to royal. It changes damage or armour, price, the colour of the name, and rust on the blade. Shops, loot and old saves all use it: a thing is "id" or "id:quality".
  - Two garbs (`world.gd`, garb): you change by yourself, armour for fights and silk for talk. Charm: 4 points make 1 Charisma, at most 6. Three things in one style, or dress in the style of the country, add 2. Awe: each point makes your men 0.5% better, at most 8%, and brings recruits when you go about in armour.
  - Legends (`legends.gd`, `data/legends.txt`): storytellers in sarais tell you of the nearest one. Each has one or two ways to win it: a duel, money, a skill with its odds shown, a friendship, a city or the crown. They're never sold.
  - Pace is unchanged: the beginner's stand-in still wins 65% of duels with a Soldier.
  - Nyx's rewrite: conversations for all 50 companions and 42 of the 60 relatives, 25 more promises, 60 events, 200 rumours in the sarais, ten lines each for 20 lords, and stories in three meetings for 18 villages, where the second depends on what you did in the first (`data/tales.txt`, `campaign.gd` `_tale`). Whether a companion can be courted now follows her character sheet, so Cornelia can be. Still waiting: her 110 origins.
  - Not in: matchlocks. They change how battles play, so they get their own round and their own test.
- 1.3.1: Mrigank: "Do the shields work? I keep getting hit on spite of raising my shield." They didn't, properly.
  - With the button held, the shield dropped after every wound, parry and swing and never came back up. Now it does, and you can strike from behind it.
  - A horse went straight through a raised shield, and the rider's sword landed right after. Now the shield takes it: a bruise and a shove. Without one, a pass costs you the horse or the sword, not both.
  - Shields last about two thirds longer. The ring stays blue while the shield is up, open where it doesn't reach, and the log says when a blow came from outside it.
  - `tests/shield_test.gd` holds the button down through real fights. Pace is unchanged (65% against a Soldier).
  - Cheats, asked for by Mrigank: Ctrl+X gives 10,000 rupees, Ctrl+H full health for you and your horse. Listed in Help.
- 1.6.0: step 2 of the economic and political plan, started on the coordinator's word while Mrigank was away, and open to his changes. **Lords act on what they want** (`factions.gd`, `faction_pages.gd`).
  - Each lord has a mood (0 to 100), moved every week by one fact about his king: paid or not, land won or lost, war or peace, taxes, a post, whether the king keeps his word. His page says what and why.
  - Lords who want the same thing stand together: the swords (battle, fame, land), the peace party (peace, home, learning, justice), the open hands (gold, office, throne), and the king's own men (honour), who never ask. Once a month the loudest faction asks for one thing. The king weighs it by his own temper and his purse. Refused twice while angry, up to three of them leave, and a man whose city it is may open its gates.
  - The player: speak for or against one faction a month in the king's own city, with the odds shown; talk a lord into leaving, for your kingdom, the king you serve or the nearest who pays; and, as a ruler, hear the same demands from your own lords. Unhappy lords also help a palace coup, and the angriest are the ones who plot against you.
  - Balance round 2 of 3 used. Four years on three seeds: 10 or 11 of 17 kingdoms left, and about one demand a month across the whole map.
  - Can a king be brought down without a sword? A talker's year in four worlds each against Bijapur, Golconda, Mewar and Aurangzeb: left alone they end with 111 lords and 29 cities, talked at with 76 and 22 (2 of 16 kingdoms finished), and ruined by a called-in loan first with 20 and 9 (8 of 16 finished). Mewar's lords want honour, so talk does nothing there until their king stops paying. The test empties the treasury itself; the player has to find a king who's already short.
- 1.7.0: looks, asked for by Mrigank on 1 Jan 2027 ("city/ village/ location and the people, both", "And the faces, too. Cornelia is blond, with brunette hair").
  - Streets (`masonry.gd`, `town.gd`): brick paving and flagstones, calmer plaster, doors and windows on corner walls, a bend in the street, shade cloths, cattle in the lanes.
  - Villages (`town.gd`, `_hut` and after): real doors, barred windows, porches on posts, lean-tos, painted borders, fuel cakes, ladders, fences, string beds. Cows and buffaloes (`tools/build_cattle.py`, `_beast`). Light thrown back into the shade (`field.gd`, `_light`).
  - Clothes (`tools/drape.py`, `tools/build_people.py`): cut larger than the body and dropped on it by a cloth simulation when they're built, so nothing is simulated in the game. Turbans are wound from overlapping strips.
  - Faces (`data/faces.txt`, `faces.gd`): one row for each of the 215 painted people gives the 3D person the painting's hair, beard, skin, eyes, hat and clothes. Change a row to change a person. `tests/face_sheet.gd` puts painting and person side by side.
  - Cost against 1.6.0: Delhi the same, villages 8 to 18% more triangles, a 10 v 10 11% more.
- 1.7.1: hair, asked for on 1 Jan 2027 ("The hairstyles are terrible", "Can we find something online to help?"). Free ready-made hairstyles replace the ones made strand by strand, except men's curls, matted locks and beards. The head in the character creator turns right round with the mouse. Women's hair is pinned flat under mail helmets.
- 1.7.3: people who don't look alike, a quest that couldn't be understood, and the "You" page.
  - Ready-made heads for soldiers and streets: 35, 17 before (`READY` and `APART` in `tools/build_heads.py`; who can stand in for whom is `People.KIN`). Choosing one doesn't touch the crowd's dice, so a street stays the same street.
  - All 215 painted people have their own nose, jaw, lips and brows written down from the painting, in the last column of `data/faces.txt`. Sliders reach a third further, so a face made before 1.7.3 looks a little more pronounced.
  - No slider moves the top of the skull now (`Sheet.still`): hats and veils fit every face.
  - Six more styles for women, 27 in all: a centre parting with waves, curls before the ears, loose waves. Made in code (`strands.parted`, `strands.tendrils`, and the wave in the `Mane` shader).
  - "Beat two columns" tasks: the columns are put near the ruler's own capital and can be fought without a war. That was true before, but the game never said so. Now the ruler says it, the columns show on the map from anywhere by name, and the flag can be clicked. `tests/quest_test.gd` plays one through, and measures 15 pages against the screen.
  - Cost: a 10 v 10 draws 806 thousand triangles in 345 draws, Delhi 881 in 413. In 1.7.2: 808 in 360, and 882 in 421.
- 1.7.2: faces and hair, asked for on 1 Jan 2027 ("Let's have a few more hairstyles", "the hair and faces, both, can be improved").
  - Faces (`tools/build_heads.py`, `own.gd`): the mouth is closed inside, eyes have a real iris and a glint, kohl follows the lashes, cheeks and lips have colour, stubble thins out, earrings hang from the lobe, women's faces are softer with an arched hairline, and fair skin is toned down in the sun.
  - Hair: 21 styles for women and 21 for men. Plaits and knots are drawn back from the face without a fringe; flowers, jasmine and gold follow the hair they're worn in. New styles are only ever added at the end of `Own.LOCKS`, because saves and `data/faces.txt` keep their number.
  - Cost: a 10 v 10 and Delhi draw the same as in 1.7.1. `tests/close_sheet.gd` shows faces very near.
- 1.5.0: Mrigank, 1 Jan 2027: "Where we can genuinely dominate is the economic and political engine... without making the game unnecessarily dense." The plan, told to him and open to his changes: **one loop, played through people: land pays for soldiers, soldiers hold lords, lords hold land.** Every choice is somebody asking for something, never a page of sliders; three things to read (money, land to give, trust), each with its why; it opens as the player rises; each new system replaces old pages. Left out on purpose: tech trees, population classes, long production chains.
  - Step 1, done: kings live on money (`purse.gd`, `purse_pages.gd`). Income from cities and villages, less what leaks (more in bigger realms), garrisons, lords' men, campaigns and the court. Recruits cost money. Bold kings keep less back. Under 5 weeks' pay a king squeezes his villages, which earns him more now and makes them poorer; under 4 he wants peace; unpaid for 2 weeks his men go home; for 4, his hungriest lords leave for the nearest king who pays. He doesn't pay the player either.
  - Loans to kings: four weeks of his costs, back with a quarter more in 120 days. If he can't pay: forgive, wait, or tell the bankers. In six kingdoms, a run on the bank took the armies from 1,088 men to 420 in three months, and ten lords left.
  - The monsoon: three weeks' warning when it's late, and then it fails three times in five. Wells and granaries save a village.
  - Balance round 1 of 3 used. Over four simulated years on three seeds, 9 to 11 of the 17 kingdoms are left. Dara's, the biggest, lives from week to week the whole time. Fallback: kings' money decides only war and peace.
  - Steps 3 and 4, next: a council of five with at most three matters a month, in place of petitions, governors and plots; land given for service, as the Mughals did it, with never enough to go round.
  - Nyx's land and love batch: stories for the other 63 villages, 57 events, 60 courtship moments, 30 poems, 162 third answers, 150 lines about how a place is doing. Her history check changed the "metalled" road and the observatory. Her 28 paintings of buildings, workshops, the banker and a caravan are on the building, workshop and business pages.
- 1.4.0: Mrigank after playing 1.3.1 ("the game is magnificent!"). Five points: the player's head, more hairstyles, courtship that can be understood (and dates, poems, nights), names that don't match their community, and the economy as the priority.
  - Heads: the skull was too deep at the back. Everybody's was reshaped to fit under every hat. 13 hairstyles for men and 12 for women.
  - Names: about 40 people renamed or moved, and two new communities, the southern Nayaks and the eastern hills. Old saves get them.
  - Courtship (`courting.gd`, `data/meets.txt`, `data/poems.txt`): each person's tastes come from their likes and traits. Two hearts on an answer they'd love (Settings can hide them). Meetings alone at 8, marriage talks at 40, the night at 60. A player who reads the hearts gets somebody to 60 in about 10 days together; one who answers at random, in 14 to 39.
  - Economy (`estate.gd` rules, `estate_pages.gd` pages): wealth 0 to 100 in every village and city, moving a fourteenth of the way to its target each week. 8 things to build in villages (120 to 520 rupees), 10 in cities (600 to 6000). Three rents. Taxes farmed for a year without being a lord. 8 kinds of workshop, one in each city, which pay for themselves in 10 weeks or so in the right city, 30 in the wrong one. Your own caravans (700 rupees, about 55 to 75 a week clear). Loans at 2 in 100 a week. A ledger.
  - Other people's caravans now go back and forth with a load each way, and avoid enemies. Bandits count heads before they attack. Rulers build in rich cities. Goods still cost 2.7 times as much in the dearest city as in the cheapest, after three years.
  - A village pays about 41 rupees a week as it comes, 188 with everything built. A city pays about 170 at first, 550 with six things built.
- 0.8.0: asked for by Mrigank, who found beards and hair "still looking painted on" and hands "not gripping any of the weapons". Fingers now close round whatever is held (`grip.gd`), spears are held in both hands, bowstrings and shield cords run to the fist. Hair and beards are strands grown on the skin (`tools/strands.py`); women wear a knot or a long plait. Clothes have quilting, sword belts, buckles, daggers, purses and gold thread, and women have necklaces, earrings, bangles, anklets and a brow jewel. No free Mughal hair, beards or soldiers were found, so all of it is made here. Cost: 50 men are 713 thousand triangles (627 in 0.7.0).
- 0.9.0: Mrigank's first fights, on a company i5 laptop: too fast and too deadly, hard to tell what a blow did, and lag at 10 v 10.
  - Pace: wind-up 0.34 to 0.46 s, swing 0.36 to 0.42 s, running 4.4 to 4.0 m/s. A blow gives itself away for longer. One man at a time swings at you (two on Veteran and Wild), and after a wound they leave you a breather. You take 45, 60 or 85% of the harm by level. A beginner's stand-in (`tests/pace_test.gd`) lives 13.9 s after his first wound in a duel with a Soldier (8.1 before) and wins 70% (33% before). Settings has Fights: Slower, Normal, Faster.
  - Hits (`hits.gd`, `Hud.mark`): blood from soft places and stains that grow with the wound, sparks and a clank on mail and plate, a ring on a helmet, the damage by the crosshair, his health over his head, and a red arc for where a blow on you came from. The Janta version has dust instead of blood.
  - Lag (`look.gd`): six steps of detail, chosen by watching the time each picture takes. Graphics built into the processor start on step 4.
- 0.7.0: the people were redone after Mrigank called their looks a problem ("necks are too long, and they just don't look human"). Bodies, hands and faces now come from one real human model with photo skin, in the game and in the character editor. Cities were left alone: "fine for now".
- Riding and bows: at most 3 rounds of fixes after Mrigank plays them. Used: 0. Fallback: horses for travel and charges only, and fights on foot.
- 1.8.0 (2 Jan 2027): eight points of polish after a long campaign on 1.7.3, and a map that matters. First of three builds: 1.9 is gunpowder and troop trees, 2.0 is foreign trade, ships and eleven cities.
  - Promises: finished work keeps for 365 days and a steward pays if the lord's away. If somebody else beats the gang, the promise closes without a malus.
  - Love never fades by itself. It falls only for a deed that person hates (6 at most), a rival (4, or 6 for the jealous past) or a broken promise, and the game says why.
  - Your house (`house.gd`): a home city, free in your own cities, 300 rupees elsewhere. Whoever doesn't ride with you lives there. If it's taken they escape to the nearest friendly city.
  - Lords' whereabouts (`intel.gd`): where each was last seen, and when. Talking to a lord or visiting a court gives news of his realm; the further off a lord is, the older the news. Names in the journal are links that put a pin on the map.
  - Levels: reaching level L takes 100 x (1.25^(L-1) - 1) in all, and a kill is worth 5. Thirty kills take a beginner to level 5, and a level-15 man nowhere. Old saves gain four levels at most.
  - Lords who come to you (`suitors.gd`): weekly, two at most, scored by a fallen or losing king, a home city in your hands, low mood, liking, your standing and empty posts. They ask for a city, a village or an oath. A button fills every empty post.
  - Battle: arrows can be picked up from the ground and from fallen archers, and a baggage chest at your starting place refills the quiver and shield three times. E gets you off a slow horse and onto any loose one.
  - Saddle archery: the turn goes round by the horse's head, 150 degrees to the left and 100 to the right, because the bow's in the left hand. Before, it could stick on one side. The eyes follow the arrow.
  - Map (`terrain.gd`, `tools/topo_map.py`): real heights, seven kinds of land each with its own speed, mountains and sea that nobody can cross, passes, fords, ferries and roads. Everybody finds the fastest way. Rain slows the delta, snow the passes.
  - Foraging (F): a third slower, and the land feeds you: jungle best, desert hardly at all. In somebody's fields the village minds.
- 1.9.0 (2 Jan 2027): gunpowder, and an army you design. Second of three builds.
  - Trees (`data/trees.txt`, `army.gd`): nine peoples, 122 soldiers, ranks I to VI, eight arms (foot, heavy foot, pikes, bows, guns, horse, lancers, horse archers). A branch that reaches VI is what a people is famous for; one that stops at II or III is poor; some arms are missing altogether. Famous: Mughal horse and horse archers, Afghan jazails, Rajput heavy foot and lancers, Purbiya gunmen, Deccani heavy foot and lancers, southern foot, eastern heavy foot, forest bows, firangi musketeers. Buxar gunmen, pike blocks in the Carnatic and uniform Habshi heavy foot are this game's reading, not settled history for 1658.
  - Pages (`army_pages.gd`, `figure.gd`): the trees, one soldier, promotion side by side, order of battle (front, behind, left, right, reserve, left in camp), barracks in your own city at half pay, powder and cannon.
  - Guns (`gunfire.gd`): toradar, jazail, musket and snaphaunce, carbine, pistol, sher-bacha, and Akbar's Sangram as the twentieth legend. A ball lands at once and goes through mail. Men load standing still and fire in volleys. Matches go out in the rain (mid June to late September). Horses shy at the noise. A barrel of powder does for eight gunmen for one battle.
  - Cannon: bought in twelve cities, four at most, or captured. Crews fire by themselves, or you lay one yourself (E). Your own make siege guns cheaper, quicker and better.
  - Who beats whom, at equal strength and rank IV: pikes stop horse, horse and lancers ride down guns and bows, guns beat heavy foot, foot beats pikes. Rank II gunmen and pikes lose alone to plain foot, and need somebody in front of them. Armies of equal size and quality as kings field them: every pair of peoples four times over, averages from -0.23 (southern) to +0.19 (Mughal), and nobody wins against everybody (`tests/realm_balance.gd`).
  - Orders by group: 1 everybody, 2 foot, 3 shooters, 4 horse, then F1 to F3. F4 holds fire.
  - Fixed: street talk and news of lords shared one name in the save, so in 1.8 nobody in the street would talk in a new campaign, and a campaign from 1.7 showed no news of lords and missed its new levels and home city. Such saves repair themselves.
  - Not in: camel guns, guns on elephants, war elephants. There are no models for them.
- 2.0.0: trade abroad, ships, and the edges of the map.
  - Places: eleven cities (Kandahar, Thatta, Leh, Kathmandu, Benares, Ujjain, Bastar, Masulipatnam, Mrauk-U, Kandy, Colombo), 33 villages with stories, seven realms, 33 lords, twelve legends with their own songs, and a tenth troop tree, the hill people. Newar, Ladakhi and Arakanese towns have their own buildings (`far_landmarks.gd`). Old saves gain all of it (`World._places`). Written by Nyx, except 27 village stories and the rewritten legends, which are Claude's.
  - Trade abroad (`abroad.gd`, `abroad_pages.gd`): Isfahan, Yarkand and Lhasa by road, and Gombroon, Mocha, Malacca and Batavia by sea. They aren't on the map: goods leave at a signpost, are away for weeks or months, and come back. Odds of loss are shown before you pay (1 to 60 in 100, by distance, guards, season and ship). Insurance costs 12% and pays back 85%. Clear profit at the start is roughly 30 to 200% on 1,000 rupees and 15 to 90% on 6,000, for two to eight months' wait, because a big cargo spoils its own price.
  - Strangers: great caravans of 34 to 62 guards and foreign ships, coming and going by themselves, and bringing down prices where they land.
  - Ships: ten ports. Passage by heads and days. Three kinds to buy (3,200 to 24,000 rupees), at most three. The wind carries you 2.6 times as fast as a horse, and 0.55 of that in the monsoon. Storms are announced a day ahead. A wreck puts you on the nearest beach without your cargo.
  - Boarding (`deck.gd`): two ships lashed together, 13 a side at a time, no horses, and a broadside first if you've powder and a ship of your own. Ships' guns aren't fired by hand.
  - People: 22 relatives and 14 companions more. Nyx wrote their courting and secrets; what the relatives say once married or living with you, twelve legends and 27 village stories are Claude's. Until her paintings come, they have game-drawn faces.
  - Buddhist villages have their own stupas, and no house stands on a village shrine (it did in most round villages before).

## What the player does, by stage

1. **Nobody.** A few men and a borrowed horse. Bandits, village errands, trade.
2. **Captain.** Hired by lords, joined by companions, known in the towns.
3. **Sworn man.** An oath, villages, sieges, politics, marriage into a house.
4. **King.** A city in your own name, or a whole kingdom left to you or stolen, and the crowns of old thrones. Laws, governors, petitions, plots, and everybody's armies.
5. **Emperor.** Crowned in Delhi. Then every king has to kneel, or you lose it.

## The rules that matter

- **Blocking is by timing.** Click just before the blow lands. Any side will do. Too early tires the arm; at the last moment the attacker reels. A shield is the exception: it stays up, and comes back up, for as long as the button's held, but only a fresh click makes him reel.
- **Weapons:** sword, spear, axe, mace, bow; shields and armour in several weights. Weight slows you.
- **Horses** have a mind of their own about stopping and turning. A gallop needs room.
- **Sieges:** surround, starve, parley, or prepare a ram, a felled tree, guns, a mine or a friend inside. The way in is always the gate, then the streets. No ladders and nobody rides.
- **Love** starts at 18, and everybody can refuse. Hindu men may have any number of wives, Hindu, Buddhist or Jain. Muslim men four, of any faith. Christian men one. Highborn women live unmarried with you only if they love you dearly, and the house takes offence unless you're Emperor.
- **Skills:** sword, command, trade, talk, charisma, scouting.
- **Communities** each hold their own opinion of you, moved by what you do and what laws you pass.
- **Ruling:** standing runs from 0 to 100. Kind laws cost money, hard ones cost loyalty. Low standing brings plots, lost lords and lost cities. In tests over two years, kind kings held nearly everything, middling ones lost some, and hard ones were left with one city.
- **Who you are:** four pages. Your people, faith and home; a face you shape with sliders, which is the face that fights and walks about; a past of eight picks (63 so far, some only open to some people), each with something good and something bad; and a last look.
- **Your past is remembered.** Lords, companions and relatives bring it up once each, when they meet you, know you or love you, and lords who come to fight you use it. Your answer counts. Some picks bring their own events. The last pick is a vow that the game checks: keeping it gives 40 renown and two skill points, and breaking it costs you. A two-year vow is 730 days.
- **People in the street** have something to say if you stop them. The palace gate leads to the throne room, and the sarai's door to its common room.
- **Two versions, one switch.** Full: nights fade to black. Janta (U/A): no lovers and no nights in camp.

## Warband, feature by feature

| In Warband | Here |
| --- | --- |
| Directional melee, shields | Yes, but blocks are by timing |
| Mounted fighting, archery | Yes. Guns and cannon too. Crossbows and throwing: not yet |
| Troop trees | Yes, ten, with branches, and you choose who stands where |
| Map, parties, bandits, trade | Yes, with real distances and prices that move, and trade over the edge of the map |
| Ships (not in Warband) | Yes: passage, your own, pirates, storms, and fights on deck |
| Companions | Yes, with stories, traits, promises and nights by the fire |
| Tournaments | Not yet |
| Village and lord errands | Yes |
| Vassal, land, marriage | Yes, plus faith and house politics |
| Sieges | Yes, by the gate. No ladders or towers |
| Own kingdom | Yes, plus laws, petitions, plots, tribute and an ending |
| Building in villages | Not yet |
| Prisoners and ransom | Lords only |
| Multiplayer | Never |

## Who makes what

Claude owns the code and checks everything. Nyx (ChatGPT) writes people, talk, events, research and portraits to the formats in `nyx/`, on `nyx/...` branches.

## Next

Steps 3 and 4 of the political engine; what you build showing in the streets; elephants; tournaments; her 110 origins.

## Still missing in the art

Every lord and relative has a portrait. The four princes' halls and the crowning at Goa and Madras still use shared paintings. Nyx's first set came with names and pictures shuffled, so `tools/take_paintings.py` holds the right pairs. Lords' ages were changed where the painting is clearly younger and the man is little known.

## People

Everyone is the same MakeHuman person, posed into the game's skeleton (`tools/mh.py`), so necks, shoulders and hands keep human proportions. Clothes are cut from the body's own surface. 17 ready-made faces, and one man and one woman you can shape. Lashes, beards and eyes stop being drawn at a distance. A 25 v 25 fight draws about 1.69 million triangles, against 1.52 million in 0.6.0 (`tests/weight_test.gd`).

## Pictures

Three settings. **Best** uses the newer renderer, with soft shadows, a moving sky and wet ground. **Fast** uses the old one. **Automatic** (the start) uses the newer one only on a separate graphics card. Automatic sheds soft corner shading, edge smoothing, shadow reach, grass and then size as it needs to. In software here, a 10 v 10 takes 384 ms a picture on step 1, 205 on step 4 and 120 on step 6 (`tests/cost_test.gd`); real graphics chips will differ. Settings can show the speed in a fight.

## Minimum computer assumed

Windows 10, 64-bit, 4-core processor, 8 GB memory. For Automatic: a graphics chip from about 2018 onwards with Vulkan. For Fast: anything with OpenGL 3.3. 0.8.0 lagged on an i5 laptop at 10 v 10. 1.0 ran there, with jerky cities and one crash. 1.1 was played there too, with slow loading and no crash reported.
