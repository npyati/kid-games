# Morph Playground

A 3D sandbox. You turn into monsters, dinosaurs and machines, walk (or swim) around six worlds, go into the houses, and knock everything down. Everything in a world is made of blocks that fall when you hit them, and the people and animals who live there flop like ragdolls and then stand back up. Knocking things down gives XP, and every level unlocks a new morph.

There is no way to lose. Nobody gets hurt, and a world can be rebuilt at any time.

Play it at https://npyati.github.io/kid-games/morph-playground/ or open `index.html` straight from disk.

## Controls

| What | Controller | Keyboard and mouse |
|---|---|---|
| Move | Left stick | W A S D |
| Look | Right stick | Mouse (click the game first) |
| Jump (fliers: hold to flap up, let go to glide) | A | Space |
| Do a move | Every move has its own button, shown on the move at the bottom of the screen: X, Y, B, RB, LB, LT and pressing the right stick, in that order | Number keys, or J or click for the yellow move |
| Pick the yellow move | | Z and C, or the mouse wheel |
| Special move | Right trigger | K or right click |
| Flop like a ragdoll, press again to stand up | Press the left stick | F |
| Next and previous morph | D-pad left and right | Q and E |
| All morphs, with pictures | D-pad up or View | Tab or M |
| Surprise morph | D-pad down | |
| Rebuild the world | Pause menu | R |
| Pause | Start | Esc or P |

The whole menu works with the d-pad or stick plus A (choose) and B (back). A toast shows when a controller connects or disconnects, and the game pauses if it disconnects while playing. Browsers only allow sound after a click or key press, so a "Click once to turn on sound" note shows until then.

## Morphs

There are 25 morphs: monsters, dinosaurs and machines, plus the Runner you start as. The animals (wolves, tigers, eagles and so on) are not morphs. They live in the worlds as wanderers.

The morph picker is split into sections and shows a picture of every morph. The pictures are snapshots of the real 3D models, taken one per frame while the picker is open. Locked morphs show as dark grey pictures with the level that unlocks them.

| Section | Morphs |
|---|---|
| Hero | Runner |
| Kaiju | Lava Golem, Hydra, Stone Titan, Megasaurus, Kaiju |
| Dinosaurs | Velociraptor, Spinosaurus, T-Rex |
| Sea and Sand Monsters | Megalodon (a giant shark), Kraken, Sand Worm |
| Winged Monsters | Fang Bat, Gargoyle, Dragon |
| Creatures | Goblin, Alien, Shadow Hound, Yeti, Shade, Cyclops, Hornback |
| Machines | Robot, Tank, Fighter Jet |

About the designs:

- The Hydra follows the Hydra from World Creator (another game in this repo): dark green scales, a cream belly, three necks, curling cream horns, yellow eyes, back spikes and a spiked tail club.
- The Kaiju, the Megasaurus (a lean, raptor-like giant with back fins, a heavy chin and big clawed arms) and the Dragon are original designs for this game. They are not copies of characters from films or other games.
- The Megalodon keeps a straight back and only sweeps its tail, like a shark.
- The Kraken is a giant squid: a long pointed mantle with fins, big yellow eyes with a flat pupil, a beak, six long arms with suckers, four short arms and two long feeding tentacles with clubs. It has no legs; it glides along on its arms.
- The Dragon is one of the biggest morphs (more than twice the size it used to be).
- **Jaws.** Four-legged creatures, fliers, dinosaurs, sharks, fish and sea serpents have a separate lower jaw with teeth and a tongue. It swings open when they attack or breathe fire and closes afterwards. All three Hydra heads open. Birds open their beaks. The walkers (Kaiju, Goblin and so on), the Sand Worm (a round mouth) and the elephant do not have moving jaws.
- **Sea monsters only live underwater.** The Megalodon and the Kraken can only be used in Sunken Reef. The picker marks them "Reef only", the next/previous morph buttons skip them on land, and if you leave the reef as one you turn back into the Runner.

**Unlock order.** Morphs unlock from weakest to strongest. Morph number N unlocks at level N:

1. Runner, 2. Goblin, 3. Fang Bat, 4. Alien, 5. Robot, 6. Velociraptor, 7. Shadow Hound, 8. Gargoyle, 9. Yeti, 10. Shade, 11. Cyclops, 12. Tank, 13. Fighter Jet, 14. Hornback, 15. Megalodon, 16. Kraken, 17. Spinosaurus, 18. T-Rex, 19. Sand Worm, 20. Dragon, 21. Lava Golem, 22. Hydra, 23. Stone Titan, 24. Megasaurus, 25. Kaiju.

