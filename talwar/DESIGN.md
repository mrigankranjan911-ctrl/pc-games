# Talwar (working title): design

A battle game in the spirit of Mount & Blade: Warband. Asked for by Mrigank on 30 Dec 2026.

## Where it stands

Version 0.1.0 is a **combat test only**, with rough art. Its one question: is the sword fighting fun?
Nothing else gets built until Mrigank says yes.

- Limit proposed: 3 rounds of fixes. Used: 0.
- Fallback proposed: command the warband from above instead of swinging the sword yourself.

## Waiting for Mrigank

- Setting and look. Suggested: 1520s Hindustan, stylised low-detail 3D. The test already uses it, and only the clothes and field would change.
- What matters most: fighting, building the warband, or conquering the map.
- Length of a sitting. Assumed: about an hour.
- A free hand on the rest.

## Proposed size of the full game

Battles of 40 to 60 men, one map, a few factions, hiring, looting and taking castles. No multiplayer.
Order: foot combat, then shields and spears, bows, horses, then the map.

## The fight

- Four attacks: left cut, right cut, overhead, thrust. The mouse's movement picks one, holding draws back, letting go strikes.
- Four blocks. A block works only on the matching side, facing the attacker, once the blade is up (0.07 s). Two men can still hurt you while you block one.
- A blocked attacker is thrown back for 0.52 s. That is the opening for a counter.
- Blocking while drawn back cancels the blow, which is the feint.
- Draw 0.34 s, swing 0.36 s, recovery 0.26 s, stagger when hit 0.42 s.
- Damage: 25 to 33 a blow out of 100 health. Head x1.7. Stronger moving in, weaker backing off or at the edges of the swing. Armour takes off up to 28%.
- The blade itself is traced through the air, so distance and turning matter. Reach is about 1.6 m.
- Computer fighters have one skill number. It sets how fast and how truly they block, how often they feint and how long they wait. They try to hit the side you aren't covering. At most two swing at the same man at once.
- Orders: hold, follow, charge.
- Help for the player: automatic block direction (off), red arrow showing where to block (on).

## Left out on purpose

Shields, spears, bows, horses, jumping, kicking, controller support, a tutorial, any map or story.

## Minimum computer assumed

Windows 10, 64-bit, 4-core processor, 8 GB memory, graphics from about 2017 onwards that support OpenGL 3.3.
Not yet proven on a real laptop.
