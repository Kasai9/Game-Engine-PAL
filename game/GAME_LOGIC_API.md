
# Game Engine PAL — Game Logic API Contract

**Project:** Game Engine PAL
**Team:** M13 — Andres Reyes Fragoso, Chase Grigsby, Jacob Napoles
**Document Version:** 0.1.0
**Baseline:** Git commit `3283fd9`
**Document Owner:** Andres Reyes Fragoso
**Status:** Draft — proposed APIs require team agreement before implementation

---

## 1. Purpose

This document defines the interfaces between the Game Engine PAL gameplay subsystem and the graphical rendering/platform subsystem.

The primary objective is to allow both subsystems to be developed independently and integrated through stable, reusable Ada interfaces.

The document serves as:

- An inventory of existing public gameplay APIs.
- A specification for future gameplay interfaces.
- A list of rendering/platform capabilities requested from Chase.
- An integration reference for developers and coding assistants.
- A foundation for testing and technical project documentation.

**Important:** An API marked `PROPOSED` is a design contract, not functioning code.

## 2. Responsibilities

### 2.1 Game Logic — Andres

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

### 2.2 Rendering and Input — Chase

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

### 2.3 Cross-Platform Integration — Jacob

Responsible for coordinating and validating cross-platform behavior, including:

- Windows and macOS build compatibility.
- Platform-dependent library installation and linking.
- File path and asset-location compatibility.
- Platform-specific input and windowing issues.
- Integration and deployment testing.

Specific responsibilities remain subject to team agreement.

---

## 3. Design Principles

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

## 4. Status Definitions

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

# PART I — EXISTING GAME LOGIC APIs

## 5. Player_Logic

**Source:** `game/src/player/player_logic.ads`
**Status:** IMPLEMENTED

### 5.1 Player_State

```ada
type Player_State is record
   X : Integer := 0;
   Y : Integer := 0;
end record;
```

Represents a player's position on the map.

- `X`: Horizontal grid coordinate.
- `Y`: Vertical grid coordinate.
- The level-aware movement procedure expects one-based coordinates.
- This record does not yet include velocity, health, animation, or entity identity.

### 5.2 Move — Original Prototype

```ada
procedure Move
  (Player  : in out Player_State;
   Delta_X : Integer);
```

**Status:** IMPLEMENTED — compatibility API.

Moves a player within the original hardcoded horizontal boundaries:

```ada
Left_Wall  : constant Integer := 0;
Right_Wall : constant Integer := 10;
```

The move is applied only when the destination lies strictly between these boundaries.

This overload does not inspect level files or prefabs.

**Use:** Existing prototype and Chase's `window_demo.adb`.

**Do not use for new data-driven levels.**

### 5.3 Move — Level-Aware

```ada
procedure Move
  (Player  : in out Player_State;
   Delta_X : Integer;
   Level   : Level_Data.Level_Map);
```

**Status:** IMPLEMENTED.

**Parameters:**

| Parameter | Direction | Meaning |
|---|---|---|
| `Player` | in out | Current player position; updated after successful movement |
| `Delta_X` | in | Signed horizontal movement in grid cells |
| `Level` | in | Loaded map used for collision checks |

**Behavior:**

- A positive `Delta_X` moves right.
- A negative `Delta_X` moves left.
- Zero produces no movement.
- Movement checks one cell at a time.
- `Solid` prefabs block movement.
- Map boundaries block movement.
- Movement stops at the first blocked cell.
- `None`, `Trigger`, and `Hazard` do not currently block movement.
- Invalid level dimensions or invalid starting player coordinates cause an early return without movement.

**Current limitations:**

- Horizontal movement only.
- Collision uses static level cells.
- Object pushing is not implemented.
- Trigger effects are not implemented.
- Gravity and jumping are not implemented.
- No collision-result or gameplay-event value is returned.

**Example:**

```ada
Player_Logic.Move (Player, 1, Level);
```

---

## 6. Level_Data

**Source:** `game/src/levels/level_data.ads`
**Status:** IMPLEMENTED

### 6.1 Load

```ada
procedure Load
  (File_Name : String;
   Level     : out Level_Map;
   Success   : out Boolean;
   Error     : out Ada.Strings.Unbounded.Unbounded_String);
```

Loads and validates an ASCII level file.

**Parameters:**

