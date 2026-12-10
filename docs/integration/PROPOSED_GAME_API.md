# Proposed Game_API Facade

**Scope:** Design-only proposed gameplay facade from the original API contract.  
**Status:** PROPOSED — package does not exist.  
**Index:** [Documentation map](../README.md)

---

**Warning:** The declarations below are design sketches, not compilable source and not current callable APIs. Existing working entrypoints are in [API.md](../API.md) and [GAMEPLAY_AND_INPUT.md](../api/GAMEPLAY_AND_INPUT.md).

## Game_API Package

**Proposed source:** `game/src/api/game_api.ads`
**Owner:** Andres
**Status:** PROPOSED — not an existing package.

This section specifies a renderer-independent facade for gameplay.

The proposed declarations below define an intended Ada interface. They are not yet a complete compilable package. Referenced types, storage limits, private representations, and exception policies must be finalized during implementation.

### Shared Coordinate and Object Types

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

### Load_Game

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

### Reset_Level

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

### Apply_Input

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

### Update_Game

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

### Get_Player_State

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

### Get_Level_Size

**Status:** PROPOSED facade around existing functionality.

```ada
function Get_Level_Size
  (World : Game_World) return Level_Size;
```

**Purpose:** Expose loaded level dimensions without requiring the renderer to access the internal level map.

The proposed `Level_Size` type contains width and height in grid cells. Its exact Ada declaration remains to be finalized.

### Get_Render_Objects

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

### Get_Game_Status

**Status:** PROPOSED

```ada
type Game_Status is
  (Unloaded, Playing, Paused, Completed, Exiting);

function Get_Game_Status
  (World : Game_World) return Game_Status;
```

**Purpose:** Provide an explicit game lifecycle state.

The state-transition rules must be documented before implementing gameplay interactions.

### Get_Events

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

[Integration architecture](ARCHITECTURE.md) · [Outstanding design decisions](ROADMAP_AND_DECISIONS.md)
