# Game Engine PAL — Gameplay System

Project: Game Engine PAL
Team: M13
Gameplay development: Andres Reyes Fragoso
Team members: Andres Reyes Fragoso, Chase Grigsby, Jacob Napoles

## Purpose

The gameplay system provides game-specific mechanics in Ada
without depending on a graphics renderer, keyboard library,
controller driver, or operating-system-specific interface.

The engine loads ASCII level data, creates world entities,
tracks the player, resolves movement and interactions, applies
vertical physics, and exposes gameplay state for rendering.

This is a gameplay subsystem, not a complete playable game.

## Implemented components

### Level_Data
Location: game/src/levels/

Loads ASCII map data and maps level symbols to object types.

### Prefab_Registry
Location: game/src/prefabs/

Defines object types and their shared properties, including
collision classification, interactions, sprite names,
movement flags, and ASCII placeholders.

### Game_World
Location: game/src/world/

Maintains runtime entities, positions, active state,
visibility, collision queries, and level reset behavior.

### Player_Logic
Location: game/src/player/

Handles player spawn and basic collision-aware movement.

### Game_Interactions
Location: game/src/world/

Handles collectible detection and collection.

### Game_Actions
Location: game/src/world/

Handles horizontal player movement, pushing objects,
and pulling objects.

### Player_Physics
Location: game/src/player/

Handles jumping, gravity, grounded state, vertical velocity,
and vertical collision resolution.

### Game_Commands
Location: game/src/player/

Converts device-independent input states into commands.

Supported input fields:
- Left_Held
- Right_Held
- Jump_Pressed
- Action_Held

Opposing horizontal inputs cancel each other.

### Game_Simulation
Location: game/src/loop/

Coordinates one gameplay update through
Game_Simulation.Tick.

Its responsibilities include:
- Input command processing
- Horizontal movement
- Push and pull attempts
- Jump requests
- Gravity and vertical collision
- Collectible handling
- Collected-item totals
- Simulation tick count

The caller schedules each simulation update. This package
does not create or manage a real-time operating-system loop.

### Game_Render_View
Location: game/src/loop/

Provides the current player and world entity information
needed by a graphical frontend.

Exposes:
- Item_Count
- Get_Item
- Sprite_Name
- Resolve_Sprite_Asset

The first three are gameplay read-only queries.

Resolve_Sprite_Asset retrieves the expected PNG path
through Sprite_Asset_Manager. It may generate a missing
placeholder, but does not mutate gameplay state.

Each render item preserves individual entity identity,
coordinates, visibility, and optional sprite override.

The actual renderer performs PNG decoding, texture
registration, drawing, scaling, and camera positioning.

### Sprite_Assets
Location: game/src/prefabs/

Validates universal sprite identifiers and maps them
to game/assets/sprites/<sprite_key>.png.

### Sprite_Placeholder
Location: game/src/prefabs/

Generates 128x128 magenta missing-sprite PNGs with a
black border and identifying text.

### Sprite_Asset_Manager
Location: game/src/prefabs/

Resolves sprite paths, preserves existing files during
ordinary sequential use, and invokes placeholder
generation for missing sprite assets.

### Independent entity sprite selection
Location: game/src/world/

Game_World.Set_Entity_Sprite updates the visual sprite
selected by an individual runtime entity.

Entities retain independent identities and gameplay
properties while sharing reusable PNG assets.

An empty sprite key clears an override. World reset
restores the initial sprite selection.

Switches select their off or on sprite as their state changes.
Open puzzle gates disappear and closed gates use the exit-door artwork.

### Permanent sprite library and generator
Location: game/assets/sprites/

Prefab sprite keys resolve here. Switches use switch_on and switch_off,
and puzzle gates reuse exit_door. Empty has no image.

Generation source: game/tools/generate_default_sprites.adb
Executable: game/bin/generate_default_sprites.exe

Run the executable from the repository root. The generator reads
default keys from Prefab_Registry and creates missing PNGs without
overwriting existing artwork. Its two verified runs reported 13
created and then 13 reused with zero failures.

Automated test fixtures under tests/output/game/sprite_assets/
are separate and are not used by the game renderer.

## Input and simulation behavior

Each simulation tick receives a Game_Commands.Input_State.

