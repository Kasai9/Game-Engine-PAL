# Game Engine PAL — Integration Architecture

**Scope:** Ownership, design principles, runtime entity model, integration sequence, grid-to-screen coordinates, and prefab-to-sprite flow.  
**Status:** Mixed documented facts and intended integration behavior; individual sections identify implementation status.  
**Index:** [Documentation map](../README.md)

**Distinction:** Repository-root [`ARCHITECTURE.md`](../../ARCHITECTURE.md) documents the underlying YARLib project; **this file** documents Game Engine PAL gameplay/rendering integration.

---

## Original consolidated contract purpose

**Historical context:** This purpose statement originally described the single consolidated API contract. Its API inventory, proposed interfaces, renderer requests, and tests now live in separate files linked from the [documentation map](../README.md).

This document defines the interfaces between the Game Engine PAL gameplay subsystem and the graphical rendering/platform subsystem.

The primary objective is to allow both subsystems to be developed independently and integrated through stable, reusable Ada interfaces.

The document serves as:

- An inventory of existing public gameplay APIs.
- A specification for future gameplay interfaces.
- A list of rendering/platform capabilities requested from Chase.
- A technical integration reference for the project team.
- A foundation for testing and technical project documentation.

**Important:** An API marked `PROPOSED` is a design contract, not functioning code.

## Responsibilities

### Game Logic — Andres

Responsible for:

- Level loading and validation.
- Prefab definitions and object properties.
- Game-world creation and runtime state.
- Player movement and collision rules.
- Object interactions and game events.
- Level reset and game progression.
- Deterministic simulation updates.
- Input recording and replay-shadow gameplay.

Game logic must not depend on SDL, OpenGL, operating-system input APIs, or graphical window management.

### Rendering and Input — Chase

Responsible for:

- Window creation and drawing lifecycle.
- Rendering objects received from game logic.
- PNG loading and texture registration.
- Sprite positioning and scaling.
- Visual layering, camera controls, and text rendering.
- Collecting keyboard/controller input.
- Translating platform input into shared gameplay commands.
- Handling missing graphical assets gracefully.

The renderer must not independently implement gameplay collision, collection, level completion, or other game rules.

### Cross-Platform Integration — Jacob

Responsible for coordinating and validating cross-platform behavior, including:

- Windows and macOS build compatibility.
- Platform-dependent library installation and linking.
- File path and asset-location compatibility.
- Platform-specific input and windowing issues.
- Integration and deployment testing.

Specific responsibilities remain subject to team agreement.

---

## Design Principles

1. **Separation of concerns:** Gameplay computes what exists and what happens. Rendering determines how it appears.

2. **Data-driven construction:** Levels are loaded from external data rather than hardcoded into rendering procedures.

3. **Reusable prefabs:** A prefab definition describes common properties. Each spawned object maintains its own runtime state.

4. **Stable identifiers:** Renderer-facing sprite names and object identifiers must remain consistent across interfaces.

5. **No hidden gameplay state:** Each game-world instance must own its runtime state so it can be reset, tested, and replayed independently.

6. **Deterministic simulation:** Gameplay decisions are driven by input commands and fixed simulation ticks, not graphical frame rates.

7. **Backward compatibility:** The existing ASCII demos and tests remain supported while new interfaces are introduced.

8. **Renderer neutrality:** Gameplay packages do not import `Yarlib.Core`, `Yarlib.Shapes`, `Yarlib.Textures`, or `Bedrock.Input`.

9. **Explicit failure behavior:** Public APIs must define invalid-input handling, return values, and state changes.

10. **No rendering changes per prefab:** Adding a new object type must not require adding an object-specific branch to the renderer.

---

## Status Definitions

| Status | Meaning |
|---|---|
| IMPLEMENTED | Exact public Ada interface currently exists |
| PARTIAL | Related functionality exists but does not fulfill the complete intended contract |
| PROPOSED | Interface is specified here but not implemented |
| REQUESTED | Capability requested from the rendering/platform subsystem |
| VERIFIED | Specific functionality has passed an identified build or test |
| DEFERRED | Future capability not required for the initial graphical integration |

Implementation and verification are separate: `IMPLEMENTED` does not automatically mean the behavior has been tested on all platforms.

---

## Runtime Entity Architecture

**Status:** PARTIAL — runtime entities and independent sprite state are implemented; the full gameplay facade and replay system remain proposed.

The static `Level_Map` currently contains map symbols and prefab mappings. It does not maintain independent mutable entities.

The implemented gameplay architecture separates static level data from runtime entity state. Additional lifecycle, replay, and integration capabilities remain under development.

### Static Level Data

Contains:

- Original map dimensions.
- Static symbols and legend.
- Initial prefab placement.
- Original player spawn.

Static level data does not change during ordinary gameplay.

### Runtime Game World

