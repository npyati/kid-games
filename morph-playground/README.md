# Morph Playground

A 3D sandbox. You turn into creatures and monsters, walk around five worlds, go into the houses, and knock everything down. Everything in a world is made of blocks that fall when you hit them, and the people and animals who live there flop like ragdolls and then stand back up. Knocking things down gives XP, and every level unlocks a new morph.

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

There are 33 morphs. You start with the Runner. Morph number N unlocks at level N, in this order:

1. Runner, 2. Wolf, 3. Boulder, 4. Eagle, 5. Robot, 6. Fox, 7. Snowball, 8. Sand Worm, 9. Parrot, 10. Tiger, 11. Alien, 12. Beach Ball, 13. Stag, 14. Owl, 15. Slime, 16. Bear, 17. Yeti, 18. Horse, 19. Bat, 20. Iron Ball, 21. Lion, 22. Cyclops, 23. Glow Serpent, 24. Pumpkin, 25. Shade, 26. Elephant, 27. Shadow Hound, 28. Hornback, 29. Eyeball, 30. Lava Golem, 31. Stone Titan, 32. Dragon, 33. Abyss Worm.

The monsters are original designs for this game.

Each morph belongs to one of five families, and each family moves in its own way:

- **Walkers** (Runner, Robot, Alien, Yeti, Cyclops, Shade, Lava Golem, Stone Titan): Punch, Combo, Uppercut, High Kick, Spin Kick, Stomp, Ground Slam, Charge, Backflip, Front Flip, Tornado, Super Jump, Belly Flop, Wave, Dance.
- **Beasts** (Wolf, Fox, Tiger, Stag, Bear, Horse, Lion, Elephant, Shadow Hound, Hornback): Bite, Paw Swipe, Pounce, Rear Up, Tail Whip, Charge, Howl, Backflip, Barrel Roll, Dig, Super Jump, Sit, Shake.
- **Fliers** (Eagle, Parrot, Owl, Bat, Dragon): Peck, Wing Gust, Dive Bomb, Sky Launch, Barrel Roll, Loop, Wing Spin, Screech, Swoop, Egg Drop, Flap Dance.
- **Rollers** (Boulder, Snowball, Beach Ball, Slime, Iron Ball, Pumpkin, Eyeball): Boost, Mega Bounce, Meteor, Shockwave, Spin Storm, Drill, Hop, Pinball.
- **Worms** (Sand Worm, Glow Serpent, Abyss Worm): Chomp, Tail Slam, Burrow, Tower Roar, Rear Slam, Charge, Whirl, Sky Leap, Wiggle.

Most morphs also have their own special move (for example the Dragon's Fire Breath, the Shade's Shadow Dash and the Abyss Worm's Abyss Roar).

**The Runner** is different. It has one attack, Punch, and five weapons that it holds in its hand: Sword, Hammer, Blaster, Rocket and Boom Bat. It also has Wave and Dance. It has no special move.

The morph picker shows a picture of every morph. The pictures are snapshots of the real 3D models, taken one per frame while the picker is open. Locked morphs show as dark grey pictures with the level that unlocks them.

## Levels

- 1 XP for every block knocked down, 4 XP for every wanderer sent flying.
- Level L needs `30(L-1) + 6L(L-1)` XP in total. Level 2 takes 42 XP and level 33 takes 7,296.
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
- **Animation.** Each family has a rig of joint positions. Walking is worked out from foot placement (two-bone leg solving), so feet land on the ground instead of sliding. Moves are lists of key poses. The same joints are driven by a ragdoll simulation when a character flops, and the two are blended when it stands back up.
- **Blocks.** Standing blocks sit in a grid lookup for fast collision checks. Knocked blocks become simple rigid bodies that tumble and settle flat.
- **World building.** Each world has a plan in `PLANS`. The height map code sits between `TERRAIN-BEGIN` and `TERRAIN-END` comments so a script can pull it out.
- **State.** Game state is in top-level variables and functions (`player`, `bricks`, `chars`, `settings`, `loadWorld(i)`, `setMorph(i)`, `playerMove(i)`, `startPlay()`), so tests can read and drive it directly.

## Saved data

One `localStorage` key: `morphplayground.v1`. It holds XP, the music and sound switches, the graphics level, the wanderers setting, the look setting, the last morph and world, and the highest "smashed" percentage for each world. Every value is checked for type and range when loaded, and bad values fall back to defaults. All storage access is wrapped in try/catch.

## Testing notes

Tested in headless Chrome driven by a script:

- Every move of all 33 morphs in Brick Town, and a subset in the other four worlds, with no errors and no broken positions.
- Frame rate of 57 to 60 in all five worlds on a laptop with Intel Iris Xe graphics.
- Walking into a house, jumping inside it, smashing it from inside, and morphing into a Stone Titan indoors.
- Starting from level 1 and levelling up by punching things.
- A pretend controller (a fake gamepad object) for the menu, playing, pausing and disconnecting. A real controller has not been tried yet.
