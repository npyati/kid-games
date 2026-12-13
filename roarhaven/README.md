# Roarhaven

A 3D dinosaur game. Collect dinosaurs, feed them food from your Food Farm to level them up (to level 50), make hybrids from DNA in the Hybrid Lab, and battle with a team of three, against the computer or two players on one computer. To get more dinosaurs, go out the park gate into the wild valley and catch them with sleepy darts, or buy eggs in the Shop with coins or rare amber. The Weapon Shop sells better sleepy weapons for catching.

The look and font (Bungee for headings) are Roarhaven's own. The battle game takes turns like many collect-and-battle games, but the screens, names and art are original.

The dinosaurs are modeled on the family's own toy dinosaurs (photographed from the front, side and back, in groups of 6). Two of them have their own names here, **Dread Rex** and **Destruction Rex**, and look like the toys (Destruction Rex walks on its long dark arms and has big fangs, like the figure, plus a tiny pair of T. rex arms on its chest). The second group of toys: Baryonyx (grey with a dark back), Carcharodontosaurus (blue with a red-brown back and a cream jaw), Spinosaurus aegyptiacus (brown, with an orange-striped sail and a banded tail), Ceratosaurus (tan with a red head, a nose horn and brow horns), Therizinosaurus (dark navy, long neck, giant claws, red stripe down the neck) and Suchomimus (orange with a dark green back and a crocodile snout). Every real species is its real-life length (Ceratosaurus 6 m, Baryonyx 8.5 m, Stegosaurus and Albertosaurus 9 m, Yangchuanosaurus, Suchomimus and Therizinosaurus 10 m, T. rex 12.3 m, Carcharodontosaurus 12.5 m, Spinosaurus aegyptiacus 14 m); only the hybrids are made up. The third group: Inostrancevia (a tiny tan saber-tooth with a reddish head; not a dinosaur, a four-legged animal from before them), Irritator (red-brown with a dark grey back and a low sail), Asset 87 (a big tan Spinosaurus with a bright red sail and a red tail tip; the family's name for that toy), Giganotosaurus (light seafoam green with dark stripes and a spiky back), Allosaurus (blue back with a spiky ridge, brown legs and head) and Spinosaurus (dark grey-green). Their save ids changed once (`raptor`, `allo`, `carno`, `bary`); old saves are renamed on load.

Plain WebGL 2 in one file, no libraries. Works from `file://`.

## How to play

- **Dinos tab:** a card for every species, weakest first and the best last (by rarity, then max health; `RANKED`), with a picture of its face (drawn from the real 3D model), its name and level. Species you haven't found yet show as a dark shadow. Tap a card to see that dino standing still in its paddock doing its idle moves, and turn the view yourself (drag the 3D part of the screen, right stick or arrow keys; scroll, LT / RT or + / - to zoom). A dino you don't have yet stands in an empty paddock as a dark shadow, like its card. The card shows its rarity, level, health, damage, stages (Lv 1, 10, 20, 30) and a fun fact.
- **Health, damage and levels:** what matters is health and damage, not money. At max level (50): Stegosaurus 437 health / 60 damage, Irritator 893 / 150, Ceratosaurus 926 / 160, Allosaurus 958 / 160, Albertosaurus 1,263 / 200, Inostrancevia 1,374 / 190, Carcharodontosaurus 1,429 / 210, Yangchuanosaurus 1,548 / 215, Suchomimus 2,693 / 400, Therizinosaurus 2,847 / 475, T. rex 3,172 / 450, Spinosaurus 3,294 / 430, Baryonyx 8,000 / 1,000, Giganotosaurus 12,638 / 1,600, Spinosaurus aegyptiacus 25,497 / 3,000, Dread Rex 41,736 / 4,500, Destruction Rex 82,427 / 8,250, Asset 87 97,495 / 10,500. Damage is small next to health, so battles last a while. A level 1 dino has 40% of that, and it grows evenly up to level 50 (`statAt`). Levelling up costs food, not coins (`levelCost`: 60 food for a Stegosaurus's first level up to 5,000 for an Exotic, and 12% more each level, so a T. rex's last level costs about 161,000 food). Levels belong to the species, so every T. rex you own is the same level.
- **Battles:** pick up to 3 of your dinos (your last team is remembered; the first time, your 3 strongest are picked for you). Fight the computer or two players on one computer (both pick from the same collection). On your turn: **Attack** (your damage, ±10%), **Block** (take 35% damage until your next turn) or **Save up** (next attack ×2.2, or ×3.5 if you save twice). A dino that runs out of health gets tired and lies down for a nap, and the next one comes in and moves first. The computer's dinos are picked to be about as strong as yours (65–120%). The fight happens on a giant helipad far out over the ocean (`ARENA`, 2.6 km south of the park, past the mountains; the sea there is solid deep blue).
- **Rewards (against the computer):** win: 150 coins plus 1 per trophy (up to 3,000 more), +30 trophies, a 30% chance of 1–3 amber, and a 4% chance of a surprise egg (any species, rarer ones less likely). Lose: 40 coins, −15 trophies. Giving up counts as a loss.
- **Coins and amber:** coins come from catching dinos (60 for a Common up to 15,000 for an Exotic), battles, and these:
  - **Tickets:** every visitor pays 0.5 coins a minute (`TICKET`). Visitors = 12 per dino + 20 per species + 25 per viewing gallery. Tickets keep coming while the game is closed (up to 2 hours), and a feed line shows the total every 2 minutes.
  - **Shops (Facilities tab):** Gift Shop (4,000 coins, +25% ticket money), Dino Diner (9,000, +30%), Viewing Tower (20,000, +50%), Roarhaven Hotel (50,000, +75%). The buildings stand in the park.
  - **Treasure chests:** up to 3 at a time hidden around you out in the valley (a new one about every 20–45 seconds), each with a column of gold sparkles. Walk (or drive) up to one to open it: 150–400 coins plus more the farther from the park, and a 15% chance of 1–2 amber.
  - **Daily bonus:** the first time you play each day: 500 coins, +250 for each day in a row (up to 2,000), and 2 amber from the 7th day on.
  - **Selling food:** 0.5 coins for each food (Facilities tab, Food Farm card).
  Amber is rare: Super Rare and better catches give 1–80, and battles sometimes give some. The Shop sells an egg of any species for amber (25 for Common up to 12,500 for Exotic) and eggs up to Super Rare for coins. Eggs hatch after a while (up to 6 at once) and go to a paddock with room.