| Parameter | Direction | Meaning |
|---|---|---|
| `File_Name` | in | Path to level text file |
| `Level` | out | Loaded map or reset map on failure |
| `Success` | out | True when the load succeeds |
| `Error` | out | Diagnostic description when loading fails |

**Required file structure:**

```text
[MAP]
#####
# S #
=====
[/MAP]

[LEGEND]
# = BRICK_WALL
S = PLAYER_SPAWN
= = GROUND
[/LEGEND]
```

**Validation:**

- Maximum width: 128 columns.
- Maximum height: 64 rows.
- All rows must have equal width.
- Every non-space map symbol must be declared in the legend.
- Duplicate legend symbols are rejected.
- Unknown prefab names are rejected.
- Exactly one player spawn is required.
- Required sections and closing markers must be present.

**Failure behavior:**

- `Success` becomes `False`.
- The output `Level` resets to its default empty state.
- `Error` receives a diagnostic string.

Level file paths are currently relative to the process's working directory when a relative path is supplied. A cross-platform resource-location policy is still required.

### 6.2 Width and Height

```ada
function Width (Level : Level_Map) return Natural;
function Height (Level : Level_Map) return Natural;
```

Return the dimensions of the loaded level.

A default or failed-to-load level has dimensions zero.

### 6.3 Symbol_At

```ada
function Symbol_At
  (Level : Level_Map;
   X, Y  : Positive) return Character;
```

Returns the raw ASCII character at a map location.

- Coordinates are one-based.
- `X` is the column.
- `Y` is the row.
- Out-of-bounds coordinates raise `Constraint_Error`.

### 6.4 Prefab_At

```ada
function Prefab_At
  (Level : Level_Map;
   X, Y  : Positive) return Prefab_Registry.Object_Type;
```

Resolves the symbol at a map location using the level's legend.

This returns a prefab **type**, not a mutable runtime entity.

Coordinates must be within the loaded map. Out-of-bounds access raises `Constraint_Error` through `Symbol_At`.

---

## 7. Prefab_Registry

**Source:** `game/src/prefabs/prefab_registry.ads`
**Status:** IMPLEMENTED

### 7.1 Object Types

```ada
type Object_Type is
  (Empty,
   Brick_Wall,
   Ground,
   Player_Spawn,
   Key_Item,
   Start_Door,
   Exit_Door,
   Basic_Enemy,
   Water,
   Wooden_Crate,
   Spikes,
   Level_Goal);
```

These identifiers represent registered kinds of objects.

Adding a new prefab type currently requires adding the enumeration value and implementing its definition in `Get_Prefab`.

It does not require changes to `Level_Data`, provided the new name can be resolved by `From_Name`.

### 7.2 Collision Types

```ada
type Collision_Type is
  (None, Solid, Trigger, Hazard);
```

These classify collision behavior.

**Important:** `Trigger` and `Hazard` are currently classifications. Detection and effects are not yet implemented.

### 7.3 Interaction Types

```ada
type Interaction_Type is
  (No_Interaction,
   Collect,
   Start_Game,
   Exit_Game,
   Complete_Level,
   Environmental);
```

Interaction categories describe intended behavior. Their associated gameplay actions are not yet implemented.

### 7.4 Prefab_Definition

```ada
type Prefab_Definition is record
   Kind          : Object_Type := Empty;
   Collision     : Collision_Type := None;
   Interaction   : Interaction_Type := No_Interaction;

   Sprite_Name   : String (1 .. 32) := (others => ' ');
   Sprite_Length : Natural range 0 .. 32 := 0;

   Placeholder   : Character := ' ';

   Movable       : Boolean := False;
   Pushable      : Boolean := False;
   Pullable      : Boolean := False;
   Gravity       : Boolean := False;
   Animated      : Boolean := False;
end record;
```

**Definition versus runtime state:**

`Prefab_Definition` stores shared default properties, not the unique position or mutable state of each spawned object.

Flags such as `Gravity`, `Pushable`, and `Animated` are metadata and do not imply those behaviors are implemented.

### 7.5 Get_Prefab

```ada
function Get_Prefab
  (Kind : Object_Type) return Prefab_Definition;
```

Returns the definition associated with a registered object type.

Example:

```ada
Definition :=
  Prefab_Registry.Get_Prefab
    (Prefab_Registry.Wooden_Crate);
```

### 7.6 From_Name

```ada
function From_Name
  (Name : String) return Object_Type;
```

