# Build a Monster

A make-your-own-monster game. Pick parts from the drawer, stick them on the stage, and change them until the monster looks just right. Building has nothing to win or lose. When the monster is ready, **Go Wild** takes it outside to eat, grow and meet wild monsters. It's a mouse, keyboard and touch game, with no controller support.

## How to play

- **Pick a part:** choose a tab in the drawer (Bodies, Heads, Eyes, Mouths, Noses, Horns & Ears, Arms, Legs, Wings, Tails, Extras), then either:
  - click a part, then click on the stage to stick it there (the part follows your pointer until you do), or
  - drag the part straight from the drawer onto the stage.
- **Change a part:** click a part on the monster to select it, then drag it to move it, or use the buttons under the stage: Bigger, Smaller, Turn (either way), Flip, Mirror copy (adds a matching part on the other side), Front, Back, Remove, and the color swatches. The mouse wheel also resizes the selected part. Click the background to let go of it.
- **Top bar:** Roar! (the pitch depends on the body size), Random monster, Undo, Start over (click twice), Save (to My Monsters), My Monsters, Save picture (a PNG file), Background (meadow, spooky, space, ocean, cave, candy), Music, Sounds, How to play, All games.
- **Name:** type a name in the box above the stage, or press the dice for a silly one.

Keyboard: arrow keys nudge the selected part (Shift for bigger steps), `+`/`-` resize, `[`/`]` turn, `F` flips, `M` makes a mirror copy, Delete removes, Ctrl/Cmd+Z undoes, Esc lets go.

## The Wilds

Press **🌍 Go Wild!** to take the monster you built into an endless top-down world of meadows, forests, beaches and lakes. It starts at its nest.

- **Eat and drink:** walk over berries, mushrooms, melons and fish to eat them. Walk into water to drink. The tummy and water bars run down slowly. An empty bar makes the monster slow, and it stops healing, but it never hurts it.
- **Grow:** food gives sparks. Sparks grow the monster from Tiny to Little (40), Big (140), Huge (350) and Legendary (800). Each size is bigger, tougher and stronger.
- **Wild monsters** are random monsters made from the same parts. Their names show their size: green names are smaller than you and run away, white are your size, red are bigger and chase you. Bonk one until it poofs and it drops star snacks. Wild monsters never go in the water, so water is a safe place.
- **The Big Grumble** is a giant that lives far from the nest. Once you are Big, sniffing points the way to it.
- **Getting bonked** too much puts the monster back in its nest with full health. Nothing is lost. The Feisty/Friendly button makes wild monsters leave you alone.
- **Powers from parts:** legs add speed and a big body is slower; arms, horns and sharp teeth add strength; a big body and extra heads add toughness; fish tails, fins and tentacles swim fast, and wings fly over water; more eyes sniff out food from farther away. Monsters with sharp teeth get extra sparks from star snacks, the others get extra from plants.
- **Unlocks:** Leaf crown (Little), Flame tail (Big), Crystal horn (Huge), Star wing (Legendary) and Champion crown (beat the Big Grumble). They show in the drawer with a 🔒 until then. "Start as a Tiny monster again" resets the size but keeps the unlocks.

Controls: arrow keys or WASD, or hold the mouse or a finger where you want to go. Space bonks, R roars (scares monsters your size or smaller, stuns bigger ones), F sniffs (arrows to food, water and the nest), Shift dashes, N naps to heal, Esc goes back to building. The same actions are buttons at the bottom of the screen.

## How it works

- One `index.html`, with no libraries. The stage is an SVG with a 1000×760 viewBox. Each part is drawn in a box from -50 to 50 and placed with a transform (position, size, turn, flip). Outlines use `non-scaling-stroke`, so they stay the same thickness at any size.
- Parts are listed in `PARTS` (121, five of them unlocked in the Wilds), made with `P(category, id, name, defaultColor, svgFunction, options)`. The options set how a part moves (blink, look, wag, flap, wave, sway, spin or mouth, all CSS animations) and its size.
- The 3D look: `shade()` swaps every flat fill color in a part for a round gradient of that color (bright at the top left, darker at the bottom right). The gradients live in the stage's `<defs id="shades">` and are shared by the drawer and gallery pictures. Arms and legs drawn with `limb` are shaded like tubes. Parts on top of the monster drop a soft shadow (a dark, see-through copy drawn just behind them), and there is a shadow on the ground under the feet.
- Layering: wings and tails go behind everything, and legs go behind the body. A new body replaces the old one. A head goes just on top of the body, under the face parts, and starts in the body's color. You can add more than one head.
- A new monster starts as a body with a round head. Random monsters usually get a head with the face on it, and sometimes wear the face on the body instead. Arms, legs, wings, tails and horns placed left of the body's center are flipped automatically to face outwards.
- Undo keeps the last 60 changes.
- The Wilds is drawn on a canvas. The player's monster and eight random wild designs are each drawn once from their SVG into a small canvas (`makeSprite`) and then moved, flipped and squashed as pictures. The world comes from `tileAt` (value noise, between the `TERRAIN-BEGIN` and `TERRAIN-END` comments), so a Node script can measure it: about 18% water, and a median of 7 seconds of walking to reach some. Food and wild monsters appear out of sight, mostly ahead of where the player is walking. `wildUpdate(dt)` can be called in a loop to simulate play.

## Saved data

`localStorage` key `buildamonster.v1` holds `{ music, sfx, seenHelp, gallery, wild, current }`:
- `current` is the monster being built (name, background and parts).
- `gallery` is up to 40 saved monsters.
- `wild` is `{ sparks, best, boss, friendly }`: sparks collected, the biggest size ever reached (for unlocks), whether the Big Grumble has been beaten, and the Friendly setting.

Every value is checked when it's loaded. Unknown parts are dropped, numbers are clamped, bad colors are reset, and a bad background falls back to the meadow.
