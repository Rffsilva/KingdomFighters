# Presentation and Art

## View
- **2D isometric**, in the style of **Diablo 3 and 4**, with a **steeper camera angle** than Diablo so the space around the character reads evenly in all directions.
- **8 directions** for movement, facing and attacks.

## Art Style
Confirmed:
- **Mood: grim but colorful.** References: **MU Online**, **No Rest for the Wicked**, **Cult of the Lamb**. The exact look will be iterated during development.
- **Hand-drawn style**, kept flexible: switchable art styles may come in the future, so art must stay separate from gameplay code.
- **Sprite-based**, with **customizable** sprites.
- Animations are simple, light and crisp.
- Each character sprite has **3 parts**:
  1. **Legs**: animate movement.
  2. **Torso and head**: the character's identity.
  3. **Arms**: only **3 motion types**: back and forward, up and down, and outward and inward (rotating on the horizontal plane).
- **All attacks are combinations of these 3 arm motions.**

**Proposed** (to iterate during development):
- **Draw 5 directions and mirror 3** (E→W, NE→NW, SE→SW) for legs and torso/head, so each part needs 5 drawings instead of 8.
- **Arms and weapons are moved by code**, not drawn frame by frame (a "cutout" style, as in Cult of the Lamb). Each arm motion is stored as a rotation of the shoulder (the 3 motion types are its 3 axes), and the game projects it into the isometric view for each facing. One attack definition then works in all 8 directions, and its animation comes straight from its frame data (SF = wind-up, AF = swing, RF = return).
- **Customization** through palette swaps (e.g. family colors), swappable torso and head parts, and equipment that shows on the sprite.