Converts a prefab name into its corresponding `Object_Type`.

- Current implementation compares against the uppercase Ada enumeration image.
- Name comparison is case-sensitive.
- Unknown names raise `Constraint_Error`.

Example:

```ada
Kind := Prefab_Registry.From_Name ("WOODEN_CRATE");
```

### 7.7 Get_Sprite_Name

```ada
function Get_Sprite_Name
  (Prefab : Prefab_Definition) return String;
```

Returns the prefab's sprite identifier without unused padding.

Examples of current sprite identifiers:

| Object | Sprite ID |
|---|---|
| Brick_Wall | `brick_wall` |
| Ground | `ground` |
| Player_Spawn | `player` |
| Key_Item | `key` |
| Start_Door | `start_door` |
| Exit_Door | `exit_door` |
| Basic_Enemy | `enemy` |
| Water | `water` |
| Wooden_Crate | `wooden_crate` |
| Spikes | `spikes` |
| Level_Goal | `goal` |

These are logical sprite identifiers. They do not currently guarantee that a PNG file exists or has been loaded.

---


---

## 7A. Game_World

**Source:** `game/src/world/game_world.ads`
**Owner:** Andres Reyes Fragoso
**Status:** IMPLEMENTED
**Verification:** 13 game-world tests passed.

The `Game_World` package manages individual objects created from a loaded level.

Each non-empty map cell becomes an entity with its own ID, prefab type, position, and state.

### 7A.1 Entity_Id and Entity_State

```ada
type Entity_Id is new Positive;

type Entity_State is record
   Id      : Entity_Id := Entity_Id'First;
   Kind    : Prefab_Registry.Object_Type := Prefab_Registry.Empty;
   X       : Positive := 1;
   Y       : Positive := 1;
   Active  : Boolean := True;
   Visible : Boolean := True;
end record;
```

Each entity has an independent runtime state, even when multiple entities share the same prefab type.

### 7A.2 Initialize

```ada
procedure Initialize
  (World : out World_State;
   Level : Level_Data.Level_Map);
```

Creates runtime entities from every non-empty map cell.

Entity IDs are assigned sequentially, starting at 1, in row-major map order.

The initial entity states are preserved for resetting.

### 7A.3 Reset

```ada
procedure Reset
  (World : in out World_State);
```

Restores the original entity positions, active states, visible states, and entity count.

This currently resets entity storage only. Player simulation state, gameplay events, and replay history have not yet been integrated.

### 7A.4 Entity_Count

```ada
function Entity_Count
  (World : World_State) return Natural;
```

Returns the number of stored entities, including inactive entities.

### 7A.5 Get_Entity

```ada
function Get_Entity
  (World : World_State;
   Id    : Entity_Id) return Entity_State;
```

Returns a copy of an entity's current state.

Raises `Constraint_Error` if the ID is outside the stored entity range.

### 7A.6 Set_Entity_Position

```ada
procedure Set_Entity_Position
  (World : in out World_State;
   Id    : Entity_Id;
   X, Y  : Positive);
```

Updates one entity's grid position.

Rejects invalid entity IDs and positions outside the level boundaries.

This is a low-level state operation. It does not enforce gameplay collision rules.

### 7A.7 Set_Entity_Active

```ada
procedure Set_Entity_Active
  (World  : in out World_State;
   Id     : Entity_Id;
   Active : Boolean);
```

Activates or deactivates an individual entity without modifying other entities.

Inactive entities remain stored and are included in `Entity_Count`.

The relationship between `Active` and `Visible` will be established when the rendering snapshot interface is implemented.

### 7A.8 Width and Height

```ada
function Width (World : World_State) return Natural;
function Height (World : World_State) return Natural;
```

Return the dimensions of the loaded level.

### 7A.9 Current Limitations

- Player movement is not yet connected to the runtime world.
- Runtime collision detection is not yet implemented.
- Entity visibility cannot yet be changed through a public setter.
- Spawn markers are currently stored as regular entities.
- Reset does not yet cover a complete gameplay simulation.
- The current storage capacity is 8,192 entities, with fixed-size arrays for current and initial states.

The runtime entity system is implemented and tested, but the proposed high-level `Game_API` facade remains unfinished.

---


# PART II — PROPOSED GAMEPLAY INTEGRATION API

## 8. Game_API Package

