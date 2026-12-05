# Bone Hunters (Roblox)

A monster-hunting survival game for Roblox. You start at a base camp in the middle of a big island. Go out, fight monsters for gold, and spend it at the camp's shops. Ten bosses live in lairs around the island; each one drops its bone. Bring all 10 bones and the Dragon Gate opens so you can fight the strongest monster of all, the **Eternal Dragon**.

Unlike the other games in this repo, this one isn't played in a browser. It's a Roblox place file you open in Roblox Studio and publish to Roblox.

## What's in it

- **The island**: a **big** island (about 2,200 studs across; it takes over a minute to walk from camp to the coast) with **huge biomes**, so getting to a new kind of land takes a real walk. Rolling green hills around camp, big rocky **mountain ranges** with snowy peaks (up to about 190 studs high) farther out, winding valleys (some lead to boss lairs, some don't), about 10 **lakes**, beaches, swamp, desert, snowfields, dark woods and a volcano. Steep slopes are bare rock and the peaks are covered in snow.
- **Trees and plants**: tall oaks with thick trunks, branches and leafy crowns, white birches, layered pine trees (snow-covered in the mountains), twisted dead trees in the swamp and dark woods, cactuses in the desert. Bushes, flowers, mushrooms (glowing ones in the dark woods), fallen logs and boulders. No trees above the tree line.
- **Weather and wildlife**: clear days, rain, and thunderstorms with lightning and darker skies. Snow falls in the mountains, fog hangs in the swamp, fireflies come out at night, and butterflies and birds fly by during the day.

- **Base camp** (safe: monsters can't come in) with a wooden fence all around, one big entrance gate with a BASE CAMP sign and torches, lanterns on the fence, a campfire with log benches, tents, barrels, crates and hay, a stone path, banners, a weapon rack, an armor stand, a potion shelf, and three shacks, each with a **shopkeeper** (Grizzle the Smith counts his coins, Lila the Armorer writes in her ledger, Mystic Moe checks his potions; they look up, wave and say hello when you walk over):
  - **WEAPONS**: 50 weapons bought with gold: swords, daggers, axes, hammers, spears, katanas, scythes and magic staffs that shoot. Prices climb steeply (the Dragonslayer Greatsword costs 266,000), and glowing weapons and a few specials cost extra.
  - **ARMOR**: 10 armor sets bought with gold. They add health and show on your character.
  - **MAGIC**: Mystic Moe's shop, with two pages:
    - **Spell Book**: 11 spells bought with gold. Put up to 3 on your spell bar and cast them with **Q, R, F** (D-pad left/up/right on a controller, or tap the spell buttons). Each spell has a cooldown, and damage spells get stronger as your weapon does.

| Spell | Gold | What it does |
|---|---|---|
| Fireball | 150 | Shoots a fireball that explodes |
| Healing Light | 400 | Heals 40% of your health |
| Wind Dash | 800 | Dash forward super fast |
| Super Jump | 1,200 | Jump way up high |
| Ice Blast | 2,000 | Freezes monsters around you (bosses shake it off sooner) |
| Lightning Strike | 5,000 | Zaps up to 4 monsters near you |
| Speed Boost | 9,000 | Run 50% faster for 8 seconds |
| Stone Shield | 18,000 | Take 70% less damage for 6 seconds |
| Poison Cloud | 35,000 | A cloud that hurts monsters inside it |
| Meteor | 70,000 | Calls down a giant meteor where you aim |
| Dragon's Breath | 150,000 | Breathe fire in front of you |

    - **Morphs**: 14 morphs bought with **Robux** (Goblin, Skeleton, Skeleton Knight, Werewolf, Ghost, Tree Jumper, Troll, Frost Golem, Dark Ninja, Mummy, Yeti, Lava Imp, Bog Slime, Pumpkin Head), each with a small bonus like speed, health or jumping. The 15th, the Eternal Dragon morph, is free for beating the Eternal Dragon. Every morph is also a creature you can fight somewhere on the island.
  - **Bone Altar**: shows which boss bones you have.
- **Monsters** get tougher (level 1 to 10) the farther you go from camp, and each kind of land has its own:

| Land | Day | Night |
|---|---|---|
| Grassland and forest | Goblins, trolls, Skeleton Knights, skeletons | **Werewolves**, ghosts, Pumpkin Heads |
| Rocky hills and storm peaks | Trolls, Skeleton Knights, skeletons | Werewolves, skeletons, ghosts |
| Dark woods and ruins | Skeletons, Dark Ninjas | Ghosts, Dark Ninjas, werewolves |
| Swamp | Bog Slimes, goblins | Bog Slimes, ghosts, werewolves |
| Desert | Mummies, skeletons | Mummies, skeletons, werewolves |
| Snowy mountains | Yetis, Frost Golems | Yetis, Frost Golems, werewolves |
| Around the volcano | Lava Imps | Lava Imps, werewolves |

  - Monsters aren't everywhere: only one is around you at a time in the day (two at night), and they show up now and then, so exploring is calm between fights. Each one is a little different in size; **Big** ones are tougher and drop more gold, **Small** ones are easier.
  - Hitting a monster sends sparks flying and knocks it back a bit; when you get hit, the screen shakes.
  - Night monsters (werewolves, ghosts, Pumpkin Heads) vanish at sunrise. Days last 5 minutes and nights a bit over 3. Night is darker and bluer, with stars and a moon, and a big "NIGHT FALLS" banner.
  - No monsters show up in the **safe lands** around camp (about 165 studs from the middle). They start appearing past that, and get stronger the farther out you go.
  - Trolls, Skeleton Knights, Frost Golems and Yetis only show up a bit farther out (level 2 and up).
  - **Tree jumpers**: lizards with sharp teeth that leap out of trees at you. The leaves shake and a red "!" shows just before they jump. They hit hard.
  - **Smooth, detailed bodies**: monster and morph bodies are made of smooth, rounded oval shapes, with hard edges kept only for weapons, armor and crowns. With high-detail meshes on (see Best graphics), creatures near you get high-polygon bodies: shaggy **fur** on werewolves, Moonfang, yetis and Frostclaw, bumpy **scales** on tree jumpers, the Jawsnapper Queen, the Ember Scorpion and the dragon, and smooth muscled skin on everyone else.
  - **Real animations**: every monster has elbows, knees, hands and feet. They breathe and look around when idle, bend their knees when they run, and each kind has its own attack: goblins and trolls smash with clubs, Skeleton Knights and Dark Ninjas slash, werewolves, ghosts and mummies swipe with both claws, golems and yetis slam the ground, lizards, bears and the dragon lunge to bite, and the scorpion strikes with its tail. They flinch when you hit them and fall to their knees when beaten.
  - Monsters really chase you: a red "!" pops up when one spots you, they run with long strides and pumping arms (four-legged ones gallop), aim for where you're heading, and sometimes pounce with a quick dash. Sprinting always gets you away.
- **Your character's animations** (on top of Roblox's own walk and run): with a weapon out and standing still you crouch into a ready stance with the weapon in guard and breathe; you tuck your legs and put your arms out when you jump and bend your knees when you land; you flinch back when you get hit; and you pump your fist and bounce when you beat a boss.
- **Sprinting**: hold Shift (left stick click on a controller, RUN button on touch) for a ninja run: arms swept back, body leaning in, dust behind you and the camera widening. A stamina bar under your health shows how long you can keep going.
- **Exploring**: there are no arrows to follow. The boss lairs are **hard to find**: each lair's valley bends partway along, other valleys lead nowhere special, and a lair's sign only shows up when you're right there. A "DISCOVERED" banner shows when you find one. There are also about 55 **treasure chests** hidden everywhere, with more gold the farther out they are. Golden chests glow and sparkle and hold 5 times as much. Every boss lair has one, sealed until you beat that boss. Each player can empty each chest once every 4 minutes, so two players exploring together both get the gold.
- **Combat**: click (or hold) to attack. Every melee weapon does the same 3-hit combo with full-body animations: (1) an **overhead chop** (raise it high, lean back, then step in, crouch and bring it down), (2) a **side slice** (twist back, then sweep all the way across), (3) a **diagonal slice** from high on one side to low on the other (the strongest hit), and then it starts again. Legs, knees, hips, back, both arms and head all move, and a glowing trail follows the blade. Magic staffs raise and thrust. You turn to face the closest monster automatically.
- **10 bosses**, each with its own lair and attacks (ground slams, charges, falling rocks or fireballs, leaps, summoning helpers). Bosses are **very strong**: lots of health, big hits, and special attacks often (faster when they're hurt). Every special attack shows a **red area** on the ground first so you can dodge. A beaten boss comes back after 3 minutes (the Eternal Dragon after 5), so you can beat it again for more gold.

| # | Boss | Lair | Good weapon to bring (#) |
|---|---|---|---|
| 1 | Goblin King | Goblin camp in the forest | 5 |
| 2 | Mossback Troll | Rocky hills | 10 |
| 3 | Jawsnapper Queen | Forest | 15 |
| 4 | Moonfang (alpha werewolf) | Dark woods | 20 |
| 5 | Bog Horror | Swamp | 25 |
| 6 | Stone Warden | Rocky hills | 30 |
| 7 | Ember Scorpion | Desert | 35 |
| 8 | Frostclaw | Snowy mountains | 40 |
| 9 | Storm Giant | Storm peaks | 45 |
| 10 | Shadow Knight | Castle ruins | 50 |
| ★ | Eternal Dragon | Inside the volcano (needs all 10 bones) | 50 |

Bosses closer to camp are easier. Their lairs are scattered around the island at greater and greater distances.

- **Gentle rules**: if you get knocked out, you wake up at camp after 3 seconds with everything you had. **Peaceful mode** (button at the top right, or P / Y on a controller) makes roaming monsters leave you alone. Bosses still fight back if you walk into their lair.

## Controls

| | Keyboard and mouse | Controller | Touch |
|---|---|---|---|
| Move / jump | WASD / Space | Left stick / A | Thumbstick / jump button |
| Attack (hold for combos) | Click | RT | Tap |
| Sprint | Hold Shift | Click the left stick (toggles) | RUN button |
| Open a shop or chest | E | X | Tap the prompt |
| Close a shop | Esc or the X | B | X button |
| Cast spells 1, 2, 3 | Q, R, F | D-pad left, up, right | Spell buttons |
| Peaceful on/off | P | Y | Peaceful button |

## How to play it (Roblox Studio)

1. Install **Roblox Studio** from https://create.roblox.com and sign in.
2. Download [`BoneHunters.rbxlx`](BoneHunters.rbxlx) and open it in Studio (File > Open from File).
3. Press **Play**. The island builds itself first (a loading screen shows the progress, about 20 to 40 seconds), then you appear at camp.
4. In Studio, every morph is unlocked so you can try them all, and saving is off unless you turn it on (below).
5. Before you press Play, the 3D view is just sky. That's normal: the island only exists while the game runs.

### Sounds

Weapon swooshes, hits, gold and equipping use sounds built into Roblox. Monster growls, boss roars, thunder, rain, wind, crickets, birds and music are empty slots in `Config.Sounds` (ReplicatedStorage > Config): in Studio open the **Toolbox**, choose **Audio**, find a free sound you like, right-click it, **Copy Asset ID**, and paste it into the matching slot as `"rbxassetid://12345"`. Empty slots are skipped.

### Best graphics

The game turns on glow, sun rays, clouds, stars, a color grade and soft shadows by itself. Two more settings make the biggest difference, and only you can change them in Studio:

- **Lighting**: the place file already sets **Lighting > Technology** to **Future** (the best mode, with real shadows from torches and lamps). If it ever shows something else, set it back in the Lighting properties and publish again.
- **High-detail meshes**: each player's screen builds its own detailed 3D shapes out of triangles (Roblox's EditableMesh) for lumpy leaf clumps, craggy rocks, bumpy bark and the creatures' fur, scales and skin, and swaps them in near you. This needs **Game Settings > Security > Allow Mesh / Image APIs** turned on (Roblox may also require the owner's account to be ID-verified to publish with it). If it's off, the game uses the plain smooth shapes and shows a one-time tip.
- **Quality**: in Studio, **File > Studio Settings > Rendering** and set **Quality Level** (and **Edit Quality Level**) to the highest number. When playing on Roblox, players set it in the Roblox menu: **Settings > Graphics Mode: Manual**, then turn the **Graphics Quality** slider all the way up.

