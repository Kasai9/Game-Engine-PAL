# Chase — Rendering Integration Objectives

Project: Game Engine PAL
Team: M13
Responsible developer: Chase Grigsby
Status: Integration required

## Primary objective

Connect the graphical frontend to the existing gameplay
system. Use the actual loaded level and simulation state
instead of maintaining independent gameplay logic inside
the renderer.

The current `game/demos/window_demo.adb` is a standalone
prototype with hardcoded rectangles and movement. It is
not currently drawing the actual `menu.txt` game world.

## Implement

1. Load the intended level through `Level_Data.Load`,
   create `Game_World`, spawn the player, and initialize
   `Game_Simulation`.

2. Translate keyboard and controller input into
   `Game_Commands.Input_State`. Advance the authoritative
   game state through `Game_Simulation.Tick` at scheduled
   fixed simulation steps.

3. Draw the current gameplay state using
   `Game_Render_View.Item_Count`, `Get_Item`,
   `Sprite_Name`, and `Resolve_Sprite_Asset`.
   Respect each item's visibility, coordinates,
   identity, and selected sprite.

4. Implement PNG decoding, texture registration,
   texture reuse/caching, scaling, and drawing.
   Use the 13 existing production placeholder PNGs in
   `game/assets/sprites/` (11 prefab defaults plus
   `switch_on.png` and `switch_off.png`). Do not use
   temporary assets under `tests/output/game/sprite_assets/`.

5. Support individual sprite changes without adding
   renderer-specific code for each prefab or object.
   Keep gameplay collisions, movement, pushing,
   pulling, collection, and physics in gameplay code.

## Information needed from Chase

- Confirm the renderer entrypoint to use for integrated
  gameplay and whether to update the existing demo
  or implement a separate executable.
- Identify the available PNG decoder or the missing
  decoding capability that must be implemented.
- Confirm the texture cache ownership and the procedure
  for loading or replacing a texture.
- Confirm the drawing API and proposed tile sizing,
  scaling, camera positioning, and draw order.
- Confirm the keyboard/controller input integration
  approach and fixed-timestep scheduling.
- Identify any required changes to the existing
  gameplay-facing Ada interfaces before modifying them.

## Acceptance criteria

- A graphical level is loaded from the actual level file.
- Player and world objects reflect Game_Simulation state.
- Walls and crates block or respond to movement according
  to gameplay rules rather than hardcoded renderer logic.
- Player jumping, object movement, and collection are
  visible when the corresponding gameplay occurs.
- Production PNGs are loaded from game/assets/sprites/ and
  missing assets are handled safely without overwriting artwork.
- Gameplay changes do not require duplicated changes
  to renderer collision or physics code.

## Technical references

- `docs/API.md` — API definitions and integration contract.
- `game/docs/GAMEPLAY_INTEGRATION_HANDOFF.md` — integration
  sequence, input, simulation, and rendering interfaces.
- `game/docs/GAMEPLAY_TEST_CHECKLIST.md` — verification.
- `game/src/loop/game_render_view.ads` — rendering data.
- `game/src/loop/game_simulation.ads` — simulation entrypoint.
- `game/src/player/game_commands.ads` — input state.
- `game/src/prefabs/sprite_asset_manager.ads` — PNG lookup.
- `game/tools/generate_default_sprites.adb` — generation of missing
  production placeholder assets, without overwriting artwork.
- `game/assets/sprites/` — 13 current production PNG files.
- `game/src/world/game_world.ads` — runtime entities.

Coordinate platform-dependent requirements with Jacob.
Coordinate gameplay interface changes with Andres.