In the current implementation, `Game_World` owns the loaded level
and independent world entities (position, active state, visibility,
collision, and visual sprite overrides). The player position is held
in `Player_Logic.Player_State`; simulation physics and counters are
managed by `Game_Simulation.Simulation_State`. A single high-level
world facade does not yet own all three records.

Future integration may consolidate game status, event queues, replay
data, and other session state under a unified API. Those are planned
capabilities, not current fields of `Game_World.World_State`.

### Entity Instances

Multiple entities may reference the same prefab definition.

For example, ten wooden crates use one `Wooden_Crate` prefab definition but have ten distinct entity identities, locations, and runtime states.

The renderer must not need a special procedure for wooden crates.

### Source-of-Truth Rule

The game world is authoritative for:

- Object position.
- Object existence.
- Collision state.
- Collection state.
- Level completion.
- Gameplay progression.

The renderer is authoritative only for presentation state, such as graphical textures and camera placement.

---

## Initialization and Main Loop

**Status:** PROPOSED

The intended sequence is:

```text
START
  |
  v
Initialize rendering platform
  |
  v
Load level and create Game_World
  |
  v
Load/register sprites referenced by the level
  |
  v
REPEAT:
    Poll platform input
    Convert input into Game_Command
    Deliver command(s) to game logic

    For each simulation tick:
        Update_Game

    Read Get_Render_Objects
    Begin_Drawing
    Draw objects using sprite IDs and positions
    End_Drawing

    Process game events for presentation
  |
  v
Close rendering platform
```

This is an architectural sequence, not current executable Ada code.

**Timing, as implemented:** YARLib applies keyboard events at `End_Drawing`, so a key pressed during one frame is visible to `Is_Key_Down` and `Is_Key_Pressed` in the next frame. `Game_Controls.Poll` reads those functions once per frame and remembers every press. Every fifth loop step is a gameplay tick; `Game_Controls.Fill` then copies the remembered state into `Input_State` and forgets the one-time events (taps and the jump request). A key tapped between two ticks therefore still moves the player once, and a jump request reaches `Game_Simulation.Tick` exactly once. Input is at most one frame plus one tick (about 100 milliseconds) old when the simulation sees it.

### Implemented sequence

The graphical frontend (`game/demos/window_demo.adb`) uses the actual
gameplay update path, not prototype movement:

1. Load the requested level using `Level_Data.Load`.
2. Initialize `Game_World`.
3. Spawn the player using `Player_Logic.Spawn`.
4. Initialize `Game_Simulation`.
5. Translate keyboard/controller state to `Game_Commands`.
6. Call `Game_Simulation.Tick` on fixed simulation steps.
7. Obtain current objects using `Game_Render_View`.
8. Resolve sprites using `Resolve_Sprite_Asset`.
9. Decode, cache, and draw textures through the renderer.

The same runtime world must be the source of truth for
physics, collisions, objects, and graphical presentation.

Do not reproduce collisions, object positions, or level
contents inside the renderer.

## Rendering Position Contract

The initial proposed convention is:

```text
Screen_X = Origin_X + (Grid_X - 1) * Tile_Width
Screen_Y = Origin_Y + (Grid_Y - 1) * Tile_Height
```

Where:

- `Grid_X`, `Grid_Y`: One-based gameplay coordinates.
- `Origin_X`, `Origin_Y`: Graphical map origin in pixels.
- `Tile_Width`, `Tile_Height`: Display size in pixels.

Tile scaling and screen offsets belong to the renderer.

The gameplay subsystem must not hardcode pixel sizes such as 40 pixels per cell.

## Prefab-to-Sprite Contract

A new prefab should follow this workflow:

1. Declare the prefab type in the gameplay registry.
2. Define its properties and logical sprite identifier.
3. Reference the prefab name through a level legend.
4. Create runtime instances when the level is loaded.
5. Expose those instances through the render-object API.
6. Resolve sprite identifiers to registered assets in the renderer.
7. Use a fallback if the asset is missing.

**The renderer must not require a new `case` branch for each added prefab.**

Implemented sprite-path convention (permanent PNG generation verified; renderer loading remains pending):

```text
game/
  assets/
    sprites/
      player.png
      brick_wall.png
      ground.png
      key.png
      start_door.png
      exit_door.png
      enemy.png
      water.png
      wooden_crate.png
      spikes.png
      goal.png
      switch_on.png
      switch_off.png
```

`Sprite_Assets` defines this directory and its naming convention. All 13 listed files have been created as valid 128x128 placeholder PNGs in the real game assets directory. The PNG generation tests passed, and the graphical frontend loads and draws them (December 13, 2026).

---

## Integration cross-references

- [Existing Ada API quick reference](../API.md)
- [Render-item and YARLib drawing reference](../api/RENDERING.md)
- [Sprite asset system](../api/SPRITE_ASSETS.md)
- [Proposed unified gameplay facade](PROPOSED_GAME_API.md)
- [Requested rendering adapter contracts](RENDERER_REQUESTS.md)
