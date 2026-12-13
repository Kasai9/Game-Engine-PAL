# Chase — Rendering Integration Objectives

Project: Game Engine PAL
Team: M13
Responsible developer: Chase Grigsby
Status: Integration complete on Windows (December 13, 2026). Open items are listed under "Still open".

## Primary objective

Connect the graphical frontend to the existing gameplay
system. Use the actual loaded level and simulation state
instead of maintaining independent gameplay logic inside
the renderer.

The previous `game/demos/window_demo.adb` was a standalone
prototype with hardcoded rectangles and movement. It has been replaced:
the demo now loads `menu.txt`, runs `Game_Simulation.Tick`, and draws the
production PNG sprites. See [docs/api/RENDERING.md](../../docs/api/RENDERING.md).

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

---

## Answers to the open questions (December 13, 2026)

| Question | Answer |
|---|---|
| Which renderer entrypoint? | The existing `game/demos/window_demo.adb` was updated in place, so `pal run demo` and `game/bin/window_demo.exe` now show the integrated game. |
| PNG decoder? | None existed (`Yarlib.PNG` could only write). `Yarlib.PNG.Load` was added: deflate, all filters, every colour type and bit depth, interlacing, transparency, checksum verification. It is covered by 24 fixture files from an independent encoder. |
| Texture cache ownership? | `Sprite_Textures` (`game/src/graphics/`) owns it. A sprite is resolved with `Game_Render_View.Resolve_Sprite_Asset`, decoded, fitted to the tile size, uploaded once, and reused by every object that shows it. Textures live as long as the window (the library has no unload). |
| Drawing API? | `Yarlib.Textures.Draw_Texture_Pro` for sprites, `Yarlib.Shapes` for the fallback box and background. |
| Tile size, scaling, camera, draw order? | Tile 24–64 pixels, the largest that fits the level in a 1280 × 720 window. A smaller level is centred; a larger one scrolls to follow the player. Artwork larger than the tile is averaged down once at load; smaller artwork is enlarged with sharp edges. Order: background, level objects in render-view order, player last, then the heads-up display. |
| Input and fixed timestep? | `Game_Controls` reads the keyboard every frame and remembers presses. The 60-step-per-second loop takes a gameplay tick every 5th step (12 per second) and passes the remembered input to `Game_Simulation.Tick`. Jumps are delivered once per press. |
| Changes to gameplay-facing interfaces? | None. No gameplay package was modified. |

## Acceptance criteria

| Criterion | Evidence |
|---|---|
| A graphical level is loaded from the actual level file | `window_demo` calls `Level_Data.Load` on `game/levels/menu.txt` (or any level given on the command line). |
| Player and world objects reflect `Game_Simulation` state | The renderer draws only `Game_Render_View` items; the seven scripted scenarios compare the on-screen result with the rules. |
| Walls and crates block or respond according to gameplay rules | Scenarios: walking into the left wall stops at column 2, the crate stops the player at column 10, and holding `E` pushes the crate to column 19. |
| Jumping, object movement, and collection are visible | Scenarios: the jump rises to the ceiling and lands, the pushed crate moves, and collecting the key removes it and adds a key icon to the heads-up display. |
| Production PNGs load from `game/assets/sprites/`; missing assets are handled safely | All 13 decode in `test_sprite_images`. A missing file is generated as the placeholder without touching existing artwork; an undecodable file is drawn as a magenta box. |
| Gameplay changes need no renderer collision or physics changes | The renderer contains no rules. Searching the graphics packages finds no collision, movement, or pickup code. |

## Still open

- **Text.** The window library cannot draw text, so the heads-up display uses key icons. A font or text drawing is request R-005.
- **Final artwork.** All sprites are the magenta placeholders. Replacing a file is enough; see [docs/api/SPRITE_ASSETS.md](../../docs/api/SPRITE_ASSETS.md).
- **Doors, switches, hazards, and enemies.** They are drawn from the level, but their interactions are not in the gameplay code yet, so nothing happens when the player touches them.
- **Hardware.** Raspberry Pi and macOS are not verified. A hardware controller would replace `Game_Controls`.
- **Frame rate.** The seed's window loop does not sleep; it ran at about 140 frames per second here. Capping it is a platform decision for Jacob.