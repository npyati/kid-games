# Morph Playground

A 3D sandbox. You turn into monsters and machines, walk around five worlds, go into the houses, and knock everything down. Everything in a world is made of blocks that fall when you hit them, and the people and animals who live there flop like ragdolls and then stand back up. Knocking things down gives XP, and every level unlocks a new morph.

There is no way to lose. Nobody gets hurt, and a world can be rebuilt at any time.

Play it at https://npyati.github.io/kid-games/morph-playground/ or open `index.html` straight from disk.

## Controls

| What | Controller | Keyboard and mouse |
|---|---|---|
| Move | Left stick | W A S D |
| Look | Right stick | Mouse (click the game first) |
| Jump (fliers: hold to flap up, let go to glide) | A | Space |
| Do the yellow move | X or right trigger | J or click |
| Pick a move | D-pad left and right | Z and C, or the mouse wheel. Number keys do a move straight away |
| Special move | Y | K or right click |
| Flop like a ragdoll, press again to stand up | B | F |
| Next and previous morph | LB and RB | Q and E |
| All morphs, with pictures | D-pad up or View | Tab or M |
| Surprise morph | D-pad down | |
| Rebuild the world | Pause menu | R |
| Pause | Start | Esc or P |

The whole menu works with the d-pad or stick plus A (choose) and B (back). A toast shows when a controller connects or disconnects, and the game pauses if it disconnects while playing. Browsers only allow sound after a click or key press, so a "Click once to turn on sound" note shows until then.

## Morphs

There are 27 morphs: monsters and machines, plus the Runner you start as. The animals (wolves, tigers, eagles and so on) are not morphs. They live in the worlds as wanderers.

The morph picker is split into sections and shows a picture of every morph. The pictures are snapshots of the real 3D models, taken one per frame while the picker is open. Locked morphs show as dark grey pictures with the level that unlocks them.

| Section | Morphs |
|---|---|
| Hero | Runner |
| Kaiju | Kaiju, Stone Titan, Lava Golem, Hydra (three heads) |
| Sea Monsters | Megalodon (a giant shark), Kraken |
| Worms and Serpents | Sand Worm, Glow Serpent, Void Serpent (a giant sea serpent), Abyss Worm |
| Winged Monsters | Fang Bat, Gargoyle, Dragon |
| Creatures | Goblin, Alien, Shadow Hound, Yeti, Cyclops, Hornback, Shade |
| Blobs | Slime, Pumpkin, Eyeball |
| Machines | Robot, Tank, Fighter Jet |

All of the monsters are original designs for this game. The Kaiju is our own giant reptile with glowing back plates and a nose horn, and the Void Serpent is our own star-speckled sea serpent. They are not copies of characters from other games or films.

Morph number N unlocks at level N, in this order:

1. Runner, 2. Goblin, 3. Slime, 4. Fang Bat, 5. Robot, 6. Sand Worm, 7. Tank, 8. Alien, 9. Shadow Hound, 10. Pumpkin, 11. Yeti, 12. Gargoyle, 13. Megalodon, 14. Cyclops, 15. Glow Serpent, 16. Eyeball, 17. Fighter Jet, 18. Hornback, 19. Shade, 20. Kraken, 21. Hydra, 22. Lava Golem, 23. Stone Titan, 24. Dragon, 25. Void Serpent, 26. Kaiju, 27. Abyss Worm.

Each morph has a short list of moves, depending on how it is built:

- **Walkers** (Goblin, Robot, Alien, Yeti, Cyclops, Shade, Lava Golem, Stone Titan, Kaiju): Punch, Uppercut, Spin Kick, Ground Slam, Charge, Super Jump, Dance.
- **Four-legged** (Shadow Hound, Hornback, Hydra, and the Kraken, which walks on its tentacles): Bite, Paw Swipe, Pounce, Tail Whip, Charge, Howl, Super Jump.
- **Fliers** (Fang Bat, Gargoyle, Dragon): Peck, Wing Gust, Dive Bomb, Sky Launch, Swoop, Egg Drop. Hold jump to flap up and let go to glide.
- **Rollers** (the Blobs): Boost, Mega Bounce, Shockwave, Spin Storm, Pinball.
- **Worms and the Megalodon**: Chomp, Tail Slam, Burrow, Charge, Sky Leap. The Megalodon swims across the land, and across the sea on Castle Island.
- **Tank**: Cannon, Rapid Fire, Turbo Ram, Jump Jets, Donut Spin. It drives straight through buildings.
- **Fighter Jet**: Missile, Machine Guns, Dive Bomb, Barrel Roll, Loop, Bomb Drop. It flies like the other fliers: hold jump to climb.

