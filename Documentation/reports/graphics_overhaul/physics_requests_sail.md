# Physics wishes of track S (the sail's look)

The look needs nothing new from the physics. For the picture, from the game's other parts:

- **The sun's direction as a number the sail's shader can read** (a global shader value, or set by
  `rig_visuals.gd`): today the glare and the glow come from the engine's own light, which is
  right in every scene; a number would only be needed for effects the engine's light cannot do
  (a coloured shadow of the tinted film on the sailor). Not used: no uniform was added.
- **Wetness** of the sail after a fall (spray on the film, drops running off): no field exists; the
  look does not draw it.