**Proposed source:** `game/src/api/game_api.ads`
**Owner:** Andres
**Status:** PROPOSED — not an existing package.

This section specifies a renderer-independent facade for gameplay.

The proposed declarations below define an intended Ada interface. They are not yet a complete compilable package. Referenced types, storage limits, private representations, and exception policies must be finalized during implementation.

### 8.1 Shared Coordinate and Object Types

**Status:** PROPOSED

```ada
type Grid_Position is record
   X : Positive;
   Y : Positive;
end record;

type Entity_Id is new Positive;

type Game_Command is
  (No_Command,
   Move_Left,
   Move_Right,
   Jump,
   Interact,
   Restart);
```

**Coordinate policy:**

- Gameplay grid positions are one-based.
- `X` increases to the right.
- `Y` increases downward, matching the level-file row order.
- Rendering converts grid coordinates to pixel positions.
- Pixel and screen coordinates must not be stored as authoritative gameplay positions.

`Game_Command` represents a normalized gameplay command, not a keyboard key. Chase's input layer translates physical controls into these commands.

### 8.2 Load_Game

**Status:** PROPOSED

```ada
procedure Load_Game
  (World     : in out Game_World;
   File_Name : String;
   Success   : out Boolean;
   Error     : out Ada.Strings.Unbounded.Unbounded_String);
```

**Purpose:** Load a level and initialize the complete game world.

**Required behavior:**

1. Read the specified level using `Level_Data.Load`.
2. Locate the unique player spawn.
3. Create runtime entities from the level's prefab definitions.
4. Initialize player and object state.
5. Initialize simulation tick and game status.
6. Establish an initial snapshot for restarting.

**Contract requirements:**

- A failed load must not expose partially initialized game state.
- The state left after failure must be explicitly defined during implementation.
- The input level file must not be modified.
- Rendering is not performed by this API.

### 8.3 Reset_Level

**Status:** PROPOSED

```ada
procedure Reset_Level
  (World : in out Game_World);
```

**Purpose:** Restore a level to its initial runtime state.

**Required behavior:**

- Restore the player's original spawn position.
- Restore objects that were collected, moved, destroyed, or otherwise changed.
- Restore object velocities and gameplay flags.
- Reset game status.
- Reset or explicitly preserve replay history according to replay-mode policy.
- Restore simulation tick to its initial value.

Reset must reconstruct a consistent game world, rather than resetting only the player.

### 8.4 Apply_Input

**Status:** PROPOSED

```ada
procedure Apply_Input
  (World   : in out Game_World;
   Command : Game_Command);
```

**Purpose:** Receive a normalized gameplay command.

**Required behavior:**

- Accept input without performing graphics or platform operations.
- Associate commands with the simulation timeline.
- Define how multiple commands in one simulation tick are handled.
- Reject or ignore commands not valid for the current game status.
- Support replayed commands through the same interface used by live gameplay.

**Open design decision:** The queueing and sequencing model must be finalized before implementation.

### 8.5 Update_Game

**Status:** PROPOSED

```ada
procedure Update_Game
  (World : in out Game_World);
```

**Purpose:** Advance the simulation by exactly one fixed gameplay tick.

The simulation interval is currently intended to match the frame-loop constant of 16,667 microseconds.

**Update responsibilities, as implemented over time:**

1. Apply commands scheduled for the current simulation tick.
2. Update player and replay entities.
3. Apply movement and collision rules.
4. Resolve interactions and object state changes.
5. Apply supported physics and enemy behavior.
6. Generate gameplay events.
7. Update game status.
8. Advance the simulation tick.

The implementation must use a documented, consistent processing order.

**Important:** Rendering may occur less or more frequently than game simulation updates. Game rules must not depend on graphical frames.

### 8.6 Get_Player_State

**Status:** PROPOSED

```ada
function Get_Player_State
  (World : Game_World) return Player_Snapshot;
```

**Purpose:** Return the current player's observable state.

`Player_Snapshot` must eventually include:

- Stable entity identifier.
- Grid position.
- Movement/animation state when supported.
- Relevant gameplay status.

The exact record declaration will be finalized when runtime entities are implemented.

### 8.7 Get_Level_Size

**Status:** PROPOSED facade around existing functionality.

```ada
function Get_Level_Size
  (World : Game_World) return Level_Size;
```

**Purpose:** Expose loaded level dimensions without requiring the renderer to access the internal level map.

