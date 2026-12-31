# Talwar (working title): design

Mount & Blade: Warband, but richer, in the India of March 1658. Asked for by Mrigank on 30 Dec 2026. Free hand on design.

## Where it stands: 1.0.0

All 17 kingdoms, from first steps to their thrones. You can start in any of the 27 cities, and every city and village can be walked in.

- Agreed: sword fighting approved at 0.1.0. Straight through to 0.5 without stopping for approval. One kingdom end to end, then the rest.
- 1.0.0: Mrigank, 31 Dec 2026: "lets do all the other kingdoms, right now. We will iterate as the time goes."
  - Towns (`landmarks.gd`, `town.gd`): ten styles (Mughal, Rajput, Deccani, Maratha, forest, southern, Malabar, foreign, eastern, Ahom) with their own temples, mosques, churches, squares and palaces. Every other city outside the Mughal lands is built the other way round. Four ports have a foreign quarter. Seven kinds of village house. People dress by country (`town_scene.gd`, WEAR) and have their own street talk (`data/street_lands.txt`).
  - Royal tasks (`crowns.gd`, `crown_pages.gd`, `data/missions.txt`): four for each ruler. The third and fourth need an oath. Each ends in a choice that moves lords, communities, garrisons, wars and peaces. One is a duel in Madurai, another the duel at Wai.
  - Thrones (`data/thrones.txt`): three ways in. Heir: all four tasks, 70 with the ruler, 400 renown, and the whole kingdom comes with its wars. Coup: needs an oath, odds shown, 5 to 85 in 100, and it leaves you with low standing. Storm: any city, as before. Then each old throne asks for its own things before it crowns you (its city, a community's goodwill, money, a duel), and gives a custom with a good and a bad side for as long as you hold its capital.
  - 26 lords and 18 relatives more (106 and 60), and 34 events that belong to one kingdom each.
- 0.8.0: asked for by Mrigank, who found beards and hair "still looking painted on" and hands "not gripping any of the weapons". Fingers now close round whatever is held (`grip.gd`), spears are held in both hands, bowstrings and shield cords run to the fist. Hair and beards are strands grown on the skin (`tools/strands.py`); women wear a knot or a long plait. Clothes have quilting, sword belts, buckles, daggers, purses and gold thread, and women have necklaces, earrings, bangles, anklets and a brow jewel. No free Mughal hair, beards or soldiers were found, so all of it is made here. Cost: 50 men are 713 thousand triangles (627 in 0.7.0).
- 0.9.0: Mrigank's first fights, on a company i5 laptop: too fast and too deadly, hard to tell what a blow did, and lag at 10 v 10.
  - Pace: wind-up 0.34 to 0.46 s, swing 0.36 to 0.42 s, running 4.4 to 4.0 m/s. A blow gives itself away for longer. One man at a time swings at you (two on Veteran and Wild), and after a wound they leave you a breather. You take 45, 60 or 85% of the harm by level. A beginner's stand-in (`tests/pace_test.gd`) lives 13.9 s after his first wound in a duel with a Soldier (8.1 before) and wins 70% (33% before). Settings has Fights: Slower, Normal, Faster.
  - Hits (`hits.gd`, `Hud.mark`): blood from soft places and stains that grow with the wound, sparks and a clank on mail and plate, a ring on a helmet, the damage by the crosshair, his health over his head, and a red arc for where a blow on you came from. The Janta version has dust instead of blood.
  - Lag (`look.gd`): six steps of detail, chosen by watching the time each picture takes. Graphics built into the processor start on step 4.
- 0.7.0: the people were redone after Mrigank called their looks a problem ("necks are too long, and they just don't look human"). Bodies, hands and faces now come from one real human model with photo skin, in the game and in the character editor. Cities were left alone: "fine for now".
- Riding and bows: at most 3 rounds of fixes after Mrigank plays them. Used: 0. Fallback: horses for travel and charges only, and fights on foot.

## What the player does, by stage

1. **Nobody.** A few men and a borrowed horse. Bandits, village errands, trade.
2. **Captain.** Hired by lords, joined by companions, known in the towns.
3. **Sworn man.** An oath, villages, sieges, politics, marriage into a house.
4. **King.** A city in your own name, or a whole kingdom left to you or stolen, and the crowns of old thrones. Laws, governors, petitions, plots, and everybody's armies.
5. **Emperor.** Crowned in Delhi. Then every king has to kneel, or you lose it.

## The rules that matter

- **Blocking is by timing.** Click just before the blow lands. Any side will do. Too early tires the arm; at the last moment the attacker reels.
- **Weapons:** sword, spear, axe, mace, bow; shields and armour in several weights. Weight slows you.
- **Horses** have a mind of their own about stopping and turning. A gallop needs room.
- **Sieges:** surround, starve, parley, or prepare a ram, a felled tree, guns, a mine or a friend inside. The way in is always the gate, then the streets. No ladders and nobody rides.
- **Love** starts at 18, and everybody can refuse. Hindu men may have any number of wives, Hindu, Buddhist or Jain. Muslim men four, of any faith. Christian men one. Highborn women live unmarried with you only if they love you dearly, and the house takes offence unless you're Emperor.
- **Skills:** sword, command, trade, talk, charisma, scouting.
- **Communities** each hold their own opinion of you, moved by what you do and what laws you pass.
- **Ruling:** standing runs from 0 to 100. Kind laws cost money, hard ones cost loyalty. Low standing brings plots, lost lords and lost cities. In tests over two years, kind kings held nearly everything, middling ones lost some, and hard ones were left with one city.
- **Who you are:** four pages. Your people, faith and home; a face you shape with sliders, which is the face that fights and walks about; a past of eight picks (63 so far, some only open to some people), each with something good and something bad; and a last look.
- **Your past is remembered.** Lords, companions and relatives bring it up once each, when they meet you, know you or love you, and lords who come to fight you use it. Your answer counts. Some picks bring their own events. The last pick is a vow that the game checks: keeping it gives 40 renown and two skill points, and breaking it costs you. A two-year vow is 730 days.
- **People in the street** have something to say if you stop them.
- **Two versions, one switch.** Full: nights fade to black. Janta (U/A): no lovers and no nights in camp.

## Warband, feature by feature

| In Warband | Here |
| --- | --- |
| Directional melee, shields | Yes, but blocks are by timing |
| Mounted fighting, archery | Yes. Crossbows and throwing: not yet. Muskets: not yet |
| Troop trees | Yes |
| Map, parties, bandits, trade | Yes, with real distances and prices that move |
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

Companions, relatives and village stories written one at a time (`nyx/REDO.md`; what's on `nyx/night` so far is still mostly repeated, so it isn't in); throne-room and crowning paintings from Nyx (`nyx/KINGDOMS.md`); children in the streets; muskets and elephants; tournaments; building in villages.

## Still missing in the art

26 new lords and 18 new relatives show a shield until Nyx paints them. Court and crowning pages share a few paintings until hers arrive (the game picks up `court_mewar.jpg`, `crown_rajput.jpg` and so on by name). Everyone else has a portrait. Nyx's came with names and pictures shuffled, so `tools/take_paintings.py` holds the right pairs. Lords' ages were changed where the painting is clearly younger and the man is little known.

## People

Everyone is the same MakeHuman person, posed into the game's skeleton (`tools/mh.py`), so necks, shoulders and hands keep human proportions. Clothes are cut from the body's own surface. 17 ready-made faces, and one man and one woman you can shape. Lashes, beards and eyes stop being drawn at a distance. A 25 v 25 fight draws about 1.69 million triangles, against 1.52 million in 0.6.0 (`tests/weight_test.gd`).

## Pictures

Three settings. **Automatic** (the start) and **Best** use the newer renderer, with soft shadows, a moving sky and wet ground. **Fast** uses the old one. Automatic sheds soft corner shading, edge smoothing, shadow reach, grass and then size as it needs to. In software here, a 10 v 10 takes 384 ms a picture on step 1, 205 on step 4 and 120 on step 6 (`tests/cost_test.gd`); real graphics chips will differ. Settings can show the speed in a fight.

## Minimum computer assumed

Windows 10, 64-bit, 4-core processor, 8 GB memory. For Automatic: a graphics chip from about 2018 onwards with Vulkan. For Fast: anything with OpenGL 3.3. 0.8.0 lagged on an i5 laptop at 10 v 10. 0.9.0 hasn't been tried there yet.
