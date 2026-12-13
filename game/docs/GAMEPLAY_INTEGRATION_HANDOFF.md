# Game Engine PAL — Gameplay Integration Reference

Project: Game Engine PAL
Team: M13

Prepared for:
- Andres Reyes Fragoso — Gameplay logic
- Chase Grigsby — Rendering and frame-loop integration
- Jacob Napoles — Platform integration

## Integration goal

Connect the existing Ada gameplay subsystem to the
graphics renderer, input sources, and target hardware
without rewriting the gameplay packages.

The interface separates three responsibilities:

1. Input acquisition by a platform or window backend.
2. Gameplay updates by Game_Simulation.
3. Drawing using Game_Render_View.

## Core interfaces

### 1. Input

Package: Game_Commands
File: game/src/player/game_commands.ads

Input_State fields:

    Left_Held    : Boolean
    Right_Held   : Boolean
    Jump_Pressed : Boolean
    Action_Held  : Boolean

The backend sets input fields based on keyboard,
gamepad, or physical-controller state.

Jump_Pressed is a pending event, not a continuous
key-held state.

Game_Simulation.Tick consumes Jump_Pressed.

The platform code must avoid losing a pending jump event
before it is processed by a simulation tick.

### 2. Simulation

Package: Game_Simulation
File: game/src/loop/game_simulation.ads

Initialization:

    Game_Simulation.Initialize
      (State, World, Player);

Single update:

    Collected := Game_Simulation.Tick
      (State, World, Player, Input);

Parameters:

State:
    Mutable Simulation_State containing physics and
    gameplay counters.

World:
    Mutable Game_World.World_State.

Player:
    Mutable Player_Logic.Player_State.

Input:
    Mutable Game_Commands.Input_State.

Return:
    Natural number of collectibles collected during
    this simulation tick.

The frame-loop owner determines when to call Tick.
Tick does not measure elapsed time or draw a frame.

The frame-loop integration must advance gameplay once
per scheduled fixed simulation step.

Do not accidentally advance gameplay once per rendered
frame when the rendering rate differs from the intended
simulation frequency.

### 3. Rendering

Package: Game_Render_View
File: game/src/loop/game_render_view.ads

Relevant functions:

    Game_Render_View.Item_Count (World)

    Game_Render_View.Get_Item
      (World, Player, Index)

    Game_Render_View.Sprite_Name (Item)

    Game_Render_View.Resolve_Sprite_Asset
      (Item, Path, Ready, Created)

Item_Count returns the number of available slots:
one player slot plus the stored world entities.

Get_Item returns a Render_Item.

Render_Item fields:

    Kind
    X
    Y
    Drawable
    Is_Player
    Source_Id
    Sprite_Override
    Sprite_Override_Length

Rendering procedure:

1. Query Item_Count.
2. Iterate index values from 1 to Item_Count.
3. Retrieve each item using Get_Item.
4. Skip items where Drawable is False.
5. Obtain Sprite_Name or other prefab visual metadata.
6. Convert 1-based grid coordinates to screen coordinates.
7. Draw using the existing rendering backend.

This is an integration algorithm description,
not code intended to be pasted into the renderer.

Important behavior:

- Index 1 represents the live player.
- World entities begin at index 2.
- Source_Id is 0 for the player.
- A world entity's Source_Id corresponds to its ID
  represented as a Natural.
- The level's static player spawn entity is not drawn.
- Hidden and inactive entities retain their slots,
  but have Drawable = False.
- The adapter does not perform rendering.
- The adapter does not mutate the world.

Sprite_Name returns an entity's current sprite override
when set; otherwise, it returns the prefab's default
name, such as player, brick_wall, wooden_crate, or key.

Resolve_Sprite_Asset uses Sprite_Asset_Manager to find
the corresponding PNG or generate a missing placeholder.
It may write a new PNG but never changes gameplay state.

The renderer remains responsible for decoding PNG files,
caching textures, choosing display dimensions, and drawing
the resulting objects.

## Sprite asset interfaces

Sprite_Assets:
game/src/prefabs/sprite_assets.ads

Sprite_Placeholder:
game/src/prefabs/sprite_placeholder.ads

Sprite_Asset_Manager:
game/src/prefabs/sprite_asset_manager.ads

The expected path is:

    game/assets/sprites/<sprite_key>.png

Source images use a 128x128 PNG placeholder resolution.
This is independent of the grid-cell size displayed on
screen. Sprite artwork can use transparency.

Existing PNGs are preserved during normal sequential
asset resolution. A missing PNG can be generated as
a magenta image with a black border and identifying text.

The generator and manager compile and have passed runtime tests.
Actual PNG creation, RGBA decoding, image integrity, missing-sprite
text, and custom-artwork preservation were verified on Windows.
The graphical frontend now decodes and draws these PNGs (verified December 13, 2026).

Different object instances can share the same PNG.
The current world API supports per-entity visual overrides:

    Game_World.Set_Entity_Sprite
      (World, Id, Sprite_Key);

The setter does not implement gameplay transitions.
Future switches, triggers, doors, and animation states
must be driven by gameplay state, not renderer logic.

The 13 permanent placeholder PNGs are available in the actual
`game/assets/sprites/` folder: brick_wall, ground, player, key,
start_door, exit_door, enemy, water, wooden_crate, spikes, goal,
switch_on, and switch_off (each with a `.png` extension).
`Empty` has no sprite. The switch names are visual states,
not registered switch gameplay objects.

`game/tools/generate_default_sprites.adb` contains the reusable
asset generator. Build it through `game/game.gpr` and run
`game/bin/generate_default_sprites.exe` from the repository root.
It enumerates default prefab sprite keys and preserves existing
artwork on repeated runs. The verified output was 13 created on
the first run, followed by 13 existing and zero overwritten.