The proposed `Level_Size` type contains width and height in grid cells. Its exact Ada declaration remains to be finalized.

### 8.8 Get_Render_Objects

**Status:** PROPOSED

```ada
procedure Get_Render_Objects
  (World   : Game_World;
   Objects : out Render_Object_Collection);
```

**Purpose:** Return a snapshot of every currently visible entity.

The collection type and allocation strategy must be finalized before implementation.

Each render object must supply:

| Field | Type/Unit | Meaning |
|---|---|---|
| Entity ID | `Entity_Id` | Stable identity within the current world |
| Sprite ID | String, 1–32 characters | Logical sprite identifier |
| Position | Grid or documented world units | Location to draw |
| Size | Grid or documented world units | Visual dimensions |
| Layer | Integer | Drawing order |
| Visible | Boolean | Whether to draw the object |
| Facing | Enumeration | Orientation when supported |
| Animation State | Identifier | Optional future animation selection |

**Required rules:**

- Return the current world state, not the original static map.
- Do not expose private gameplay data structures.
- Do not require knowledge of individual prefab types.
- Do not load PNG files.
- Do not issue graphics calls.
- Preserve stable ordering where ordering matters.

The renderer converts these snapshots into graphical draw calls.

### 8.9 Get_Game_Status

**Status:** PROPOSED

```ada
type Game_Status is
  (Unloaded, Playing, Paused, Completed, Exiting);

function Get_Game_Status
  (World : Game_World) return Game_Status;
```

**Purpose:** Provide an explicit game lifecycle state.

The state-transition rules must be documented before implementing gameplay interactions.

### 8.10 Get_Events

**Status:** PROPOSED

```ada
procedure Get_Events
  (World  : in out Game_World;
   Events : out Game_Event_Collection);
```

**Purpose:** Retrieve gameplay events created by simulation updates.

Proposed event categories:

- Item collected.
- Player damaged.
- Door activated.
- Level completed.
- Object pushed or moved.
- Player respawned.
- Replay started or finished.

**Contract to finalize:**

- Whether events are consumed when read.
- Event ordering within a tick.
- Stable event identifiers.
- Collection capacity and overflow behavior.
- Whether the game may have multiple event consumers.

The renderer may use events for sound or visual effects but must not treat them as authority for gameplay state.

---

# PART III — RUNTIME WORLD MODEL

## 9. Runtime Entity Architecture

**Status:** PROPOSED

The static `Level_Map` currently contains map symbols and prefab mappings. It does not maintain independent mutable entities.

The next gameplay architecture will separate these responsibilities.

### 9.1 Static Level Data

Contains:

- Original map dimensions.
- Static symbols and legend.
- Initial prefab placement.
- Original player spawn.

Static level data does not change during ordinary gameplay.

### 9.2 Runtime Game World

Contains:

- Player state.
- Active entities.
- Entity positions.
- Visibility and collection state.
- Physics and collision state.
- Game status.
- Simulation tick.
- Pending commands and game events.
- Replay data where applicable.

Each `Game_World` instance owns its runtime data.

### 9.3 Entity Instances

Multiple entities may reference the same prefab definition.

For example, ten wooden crates use one `Wooden_Crate` prefab definition but have ten distinct entity identities, locations, and runtime states.

The renderer must not need a special procedure for wooden crates.

### 9.4 Source-of-Truth Rule

The game world is authoritative for:

- Object position.
- Object existence.
- Collision state.
- Collection state.
- Level completion.
- Gameplay progression.

The renderer is authoritative only for presentation state, such as graphical textures and camera placement.

---

# PART IV — CURRENT RENDERER CAPABILITIES

## 10. Verified Existing Interfaces

The following interfaces exist in the merged GitHub code at the specified baseline. Not all are independently runtime-verified.

### 10.1 Window Lifecycle

**Package:** `Yarlib.Core`

```ada
procedure Init_Window (Width, Height : Positive; Title : String);
procedure Close_Window;

function Window_Should_Close return Boolean;
```

The rendering subsystem controls window creation and shutdown.

### 10.2 Drawing Lifecycle

**Package:** `Yarlib.Core`

```ada
procedure Begin_Drawing;
procedure Clear_Background (C : Color);
procedure End_Drawing;
```

These are existing operations used in Chase's working window demo.

### 10.3 Keyboard Input

**Package:** `Yarlib.Core`