Left and right controls request one horizontal movement
direction per tick.

Jump_Pressed represents a pending jump event. The simulation
consumes that event after processing it.

When Action_Held and a direction are supplied, the current
simulation behavior is:

1. Attempt to push an eligible object in front.
2. If pushing fails, attempt to pull an eligible object
   behind the player.
3. If neither succeeds, attempt normal movement.

This action precedence is a current implementation rule,
not a finalized physical controller layout.

Vertical physics advances once per simulation tick.

Vertical velocity is measured in subcells per simulation tick, with 256
subcells per tile. Walking uses separate dry and wet repeat intervals.

To try the configured puzzle on Windows after building the game, run
`game\bin\window_demo.exe tests/game/fixtures/configured_puzzle.txt`
from the repository root with SDL3 on PATH. Walk right through the first
switch and water to collect the key. Push the crate onto the second switch
to hold its gate open. Touching spikes restarts the level. The default
`pal run demo` command opens the editable playground.

## Playing the replay and settings fixtures

Launch `game/bin/window_demo.exe tests/game/fixtures/shadow_lab.txt` from the project root with SDL3 on PATH. Move with A/D or Left/Right. W or Up jumps. Space records an attempt and returns everyone to spawn. At capacity the current attempt continues. R clears all attempts. A shadow holds its final pose and can hold a switch or support a jump. The live player handles pickups and crates.

Use `tests/game/fixtures/settings_terminal.txt` to try the terminal. Tap E beside it, use the arrows to navigate and Enter to rebind, then press Escape to return. E or Left Shift with a direction pushes or pulls. Q quits during gameplay. The default demo continues to load the editable playground.

## Coordinate system

The level uses 1-based grid coordinates.

X increases toward the right.
Y increases toward the bottom.

The renderer is responsible for mapping grid coordinates
to screen coordinates, tile dimensions, and camera offsets.

## Current limitations

- The graphical demo (`game/demos/window_demo.adb`) loads a level, runs
  `Game_Simulation.Tick`, and draws the PNG sprites. It was verified on
  Windows on December 13, 2026; see [docs/api/RENDERING.md](../../docs/api/RENDERING.md).
- The terminal menu loads menu.txt but does not exercise the full
  Game_Simulation update path.
- The graphical frontend shares the authoritative gameplay simulation and
  contains no movement or collision code of its own.
- Floor and ceiling spikes share the same upright sprite. Gates use the
  existing door artwork. Independent enemy behavior is future work.
- The heads-up display uses key icons. `Game_Text` draws settings and level messages with an in-memory bitmap font.
- The input mapping covers the keyboard only; a hardware controller would
  replace `Game_Controls`.
- Raspberry Pi and macOS execution have not been verified.
## Build and testing

From the repository root:

    pal build game

Run pal test all from the repository root for the PAL tests, the Python 3
PNG verifier, and the library/engine suites. Sources are under tests/game/,
tests/library/, and tests/engine/; game executables remain in game/bin/.
The test command never launches demos or generates permanent artwork.
Run `tests/game/scripts/check_window_demo.ps1` separately for the scripted graphical scenarios.

See:
game/docs/GAMEPLAY_TEST_CHECKLIST.md

For team integration responsibilities, see:
game/docs/GAMEPLAY_INTEGRATION_HANDOFF.md

## Implementation status

The gameplay subsystem provides implemented world,
collision, movement, physics, interaction, input,
simulation, and rendering-view packages.

The sprite asset packages and independent sprite selection
have compiled and passed relevant checks on Windows.

The game build succeeded; render-view regression passed 31
checks and game-world regression passed 34 checks. The sprite
asset runtime test passed 20 checks, and independent PNG file
and pixel validation passed 9 checks. All 13 permanent default
sprite PNGs were generated and preserved on a repeat run.

The Windows graphical frontend supports fractional movement, fixed-tick shadows, character and water animation, in-world settings and optional message regions. Raspberry Pi integration remains unverified.

The gameplay subsystem is not, by itself, a complete
playable graphical game.

For detailed interfaces, see:
docs/API.md

For rendering integration requirements, see:
game/docs/GAMEPLAY_INTEGRATION_HANDOFF.md

For Chase's immediate implementation objectives, see:
game/docs/CHASE_OBJECTIVES.md
