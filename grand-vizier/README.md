# The Grand Vizier

A 3D desert adventure with a story, in plain WebGL 2 (one file, no libraries). The wells of the city of Alzara are drying up. The Sultan sends you, his Grand Vizier, to find the Treasure of the Ancient Ones and the Water Stone, which can fill every well in the land.

## The story

1. Walk up the grand avenue to the palace with the golden dome and talk to **Sultan Kadir** in the throne room.
2. **Farida the map seller** in the Grand Bazaar has the only map of the deep desert. She wants **3 Ancient Coins** for it. Skeleton warriors in the dunes drop them, and so do clay pots.
3. Win the three seals from the three guardians, and take each one back to the Sultan for a reward:
   - **The Skeleton King** (Moon Seal): a tall skeleton in golden armor with a crown, asleep on his throne at the back of the **Ruined Fortress** (out the west gate). He has 6,000 health. He calls up skeleton warriors at two-thirds and one-third health, and every third attack is a ground slam (jump or step back).
   - **The Roc** (Sky Seal): a giant, brightly colored condor with a wingspan of about 24 m and **20,000 health**. It nests on the tallest spire of **Eagle Rocks** (out the east gate). It circles, dives at you talons-first, lands and pecks. Shoot it with your bow while it flies (arrows aimed near it home in on it), and use your scimitar when it lands.
   - **Dunemaw** (Sun Seal): a gargantuan sandworm with **50,000 health**, a round lamprey mouth full of rings of teeth, no eyes, and rows of spikes down its back. It lives under the **Sea of Sand** (south). It swims under the sand toward you (watch the hump), the ground shakes, and it bursts out. Up out of the sand, it rears up and bites down. Hit its body any time it's up. Hit its mouth after it bites the ground for double damage.
4. With all three seals, go north to the **Tomb of the Ancient Ones**, a stepped pyramid with stairs up its north face. The seals open its door. Inside are the Spirit of the Ancient Ones, a chest of 1,000 gold, and the Water Stone.
5. Bring the Water Stone to the Sultan. The fountains flow again, and there are fireworks over the city.

After the story, the guardians come back for rematches (worth gold) once you've gone far enough away from their lairs.

## Places and people

- **Alzara:** giant streets, a walled city with four gates, houses, minarets, the Great Library, and the palace with gardens, pools and a throne room. Guards, walkers, kids playing tag around the fountain, and a camel caravan.
- **The Grand Bazaar:**

  | Trader | Sells or trades |
  |---|---|
  | Hakim | Scimitars and armor |
  | Samira | Bows |
  | Farida | The map |
  | Tariq | A magic carpet, 400 gold |
  | Mina | Bread |
  | Baba Yusuf | Free mint tea that heals you all the way |
  | Omar | Buys Ancient Coins |
  | Jamila | Trades bread for coins |
  | Hana | Pomegranates |

  There are also spice sellers and other merchants. A gold star floats over anyone who has something important for you.
- **The desert:** dunes, roads, old ruins with pots to smash, and three nomad camps where you can drink, buy bread, and hear tips. There is also an oasis to drink from.

## Gear

| Kind | Levels |
|---|---|
| Scimitars | Bronze 100 · Steel 200 (40) · Damascus 350 (150) · Golden 600 (400) · Moonblade 1000 (1000) |
| Armor | Silk robes · Leather vest (30) · Chain mail (120) · Golden scale armor (350) |
| Bows | Short 80 · Horn 180 (80) · Falcon 350 (300) |

The Princess gives you +2 max health after your first and second seals.

## Controls

| | Controller (Xbox layout) | Keyboard and mouse |
|---|---|---|
| Walk / look | Left stick / right stick | WASD / mouse |
| Run | LT or click L3 | Shift |
| Talk, drink, open, jump | A | E (Space jumps) |
| Swing scimitar | RT | F or left click |
| Shoot bow | RB | R or right click |
| Eat bread | X | Q |
| Magic carpet | Y | C |
| Map | View | M |
| Menu | Start | Esc |

The whole menu works with the d-pad or stick, A and B. Damage numbers pop up when you hit things, and big bosses show a health bar at the top of the screen. The gold arrow at the top always points to where the story wants you to go next.

## Being kind to kids

There's no gore. Skeletons crumble into dust. If your health runs out, you're "knocked out": the palace healers or a kind nomad carry you to safety with full health, and you keep everything. The menu's **Skeletons** setting can be normal, easy (fewer skeletons, everything hits softer, and the Roc and Dunemaw are slower), or off. Bosses still appear when skeletons are off, since they're the story.

## Saved data

`localStorage` key `grandvizier.v1`: settings (music, sounds, invert look, skeletons) and progress (gold, coins, bread, gear, carpet, hearts, story flags, seals). Every value is checked when it loads. "Start over" in the menu resets progress.

## How it's built

- **The world:** 960 m square, built in 40 m cells. Terrain code (ridged dunes, roads, the oasis, edge mountains) sits between `TERRAIN-BEGIN` and `TERRAIN-END` so a Node script can check it.
- **The bosses:** Dunemaw's body is a curve sampled into 46 rings, 3.4 m apart, each drawn with one ring mesh. The Roc and Dunemaw are state machines in `updateRoc` and `updateWorm`.
- **Performance:** about 2 ms per frame on laptop integrated graphics. There's no frame cap, so the game runs at the screen's refresh rate (60, 120, 144 Hz…).
