# Roarhaven

A 3D dinosaur park game. You run Roarhaven Park: build paddocks, fill them with dinosaurs, and earn money from the visitors who come to see them. To get more dinosaurs, buy eggs in the hatchery or go out the park gate into the wild valley and catch them with sleepy darts. You can also pick any dino in your park and stomp around as it.

The dinosaurs are modeled on the family's own toy dinosaurs (photographed from the front, side and back). Two of them have their own names here, **Dread Rex** and **Destruction Rex**, and look like the toys (Destruction Rex walks on its long dark arms and has big fangs, like the figure).

Plain WebGL 2 in one file, no libraries. Works from `file://`.

## How to play

- **Your park:** every dino in a paddock earns money every second. Big and rare dinos earn the most, and each different species adds a +10% variety bonus. Shops make visitors spend more: Gift Shop (+25%), Dino Diner (+30%), Viewing Tower (+50%), Roarhaven Hotel (+75%). While the game is closed the park keeps earning at half speed, for up to an hour.
- **Paddocks:** 10 plots. A plot needs a fence before dinos can live in it. Wood holds 2 dinos, stone holds 4, and steel holds 6.
- **Hatchery:** buy eggs (up to 6 at once). They hatch after a while and go to a paddock with room. Eggs are only sold up to Super Rare.
- **Rarity:** Common, Uncommon, Rare, Super Rare, Legendary, Super Legendary, Exotic. Stegosaurus is Common, Yangchuanosaurus and Albertosaurus are Super Rare, T. rex is Legendary, Dread Rex is Super Legendary and Destruction Rex is Exotic. Wild dinos are hard to find (about one every 6 minutes of walking, only a couple near you at a time). Of the ones that turn up, about 1 in 400 is Legendary, 1 in 2,500 Super Legendary and 1 in 14,000 Exotic. The chance is shared by all the species in a tier (`RARITY_W`), so adding more Commons doesn't make Legendaries rarer.
- **Catching:** in the valley, shoot sleepy darts at a wild dino until its sleep bar fills and it lies down. Walk up and press E (or A) to catch it, and a truck takes it to your park. Big dinos need more darts. Better darts are in the Gear tab.
- **Jeep:** parked by the gate. Press E (or A) to get in or out. Faster jeeps are in the Gear tab.
- **Be a dinosaur:** in the Park manager, press "Stomp as it" next to any dino. Bite or tail swipe (click or RT), roar (R or Y) to scare smaller dinos, eat glowing Stomp Fruit to heal (E or A). Esc, then "Back to ranger", puts it back.
- **The Volcano King:** a giant Destruction Rex lives by the volcano, far from the park. It's too big to catch. Put it to sleep with lots of darts and it leaves a treasure ($50,000 the first time, $5,000 after that).
- **Dino Book:** shows every species you've spotted and caught.

## Look and sound

- Dinosaurs come in three levels of detail: about 120k triangles up close, 45k in the middle, 6k far away. Detailed models are built in quiet frames before a dino gets close.
- Scales and wrinkles on the skin (bump shading in the shader), real grass blades that sway in the wind and bend when you or a dino walks through, 4096 shadow map, fog, sky.
- Animations: walking, running (leaning in), banking on turns, biting, roaring, eating, tail swipes, sleeping, plus things they do when standing around: looking around, sniffing, shaking off, yawning, tilting the head, wagging the tail, scratching with a back leg, stomping, stretching, grazing and lying down for a rest.
- Music: an original adventure theme on horns, strings and timpani, with a quieter flute part.

## Controls

| | Keyboard and mouse | Xbox controller |
|---|---|---|
| Walk / look | WASD / mouse (click the game first) | Left stick / right stick |
| Run, jump | Shift, Space | X, LB |
| Dart (bite as a dino) | Click | RT |
| Catch, jeep, eat fruit | E | A |
| Roar (as a dino) | R | Y |
| Park manager | Tab or P | View |
| Menu | Esc | Start |

The whole menu and the Park manager work with the d-pad or stick, plus A to choose and B to go back.

## Being gentle

No gore. If a wild dino knocks you down, you wake up at the park gate with full health and keep everything. "Wild dinos: calm" in the menu stops them from chasing you.

## Adding more dinosaurs

Each species is one entry in the `SPECIES` array: body plan (biped or quadruped), size, proportions (head, neck, tail, arms), teeth, colors and patterns, extras (plates, tail spikes, crest, horns, back spikes, fangs, knuckle-walking arms), colors (patterns, back stripe, neck streaks, brow), resting jaw, how much it earns, egg price, rarity and a fun fact. One builder (`buildDino`) turns any entry into a smooth, skinned, animated model, in three levels of detail. Models are only built the first time a species is needed, so the list can grow to 60+ without slowing down loading.

## Saved data

`localStorage` key `roarhaven.v1`: money, paddock fences, dinos, eggs, buildings, dart and jeep levels, Dino Book, and settings. Everything is checked on load. Anything broken or out of range is dropped. "Start over" in the menu wipes it.

## World

The park is a flat 250 × 210 m area in the middle of a 1.5 km valley with forests, lakes, cycads and a volcano. The world-generation code sits between the `TERRAIN-BEGIN` and `TERRAIN-END` comments so it can be tested in Node.