Every morph except the Runner also has its own special move (for example the Kaiju's Plasma Breath, the Hydra's Triple Fire, the Kraken's Ink Blast, the Tank's Mega Shell and the Jet's Sonic Boom).

**The Runner** has one attack, Punch, and five weapons: Sword, Hammer, Blaster, Rocket and Boom Bat. It also has Dance. While walking or running it carries the chosen weapon steady in front instead of swinging it.

The wanderers still use the longer move lists (waving, sitting, shaking and so on).

## Levels

- 1 XP for every block knocked down, 4 XP for every wanderer sent flying.
- Level L needs `30(L-1) + 6L(L-1)` XP in total. Level 2 takes 42 XP and level 27 takes 4,992.
- In testing, a player who walks up to things and punches them reached level 2 in about 24 seconds and level 4 in about 44 seconds.
- XP is saved, so unlocked morphs stay unlocked.

## Worlds

| World | What is there |
|---|---|
| Brick Town | Streets of houses and tall towers you can walk into, cars, trees, lamp posts, crate and barrel stacks |
| Red Rock Canyon | A sandstone village, rock towers, stone arches, cactus, a giant pyramid |
| Frost Castle | An ice castle with a keep you can enter, wooden cabins, igloos, pine trees, snowmen |
| Moon Base | Low gravity. Domes, a control tower, dishes, solar panels, glowing crystals |
| Castle Island | A castle on an island in the sea, a lighthouse, beach huts, palm trees |

**Buildings.** Every building is hollow with thin walls, an open doorway, windows, and a floor slab every two rows of blocks. Inside there is a bed, a bookshelf, a sofa, a table with chairs and sometimes a crate. All of it can be smashed. When you are indoors the camera moves in close and stays inside the room. If you jump you bump your head on the ceiling. If you morph into something too tall for the room, you burst through the roof.

**Falling down.** Each block remembers which blocks it rests on. When half of them are gone it falls, and so does whatever was resting on it, so taking out the walls of a ground floor brings the upper floors down.

**Other things.** Green pads bounce you into the sky. Red barrels explode and set off other barrels nearby. Wanderers (people and animals) walk around, sometimes wander into houses, and get back up after being knocked over. The Settings menu can set wanderers to None, Some or Lots.

## Settings

- Music on or off, sound effects on or off (separate).
- Graphics: Low, High or Ultra. Ultra has the most triangles and the sharpest picture. The game also lowers its own resolution a little if the frame rate drops below about 42.
- Wanderers: None, Some, Lots.
- Look up and down: Normal or Flipped.

## How it works

One file, `index.html`, with inline CSS and JavaScript. Plain WebGL 2, no libraries. The only outside request is the Google Fonts link (Bungee and Chakra Petch), and the game still works without it.

- **Drawing.** Every mesh is drawn with instancing. There is a shadow map, a sky shader with clouds and stars, fog, and particles. Far-away things use simpler copies of their meshes. Things outside the view are skipped.
- **Models.** All models are built in code from curved surfaces, tubes, ellipsoids and rounded boxes. Nothing is loaded from image or model files.
- **Animation.** Each kind of body has a rig of joint positions. Walking is worked out from foot placement (two-bone leg solving), so feet land on the ground instead of sliding. Moves are lists of key poses. The same joints are driven by a ragdoll simulation when a character flops, and the two are blended when it stands back up.
- **Blocks.** Standing blocks sit in a grid lookup for fast collision checks. Knocked blocks become simple rigid bodies that tumble and settle flat.
- **World building.** Each world has a plan in `PLANS`. The height map code sits between `TERRAIN-BEGIN` and `TERRAIN-END` comments so a script can pull it out.
- **State.** Game state is in top-level variables and functions (`player`, `bricks`, `chars`, `settings`, `loadWorld(i)`, `setMorph(i)`, `playerMove(i)`, `startPlay()`), so tests can read and drive it directly.

## Saved data

One `localStorage` key: `morphplayground.v1`. It holds XP, the music and sound switches, the graphics level, the wanderers setting, the look setting, the last morph and world, and the highest "smashed" percentage for each world. Every value is checked for type and range when loaded, and bad values fall back to defaults. All storage access is wrapped in try/catch.

## Testing notes

Tested in headless Chrome driven by a script:

- Every move of all 27 morphs in Brick Town, and a subset in the other four worlds, with no errors and no broken positions.
- The sectioned morph picker with a pretend controller, the Megalodon in the sea, the Fighter Jet climbing and firing, and loading a save that names a morph which no longer exists (it falls back to the Runner).
- Frame rate of 57 to 60 in all five worlds on a laptop with Intel Iris Xe graphics (measured before the monster roster change; the last run was on battery power, which capped the browser at 30).
- Walking into a house, jumping inside it, smashing it from inside, and morphing into a Stone Titan indoors.
- Starting from level 1 and levelling up by punching things.
- A pretend controller (a fake gamepad object) for the menu, playing, pausing and disconnecting. A real controller has not been tried yet.