```ada
function Is_Key_Down (K : Key) return Boolean;
function Is_Key_Pressed (K : Key) return Boolean;
function Is_Key_Released (K : Key) return Boolean;
```

These are existing platform-input functions.

### 10.4 Rectangle Drawing

**Package:** `Yarlib.Shapes`

```ada
procedure Draw_Rectangle
  (X, Y, Width, Height : Integer;
   C : Color);
```

Chase's `window_demo.adb` uses this operation to display the player and obstacles.

### 10.5 Texture Loading from Memory

**Package:** `Yarlib.Textures`

```ada
function Load_Texture (Img : Bitmap) return Texture;
```

Accepts an existing bitmap.

It is not currently a direct filename-based PNG loader.

### 10.6 Texture Drawing and Scaling

**Package:** `Yarlib.Textures`

```ada
procedure Draw_Texture_Pro
  (T        : Texture;
   Source   : Rectangle;
   Dest     : Rectangle;
   Origin   : Vector2;
   Rotation : Degrees;
   Tint     : Color := White);
```

Provides source cropping, destination sizing, rotation, and tinting.

This is a suitable underlying primitive for scaled sprites.

### 10.7 Camera Operations

**Package:** `Yarlib.Core`

```ada
procedure Begin_Mode_2D (Cam : Camera2D);
procedure End_Mode_2D;
```

The camera structure contains offset, target, rotation, and zoom.

### 10.8 Texture Registration

**Package:** `Yarlib.Engine.Systems`

```ada
procedure Register_Texture
  (Name : String;
   T    : Texture);
```

Registers an in-memory texture under a name of 1–32 characters.

This is not by itself an asset file loader.

### 10.9 Fixed-Timestep Loop

**Package:** `Game.Frame_Loop`

```ada
generic
   with procedure Poll;
   with procedure Update (Dt : Frame_Duration);
   with procedure Draw (Alpha : Frame_Duration);
   with function Done return Boolean;
procedure Run;
```

Existing fixed-timestep constants:

```ada
Step    : constant Time_Span := Microseconds (16_667);
Step_Dt : constant Frame_Duration := 0.016_667;
```

The integration must avoid running two independent authoritative gameplay simulations.

---

# PART V — REQUESTED RENDERING AND PLATFORM APIs

## 11. Integration Requests for Chase

**Owner:** Chase
**Status:** REQUESTED

The following are proposed adapter-level interfaces. The exact Ada package and parameter types require agreement with Chase.

These names do not imply that the functions already exist.

### R-001 — Load_Sprite

```ada
procedure Load_Sprite
  (Sprite_Id : String;
   File_Name : String;
   Success   : out Boolean);
```

**Purpose:** Load a PNG file and register it under a stable logical sprite identifier.

**Inputs:**

- `Sprite_Id`: Identifier supplied by `Prefab_Registry.Get_Sprite_Name`.
- `File_Name`: Path to the PNG asset.

**Requirements:**

- Decode the PNG into a bitmap.
- Upload or register the texture using existing YARLib capabilities.
- Reuse previously loaded sprite IDs where appropriate.
- Avoid reloading the same image on every frame.
- Define the behavior for duplicate IDs.
- Return failure without crashing on an absent or unreadable asset.
- Support Windows and macOS asset paths.

**Acceptance criterion:** A new prefab sprite can be displayed by registering its image without modifying object-specific renderer code.

### R-002 — Draw_Sprite

```ada
procedure Draw_Sprite
  (Sprite_Id : String;
   X, Y      : Integer;
   Width     : Positive;
   Height    : Positive;
   Layer     : Integer);
```

**Purpose:** Draw a registered sprite with scaling and layering.

**Units:** `X`, `Y`, `Width`, and `Height` are proposed destination pixel coordinates and dimensions.

**Requirements:**

- Use an already-loaded texture.
- Support destination scaling.
- Respect a documented layer ordering.
- Use the missing-texture fallback when appropriate.
- Avoid gameplay-specific collision checks or object-type conditions.

### R-003 — Draw_Placeholder

```ada
procedure Draw_Placeholder
  (X, Y   : Integer;
   Width  : Positive;
   Height : Positive);
```

**Purpose:** Render a predictable fallback when a sprite cannot be loaded.

**Requirements:**