Each morph has a short list of moves, depending on how it is built:

- **Walkers** (Goblin, Robot, Alien, Yeti, Cyclops, Shade, Lava Golem, Stone Titan, Kaiju): Punch, Uppercut, Spin Kick, Ground Slam, Charge, Super Jump, Dance.
- **Four-legged** (Shadow Hound, Hornback, Hydra, and the Kraken, which walks on its tentacles): Bite, Paw Swipe, Pounce, Tail Whip, Charge, Howl, Super Jump.
- **Dinosaurs and Megasaurus**: Bite, Tail Swipe, Stomp, Charge, Pounce, Roar. They walk on two legs with a level back and a long tail.
- **Fliers** (Fang Bat, Gargoyle, Dragon): Peck, Wing Gust, Dive Bomb, Sky Launch, Swoop, Egg Drop. Hold jump to flap up and let go to glide.
- **Megalodon and Sand Worm**: Chomp, Tail Slam, Burrow, Charge, Sky Leap.
- **Tank**: Cannon, Rapid Fire, Turbo Ram, Jump Jets, Donut Spin. It drives straight through buildings.
- **Fighter Jet**: Missile, Machine Guns, Dive Bomb, Barrel Roll, Loop, Bomb Drop. It flies like the other fliers: hold jump to climb.

Every morph except the Runner also has its own special move (for example the Kaiju's Plasma Breath, the T-Rex's Mega Roar, the Hydra's Triple Fire, the Tank's Mega Shell and the Jet's Sonic Boom).

**The Runner** has one attack, Punch, and five weapons: Sword, Hammer, Blaster, Rocket and Boom Bat. It also has Dance. While walking or running it carries the chosen weapon steady in front instead of swinging it.

The wanderers still use the longer move lists (waving, sitting, shaking and so on). The animals among them have natural colours, fur texture and darker backs.

## Levels

- 1 XP for every block knocked down, 4 XP for every wanderer sent flying.
- Level L needs `30(L-1) + 6L(L-1)` XP in total. Level 2 takes 42 XP and level 25 takes 4,320.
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
| Sunken Reef | A world that is completely underwater: a shipwreck with a mast and cargo, sunken ruins with a ring of columns, small stone huts, coral, kelp, giant shells, treasure chests and old rowing boats |

**Buildings.** Every building is hollow with thin walls, an open doorway, windows, and a floor slab every two rows of blocks. Inside there is a bed, a bookshelf, a sofa, a table with chairs and sometimes a crate. All of it can be smashed. When you are indoors the camera moves in close and stays inside the room. If you jump you bump your head on the ceiling. If you morph into something too tall for the room, you burst through the roof.

**Falling down.** Each block remembers which blocks it rests on. When half of them are gone it falls, and so does whatever was resting on it, so taking out the walls of a ground floor brings the upper floors down.

**Sunken Reef.** Everything swims here. Hold jump to swim up and let go to sink slowly; gravity is low, so knocked-down blocks drift to the sea bed. Bubbles rise all around you. The wanderers are sea creatures instead of people and land animals: sharks, orange and blue fish, squid and sea serpents swim at different depths, and a diver walks on the bottom. A creature you knock out sinks, then swims back up. Every morph can go there, and it is the only world where the Megalodon and the Kraken can be used.

**Things to spot.** Houses have chimneys, mailboxes, flower boxes and sometimes a bench outside, and a rug and a floor lamp inside. Brick Town has fountains and benches in its parks, and a fire hydrant and stop sign at the street corners. The canyon and the snow have camps with tents and a campfire, and the canyon has old skeletons in the sand. The Moon Base has rovers and a flag. Castle Island has rowing boats along the shore and a fountain in the castle yard. All of it can be knocked over.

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

- Every move of all 25 morphs in Brick Town, and a subset in the other four worlds, with no errors and no broken positions.
- The sectioned morph picker with a pretend controller, the Megalodon in the sea, the Fighter Jet climbing and firing, and loading a save that names a morph which no longer exists (it falls back to the Runner).
- Frame rate of 57 to 60 in the first five worlds on a laptop with Intel Iris Xe graphics (measured before the monster roster change; the last run was on battery power, which capped the browser at 30).
- Walking into a house, jumping inside it, smashing it from inside, and morphing into a Stone Titan indoors.
- Starting from level 1 and levelling up by punching things.
- A pretend controller (a fake gamepad object) for the menu, playing, pausing and disconnecting. A real controller has not been tried yet.
