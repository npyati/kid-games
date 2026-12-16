# Build a Monster

A make-your-own-monster game. Pick parts from the drawer, stick them on the stage, and change them until the monster looks just right. There's nothing to win or lose. It's a mouse and touch game, with no controller support.

## How to play

- **Pick a part:** choose a tab in the drawer (Bodies, Heads, Eyes, Mouths, Noses, Horns & Ears, Arms, Legs, Wings, Tails, Extras), then either:
  - click a part, then click on the stage to stick it there (the part follows your pointer until you do), or
  - drag the part straight from the drawer onto the stage.
- **Change a part:** click a part on the monster to select it, then drag it to move it, or use the buttons under the stage: Bigger, Smaller, Turn (either way), Flip, Mirror copy (adds a matching part on the other side), Front, Back, Remove, and the color swatches. The mouse wheel also resizes the selected part. Click the background to let go of it.
- **Top bar:** Roar! (the pitch depends on the body size), Random monster, Undo, Start over (click twice), Save (to My Monsters), My Monsters, Save picture (a PNG file), Background (meadow, spooky, space, ocean, cave, candy), Music, Sounds, How to play, All games.
- **Name:** type a name in the box above the stage, or press the dice for a silly one.

Keyboard: arrow keys nudge the selected part (Shift for bigger steps), `+`/`-` resize, `[`/`]` turn, `F` flips, `M` makes a mirror copy, Delete removes, Ctrl/Cmd+Z undoes, Esc lets go.

## How it works

- One `index.html`, with no libraries. The stage is an SVG with a 1000×760 viewBox. Each part is drawn in a box from -50 to 50 and placed with a transform (position, size, turn, flip). Outlines use `non-scaling-stroke`, so they stay the same thickness at any size.
- Parts are listed in `PARTS` (116), made with `P(category, id, name, defaultColor, svgFunction, options)`. The options set how a part moves (blink, look, wag, flap, wave, sway, spin or mouth, all CSS animations) and its size.
- The 3D look: `shade()` swaps every flat fill color in a part for a round gradient of that color (bright at the top left, darker at the bottom right). The gradients live in the stage's `<defs id="shades">` and are shared by the drawer and gallery pictures. Arms and legs drawn with `limb` are shaded like tubes. Parts on top of the monster drop a soft shadow (a dark, see-through copy drawn just behind them), and there is a shadow on the ground under the feet.
- Layering: wings and tails go behind everything, and legs go behind the body. A new body replaces the old one. A head goes just on top of the body, under the face parts, and starts in the body's color. You can add more than one head.
- A new monster starts as a body with a round head. Random monsters usually get a head with the face on it, and sometimes wear the face on the body instead. Arms, legs, wings, tails and horns placed left of the body's center are flipped automatically to face outwards.
- Undo keeps the last 60 changes.

## Saved data

`localStorage` key `buildamonster.v1` holds `{ music, sfx, seenHelp, gallery, current }`:
- `current` is the monster being built (name, background and parts).
- `gallery` is up to 40 saved monsters.

Every value is checked when it's loaded. Unknown parts are dropped, numbers are clamped, bad colors are reset, and a bad background falls back to the meadow.