- Draw even when a PNG is unavailable.
- Make missing assets visually distinguishable during testing.
- Never silently skip an otherwise visible gameplay entity solely because an image is absent.

### R-004 — Get_Game_Input

```ada
function Get_Game_Input return Game_Command;
```

**Purpose:** Convert keyboard or controller input into shared game commands.

**Requirements:**

- Translate physical inputs into semantic actions.
- Avoid exposing operating-system key codes to game logic.
- Define input priority for simultaneous commands.
- Define behavior for held keys versus new presses.
- Permit future controller remapping.

**Dependency:** The location of shared `Game_Command` must be agreed so the renderer can use it without circular package dependencies.

### R-005 — Draw_Game_Text

**Status:** REQUESTED

**Purpose:** Display menu labels, HUD information, status, and debugging text.

**Required capabilities:**

- Display a supplied string.
- Specify position and size.
- Specify color.
- Define fallback when a font asset is unavailable.
- Support a platform-neutral font-loading procedure.

**Signature:** To be finalized with Chase after confirming text-rendering facilities.

### R-006 — Configure_Camera

**Status:** PARTIAL / REQUESTED

Existing YARLib camera support is available.

The remaining requirement is an adapter that converts gameplay/world positioning into camera behavior without making the game logic dependent on `Yarlib.Core`.

**Signature:** To be finalized.

### R-007 — Resource_Location

**Status:** REQUESTED

**Purpose:** Resolve portable paths for levels, textures, fonts, and other assets.

**Required capabilities:**

- Handle launch from different working directories.
- Use compatible directory conventions on Windows and macOS.
- Avoid hardcoded absolute developer-machine paths.
- Return clear errors when resources are missing.

**Signature and package ownership:** To be agreed with Chase and Jacob.

---

# PART VI — INITIAL INTEGRATION CONTRACT

## 12. Initialization and Main Loop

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

**Timing note:** The precise relationship between `Poll`, `End_Drawing`, input snapshots, and fixed-tick updates must be verified against YARLib's event timing. The final implementation must define when input becomes visible to the simulation.

## 13. Rendering Position Contract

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

## 14. Prefab-to-Sprite Contract

A new prefab should follow this workflow:

1. Declare the prefab type in the gameplay registry.
2. Define its properties and logical sprite identifier.
3. Reference the prefab name through a level legend.
4. Create runtime instances when the level is loaded.
5. Expose those instances through the render-object API.
6. Resolve sprite identifiers to registered assets in the renderer.
7. Use a fallback if the asset is missing.

**The renderer must not require a new `case` branch for each added prefab.**