## Putting it on Roblox

1. In Studio: **File > Publish to Roblox**, give it a name and description, and choose who can play it in Game Settings > Permissions (private, friends, or public).
2. **Saving progress**: Game Settings > Security > turn on **Enable Studio Access to API Services**. The published game saves gold, gear, bones and settings automatically. (Without this the game still works, but progress resets.)
3. **Robux morphs**: go to https://create.roblox.com, open the game, then **Monetization > Passes**. Make one Game Pass per morph (all 14 except the Eternal Dragon), give it a picture, and set a Robux price under its Sales tab. Copy each pass's ID number into `passId` for that morph in **ReplicatedStorage > Config** (in Studio), then publish again. Morphs without a pass ID show "Coming soon". The shop reads each price from Roblox, so the price you set is the one players see.
4. **Free morphs**: the account that owns the game always gets every morph free. To give them free to other accounts (brothers, sisters, friends), add their Roblox user ID numbers to `Config.FreeMorphUsers`.

Robux spent on Game Passes goes to the game's owner (Roblox keeps a share). Roblox has its own rules about selling items and about accounts under 13, so check those before turning sales on.

## How it's built

All the code is in `src/`. `python build.py` packs it into `BoneHunters.rbxlx`. The island, camp, lairs, trees and monsters are all built from code when the server starts, so the place file only holds scripts.