The temporary Milestone 6 fixture directory under
`tests/output/game/sprite_assets/` is only for automated tests and must
not be used by the graphical application.

PNG file decoding and texture registration are implemented by
`Yarlib.PNG.Load`, `Sprite_Images`, and `Sprite_Textures`.

## Graphical demo

`game/demos/window_demo.adb` is the integrated graphical frontend. It
loads the level with `Level_Data`, builds the world with `Game_World`,
runs `Game_Simulation.Tick`, and draws `Game_Render_View` with the PNG
sprites. It contains no collision, interaction, physics, positioning, or
level data of its own: a change in the authoritative gameplay simulation
is reflected in the graphical game with no change to the frontend.

The earlier prototype, which drew hardcoded rectangles and called the
original `Player_Logic.Move` overload, no longer exists. The terminal menu
(`menu_demo`) still loads `menu.txt` with level-aware movement and is not a
simulation frontend.

How it works, its controls, and how to run it:
[docs/api/RENDERING.md](../../docs/api/RENDERING.md). The graphical
requirements and their status: [CHASE_OBJECTIVES.md](CHASE_OBJECTIVES.md).
## Initialization sequence

The integration should perform these operations in order:

1. Load the intended ASCII level with Level_Data.
2. Initialize the world with Game_World.
3. Spawn the player through Player_Logic.
4. Initialize Game_Simulation using the world and player.
5. Initialize the platform's graphical and input systems.
6. Enter the existing frame loop.

The loop should:

1. Poll input events.
2. Maintain the current Input_State.
3. Advance the existing fixed-step scheduler.
4. Call Game_Simulation.Tick for scheduled updates.
5. Query Game_Render_View for the latest render state.
6. Draw using the rendering backend.
7. Present the completed frame.

This sequence is implemented in `game/demos/window_demo.adb`.

## Chase — Rendering responsibilities

**Status (December 13, 2026):** implemented in `game/demos/window_demo.adb`
and `game/src/graphics/`, and checked with scripted scenarios, screenshots,
and a real-time run. See [CHASE_OBJECTIVES.md](CHASE_OBJECTIVES.md) for the
answers and the evidence.

- Review the existing renderer and frame-loop APIs.
- Connect actual input events to Game_Commands.Input_State,
  coordinating with Jacob on platform differences.
- Connect the fixed-step update process to
  Game_Simulation.Tick.
- Use Game_Render_View for drawable item data.
- Use Resolve_Sprite_Asset for PNG paths and missing sprites.
- Load production images from game/assets/sprites; never use
  tests/output/game/sprite_assets as a runtime asset path.
- Implement PNG decoding and reusable texture caching.
- Draw objects using the current entity sprite selection,
  without object-specific rendering branches.
- Replace the hardcoded graphical prototype with a
  frontend that uses the actual gameplay simulation.
- Map sprite names to existing render assets.
- Choose tile dimensions and screen coordinate mapping.
- Verify that objects are not rendered twice.
- Verify visible movement, jumping, collection,
  pushing, and pulling.
- Preserve rendering independence from gameplay logic.

Do not assume the adapter supplies textures,
screen-space positions, or animation frames.

## Jacob — Platform responsibilities

- Review the actual Raspberry Pi hardware configuration.
- Confirm Ada toolchain and required libraries.
- Verify graphical backend compatibility.
- Map physical controls into the shared Input_State.
- Confirm display dimensions and coordinate scaling.
- Check fixed-step timing on the target hardware.
- Verify controller press, hold, and release behavior.
- Validate build and runtime behavior on the Raspberry Pi.
- Report platform-specific changes needed by Chase
  or Andres before changing shared interfaces.

The Windows gameplay tests do not prove that the
Raspberry Pi build or runtime works.

## Andres — Gameplay responsibilities

- Maintain the Game_Commands, Game_Simulation,
  Game_Render_View, and gameplay package contracts.
- Reproduce the gameplay regression tests.
- Review interface-change requests from teammates.
- Resolve gameplay-specific defects discovered
  during graphical integration.
- Avoid modifying teammate-owned renderer or
  platform implementations without coordination.

## Current interaction policy

When Action_Held is combined with movement:

1. Attempt pushing ahead.
2. Attempt pulling behind.
3. Fall back to ordinary movement.

This is the existing simulation behavior.

If gameplay design requires an explicit choice between
pushing and pulling, that is a future interface decision
and should be discussed before altering working code.

## Integration risks and open questions

- Exact rendering function calls must be confirmed
  against Chase's current local implementation.
- The exact physical controller layout remains an
  integration decision.
- Grid movement currently occurs in discrete cells.
- Physics velocities are expressed in cells per tick.
- Input repeat frequency and game feel require
  real-time testing.
- Camera movement and sprite animation are separate
  rendering concerns.
- Object gravity beyond the player requires additional
  implementation if the game needs it.
- Interaction events such as level transitions,
  hazards, and enemies require separate integration
  and validation.
- Platform performance and display responsiveness
  must be measured on the target hardware.

## Safe integration requirements

- Preserve existing gameplay tests.
- Keep platform-specific dependencies out of
  Game_Commands and Game_Simulation.
- Keep drawing calls out of Game_Render_View.
- Do not duplicate player movement in the renderer.
- Do not mutate world entities during rendering.
- Review any changes to shared package specifications
  with the affected team members.
- Validate on Windows before target-platform testing.
- Re-run the gameplay suite after integration changes.

## Handoff acceptance

This document provides the interface contract and
integration responsibilities.

It does not certify that the graphical frontend,
controller hardware, or Raspberry Pi implementation
is complete.

The final graphical and hardware acceptance criteria
are documented in GAMEPLAY_TEST_CHECKLIST.md.
