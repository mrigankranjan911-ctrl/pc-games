# Talwar (working title): design

Mount & Blade: Warband, but richer, in the India of March 1658. Asked for by Mrigank on 30 Dec 2026. Free hand on design.

## Where it stands: 0.5.0

One kingdom, Dara Shukoh's, from first steps to the throne. The other kingdoms are alive on the map (they trade, fight, take cities and send armies) and are visited through menus.

- Agreed: sword fighting approved at 0.1.0. Straight through to 0.5 without stopping for approval. One kingdom end to end, then the rest.
- Riding and bows: at most 3 rounds of fixes after Mrigank plays them. Used: 0. Fallback: horses for travel and charges only, and fights on foot.

## What the player does, by stage

1. **Nobody.** A few men and a borrowed horse. Bandits, village errands, trade.
2. **Captain.** Hired by lords, joined by companions, known in the towns.
3. **Sworn man.** An oath, villages, sieges, politics, marriage into a house.
4. **King.** A city in your own name. Laws, governors, petitions, plots, and everybody's armies.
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

Nyx's night batch; the other town styles (Rajput, Deccani, southern temple, eastern river, foreign quarter) one kingdom at a time; muskets and elephants; tournaments; building in villages.

## Still missing in the art

About 38 lords have a painted shield instead of a portrait until Nyx's arrive.

## Minimum computer assumed

Windows 10, 64-bit, 4-core processor, 8 GB memory, graphics from about 2017 onwards that support OpenGL 3.3.
Not yet proven on a real laptop.