Proposed asset convention:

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
```

This directory is proposed. It is not a claim that these files already exist.

---

# PART VII — FUTURE GAMEPLAY EXTENSIONS

## 15. Object Interactions

**Status:** DEFERRED

Planned behaviors:

- Collect keys.
- Activate doors.
- Complete levels.
- Push or pull movable crates.
- Apply hazards and environmental effects.

These behaviors belong to the gameplay subsystem.

Chase should receive the resulting state or event, not independently decide whether an interaction succeeds.

## 16. Gravity and Jumping

**Status:** DEFERRED

Future vertical movement will extend the runtime entity state.

The interface must support:

- Positions and velocities.
- Grounded state.
- Gravity and acceleration.
- Vertical collision.
- Jump commands.

Physics must operate on simulation ticks rather than graphical frame rate.

## 17. Replay Shadows

**Status:** DEFERRED — architecture must support this feature now.

**Goal:** When the player restarts a level, a shadow may replay the player's previous actions alongside the new attempt.

### Required Architecture

- Record normalized gameplay commands associated with simulation ticks.
- Reset the entire runtime world to a known initial state.
- Recreate prior entities deterministically.
- Allow a shadow to follow recorded input on the same simulation timeline.
- Assign each shadow its own stable entity identity and state.
- Render shadows using the same render-object interface as other entities.
- Define how shadows interact with objects and the player.
- Support multiple replay tracks without requiring changes to renderer architecture.

### Important Constraint

Recording player inputs alone is only sufficient for deterministic replay when the simulation's initial state and all relevant external inputs and randomness are controlled.

A full replay design must define its treatment of randomness, entity updates, and simultaneous interactions.

---

# PART VIII — ERRORS AND TESTING

## 18. Error-Handling Policy

All new public APIs must specify:

- Valid parameter ranges.
- Whether failure is reported by a return value, output parameter, or exception.
- Whether a failed operation changes state.
- How missing files are reported.
- How invalid entity IDs are handled.
- Whether failures are recoverable.

Do not use silent exception handling that hides invalid game state.

## 19. Acceptance Tests

### Existing Gameplay

- Load valid `menu.txt`.
- Reject malformed maps and legends.
- Confirm map dimensions.
- Resolve prefab names.
- Block player movement at solid tiles.
- Prevent movement beyond map boundaries.
- Preserve the original prototype tests.

### Rendering Integration

- Open and close a window successfully.
- Draw the full data-driven level.
- Render every visible entity in the correct grid cell.
- Move the player using the gameplay API.
- Confirm movement is blocked by solid obstacles.
- Display a fallback for unavailable sprites.
- Render a newly added prefab without object-specific renderer changes.

### Runtime Architecture

- Create multiple independent instances of the same prefab.
- Update one entity without modifying other instances.
- Remove or modify runtime entities without changing the static map.
- Reset all runtime entities and player state.
- Preserve stable state across rendering-frame differences.

### Replay Preparation

- Run the same initial state and input sequence twice.
- Confirm both executions produce the same world state.
- Reset and replay without retaining unintended mutable state.

### Cross-Platform

- Build on Windows.
- Build on macOS.
- Load level and sprite assets on both platforms.
- Confirm the same game commands produce equivalent gameplay outcomes.

Tests listed here are acceptance targets, not claims that all tests currently pass.

---

# PART IX — IMPLEMENTATION PRIORITIES

## 20. Development Sequence

### Priority 1 — Gameplay Runtime Foundation

**Owner:** Andres

- Define `Game_World` ownership and initialization.
- Separate static map data from mutable object state.
- Define entity identifiers and runtime instances.
- Expose complete read-only object snapshots.

### Priority 2 — Public Gameplay Facade

**Owner:** Andres

- Implement level loading through `Game_API`.
- Implement reset behavior.
- Implement shared commands and fixed-tick updates.
- Expose player, world, and status queries.

### Priority 3 — Rendering Asset Adapter

**Owner:** Chase

- Establish file-based sprite loading.
- Implement name-based texture lookup.
- Define missing-asset fallback behavior.
- Draw renderer-neutral object snapshots.

### Priority 4 — Cross-Platform Verification

**Owner:** Jacob, coordinated with Chase and Andres

- Validate project configuration.
- Verify level/asset paths.
- Test the agreed API on Windows and macOS.

### Priority 5 — Gameplay Expansion

**Owner:** Andres

- Add gameplay interactions.
- Implement movable entities.
- Add gravity and jumping.
- Implement deterministic replay and shadows.

Priorities may overlap between team members. No change in ownership is implied without team agreement.

---

# PART X — API CHANGE CONTROL

## 21. Stability and Versioning

Version `0.1.0` is a draft integration contract.

Before an API is marked stable:

1. Confirm the exact Ada package and declaration.
2. Confirm ownership.
3. Confirm dependencies and error behavior.
4. Implement the API.
5. Add automated tests.
6. Verify integration with the consuming subsystem.
7. Record the version in which the API became available.

Changes to public package declarations must be communicated before either subsystem begins relying on the updated contract.

## 22. Outstanding Decisions

The following require resolution before implementation:

1. Where shared input commands and rendering snapshots should be declared.
2. Whether `Game_API` owns one world or supports multiple independent worlds.
3. Entity collection capacity, allocation strategy, and object lifetime.
4. Coordinate units for future sub-tile movement.
5. Whether events are consumed or persist in a read-only event history.
6. Input command ordering and handling when multiple commands occur in one tick.
7. Runtime behavior of overlapping entities and moving solid objects.
8. Renderer texture cache ownership and replacement rules.
9. Portable asset-root and path-resolution conventions.
10. Shadow interactions and deterministic replay semantics.

## 23. Next Review

The next version of this document should replace the proposed gameplay type placeholders with compilable Ada package declarations.

Before implementing the rendering integration, Chase and Andres should agree on the minimum shared interface needed to:

- Load a game world.
- Supply normalized inputs.
- Advance gameplay.
- Retrieve renderable objects.
- Register and draw assets.

This will minimize duplicated logic, integration conflicts, and unnecessary changes to the renderer.

---

**End of Game Engine PAL — Game Logic API Contract v0.1.0**