- **Paddocks:** 10 plots, one dino in each. A steel paddock (1,500 coins) has thick metal walls with warning stripes, big posts with lights on top, a striped gate facing the path, a pond, a feeding trough, rocks and plants. Old saves with several dinos in one paddock move the extras to empty paddocks (with a free steel paddock); if there's no room left, the extras are sold. Visitors still walk around the park to look at your dinos.
- **Viewing galleries (8,000 coins per paddock, Paddocks tab):** a raised deck on top of the paddock wall with a tall roof, glass rails and stairs. You can walk up the stairs and look over the wall (`parkFloor` gives the deck height; the rails keep you on it). Each one adds 25 visitors.
- **Bigger park (Facilities tab):** the East wing (50,000 coins, 4 paddock lots), West wing (50,000, 4 lots) and North fields (120,000, 8 lots), up to 26 paddocks in all. All that land is flat lawn from the start (`PARK_MAX`, `landDist`), with orange stakes and a "for sale" board until you buy it; then the park fence moves out and new paths lead in. This leaves room for lots more dinosaurs.
- **Benches:** wooden slats, a backrest, iron frames and armrests, with bins and flower planters along the paths.
- **Food Farm (Facilities tab):** a red barn with silos and crop rows. Grows food every minute, also while the game is closed (up to 2 hours): 8, 20, 50 or 120 food a minute for the Food Farm (3,000 coins), Big (15,000), Mega (60,000) and Giant (200,000).
- **Hybrid Lab (Hybrids tab, 30,000 coins):** a white lab with a glass dome and a glowing DNA twist on top. Dread Rex and Destruction Rex are hybrids: they never turn up in the wild, the Shop or as battle prizes, and are only made here. Recipes: Dread Rex = 1,500 T. rex DNA + 1,500 Yangchuanosaurus DNA + 25,000 coins (it will be T. rex + Velociraptor once a Velociraptor is added); Destruction Rex = 3,000 T. rex DNA + 1 Mutation + 150,000 coins (a mutated T. rex). A Mutation is made in the lab for 300 amber. A hybrid whose recipe needs another hybrid is called a **super hybrid** (`isSuperHybrid`); there aren't any yet. The hybrid's egg goes to the hatchery. DNA comes from catching a dino (60 to 800 of its DNA, by rarity), winning a battle (20 + 15 × rarity for each dino on the other team), and 2 DNA a minute from every dino in your park once the lab is built (also while away, up to 2 hours).
- **Rarity:** Common, Uncommon, Rare, Super Rare, Legendary, Super Legendary, Exotic. Stegosaurus is Common (there are no Uncommons right now), Irritator, Ceratosaurus and Allosaurus Rare, Yangchuanosaurus, Albertosaurus, Inostrancevia and Carcharodontosaurus Super Rare, T. rex, Spinosaurus, Suchomimus and Therizinosaurus Legendary, Baryonyx (the weakest), Giganotosaurus, Spinosaurus aegyptiacus and Dread Rex Super Legendary, and Destruction Rex and Asset 87 Exotic (Asset 87 is the strongest, and the only Exotic you can find in the wild). Wild dinos are hard to find (about one every 6 minutes of walking, only a couple near you at a time). Of the ones that turn up, about 1 in 400 is Legendary, 1 in 2,500 Super Legendary and 1 in 14,000 Exotic. The chance is shared by all the species in a tier (`RARITY_W`), so adding more Commons doesn't make Legendaries rarer.
- **Catching:** in the valley, shoot sleepy darts at a wild dino until its sleep bar fills and it lies down. Walk up and press E (or A) to catch it, and a truck takes it to your park. Big dinos need more darts. Better darts are in the Gear tab, and they make every weapon stronger.
- **Weapon Shop (Weapons tab):** everything shoots sleepy stuff and never hurts. Dart Pistol (free), Dart Rifle (6,000 coins: 3× sleepier, fast and straight, slow to reload), Triple Shot (15,000: 3 darts in a fan), Net Launcher (25,000: holds a dino still for 5 seconds), Dart Blaster (40,000: very fast while you hold the button), Sleep Bomb (80,000: a puff that makes every dino within 10 m 4× sleepy). Q (or Y) switches between the ones you own.
- **Jeep:** parked by the gate. Press E (or A) to get in or out. Faster jeeps are in the Gear tab.