| File | Kind | What it does |
|---|---|---|
| `src/ReplicatedStorage/Config.lua` | ModuleScript | Every weapon, armor, morph, monster and boss, with prices and stats. Edit this to change the game's balance or names (`Config.GameName`). |
| `src/ServerScriptService/Main.server.lua` | Script | Starts everything: loading, players, shops, combat, day/night, the Dragon Gate, boss rewards. |
| `src/ServerScriptService/World.lua` | ModuleScript | Terrain (fixed seed, so the island is the same every time), camp, shacks, bone altar, boss lairs, trees, edge walls. |
| `src/ServerScriptService/Models.lua` | ModuleScript | Builds monsters and bosses out of parts with jointed legs, arms, heads, tails and wings. |
| `src/ServerScriptService/Monsters.lua` | ModuleScript | Spawning, chasing, attacks, tree-jumper ambushes, boss attacks, the dragon's flight. |
| `src/ServerScriptService/Spells.lua` | ModuleScript | What every spell does when cast, cooldowns, and buying/equipping spells. |
| `src/ServerScriptService/Gear.lua` | ModuleScript | Weapon models, armor you can see, morph bodies, stats, Game Pass checks. |
| `src/ServerScriptService/Data.lua` | ModuleScript | Saving and loading (DataStore `BoneHunters_v1`, key `p_<userId>`). Every saved value is checked and cleaned on load. |
| `src/StarterPlayer/StarterPlayerScripts/Client.client.lua` | LocalScript | Loading screen, HUD, shop windows, attack combos and swing animations, monster animations, damage numbers, boss health bar, guide marker. |

If you change scripts inside Studio, copy them back into `src/` (or tell Claude what changed) so the files here stay up to date.

### Numbers

- Weapon damage grows about 8.5% per weapon (10 for the Wooden Sword, 545 for the Dragonslayer Greatsword). Each weapon kind has its own swing speed, reach and combo.
- With the recommended weapon, each boss takes a bit over a minute of hitting (the Eternal Dragon about 3 and a half minutes), and the matching armor survives only 5 to 8 boss hits, so dodging the red areas matters.
- Monster health, damage and gold go up with their level, so better weapons come from hunting farther out.

### Not tested yet

The code was checked by a Lua parser, a Lua test of the island shape and the balance numbers, and a careful read-through, but not run inside Roblox Studio. The first Play in Studio is the real test. If something breaks, the **Output** window (View > Output) shows the error. Send that to Claude to fix.
