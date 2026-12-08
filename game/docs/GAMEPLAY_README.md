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

Provides a read-only view of the current player and world
state for a rendering backend.

Exposes:
- Item_Count
- Get_Item
- Sprite_Name

It does not perform graphical drawing.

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

The current physics constants are measured in grid cells
per simulation tick, not pixels or real-world units.

## Coordinate system

The level uses 1-based grid coordinates.

X increases toward the right.
Y increases toward the bottom.

The renderer is responsible for mapping grid coordinates
to screen coordinates, tile dimensions, and camera offsets.

## Current limitations

- The rendering adapter is not connected to Chase's actual
  drawing routines.
- The gameplay input structure is not connected to physical
  keyboard or controller events.
- Full graphical gameplay has not been validated.
- Raspberry Pi 3 compatibility has not been validated.
- Enemy behavior, hazard resolution, level transitions,
  animation timing, and other gameplay features require
  separate implementation and validation as needed.
- The existing prefab Gravity flag does not, by itself,
  mean that every world object has active physics.
- This subsystem currently handles player vertical physics;
  moving-world-object physics must be assessed separately.

## Build and testing

From the repository root:

    pal build game

Run the gameplay tests from game/bin after building.

See:
game/docs/GAMEPLAY_TEST_CHECKLIST.md

For team integration responsibilities, see:
game/docs/GAMEPLAY_INTEGRATION_HANDOFF.md

## Implementation status

Gameplay subsystem Steps 37 through 45 were implemented
and tested during development.

Step 46 documents validation and handoff.

Completion of this subsystem does not establish that the
entire capstone game engine is finished.