## Look and sound

- Dinosaurs come in three levels of detail: about 120k triangles up close, 45k in the middle, 6k far away. Detailed models are built in quiet frames before a dino gets close.
- Every dino has nostrils, ear holes, a row of small scales down its back (unless it has plates, a sail or bumps), thick toes with knuckle pads and big curved claws, a small back toe, and fingers with claws. Tails stay thick near the hips and end in a point, taller than they are wide, with a gentle droop.
- Dino lighting has a soft fill on the shady side, warm light bouncing up under the belly, a satin sheen like a painted toy, and a rim light around the edges.
- Scales and wrinkles on the skin (bump shading in the shader), real grass blades that sway in the wind and bend when you or a dino walks through, 4096 shadow map, fog, sky.
- Animations: walking, running (leaning in), banking on turns, biting, roaring, eating, tail swipes, sleeping, plus things they do when standing around: looking around, sniffing, shaking off, yawning, tilting the head, swaying the tail, scratching with a back leg, stomping, stretching, grazing and lying down for a rest.
- The tail moves like the dragon's in Wildwood: one slow wave rolls down it all the time, it trails behind when the dino turns, and the bones blend smoothly into each other so it bends in a curve, not in kinks.
- Music: an original adventure theme on horns, strings and timpani, with a quieter flute part.

## Controls

| | Keyboard and mouse | Xbox controller |
|---|---|---|
| Walk / look | WASD / mouse (click the game first) | Left stick / right stick |
| Run, jump | Shift, Space | X, LB |
| Shoot | Click | RT |
| Switch weapon | Q | Y |
| Catch, jeep | E | A |
| Park manager | Tab or P | View |
| Battle: Attack, Block, Save up | 1, 2, 3 (or click) | d-pad and A |
| Menu | Esc | Start |

The whole menu and the Park manager work with the d-pad or stick, plus A to choose and B to go back.

## Being gentle

No gore. In battles nobody gets hurt: a dino that runs out of health just gets tired and takes a nap. If a wild dino knocks you down, you wake up at the park gate with full health and keep everything. "Wild dinos: calm" in the menu stops them from chasing you.

## Adding more dinosaurs

Each species is one entry in the `SPECIES` array: body plan (biped or quadruped), size, proportions (head, neck, tail, arms), teeth, colors and patterns, extras (plates, a sail, tail spikes, crest, horns, a nose horn, back spikes, fangs, knuckle-walking arms, a tiny extra pair of arms, long claws with `clawL`, giant hanging claws with `clawLen`, a big thumb claw with `thumbClaw`, feathers on the sides of the tail with `tailFeathers`, a thin neck with `neckW`), head shape (`brow` ridge over the eyes, `snoutDip` and `rosette` for crocodile-like snouts, `cheek` for a wide T. rex skull, `ridge` along the nose, `taper` for how quickly the snout narrows), colors (patterns, back stripe, neck streaks, brow, head color, back saddle, tail bands), resting jaw, max-level health and damage (`hp`, `dmg`), egg price, rarity and a fun fact. One builder (`buildDino`) turns any entry into a smooth, skinned, animated model, in three levels of detail. Models are only built the first time a species is needed, so the list can grow to 60+ without slowing down loading.

## Saved data

`localStorage` key `roarhaven.v1`: coins, amber, food, Food Farm level, daily bonus day and streak, shops built, DNA, Mutations, weapons you own and the one in your hands, Hybrid Lab, dino levels, battle team, trophies, wins and losses, paddock fences, dinos, eggs, dart and jeep levels, which species you've seen and caught, and settings. (Shops bought in older versions stay in the park as decoration.) Everything is checked on load. Anything broken or out of range is dropped. "Start over" in the menu wipes it.

## World

The park is a flat 250 × 210 m area in the middle of a 1.5 km valley with forests, lakes, cycads and a volcano. The world-generation code sits between the `TERRAIN-BEGIN` and `TERRAIN-END` comments so it can be tested in Node.
